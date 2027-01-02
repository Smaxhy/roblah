--!native
--!optimize 2
--[[
	KORVANE, WHO WAKES THINGS (client/Films): the huge man out of THE SYSTEM who pulls Kettlehorn out of the sea. Black
	stone cut to a blocky body, pale light behind its cracks, a hood with a mask that was broken once, a long mantle,
	three thin broken rings behind his head. No hands, no face. He is moved by the same six groups as a player's body
	(torso, head, left, right, leftLeg, rightLeg), only SIZE times as big. Own design, made here out of cut blocks:

		Waker.shapes(Shapes)                     adds his shapes to the films' (one of stone and one of light a group)
		local w = Waker.new(kit)                 in a film (client/Films/Kit): meshes; where none can be made, the blocks themselves
		w.set(t, limbs, o)                       limbs: CFrames as kit:body takes them, in the world, already spread by SIZE
			o.wind 0..1+, o.fade 0 there .. 1 gone, o.halo how wide the rings are (1), o.lit (1) his light, o.floor y
		w.off()
		local m = Waker.model(parent)            the same as plain Parts, for client/KettlehornFilm: m.set(t, limbs, o)
		Waker.stand(base, size?, pose?) -> limbs    a body that stands at base (the floor under it, looking along -Z);
		                                         pose: degrees as in the film's POSES { rx, la, ra, ls, rs, ll, rl, lo, ro, hx, hy }
]]
local V, CF, C3, A = Vector3.new, CFrame.new, Color3.new, CFrame.Angles
local sin, cos, rad, pi, max, min, abs = math.sin, math.cos, math.rad, math.pi, math.max, math.min, math.abs
local Waker: any = { SIZE = 3.6, NAME = "Korvane" }

local DARK, STONE, EDGE, METAL, PALE, CLOTH = C3(0.1, 0.1, 0.13), C3(0.18, 0.18, 0.215), C3(0.29, 0.29, 0.335), C3(0.37, 0.325, 0.25), C3(0.3, 0.31, 0.36), C3(0.125, 0.125, 0.18) -- art: THE SYSTEM's stone, old metal, cloth
local LIGHT = C3(0.84, 0.91, 1) -- art: the pale light behind the cracks
Waker.LIGHT = LIGHT

-- ═════ WHAT HE IS MADE OF ═════ { group, cf, size, color, light?, top = { x, z } how much of its width is left at its top }
local PIECES: { any } = {}
local function put(g: string, x: number, y: number, z: number, w: number, h: number, d: number, c: any, o: any?)
	o = o or {}
	table.insert(PIECES, { g = g, cf = CF(x, y, z) * A(rad(o.rx or 0), rad(o.ry or 0), rad(o.rz or 0)), size = V(w, h, d), c = c, top = o.top, low = o.low })
end
-- a crack: a broken line of light on a side of a block, from point to point, `out` the way that side looks
local function crack(g: string, out: Vector3, wide: number, list: { { number } })
	for i = 1, #list - 1 do
		local a, b = V(list[i][1], list[i][2], list[i][3]), V(list[i + 1][1], list[i + 1][2], list[i + 1][3])
		local d = b - a
		local y = d.Unit
		local z = (out - y * out:Dot(y)).Unit
		table.insert(PIECES, { g = g, cf = CFrame.fromMatrix((a + b) / 2, y:Cross(z), y, z), size = V(wide * (1 - 0.1 * (i % 3)), d.Magnitude + wide * 0.6, 0.06), c = LIGHT, light = true })
	end
end
do
	-- the body: wide above, narrow at the belt
	put("torso", 0, 0.46, 0, 2.04, 1.06, 1.06, STONE)
	put("torso", 0, -0.42, 0, 1.74, 0.94, 0.9, DARK)
	for k = -1, 1, 2 do
		put("torso", k * 0.5, 0.48, -0.56, 0.9, 0.84, 0.18, EDGE, { rz = k * 7, rx = -4, top = { 0.9, 1 } })
		put("torso", k * 0.36, -0.2, -0.47, 0.62, 0.3, 0.14, STONE, { rz = k * -9 })
		put("torso", k * 0.3, -0.54, -0.46, 0.54, 0.28, 0.14, STONE, { rz = k * -9 })
		-- two long strips down the front, edged with old metal
		put("torso", k * 0.76, 0.0, -0.64, 0.34, 1.96, 0.1, CLOTH, { rz = k * 2 })
		put("torso", k * 0.93, 0.0, -0.66, 0.07, 1.98, 0.13, METAL, { rz = k * 2 })
		-- the mantle on his shoulders, slab over slab
		put("torso", k * 0.84, 1.0, 0.06, 1.0, 0.26, 1.42, STONE, { rz = k * -11 })
		put("torso", k * 0.98, 1.17, 0.14, 0.74, 0.2, 1.16, EDGE, { rz = k * -19, top = { 0.8, 0.8 } })
		put("torso", k * 0.98, 1.0, -0.66, 0.66, 0.18, 0.14, METAL, { rz = k * -13 })
		-- the collar's sides
		put("torso", k * 0.8, 1.42, 0.2, 0.15, 0.82, 0.74, STONE, { rz = k * -15, rx = 8, top = { 1, 0.55 } })
	end
	for i = -2, 2 do -- and its back, like broken palings
		put("torso", i * 0.34, 1.5 - 0.05 * abs(i), 0.66 - 0.05 * abs(i), 0.33, 1.02 + 0.2 * ((i + 3) % 2), 0.16, if i % 2 == 0 then STONE else EDGE, { rx = 15, rz = i * -5, top = { 0.5, 1 } })
	end
	put("torso", 0, 0.3, 0.56, 1.7, 1.3, 0.16, DARK)
	put("torso", 0, -0.88, 0, 1.94, 0.26, 1.08, METAL)
	put("torso", 0, -0.88, -0.58, 0.46, 0.42, 0.12, EDGE, { rz = 45 })
	crack("torso", V(0, 0, -1), 0.085, { { 0.02, 0.98, -0.64 }, { -0.07, 0.72, -0.68 }, { 0.08, 0.5, -0.69 }, { -0.05, 0.26, -0.68 }, { 0.06, 0.02, -0.58 }, { -0.02, -0.3, -0.56 }, { 0.03, -0.62, -0.55 } })
	crack("torso", V(0, 0, -1), 0.05, { { 0.08, 0.5, -0.69 }, { 0.3, 0.6, -0.69 }, { 0.44, 0.44, -0.7 }, { 0.6, 0.52, -0.69 } })
	crack("torso", V(0, 0, -1), 0.05, { { -0.05, 0.26, -0.68 }, { -0.26, 0.2, -0.68 }, { -0.38, 0.38, -0.69 }, { -0.58, 0.32, -0.69 } })
	for k = -1, 1, 2 do
		local g = if k < 0 then "left" else "right"
		put(g, 0, 0, 0, 0.92, 1.96, 0.92, DARK)
		put(g, k * 0.1, 0.78, 0, 1.24, 0.66, 1.3, STONE, { rz = k * -9, top = { 0.86, 0.84 } })
		put(g, k * 0.2, 0.44, 0, 1.12, 0.26, 1.2, EDGE, { rz = k * -6 })
		put(g, k * 0.56, 1.1, 0.02, 0.3, 1.0, 0.92, EDGE, { rz = k * -27, top = { 0.5, 0.3 } })
		put(g, k * 0.34, 1.18, 0.3, 0.26, 0.74, 0.5, STONE, { rz = k * -17, rx = 12, top = { 0.5, 0.3 } })
		put(g, 0, -0.1, 0, 1.02, 0.12, 1.02, METAL)
		-- (a heavy bracer that opens downwards: his arm simply ends in it)
		put(g, 0, -0.58, 0, 1.18, 0.86, 1.18, STONE, { top = { 0.82, 0.82 } })
		put(g, k * 0.52, -0.5, 0, 0.16, 0.94, 0.8, EDGE, { rz = k * 7, top = { 1, 0.5 } })
		put(g, 0, -0.98, 0, 1.22, 0.1, 1.22, METAL)
		crack(g, V(k, 0, 0), 0.075, { { k * 0.5, 0.34, -0.1 }, { k * 0.5, 0.16, 0.16 }, { k * 0.5, 0.02, -0.14 }, { k * 0.53, -0.14, 0.1 } })
		for _, s in { -1, 1 } do -- (before and behind, as both are seen)
			crack(g, V(0, 0, s), 0.075, { { k * 0.12, 0.34, s * 0.49 }, { k * -0.16, 0.16, s * 0.49 }, { k * 0.18, -0.02, s * 0.49 }, { k * -0.06, -0.22, s * 0.54 }, { k * 0.14, -0.46, s * 0.58 }, { k * -0.12, -0.68, s * 0.6 }, { k * 0.06, -0.9, s * 0.62 } })
		end
		local l = if k < 0 then "leftLeg" else "rightLeg"
		put(l, 0, 0, 0, 0.94, 1.96, 0.92, DARK)
		put(l, 0, 0.42, -0.46, 0.74, 0.94, 0.14, STONE, { top = { 1.1, 1 } })
		put(l, 0, -0.1, -0.5, 0.66, 0.42, 0.26, METAL, { rx = -6, top = { 0.5, 0.8 } })
		put(l, 0, -0.5, -0.02, 1.04, 0.82, 1.06, STONE, { top = { 0.94, 0.94 } })
		put(l, 0, -0.5, -0.56, 0.5, 0.84, 0.12, EDGE, { top = { 0.6, 1 } })
		put(l, 0, -0.9, -0.1, 1.08, 0.24, 1.26, EDGE, { top = { 0.94, 0.9 } })
		-- (his coat: a skirt of it over each leg)
		put(l, k * 0.5, 0.3, 0.06, 0.13, 1.5, 1.14, CLOTH, { rz = k * 4 })
		put(l, k * 0.55, -0.48, 0.06, 0.16, 0.1, 1.16, METAL, { rz = k * 4 })
		crack(l, V(0, 0, -1), 0.065, { { k * 0.2, 0.84, -0.55 }, { k * -0.12, 0.6, -0.55 }, { k * 0.16, 0.34, -0.55 }, { k * -0.04, 0.12, -0.56 } })
		crack(l, V(0, 0, 1), 0.065, { { k * 0.14, 0.2, 0.48 }, { k * -0.16, -0.06, 0.5 }, { k * 0.14, -0.34, 0.52 }, { k * -0.1, -0.62, 0.54 } })
	end
	-- the hood, and in it the mask: two halves that don't quite fit any more
	put("head", 0, 0, 0.02, 1.06, 1.1, 0.8, C3(0.02, 0.02, 0.03))
	put("head", 0, 0.1, 0.4, 1.34, 1.42, 0.64, CLOTH, { top = { 0.7, 0.8 } })
	put("head", 0, 0.74, 0.02, 1.38, 0.44, 1.3, CLOTH, { rx = 7, top = { 0.42, 0.72 } })
	for k = -1, 1, 2 do
		put("head", k * 0.63, 0.06, -0.12, 0.17, 1.34, 1.06, CLOTH, { rz = k * 3, top = { 1, 0.86 } })
		put("head", k * 0.62, 0.02, -0.66, 0.2, 1.3, 0.1, METAL, { rz = k * 5 })
		put("head", k * 0.25, (if k < 0 then 0.05 else -0.02), -0.47, 0.46, 0.96, 0.2, PALE, { ry = k * -12, top = { 1, 1 } })
		put("head", k * 0.16, -0.56, -0.44, 0.3, 0.26, 0.2, PALE, { rz = k * 24, ry = k * -12 })
		put("head", k * 0.25, 0.25, -0.57, 0.48, 0.15, 0.16, C3(0.2, 0.21, 0.25), { rz = k * 13, ry = k * -12 })
		table.insert(PIECES, { g = "head", cf = CF(k * 0.25, 0.1, -0.585) * A(0, rad(k * -12), rad(k * 11)), size = V(0.34, 0.095, 0.06), c = C3(1, 1, 1), light = true })
	end
	put("head", 0, 0.56, -0.64, 1.28, 0.16, 0.22, METAL, { rx = -8 })
	crack("head", V(0, 0, -1), 0.045, { { -0.02, 0.46, -0.545 }, { 0.025, 0.2, -0.55 }, { -0.03, -0.1, -0.55 }, { 0.03, -0.34, -0.55 }, { 0, -0.6, -0.54 } })
	crack("head", V(0, 0, -1), 0.035, { { 0.27, 0.04, -0.58 }, { 0.34, -0.16, -0.56 }, { 0.26, -0.34, -0.57 } })
	-- three thin rings, none of them whole
	for i, q in { { 1.42, 9, { { 12, 138 }, { 176, 300 } } }, { 2.0, 9, { { 64, 196 }, { 232, 352 } } }, { 2.62, 8, { { -20, 62 }, { 100, 186 }, { 222, 296 } } } } do
		for _, arc in q[3] :: any do
			local n = math.ceil((arc[2] - arc[1]) / 15)
			for k = 1, n do
				local a = rad(arc[1] + (arc[2] - arc[1]) * (k - 0.5) / n)
				local r = q[1] :: number
				local long = 2 * r * math.tan(rad((arc[2] - arc[1]) / n / 2)) * 1.03
				local wide = (0.17 + 0.03 * i) * (if k == 1 or k == n then 0.72 else 1)
				local cf = A(0, 0, a) * CF(r, 0, 0)
				table.insert(PIECES, { g = "ring" .. i, cf = cf, size = V(wide, long, 0.13), c = if (k + i) % 3 == 0 then METAL else EDGE })
				if k > 1 and k < n then
					table.insert(PIECES, { g = "ring" .. i, cf = cf, size = V(0.035, long * 0.92, 0.19), c = LIGHT, light = true })
				end
			end
		end
	end
	-- what he stands on: a broken plate that wasn't there before him
	for i = 0, 6 do
		local a = i / 6 * 2 * pi + 0.3 * sin(i * 3)
		local r = if i == 6 then 0 else 1.22
		put("step", cos(a) * r, -0.3 - 0.03 * (i % 3), sin(a) * r - 0.2, if i == 6 then 1.7 else 1.24, 0.6, if i == 6 then 1.6 else 1.1, if i % 2 == 0 then STONE else EDGE, { ry = -math.deg(a) + 20 * sin(i * 5), rz = 2 * sin(i * 2), low = { 0.6, 0.6 } })
	end
	crack("step", V(0, 1, 0), 0.06, { { -1.5, 0.02, -0.5 }, { -0.9, 0.03, -0.9 }, { -0.5, 0.03, -0.5 }, { 0.2, 0.03, -1.0 }, { 0.8, 0.03, -0.7 }, { 1.5, 0.02, -1.0 } })
	crack("step", V(0, 1, 0), 0.06, { { -0.5, 0.03, -0.5 }, { -0.8, 0.03, 0.2 }, { -0.3, 0.03, 0.8 }, { 0.4, 0.03, 0.6 }, { 1.2, 0.02, 0.8 } })
end
Waker.PIECES = PIECES
local GROUPS = { "torso", "head", "left", "right", "leftLeg", "rightLeg", "ring1", "ring2", "ring3", "step" }
Waker.GROUPS = GROUPS

-- ═════ HIS SHAPES ═════ every block with its edges cut, one mesh a group
local function cut(T: any, m: any, p: any, seed: number)
	local s = p.size / 2
	local c = if p.light then 0 else min(0.07, min(s.X, s.Z) * 0.3)
	local ring = {}
	for j = 0, 1 do
		local k = if j == 1 then p.top else p.low
		local kx, kz = if k then k[1] else 1, if k then k[2] else 1
		local x, z, y = s.X * kx, s.Z * kz, if j == 1 then s.Y else -s.Y
		ring[j] = if c == 0
			then { V(x, y, -z), V(x, y, z), V(-x, y, z), V(-x, y, -z) }
			else { V(x, y, -z + c), V(x, y, z - c), V(x - c, y, z), V(-x + c, y, z), V(-x, y, z - c), V(-x, y, -z + c), V(-x + c, y, -z), V(x - c, y, -z) }
		for i, q in ring[j] do
			ring[j][i] = p.cf * (if p.light then q else q + V(0.02 * sin(seed * 7 + i * 3 + j), 0.025 * sin(seed * 5 + i * 2.3), 0.02 * sin(seed * 3 + i * 5)))
		end
	end
	local n = #ring[0]
	local function shade(i: number): Color3
		local k = if p.light then 1 else 0.9 + 0.22 * (0.5 + 0.5 * sin(seed * 12.9 + i * 78.2))
		return C3(min(1, p.c.R * k), min(1, p.c.G * k), min(1, p.c.B * k))
	end
	for i = 1, n do
		local e = i % n + 1
		-- (the cut edges catch the light)
		local tone = shade(i)
		if c > 0 and i % 2 == 0 then
			tone = C3(min(1, tone.R * 1.5), min(1, tone.G * 1.5), min(1, tone.B * 1.5))
		end
		T.flat(m, { ring[0][i], ring[1][i], ring[1][e], ring[0][e] }, tone)
	end
	local up, down = {}, {}
	for i = 1, n do
		up[i], down[i] = ring[1][n + 1 - i], ring[0][i]
	end
	T.flat(m, up, shade(20))
	T.flat(m, down, shade(21))
end
function Waker.shapes(S: any)
	if S.has("wakertorso") then
		return
	end
	for _, g in GROUPS do
		for _, light in { false, true } do
			S.add("waker" .. g .. (if light then "Glow" else ""), function()
				local m = S.tools.new()
				for i, p in PIECES do
					if p.g == g and (p.light == true) == light then
						cut(S.tools, m, p, i)
					end
				end
				return m
			end)
		end
	end
	-- a length of his mantle: 1 wide, 1 high, in folds; the last one is torn
	for _, last in { false, true } do
		S.add(if last then "wakerHem" else "wakerCape", function()
			local m = S.tools.new()
			local n = 6
			local function at(i: number, top: boolean, back: number): Vector3
				local x = i / n - 0.5
				local y = if top then 0.54 elseif last then -0.5 + 0.34 * (0.5 + 0.5 * sin(i * 4.1 + 0.6)) else -0.54
				return V(x * 1.08, y, 0.5 * sin(i * 2.1) * (if top then 0.8 else 1) + back)
			end
			for i = 0, n - 1 do
				local k = 0.86 + 0.34 * (0.5 + 0.5 * cos(i * 2.1 + 0.9))
				local c = C3(CLOTH.R * k, CLOTH.G * k, CLOTH.B * k)
				local a, b, d, e = at(i, false, 0.25), at(i + 1, false, 0.25), at(i + 1, true, 0.25), at(i, true, 0.25)
				S.tools.flat(m, { a, b, d, e }, c)
				S.tools.flat(m, { at(i + 1, false, -0.25), at(i, false, -0.25), at(i, true, -0.25), at(i + 1, true, -0.25) }, C3(c.R * 0.7, c.G * 0.7, c.B * 0.7))
				S.tools.flat(m, { at(i, false, -0.25), at(i + 1, false, -0.25), b, a }, if last then METAL else c)
			end
			for _, i in { 0, n } do
				local q = { at(i, false, -0.25), at(i, false, 0.25), at(i, true, 0.25), at(i, true, -0.25) }
				S.tools.flat(m, if i == 0 then q else { q[4], q[3], q[2], q[1] }, CLOTH)
			end
			return m
		end)
	end
end

-- ═════ HOW HE STANDS ═════
local STILL = { rx = 0, la = 2, ra = 4, ls = 7, rs = 7, ll = 2, rl = -2, lo = 5, ro = 5, hx = 0, hy = 0 }
-- how high the hips are over the floor when the foot that reaches lowest stands on it (all in degrees)
function Waker.hips(rx: number, ll: number, rl: number, lo: number, ro: number): number
	local function drop(l: number, out: number): number
		local w = rad(l + rx)
		return 2 * cos(w) * cos(rad(out)) + 0.46 * abs(sin(w))
	end
	return cos(rad(rx)) + max(drop(ll, lo), drop(rl, ro))
end
function Waker.stand(base: CFrame, size: number?, pose: any?): any
	local S = size or Waker.SIZE
	local function q(name: string): number
		return pose and pose[name] or (STILL :: any)[name]
	end
	local torso = CF(0, Waker.hips(q("rx"), q("ll"), q("rl"), q("lo"), q("ro")), 0) * A(rad(q("rx")), 0, 0)
	local function arm(k: number, a: string, b: string): CFrame
		return torso * CF(k, 0.5, 0) * A(0, 0, k * rad(q(b))) * A(rad(q(a)), 0, 0) * CF(k * 0.5, -0.5, 0)
	end
	local function leg(k: number, a: string, b: string): CFrame
		return torso * CF(k * 0.5, -1, 0) * A(0, 0, k * rad(q(b))) * A(rad(q(a)), 0, 0) * CF(0, -1, 0)
	end
	return Waker.spread(base, S, {
		torso = torso, head = torso * CF(0, 1, 0) * A(rad(q("hx")), rad(q("hy")), 0) * CF(0, 0.5, 0),
		left = arm(-1, "la", "ls"), right = arm(1, "ra", "rs"), leftLeg = leg(-1, "ll", "lo"), rightLeg = leg(1, "rl", "ro"),
	})
end
-- six groups of a body of the common size, standing at 0, as big as he is and at his place
function Waker.spread(base: CFrame, S: number, limbs: any): any
	local out = { size = S, base = base }
	for g, cf in limbs do
		out[g] = base * (CF(cf.Position * S) * cf.Rotation)
	end
	return out
end

-- where everything of him is now: groups, and the lengths of his mantle
local COLS, ROWS = { -2, -1, 0, 1, 2 }, 5
Waker.CAPE = #COLS * ROWS
local function place(t: number, limbs: any, o: any, group: (string, CFrame, number) -> (), cape: (number, CFrame, Vector3, boolean) -> ())
	local S = limbs.size
	for _, g in { "torso", "head", "left", "right", "leftLeg", "rightLeg" } do
		group(g, limbs[g], S)
	end
	-- the rings hang behind his head and turn, each its own way
	local wide = o.halo or 1
	local hub = limbs.torso * CF(0, 1.62 * S, 1.02 * S)
	for i = 1, 3 do
		local w = t * ({ 0.34, -0.22, 0.15 })[i] + i
		group("ring" .. i, hub * CF(0, 0, 0.1 * i * S) * A(0.05 * sin(t * 0.8 + i), 0.06 * sin(t * 0.7 + i * 2), 0) * A(0, 0, w), S * (1 + (wide - 1) * (0.7 + 0.3 * i)))
	end
	local torso: CFrame = limbs.torso
	local back = torso.LookVector * -1
	local flat = V(back.X, 0, back.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else V(0, 0, 1)
	local side = torso.RightVector
	local floor = o.floor or -1e6
	local wind = o.wind or 0
	local n = 0
	for c, x in COLS do
		local p = torso * V(x * 0.43 * S, 1.02 * S, (0.74 - 0.05 * abs(x)) * S)
		local long = 0.86 * S
		for r = 1, ROWS do
			n += 1
			local k = (r - 1) / (ROWS - 1)
			local down = (torso.UpVector * -(1 - k) + V(0, -1, 0) * (0.35 + k)).Unit
			local lift = 0.1 + 0.07 * sin(t * 1.9 - r * 0.9 + x * 0.7) * (0.4 + k) + wind * (0.16 + 0.5 * k + 0.16 * sin(t * 8.3 - r * 1.1 + x * 1.3))
			local d = (down + flat * lift + side * (x * (0.035 + 0.03 * k) + wind * 0.05 * sin(t * 5 + r + x))).Unit
			local q = p + d * long
			if q.Y < floor + 0.08 * S then -- (it lies on the ground behind him)
				local y = min(p.Y, floor + 0.08 * S)
				local out = math.sqrt(max(0, long * long - (p.Y - y) ^ 2))
				q = V(p.X, y, p.Z) + flat * out + side * (x * 0.06 * out)
				d = (q - p).Unit
			end
			local z = (flat - d * flat:Dot(d))
			z = if z.Magnitude > 0.05 then z.Unit else V(0, 1, 0)
			cape(n, CFrame.fromMatrix((p + q) / 2, (d * -1):Cross(z), d * -1, z), V((0.5 + 0.05 * k) * S, long, (0.1 + 0.03 * ((c + r) % 2)) * S), r == ROWS)
			p = q
		end
	end
end

function Waker.new(kit: any): any
	Waker.shapes(kit.Shapes)
	local w: any = {}
	local pools, blocks = {}, { [false] = {}, [true] = {} } :: any
	for _, g in GROUPS do
		pools[g] = {
			kit:pool({ mesh = "waker" .. g, n = 1, mat = "Slate", only = true }),
			kit:pool({ mesh = "waker" .. g .. "Glow", n = 1, mat = "Neon", color = LIGHT, cast = false, only = true }),
		}
	end
	local cape = kit:pool({ mesh = "wakerCape", n = Waker.CAPE, mat = "Fabric", like = "plate" })
	local hem = kit:pool({ mesh = "wakerHem", n = #COLS, mat = "Fabric", like = "plate" })
	for _, p in PIECES do
		table.insert(blocks[p.light == true], p)
	end
	local plain = {
		[false] = kit:pool({ shape = "block", n = #blocks[false], mat = "Slate", instead = "wakertorso" }),
		[true] = kit:pool({ shape = "block", n = #blocks[true], mat = "Neon", cast = false, instead = "wakertorso" }),
	}
	local shown = false
	function w.set(t: number, limbs: any, o: any)
		local fade, lit = o.fade or 0, o.lit or 1
		if fade >= 0.99 then
			w.off()
			return
		end
		shown = true
		local glow = C3(LIGHT.R * lit, LIGHT.G * lit, LIGHT.B * lit)
		local at, sizes = {}, {}
		place(t, limbs, o, function(g, cf, s)
			at[g], sizes[g] = cf, s
			pools[g][1]:set(1, cf, s, nil, fade)
			pools[g][2]:set(1, cf, s, glow, fade)
		end, function(n, cf, size, last)
			if last then
				hem:set(n // ROWS, cf, size, nil, fade)
			else
				cape:set(n - n // ROWS, cf, size, nil, fade)
			end
		end)
		if o.step then
			at.step, sizes.step = o.step, limbs.size
			pools.step[1]:set(1, o.step, limbs.size, nil, 0)
			pools.step[2]:set(1, o.step, limbs.size, glow, 0)
		else
			pools.step[1]:off(1)
			pools.step[2]:off(1)
		end
		for light, p in plain do
			if not p.none then
				for i, q in blocks[light] do
					local cf = at[q.g]
					if cf then
						p:set(i, cf * (CF(q.cf.Position * sizes[q.g]) * q.cf.Rotation), q.size * sizes[q.g], if light then glow else q.c, if q.g == "step" then 0 else fade)
					else
						p:off(i)
					end
				end
			end
		end
	end
	function w.off()
		if not shown then
			return
		end
		shown = false
		for _, p in pools do
			p[1]:off(1)
			p[2]:off(1)
		end
		for i = 1, Waker.CAPE do
			cape:off(i)
		end
		for i = 1, #COLS do
			hem:off(i)
		end
		for light, p in plain do
			for i = 1, #blocks[light] do
				p:off(i)
			end
		end
	end
	return w
end

-- the same man as plain parts (a film in the game's own world: client/KettlehornFilm). few = without the small ones
function Waker.model(make: (Vector3, CFrame, Color3, any) -> BasePart, few: boolean?): any
	local list, cloth = {}, {}
	local AWAY = CF(0, -900, 0)
	for _, p in PIECES do
		if p.g ~= "step" and not (few and p.size.X * p.size.Y * p.size.Z < 0.02 and not p.light) then
			table.insert(list, { p = p, part = make(p.size, AWAY, p.c, if p.light then Enum.Material.Neon else Enum.Material.Slate), s = 0 })
		end
	end
	for i = 1, Waker.CAPE do
		cloth[i] = make(V(1, 1, 1), AWAY, CLOTH, Enum.Material.Fabric)
	end
	local m: any = { parts = list, cloth = cloth }
	function m.set(t: number, limbs: any, o: any)
		local at, sizes = {}, {}
		local fade = o.fade or 0
		place(t, limbs, o, function(g, cf, s)
			at[g], sizes[g] = cf, s
		end, function(n, cf, size)
			local q = cloth[n]
			q.Size, q.CFrame, q.Transparency = size, cf, fade
		end)
		for _, q in list do
			local s = sizes[q.p.g]
			if abs(q.s - s) > 0.02 * s then
				q.s = s
				q.part.Size = q.p.size * s
			end
			q.part.CFrame = at[q.p.g] * (CF(q.p.cf.Position * s) * q.p.cf.Rotation)
			q.part.Transparency = fade
		end
	end
	return m
end
return Waker
