--!optimize 2
--[[
	WHAT THE FIGHT WITH THE SYSTEM IS DRAWN WITH (docs/DUNGEON_BENEATH.md; client/Beneath/FightFx): broken stone, blades,
	a hand, ring segments, thin lines. Each shape is made once on the player's own device (client/Beneath/Stone's tools,
	SteppeWorld.make), and used over and over: nothing is made in the middle of a blow, nothing is uploaded.
	Where no mesh can be made, a wedge of the same size stands in.

		Shapes.build()                    makes them, a few at a time (call it in a thread of its own; once)
		Shapes.take(name) -> p?           one of them, or nil when as many are out as this computer gets (Config.DRAW)
		Shapes.put(p, cf, size, look?)    where, how big (a number: times its own size; a Vector3: studs), and its color
		Shapes.give(p)                    back
		Shapes.line() -> l?               a thin line of light: l.set(a, b), l.look(color, width, seen), l.off()
		Shapes.out() -> n, lines          how many are out now
		Shapes.stop()                     all of it away
		Shapes.own(name) -> p             one that stands for something of the server's: not counted, and always there
	names: shard1..3 rubble1..3 blade hand ringseg rib spike orb column obelisk span
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("LifeSim")
local Config = require(Shared:WaitForChild("Beneath"):WaitForChild("Config")) :: any
local Stone = require(script.Parent:WaitForChild("Stone")) :: any

local Shapes: any = {}
local V, V2, CF, ANG = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local UP = V(0, 1, 0)

Shapes.PALE = Color3.fromRGB(232, 230, 244)
Shapes.VIOLET = Color3.fromRGB(150, 104, 236)
Shapes.DEEP = Color3.fromRGB(78, 50, 148)
Shapes.STONE = Color3.fromRGB(178, 172, 206) -- (the shapes' own greys make it dark stone: Stone.LOOK.pillar)
Shapes.BONE = Color3.fromRGB(226, 224, 238)
Shapes.BLUE = Color3.fromRGB(104, 178, 255) -- (where it is safe: client/FloorMarks' own)

Shapes.INK = Color3.fromRGB(44, 30, 84)
Shapes.white = false -- (the place has gone white: client/Beneath/Place, SysPlace)
Shapes.floorY = 0
function Shapes.ink(color: Color3): Color3
	if not Shapes.white then
		return color
	end
	return if color == Shapes.PALE then Shapes.INK elseif color == Shapes.VIOLET then Shapes.DEEP else color
end

-- ── the shapes ──
local MAKE: { [string]: () -> any } = {}
for k = 1, 3 do
	MAKE["shard" .. k] = function()
		return Stone.shard(k * 7 + 2)
	end
	MAKE["rubble" .. k] = function()
		return Stone.rubble(k * 5 + 1)
	end
end
-- a tapering piece of stone from a to b, wider than it is thick, its corners cut off. up: which way its flat back looks
local function limb(m: any, a: Vector3, b: Vector3, w0: number, w1: number, thick: number, shade: number, up: Vector3?)
	local q = Stone.new()
	local long = (b - a).Magnitude
	Stone.prism(q, Stone.rect(w0, w0 * thick, w0 * math.min(1, thick) * 0.3), 0, long + w1 * 0.2, { ch = w1 * 0.2, top = w1 / w0, shade = shade, face = shade * 1.2, edge = 0.6, under = shade * 0.7 })
	local y = (b - a).Unit
	local x = y:Cross(up or UP)
	x = if x.Magnitude < 0.01 then V(1, 0, 0) else x.Unit
	Stone.join(m, q, CFrame.fromMatrix(a, x, y, x:Cross(y)))
end
-- an executioner's blade with nobody at it: point down at 0, 46 high. Its back is straight, its edge isn't
function MAKE.blade()
	local m = Stone.new()
	-- (left edge, thick in the middle, right edge: from the point up)
	local rows = {
		{ 0, -0.1, 0.05, 0.1 }, { 11, -6.2, 1.1, 5.0 }, { 14, -6.5, 1.25, 4.6 }, { 30, -5.0, 1.2, 4.6 }, { 38, -4.4, 1.05, 4.6 }, { 46, -1.2, 0.5, 4.4 },
	}
	local inside = V(0, 24, 0)
	for i = 1, #rows - 1 do
		local a, b = rows[i], rows[i + 1]
		for _, s in { -1, 1 } do
			local la, lb = V(a[2], a[1], 0), V(b[2], b[1], 0)
			local ra, rb = V(a[4], a[1], 0), V(b[4], b[1], 0)
			local ma, mb = V(0.8 * a[4] / 5, a[1], a[3] * s), V(0.8 * b[4] / 5, b[1], b[3] * s)
			Stone.face(m, { la, lb, mb, ma }, if s > 0 then 0.44 else 0.34, inside)
			Stone.face(m, { ma, mb, rb, ra }, if s > 0 then 0.26 else 0.3, inside)
		end
	end
	local t = rows[#rows]
	Stone.face(m, { V(t[2], t[1], 0), V(0.7, t[1], t[3]), V(t[4], t[1], 0), V(0.7, t[1], -t[3]) }, 0.9, inside)
	-- (its edge, ground pale: a strip on each side)
	for i = 1, 4 do
		local a, b = rows[i], rows[i + 1]
		for _, s in { -1, 1 } do
			local o = 0.16 * s
			Stone.face(m, { V(a[2] - 0.02, a[1], o * 0.2), V(b[2] - 0.02, b[1], o * 0.2), V(b[2] + 0.9, b[1], o + b[3] * s * 0.22), V(a[2] + 0.9, a[1], o + a[3] * s * 0.22) }, 0.97, V(0, 24, 0))
		end
	end
	-- what holds it: nobody's hand, but half a ring of cut stone through its upper end
	for k = -2, 2 do
		local a = rad(90 + k * 34)
		Stone.block(m, CF(0.6, 36, 0) * ANG(0, 0, a) * CF(9.2, 0, 0), V(1.9, 5.2, 2.6), 0.4, if k % 2 == 0 then 0.3 else 0.24)
	end
	for _, x in { -1, 1 } do
		limb(m, V(0.6 + x * 3.6, 37, 0), V(0.6 + x * 9.6, 30.5, 0), 2.4, 1.0, 0.9, 0.3, V(0, 0, 1))
	end
	-- the lines of light in it: one down the middle, and a six-sided sign
	m.light = Stone.new()
	for _, s in { -1, 1 } do
		local face = CF(0.9, 24, 1.3 * s) * ANG(rad(90) * s, 0, 0)
		Stone.stroke(m.light, face, { V2(0, -10), V2(0.25, -2), V2(-0.1, 1), V2(0.1, 5.4) }, 0.34, 1, 0.9, 0.05)
		local six = {}
		for k = 0, 6 do
			six[k + 1] = V2(cos(k * pi / 3) * 2, 7.6 * s * s + sin(k * pi / 3) * 2)
		end
		Stone.stroke(m.light, CF(0.9, 24, 1.3 * s) * ANG(rad(90) * s, 0, 0), six, 0.3, 1, 0.9, 0.05)
	end
	return m
end
-- an open hand, palm down, about 20 across: it is its hand, without it
function MAKE.hand()
	local m = Stone.new()
	-- (its back: four long plates that run out into the fingers, and the heel of it)
	for k = 1, 4 do
		local x = (k - 2.5) * 2.35
		local drop = math.abs(k - 2.5) * 0.3
		limb(m, V(x * 0.62, 2.3 - drop, 7.4), V(x, 2.0 - drop, -2.6), 2.1, 2.5, 0.95, 0.3 - k * 0.012)
		local long = ({ 8.2, 9.6, 9.0, 6.8 })[k]
		local o = (k - 2.5) * 0.19
		local p1 = V(x + o * long * 0.1, 1.9 - drop, -2.9)
		local p2 = V(x + o * long * 0.5, 2.7 - drop, -2.9 - long * 0.46)
		local p3 = V(x + o * long * 0.8, 1.5 - drop, -2.9 - long * 0.78)
		local p4 = V(x + o * long * 0.96, -0.4 - drop * 0.5, -2.9 - long * 0.98)
		limb(m, p1, p2, 2.15, 1.85, 0.9, 0.31)
		limb(m, p2, p3, 1.9, 1.55, 0.9, 0.27)
		limb(m, p3, p4, 1.6, 0.5, 0.85, 0.36) -- (it ends in a point: these are not anybody's fingers)
	end
	limb(m, V(0, 2.0, 10.6), V(0, 2.2, 6.4), 4.4, 6.8, 0.5, 0.24)
	limb(m, V(-2.6, 1.5, 5.6), V(-5.6, 1.7, 2.0), 3.0, 2.5, 0.85, 0.28)
	limb(m, V(-5.6, 1.7, 2.0), V(-8.0, 1.9, -1.6), 2.4, 1.9, 0.9, 0.33)
	limb(m, V(-8.0, 1.9, -1.6), V(-8.6, -0.1, -4.8), 1.9, 0.6, 0.85, 0.3)
	-- (a cuff broken off behind it)
	for k = -2, 2 do
		limb(m, V(k * 1.1, 2.0 + (2 - math.abs(k)) * 0.35, 10.4), V(k * 1.25, 1.9 + (2 - math.abs(k)) * 0.3, 11.4 + Stone.h(k, 3) * 1.6), 1.9, 1.2, 0.9, 0.24)
	end
	m.light = Stone.new()
	Stone.stroke(m.light, CF(0, 3.25, 1.4), { V2(-0.3, 4.6), V2(0.4, 1.2), V2(-0.2, -1.6), V2(0.3, -4.0) }, 0.26, 1, 0.9, 0.04)
	Stone.stroke(m.light, CF(0, 0.75, 1.2) * ANG(pi, 0, 0), { V2(-2.4, 2.6), V2(-0.6, 0.6), V2(0.4, -1.2), V2(2.6, -2.8) }, 0.3, 1, 0.9, 0.04)
	return m
end
-- a twelfth of one of its rings: outside at 46, inside at 20 (Attacks: sys_ring), lying flat, its middle line through 0
function MAKE.ringseg()
	local m = Stone.new()
	local a = pi / 12 * 0.93
	local r0, r1 = 23, 45
	local poly = { V2(-sin(a) * r0, cos(a) * r0), V2(sin(a) * r0, cos(a) * r0), V2(sin(a) * r1, cos(a) * r1), V2(-sin(a) * r1, cos(a) * r1) }
	-- (only its two bars and what holds them: you can see through it)
	local function bar(x0: number, x1: number)
		local p = { V2(-sin(a) * x0, cos(a) * x0), V2(sin(a) * x0, cos(a) * x0), V2(sin(a) * x1, cos(a) * x1), V2(-sin(a) * x1, cos(a) * x1) }
		Stone.prism(m, p, 0, 2.2, { ch = 0.5, chb = 0.3, shade = 0.26 })
	end
	bar(r0, r0 + 4)
	bar(r1 - 4.6, r1)
	local _ = poly
	for _, s in { -0.55, 0.5 } do
		Stone.block(m, ANG(0, a * s, 0) * CF(0, 1.0, (r0 + r1) / 2), V(2.2, 1.5, r1 - r0 - 7), 0.35, 0.22)
	end
	m.light = Stone.new()
	Stone.stroke(m.light, CF(0, 2.2, 0), { V2(-sin(a) * (r1 - 2.3) * 0.8, cos(a) * (r1 - 2.3)), V2(0, r1 - 2.5), V2(sin(a) * (r1 - 2.3) * 0.8, cos(a) * (r1 - 2.3)) }, 0.32, 1, 0.85, 0.05)
	return m
end
-- a rib: out of the floor, and over. Its foot at 0, it bends toward -Z, 24 high
function MAKE.rib()
	local m = Stone.new()
	local n = 6
	local last = V(0, -1, 0)
	for i = 1, n do
		local k = i / n
		local at = V(0, sin(k * 1.9) * 22, -(1 - cos(k * 1.9)) * 11)
		local w = 2.7 * (1 - k * 0.8)
		limb(m, last, at, w * 1.12, w * 0.86, 0.75, 0.34 - k * 0.08, V(0, 0, 1))
		last = at
	end
	return m
end
-- what the floor throws up: a broken spike, 12 high
function MAKE.spike()
	local m = Stone.new()
	Stone.prism(m, Stone.gon(6, 1.5, 0.3), -1, 8, { ch = 0, top = 0.62, shade = 0.28, openTop = true })
	Stone.prism(m, Stone.gon(6, 0.93, 0.3), 8, 12, { ch = 0.25, top = 0.12, shade = 0.34, open = true })
	local small = Stone.new()
	Stone.prism(small, Stone.gon(5, 0.8), -1, 5, { ch = 0.2, top = 0.2, shade = 0.24 })
	Stone.join(m, small, CF(1.3, 0, 0.7) * ANG(rad(10), 0, rad(-16)))
	return m
end
-- what the Architect builds with: a six-sided column, 7 across and 18 high, of three drums that don't sit quite true, its
-- head broken off, and a crack up two of its sides. (a wall of his is a row of them)
function MAKE.column()
	local m = Stone.new()
	local function drum(y0: number, y1: number, r: number, turn: number, x: number, z: number, shade: number, top: number?)
		local q = Stone.new()
		Stone.prism(q, Stone.gon(6, r, pi / 6 + turn), y0, y1, { ch = 0.34, chb = 0.2, shade = shade, top = top })
		Stone.join(m, q, CF(x, 0, z))
	end
	drum(-1, 1.5, 4.25, 0, 0, 0, 0.24)
	drum(1.5, 2.5, 3.95, 0.02, 0, 0, 0.3)
	drum(2.5, 7.4, 3.6, 0.03, 0.08, -0.05, 0.26, 0.98)
	drum(7.4, 12.6, 3.55, -0.05, -0.12, 0.08, 0.29, 0.97)
	drum(12.6, 15.6, 3.45, 0.06, 0.1, 0.1, 0.25, 0.96)
	-- (the broken head: three splinters that lean apart)
	for k, q in { { 1.5, 0.6, 3.0, 0.3 }, { -1.2, 1.0, 2.2, 2.5 }, { 0, -1.5, 1.5, 4.4 } } do
		local b = Stone.new()
		Stone.prism(b, Stone.gon(5, 1.75 - k * 0.12, k), -0.4, q[3], { ch = 0.2, top = 0.42, shade = 0.3 })
		Stone.join(m, b, CF(q[1], 15.4, q[2]) * ANG(0.16 * sin(q[4]), 0, 0.16 * cos(q[4])))
	end
	-- (cut lines round it, and a slit in each side)
	for k = 0, 5 do
		local a = k * pi / 3
		local face = ANG(0, a, 0) * CF(0, 7.5, -3.13) * ANG(-pi / 2, 0, 0)
		Stone.stroke(m, face, { V2(-0.9, 3.9), V2(-0.9, -3.4), V2(0.9, -3.4), V2(0.9, 3.9) }, 0.24, 0.02, 0.5, 0.03)
	end
	m.light = Stone.new()
	for _, k in { 1, 4 } do
		local face = ANG(0, k * pi / 3, 0) * CF(0, 7.5, -3.16) * ANG(-pi / 2, 0, 0)
		Stone.stroke(m.light, face, { V2(0.1, 4.8), V2(-0.35, 2.2), V2(0.3, 0.1), V2(-0.1, -2.1), V2(0.4, -4.4) }, 0.17, 1, 0.9, 0.05)
	end
	return m
end
-- a corner stone, or what a thread is tied to: 2.6 across and 9 high, four-sided, pointed, a ring of cut stone round it
function MAKE.obelisk()
	local m = Stone.new()
	Stone.prism(m, Stone.gon(4, 1.95, pi / 4), -1, 0.9, { ch = 0.18, shade = 0.24 })
	Stone.prism(m, Stone.gon(4, 1.35, pi / 4), 0.9, 7.2, { ch = 0.12, top = 0.66, shade = 0.3 })
	Stone.prism(m, Stone.gon(4, 0.86, pi / 4), 7.2, 9.2, { ch = 0.08, top = 0.1, shade = 0.4 })
	for k = 0, 5 do
		Stone.block(m, CF(0, 5.4, 0) * ANG(0.2, k * pi / 3, 0.12) * CF(0, 0, 1.9), V(1.5, 0.5, 0.42), 0.12, 0.34)
	end
	m.light = Stone.new()
	for k = 0, 3 do
		local face = ANG(0, k * pi / 2, 0) * CF(0, 3.6, -0.86) * ANG(-pi / 2 + 0.045, 0, 0)
		Stone.stroke(m.light, face, { V2(0, 2.2), V2(0, 0.5), V2(0.34, 0), V2(0, -0.5), V2(0, -2.2) }, 0.15, 1, 0.9, 0.05)
	end
	return m
end
-- a seventh of a bridge: 8 across, 2.4 thick, its top is 0, flat to walk on and broken under it
function MAKE.span()
	local m = Stone.new()
	Stone.prism(m, Stone.gon(6, 4.55, 0), -1.3, 0, { ch = 0.16, shade = 0.28, face = Stone.FLOOR })
	for k, q in { { -1.5, 0.8, 2.6 }, { 1.4, -1, 2.1 }, { 0.3, 1.8, 3.1 } } do
		local b = Stone.new()
		Stone.prism(b, Stone.gon(5, 1.9 - k * 0.2, k), 0, q[3], { ch = 0.1, top = 0.35, shade = 0.22 })
		Stone.join(m, b, CF(q[1], -1.2, q[2]) * ANG(pi, k, 0))
	end
	return m
end
-- the last sphere: eighty faces, no two alike. 1 from its middle to its side
function MAKE.orb()
	local m = Stone.new()
	m.light = Stone.new()
	local g = (1 + math.sqrt(5)) / 2
	local P = { V(-1, g, 0), V(1, g, 0), V(-1, -g, 0), V(1, -g, 0), V(0, -1, g), V(0, 1, g), V(0, -1, -g), V(0, 1, -g), V(g, 0, -1), V(g, 0, 1), V(-g, 0, -1), V(-g, 0, 1) }
	local T = { { 1, 12, 6 }, { 1, 6, 2 }, { 1, 2, 8 }, { 1, 8, 11 }, { 1, 11, 12 }, { 2, 6, 10 }, { 6, 12, 5 }, { 12, 11, 3 }, { 11, 8, 7 }, { 8, 2, 9 }, { 4, 10, 5 }, { 4, 5, 3 }, { 4, 3, 7 }, { 4, 7, 9 }, { 4, 9, 10 }, { 5, 10, 6 }, { 3, 5, 12 }, { 7, 3, 11 }, { 9, 7, 8 }, { 10, 9, 2 } }
	local n = 0
	for _, t in T do
		local a, b, c = P[t[1]].Unit, P[t[2]].Unit, P[t[3]].Unit
		local ab, bc, ca = ((a + b) / 2).Unit, ((b + c) / 2).Unit, ((c + a) / 2).Unit
		for _, f in { { a, ab, ca }, { ab, b, bc }, { ca, bc, c }, { ab, bc, ca } } do
			n += 1
			local s = Stone.h(n, 5)
			Stone.face(m, { f[1] * 10, f[2] * 10, f[3] * 10 }, if s > 0.86 then 0.8 else 0.1 + s * 0.26, Vector3.zero)
			-- (its seams are open, and what is inside shines out of them)
			for i = 1, 3 do
				local p, q = f[i] * 10.06, f[i % 3 + 1] * 10.06
				if p.X + p.Y * 1.7 + p.Z * 0.3 < q.X + q.Y * 1.7 + q.Z * 0.3 then
					local mid = (p + q) / 2
					local w = 0.1 + Stone.h(n * 3 + i, 8) * 0.24
					local d = (q - p).Unit:Cross(mid.Unit) * w
					local base = #m.light.v
					for c, x in { p - d * 0.3, q - d * 0.3, mid * 1.012 + d } do
						m.light.v[base + c], m.light.c[base + c] = x, Color3.new(1, 1, 1)
					end
					for c, x in { q + d * 0.3, p + d * 0.3, mid * 1.012 - d } do
						m.light.v[base + 3 + c], m.light.c[base + 3 + c] = x, Color3.new(1, 1, 1)
					end
					for _, c in { 1, 2, 3, 4, 5, 6 } do
						table.insert(m.light.t, base + c)
					end
					for _, c in { 1, 3, 2, 4, 6, 5 } do
						table.insert(m.light.t, base + c)
					end
				end
			end
		end
	end
	return m
end
Shapes.MAKE = MAKE

-- ── made, and kept ──
local made: { [string]: any } = {}
local sizes: { [string]: Vector3 } = {}
local free: { [string]: { any } } = {}
local all: { any } = {}
local out, linesOut = 0, 0
local folder: any = nil
local function place(): any
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "SystemFx"
		folder.Parent = Workspace
	end
	return folder
end
Shapes.folder = place
function Shapes.level(): any
	local lvl = "medium"
	pcall(function()
		local G = require(script.Parent.Parent:WaitForChild("Graphics")) :: any
		lvl = G.applied or lvl
	end)
	return Config.DRAW[lvl] or Config.DRAW.medium
end

local building = false
function Shapes.build()
	if building then
		return
	end
	building = true
	local World: any = nil
	pcall(function()
		World = require(script.Parent.Parent:WaitForChild("SteppeWorld"))
	end)
	for name, f in MAKE do
		local ok, m = pcall(f)
		if not ok then
			warn("[FightShapes] " .. name .. ": " .. tostring(m))
			continue
		end
		-- (its own size and middle, also for what stands in)
		local lo, hi = m.v[1], m.v[1]
		for _, p in m.v do
			lo, hi = lo:Min(p), hi:Max(p)
		end
		local e: any = { size = hi - lo, mid = (hi + lo) / 2 }
		sizes[name] = e.size
		if World and World.make then
			pcall(function()
				e.part = World.make({ pos = m.v, col = m.c, tri = m.t }, Stone.LOOK.smooth)
				if e.part and m.light then
					e.glow = World.make({ pos = m.light.v, col = m.light.c, tri = m.light.t }, Stone.LOOK.light)
				end
			end)
		end
		made[name] = e
	end
	Shapes.ready = true
end

local AWAY = CF(0, -4000, 0)
local function still(p: any)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.CFrame = AWAY
end
local function fresh(name: string): any
	local e = made[name]
	local p: any = { name = name, size = e and e.size or V(2, 7, 2), mid = e and e.mid or Vector3.zero }
	if e and e.part then
		p.part = e.part:Clone()
		if e.glow then
			p.glow = e.glow:Clone()
			p.glowMid = e.glow:GetAttribute("Mid") or Vector3.zero
			p.glowSize = e.glow.Size
		end
	else
		p.part = Instance.new("WedgePart")
		p.part.Material = Enum.Material.Slate
		p.part.Size = p.size
		p.plain = true
	end
	p.part.Name = "Sys_" .. name
	still(p.part)
	p.part.Parent = place()
	if p.glow then
		p.glow.Name = "Sys_line"
		still(p.glow)
		p.glow.Color = Shapes.PALE
		p.glow.Parent = folder
	end
	table.insert(all, p)
	return p
end
function Shapes.own(name: string): any
	return Shapes.take(name, true)
end
function Shapes.take(name: string, own: boolean?): any?
	if not own and out >= Shapes.level().debris then
		return nil
	end
	local list = free[name]
	local p = list and table.remove(list)
	if p and not p.part.Parent then
		p = nil
	end
	p = p or fresh(name)
	if own then
		p.own = true
	else
		out += 1
	end
	p.out = true
	p.seen = 0
	return p
end
function Shapes.any(kind: string): any?
	return Shapes.take(kind .. math.random(1, 3))
end
function Shapes.put(p: any, cf: CFrame, size: any?, look: any?)
	local s: Vector3 = if typeof(size) == "Vector3" then size / p.size elseif size then V(size, size, size) else V(1, 1, 1)
	if p.s ~= s then
		p.s = s
		p.part.Size = p.size * s
		if p.glow then
			p.glow.Size = p.glowSize * s
		end
	end
	p.cf = cf
	p.part.CFrame = cf * CF(p.mid * s)
	if p.glow then
		p.glow.CFrame = cf * CF(p.glowMid * s)
	end
	if look then
		local color = if Shapes.white and look.color == Shapes.BONE then Shapes.STONE else look.color
		if color and p.color ~= color then
			p.color = color
			-- (a wedge that stands in has no greys of its own)
			p.part.Color = if p.plain then color:Lerp(Color3.new(0, 0, 0), 0.6) else color
		end
		if look.light and p.glow and p.light ~= look.light then
			p.light = look.light
			p.glow.Color = look.light
		end
	end
	local seen = look and look.seen or 0
	if p.seen ~= seen then
		p.seen = seen
		p.part.Transparency = seen
		if p.glow then
			p.glow.Transparency = seen
		end
	end
end
function Shapes.give(p: any)
	if not p.out then
		return
	end
	p.out = nil
	if p.own then
		p.own = nil
	else
		out -= 1
	end
	p.part.CFrame = AWAY
	if p.glow then
		p.glow.CFrame = AWAY
	end
	if p.seen ~= 0 then
		p.part.Transparency = 0
		if p.glow then
			p.glow.Transparency = 0
		end
		p.seen = 0
	end
	free[p.name] = free[p.name] or {}
	table.insert(free[p.name], p)
end

-- ── thin lines ── (a beam with no picture, which Roblox always draws)
local ropes: { any } = {}
Shapes.LINES = 150
function Shapes.line(): any?
	if linesOut >= Shapes.LINES * (0.4 + 0.6 * Shapes.level().bits) then
		return nil
	end
	local l: any = table.remove(ropes)
	if not l or not l.part.Parent then
		local part = Instance.new("Part")
		part.Name = "Sys_rope"
		part.Size, part.Transparency = V(0.2, 0.2, 0.2), 1
		still(part)
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = part, part
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera, beam.Segments = true, 1
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 0.4, 1.4
		beam.Parent = part
		part.Parent = place()
		l = { part = part, a = a, b = b, beam = beam }
		function l.set(p0: Vector3, p1: Vector3)
			part.CFrame = CF(p0)
			a.Position, b.Position = Vector3.zero, p1 - p0
			beam.Enabled = true
			-- (the floor stays black in the white space, so what is low is before it)
			l.high = (p0.Y + p1.Y) / 2 - Shapes.floorY > 12
		end
		function l.look(color: Color3, w: number, seen: number?, w1: number?)
			-- (in its white space a pale line in the air isn't there: it is drawn dark)
			local ink = l.high and Shapes.white
			color = if ink then Shapes.ink(color) else color
			if l.color ~= color then
				l.color = color
				beam.Color = ColorSequence.new(color)
				beam.LightEmission = if ink or l.isDark then 0 else 0.4
			end
			beam.Width0, beam.Width1 = w, w1 or w
			local t = math.clamp(seen or 0, 0, 1)
			if l.t ~= t then
				l.t = t
				beam.Transparency = NumberSequence.new(t)
			end
		end
		function l.dark(yes: boolean)
			l.isDark = yes
			beam.LightEmission = if yes then 0 else 0.4
		end
		function l.off()
			if l.on then
				l.on = nil
				linesOut -= 1
				beam.Enabled = false
				l.isDark, l.color = nil, nil
				table.insert(ropes, l)
			end
		end
	end
	l.on = true
	linesOut += 1
	return l
end
function Shapes.out(): (number, number)
	return out, linesOut
end
function Shapes.stop()
	for _, p in all do
		pcall(function()
			p.part:Destroy()
			if p.glow then
				p.glow:Destroy()
			end
		end)
		p.out = nil
	end
	all, free, ropes = {}, {}, {}
	out, linesOut = 0, 0
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return Shapes
