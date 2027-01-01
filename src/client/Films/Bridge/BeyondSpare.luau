--!native
--!optimize 2
--[[
	BEHIND THE TEAR WITHOUT MESHES (client/Films/Bridge/Beyond). Where a computer refuses to make them, each of its shapes is
	put together from a few blocks, wedges and round rods: a strip of wall with its ribs, its firs, its towers; the three who
	live there by their outline. Where meshes are made none of this exists (Kit: def.instead).
		local S = Spare.new(kit, { beBones = 2, .. })      how many of each there can be at once
		S.wanted()                    false where the meshes are there: nothing needs to be worked out
		S.put(name, cf, scale, tone)  one of them, this frame (tone: times its own colors; a part without one wears it)
		S.flush()                     once a frame: what was not asked for again is put away
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Forms = require(script.Parent:WaitForChild("BeyondForms"))
local V, CF, A, C3, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.new, Color3.fromRGB
local pi, abs = math.pi, math.abs
local h, hs, mix = F.h, F.hs, F.mix
local R = Forms.R

local Spare: any = {}

local function part(list: any, shape: string, cf: CFrame, size: Vector3, c: Color3?, mat: string?)
	table.insert(list, { shape = shape, cf = cf, size = size, color = c, mat = mat })
end
-- a round rod from a to b (a cylinder lies along X)
local function rod(list: any, a: Vector3, b: Vector3, thick: number, c: Color3?)
	local d = b - a
	local x = d.Unit
	local z = x:Cross(if abs(x.Y) > 0.95 then V(0, 0, 1) else V(0, 1, 0)).Unit
	part(list, "cyl", CFrame.fromMatrix((a + b) / 2, x, z:Cross(x), z), V(d.Magnitude + thick * 0.3, thick, thick), c)
end
-- a beam from a to b: w wide, t thick
local function beam(list: any, a: Vector3, b: Vector3, w: number, t: number, c: Color3?, mat: string?)
	part(list, "block", CFrame.lookAt((a + b) / 2, b), V(w, t, (b - a).Magnitude), c, mat)
end
-- a three-cornered thing that stands on cf and points up: two wedges, seen as a triangle from ahead and from behind
local function peak(list: any, cf: CFrame, w: number, tall: number, deep: number, c: Color3, c2: Color3?)
	part(list, "Wedge", cf * CF(-w / 4, tall / 2, 0) * A(0, pi / 2, 0), V(deep, tall, w / 2), c)
	part(list, "Wedge", cf * CF(w / 4, tall / 2, 0) * A(0, -pi / 2, 0), V(deep, tall, w / 2), c2 or c)
end
local function onWall(u: number, z: number, y: number): CFrame
	return A(0, 0, u / R) * CF(0, -R + y, z)
end
-- four slabs round a quarter of the tunnel, their ends not in one line
local function ground(list: any, top: number, c: Color3, c2: Color3, seed: number)
	for i = 0, 3 do
		local L = 190 + 46 * h(i, seed)
		part(list, "block", onWall((i - 1.5) * 42, 14 * hs(i, seed + 1), top - 9 + 3 * hs(i, seed + 2)) * A(0, 0, 0.05 * hs(i, seed + 3)), V(47, 18, L), mix(c, c2, h(i, seed + 4)))
	end
end

local MAKE: { [string]: (any) -> () } = {}
function MAKE.beBones(l: any)
	local sand, shade, bone = rgb(206, 176, 172), rgb(168, 138, 158), rgb(244, 234, 220)
	ground(l, 8, sand, shade, 3)
	for i, q in { { -52, 30, 20 }, { 46, -34, 26 }, { -40, -66, 22 } } do -- (dunes: a long rise, a steep fall)
		part(l, "Wedge", onWall(q[1], q[2], 6 + q[3] * 0.3) * A(0, pi / 2 + 0.3 * hs(i, 5), 0), V(96, q[3] * 0.8, 44), mix(sand, shade, 0.2 * i))
	end
	for i = 0, 3 do -- (ribs)
		local z, big = -70 + i * 38, if i == 0 or i == 3 then 0.75 else 1
		for e = -1, 1, 2 do
			local a, b, c = onWall(4 + e * 4, z, 6).Position, onWall(4 + e * 34 * big, z + 4, 26 * big).Position, onWall(4 + e * 22 * big, z + 8, 54 * big).Position
			rod(l, a, b, 5.4 * big, bone)
			rod(l, b, c, 3.6 * big, bone)
		end
	end
	local o = onWall(2, 104, 18) * A(-0.3, 0.35, 0.1) -- (the skull: its brow, its snout, two hollows, horns)
	part(l, "block", o * CF(0, 7, -2), V(28, 20, 24), bone)
	part(l, "Wedge", o * CF(0, 5, 22) * A(0, pi, 0), V(20, 15, 26), mix(bone, shade, 0.2))
	for e = -1, 1, 2 do
		part(l, "block", o * CF(e * 8, 9, 10.4), V(7, 6, 1), rgb(40, 26, 50))
		rod(l, o * V(e * 11, 12, -4), o * V(e * 24, 26, -22), 6, bone)
		rod(l, o * V(e * 24, 26, -22), o * V(e * 19, 41, -46), 3.4, bone)
	end
end
function MAKE.beFrost(l: any)
	local snow, blue, fir, ice = rgb(226, 236, 252), rgb(160, 182, 226), rgb(70, 104, 130), rgb(176, 228, 250)
	ground(l, 9, snow, blue, 7)
	part(l, "block", onWall(4, 0, 9.4) * A(0, 0.12, 0), V(20, 4, 226), ice)
	for i = 1, 8 do
		local side = if i % 2 == 0 then 1 else -1
		local s = 0.8 + 0.7 * h(i, 12)
		peak(l, onWall(side * (24 + 48 * h(i, 13)), -100 + i * 24 + 8 * hs(i, 14), 7) * A(0, 0.4 * hs(i, 15), 0), 17 * s, 32 * s, 8 * s, fir, mix(fir, snow, 0.45))
	end
	for i = 1, 4 do
		peak(l, onWall((if i % 2 == 0 then 17 else -12) + 4 * hs(i, 16), -84 + i * 38, 5) * A(0.3 * hs(i, 17), 0, 0.5 * hs(i, 18)), 6, 24 + 16 * h(i, 19), 4, ice, snow)
	end
end
function MAKE.beHold(l: any)
	local stone, dark, roof = rgb(216, 202, 218), rgb(138, 122, 160), rgb(146, 108, 190)
	ground(l, 6, dark, rgb(168, 152, 182), 11)
	part(l, "block", onWall(0, 0, 11), V(78, 20, 120), rgb(176, 160, 188))
	for i, q in { { 0, 4, 20, 44, true }, { -24, -18, 15, 46, false }, { 24, -22, 14, 48, true }, { 22, 30, 16, 46, false }, { -26, 34, 13, 50, true }, { 4, -74, 15, 44, true } } do
		local cf = onWall(q[1], q[2], 8) * A(0.04 * hs(i, 3), 0, 0.05 * hs(i, 5))
		rod(l, cf * V(0, 0, 0), cf * V(0, q[4], 0), q[3], stone)
		if q[5] then
			peak(l, cf * CF(0, q[4], 0), q[3] * 1.3, q[3] * 1.5, q[3] * 0.95, roof, rgb(186, 154, 220))
		end
	end
	for i, q in { { -52, -52, 52, 60 }, { -56, 54, 58, -44 }, { -54, -50, -58, 52 }, { 54, 58, 52, -46 } } do
		local a, b = onWall(q[1], q[2], 14 + 2 * i).Position, onWall(q[3], q[4], 14 + 2 * i).Position
		if i > 2 then
			beam(l, a, b, 4.5, 20, stone)
		else -- (across the curve of the wall: in the middle only)
			beam(l, onWall(-30, q[2], 16).Position, onWall(30, q[4], 16).Position, 4.5, 18, stone)
		end
	end
	beam(l, onWall(6, 76, 34).Position, onWall(6, 128, 28).Position, 11, 3.4, stone)
	rod(l, onWall(6, 88, 0).Position, onWall(6, 88, 31).Position, 7, dark)
end
function MAKE.beShaft(l: any)
	part(l, "cyl", CF(0, 6.5, 0) * A(0, 0, pi / 2), V(13, 3.7, 3.7))
	part(l, "block", CF(0, -1, 0), V(5, 2, 5))
end
function MAKE.beArch(l: any)
	part(l, "cyl", CF(-7.4, 6, 0) * A(0, 0, pi / 2), V(14, 3, 3))
	part(l, "cyl", CF(7.4, 6, 0) * A(0, 0, pi / 2), V(14, 3, 3))
	part(l, "block", CF(0, 14, 0), V(20, 3.2, 3.8))
	part(l, "block", CF(0, -2.5, 0), V(22, 3, 10), rgb(150, 134, 160))
end
function MAKE.brCarFar(l: any)
	part(l, "block", CF(0, 2.1, 0), V(6.2, 2.2, 14.8))
	part(l, "block", CF(0, 4, 1.3), V(5.2, 1.7, 6.6), rgb(52, 56, 72))
	part(l, "block", CF(0, 0.7, 0), V(5.8, 1.1, 12), rgb(36, 32, 36))
end
function MAKE.brLamp(l: any)
	rod(l, V(0, 0, 0), V(0, 24, 0), 0.9, rgb(74, 66, 70))
	rod(l, V(0, 24, 0), V(-9, 28.6, 0), 0.7, rgb(74, 66, 70))
end
function MAKE.beBolt(l: any) -- (1 long, along Y)
	local last = V(0, -0.5, 0)
	for i = 1, 5 do
		local p = V(if i < 5 then 0.08 * hs(i, 6) else 0, -0.5 + i / 5, if i < 5 then 0.06 * hs(i, 7) else 0)
		beam(l, last, p, 0.011 - 0.0014 * i, 0.011 - 0.0014 * i, nil, "Neon")
		last = p
	end
end
-- the three, in their own sizes (about 1 long or high): they only count by their outline
function MAKE.beWhale(l: any)
	for _, q in { { -0.44, 0.05, -0.24, 0.03, 0.15 }, { -0.26, 0.032, 0.06, 0.005, 0.205 }, { 0.04, 0.005, 0.26, 0.008, 0.14 }, { 0.24, 0.008, 0.5, 0.06, 0.06 }, { -0.22, -0.05, -0.49, -0.115, 0.07 } } do
		rod(l, V(q[1], q[2], 0), V(q[3], q[4], 0), q[5])
	end
	for e = -1, 1, 2 do
		beam(l, V(-0.06, -0.03, e * 0.06), V(0.16, -0.1, e * 0.34), 0.11, 0.022)
		beam(l, V(0.46, 0.05, 0), V(0.62, 0.1, e * 0.16), 0.06, 0.016)
	end
end
function MAKE.beAntler(l: any)
	rod(l, V(0, -0.5, 0.06), V(0, -0.02, 0.02), 0.34)
	rod(l, V(-0.3, -0.02, 0), V(0.3, -0.02, 0), 0.17)
	rod(l, V(0, 0.02, -0.04), V(0, 0.19, -0.15), 0.1)
	rod(l, V(0, 0.18, -0.14), V(0, 0.13, -0.26), 0.06)
	for e = -1, 1, 2 do
		local p = { V(e * 0.03, 0.21, -0.12), V(e * 0.1, 0.32, -0.08), V(e * 0.21, 0.4, -0.1), V(e * 0.25, 0.54, -0.06) }
		rod(l, p[1], p[2], 0.03)
		rod(l, p[2], p[3], 0.022)
		rod(l, p[3], p[4], 0.014)
		rod(l, p[2], V(e * 0.05, 0.48, -0.12), 0.016)
	end
	rod(l, V(-0.3, -0.02, 0), V(-0.48, -0.11, -0.1), 0.1)
	rod(l, V(-0.48, -0.11, -0.1), V(-0.52, 0.14, -0.3), 0.07)
	rod(l, V(0.32, -0.04, 0), V(0.4, -0.24, -0.03), 0.1)
	rod(l, V(0.4, -0.24, -0.03), V(0.37, -0.46, -0.1), 0.075)
end
function MAKE.beStrider(l: any)
	rod(l, V(0.17, 0.26, 0), V(-0.18, 0.26, 0), 0.15)
	rod(l, V(-0.16, 0.27, 0), V(-0.29, 0.33, 0), 0.065)
	rod(l, V(-0.29, 0.33, 0), V(-0.4, 0.25, 0), 0.055)
	rod(l, V(-0.4, 0.26, 0), V(-0.42, 0.14, 0), 0.06)
	for e = -1, 1, 2 do
		for i = -1, 1 do
			local x = i * 0.11
			local knee = V(x * 2.3 + 0.03 * e, 0.46, e * 0.2)
			rod(l, V(x, 0.28, e * 0.05), knee, 0.045)
			rod(l, knee, V(x * 3.6 + 0.05 * e, -0.5, e * 0.3), 0.026)
		end
	end
end

function Spare.new(kit: any, many: { [string]: number }): any
	local S: any = {}
	local sets: any, pools: { any } = {}, {}
	for name, n in many do
		local list: any = {}
		MAKE[name](list)
		local by: any = {}
		for _, q in list do
			local key = q.shape .. (q.mat or "")
			local e = by[key]
			if not e then
				e = { n = 0, last = 0, most = 0, def = { shape = q.shape, mat = q.mat or "SmoothPlastic", n = 0, color = C3(1, 1, 1), cast = false, instead = name } }
				by[key] = e
			end
			e.def.n += n
			q.pile, q.p, q.turn = e, q.cf.Position, q.cf - q.cf.Position
		end
		for _, e in by do
			e.p, e.most = kit:pool(e.def), e.def.n
			table.insert(pools, e)
		end
		sets[name] = list
	end
	function S.wanted(): boolean
		for _, e in pools do
			if not e.p.none then
				return true
			end
		end
		return false
	end
	function S.put(name: string, cf: CFrame, scale: any, tone: Color3)
		local list = sets[name]
		local one = type(scale) == "number"
		local s: Vector3 = if one then V(scale, scale, scale) else scale
		local k = (s.X + s.Y) / 2
		for _, q in list do
			local e = q.pile
			if e.n < e.most then
				e.n += 1
				local c = q.color
				e.p:set(e.n, cf * (q.turn + q.p * s), q.size * k, if c then C3(c.R * tone.R, c.G * tone.G, c.B * tone.B) else tone)
			end
		end
	end
	function S.flush()
		for _, e in pools do
			for i = e.n + 1, e.last do
				e.p:off(i)
			end
			e.last, e.n = e.n, 0
		end
	end
	return S
end
return Spare
