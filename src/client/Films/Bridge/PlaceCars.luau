--!native
--!optimize 2
--[[
	WHAT STANDS LEFT BEHIND ON THE BRIDGE (client/Films/Bridge/PlaceForms adds these): cars, a van, a bus. Nobody's cars:
	own designs, no make. A nose is at -Z, wheels stand on y = 0. What is painted is white here (the piece's own color is
	the paint), everything else is dark.
		brSedan, brWagon + brSedanT, brWagonT (glass, wheels, seats, lamps), brDoor (the left front door of both, its
		hinge at 0), brVan, brBus (whole), brCarFar (a car far away)
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, CF, V2, C3, rgb = Vector3.new, CFrame.new, Vector2.new, Color3.new, Color3.fromRGB
local sin, cos, pi, max, min, abs, sqrt, clamp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.sqrt, math.clamp
local h, hs, mix = F.h, F.hs, F.mix

local Cars: any = {}
-- where the left front door hangs, and what the cars share from the nose to there
Cars.HINGE = V(-2.98, 0, -2.3)
local DOOR = { -2.3, 1.15 }

return function(add: any, K: any): any
	local face, box, bar, rod, new, dim = K.face, K.box, K.bar, K.rod, K.new, K.dim
	local Y = V(0, 1, 0)
	local WHITE = C3(1, 1, 1)
	local GLASS0, GLASS1, RUBBER, RIM, SEAT, IN = rgb(46, 54, 72), rgb(150, 128, 120), rgb(58, 54, 56), rgb(168, 162, 158), rgb(128, 96, 76), rgb(34, 30, 32)

	-- a pane between four corners (foot left, foot right, head right, head left): whole, starred or broken out
	local function pane(b: any, p: { Vector3 }, out: Vector3, how: string, seed: number)
		if how == "gone" then
			-- what is left of it stands round the frame
			local mid = (p[1] + p[2] + p[3] + p[4]) / 4
			for i = 1, 4 do
				local a, c = p[i], p[i % 4 + 1]
				local n = max(2, math.floor((c - a).Magnitude / 0.7))
				for k = 0, n - 1 do
					local r = h(seed + k, i)
					if r > 0.22 then
						local u, w = a:Lerp(c, k / n), a:Lerp(c, (k + 1) / n)
						local tip = ((u + w) / 2):Lerp(mid, 0.12 + 0.5 * r * r)
						face(b, { u, w, tip }, { mix(GLASS0, GLASS1, 0.4), mix(GLASS0, GLASS1, 0.5), rgb(196, 190, 188) }, out)
					end
				end
			end
			return
		end
		face(b, p, { GLASS0, GLASS0, GLASS1, GLASS1 }, out)
		-- a streak of sky in it
		local function at(x: number, y: number): Vector3
			return p[1]:Lerp(p[2], x):Lerp(p[4]:Lerp(p[3], x), y) + out.Unit * 0.02
		end
		face(b, { at(0.18, 0.08), at(0.34, 0.08), at(0.62, 0.94), at(0.5, 0.94) }, mix(GLASS0, rgb(206, 168, 140), 0.45), out)
		if how == "star" then
			local cx, cy = 0.3 + 0.4 * h(seed, 1), 0.35 + 0.3 * h(seed, 2)
			local hub = at(cx, cy) + out.Unit * 0.01
			for k = 1, 9 do
				local a = k / 9 * 2 * pi + hs(seed, k) * 0.3
				local r = 0.25 + 0.5 * h(seed + 3, k)
				local q = at(clamp(cx + cos(a) * r, 0.02, 0.98), clamp(cy + sin(a) * r * 1.3, 0.03, 0.97)) + out.Unit * 0.01
				local s = (q - hub):Cross(out).Unit * 0.035
				face(b, { hub - s * 2, hub + s * 2, q }, rgb(214, 206, 202), out)
			end
		end
	end
	local function wheel(b: any, x: number, y: number, z: number, r: number, w: number, side: number, flat: boolean?)
		local n = 9
		local o = V(x, y, z)
		local function at(k: number, rr: number, xx: number): Vector3
			local a = k / n * 2 * pi
			local yy = cos(a) * rr
			if flat and yy < -r * 0.72 then -- (no air in it)
				yy = -r * 0.72
			end
			return o + V(side * xx, yy, sin(a) * rr)
		end
		for k = 0, n - 1 do
			local out = at(k + 0.5, r, 0) - o
			face(b, { at(k, r, 0), at(k + 1, r, 0), at(k + 1, r, -w), at(k, r, -w) }, dim(RUBBER, 1.15), out)
			face(b, { at(k, r, 0), at(k + 1, r, 0), at(k + 1, r * 0.66, 0.05), at(k, r * 0.66, 0.05) }, RUBBER, V(side, 0, 0))
			face(b, { at(k, r * 0.66, 0.05), at(k + 1, r * 0.66, 0.05), at(k + 0.5, r * 0.12, -0.1) }, if k % 2 == 0 then RIM else dim(RIM, 0.45), V(side, 0, 0))
		end
	end

	--[[ a car's shell. s: L, W = length, width; top = the line of its back { z, y } from nose to tail; sill, crease = heights;
	     wheels = { front, rear }, r, arch; cab = { foot of the windscreen, roof from, roof to, foot of the rear window }, roof,
	     foot, head = half widths of the cabin down and up; posts = { z } between side windows; panel: behind it no windows;
	     door: the left front door is a piece of its own; dent = how far its nose is pushed in; panes = how each window is ]]
	local function car(m: any, b: any, s: any, lod: boolean?)
		local L2, W2 = s.L / 2, s.W / 2
		local function topY(z: number): number
			local t = s.top
			for i = 2, #t do
				if z <= t[i][1] then
					return F.lerp(t[i - 1][2], t[i][2], clamp((z - t[i - 1][1]) / max(1e-4, t[i][1] - t[i - 1][1]), 0, 1))
				end
			end
			return t[#t][2]
		end
		local function low(z: number): number
			for _, w in s.wheels do
				local d = abs(z - w)
				if d < s.arch then
					return max(s.sill, s.r + sqrt(s.arch * s.arch - d * d))
				end
			end
			return s.sill
		end
		local function dent(p: Vector3): Vector3
			if not s.dent then
				return p
			end
			local k = clamp((-p.Z - L2 * 0.55) / (L2 * 0.45), 0, 1) * clamp(1 - (p.X * s.dentSide + W2 * 0.4) / (W2 * 1.6), 0.15, 1)
			return p + V(hs(p.X * 3.1 + p.Y, 1) * 0.3, hs(p.Y * 5.3 + p.X, 2) * 0.35 + 0.15, s.dent * (0.7 + 0.5 * h(p.X * 2.3 + p.Y * 4.1, 3))) * k
		end
		local function at(z: number, y: number, x: number): Vector3 -- (x -1..1: across)
			local plan = 1 - 0.15 * abs(z / L2) ^ 6
			local k = if y < s.crease then F.lerp(0.95, 1, clamp((y - s.sill) / (s.crease - s.sill), 0, 1)) else F.lerp(1, 0.94, clamp((y - s.crease) / 1.3, 0, 1))
			return dent(V(x * W2 * plan * k, y, z))
		end
		local zs = {}
		local function put(z: number)
			for _, q in zs do
				if abs(q - z) < 0.06 then
					return
				end
			end
			table.insert(zs, z)
		end
		for _, q in s.top do
			put(q[1])
		end
		for _, w in s.wheels do
			for _, k in if lod then { -1, 0, 1 } else { -1, -0.86, -0.5, 0, 0.5, 0.86, 1 } do
				put(w + k * s.arch)
			end
		end
		if s.door then
			put(DOOR[1])
			put(DOOR[2])
		end
		table.sort(zs)
		for side = -1, 1, 2 do
			local out = V(side, 0, 0)
			for i = 1, #zs - 1 do
				local z0, z1 = zs[i], zs[i + 1]
				if s.door and side < 0 and z0 >= DOOR[1] - 0.01 and z1 <= DOOR[2] + 0.01 then
					continue
				end
				local a0, a1 = low(z0 + 1e-3), low(z1 - 1e-3)
				local c0, c1 = max(s.crease, a0 + 0.12), max(s.crease, a1 + 0.12)
				local t0, t1 = topY(z0), topY(z1)
				face(m, { at(z0, a0, side), at(z1, a1, side), at(z1, c1, side), at(z0, c0, side) }, { C3(0.7, 0.68, 0.66), C3(0.7, 0.68, 0.66), C3(0.92, 0.92, 0.92), C3(0.92, 0.92, 0.92) }, out + V(0, -0.1, 0))
				face(m, { at(z0, c0, side), at(z1, c1, side), at(z1, t1, side), at(z0, t0, side) }, { C3(0.95, 0.95, 0.95), C3(0.95, 0.95, 0.95), WHITE, WHITE }, out + V(0, 0.2, 0))
				if not lod and a0 > s.sill + 0.05 or a1 > s.sill + 0.05 then -- (into the wheel's house)
					local inn = V(-side * 1.1, 0, 0)
					local p, q = at(z0, a0, side), at(z1, a1, side)
					face(b, { p, q, q + inn, p + inn }, IN, V(0, -1, 0))
				end
			end
		end
		-- bonnet and boot: bowed a little
		local cols = if lod then { -1, 0, 1 } else { -1, -0.55, 0, 0.55, 1 }
		for i = 1, #zs - 1 do
			local z0, z1 = zs[i], zs[i + 1]
			if z0 >= s.cab[1] - 0.01 and z1 <= s.cab[4] + 0.01 then
				continue
			end
			for k = 1, #cols - 1 do
				local function p(z: number, x: number): Vector3
					return at(z, topY(z), x) + V(0, 0.16 * (1 - x * x), 0)
				end
				face(m, { p(z0, cols[k]), p(z0, cols[k + 1]), p(z1, cols[k + 1]), p(z1, cols[k]) }, C3(0.98, 0.98, 0.98), V(0, 1, (z0 + z1) * 0.02))
			end
		end
		-- nose and tail
		for _, e in { -1, 1 } do
			local z = e * L2
			local y0, y2 = s.sill, topY(z)
			local y1 = (y0 + y2) / 2
			for _, q in { { y0, y1, 0.72 }, { y1, y2, 0.95 } } do
				for k = 1, #cols - 1 do
					local function p(y: number, x: number): Vector3
						-- (bowed out in the middle; its upper edge is the bonnet's)
						local k = 1 - x * x
						return if y >= y2 then at(z, y, x) + V(0, 0.16 * k, 0) else at(z, y, x) + V(0, 0, e * 0.3 * k)
					end
					face(m, { p(q[1], cols[k]), p(q[1], cols[k + 1]), p(q[2], cols[k + 1]), p(q[2], cols[k]) }, C3(q[3], q[3], q[3]), V(0, 0, e))
				end
			end
		end
		-- the cabin
		local c = s.cab
		local function P(i: number, side: number): Vector3
			local high = i == 2 or i == 3
			return V(side * (if high then s.head else s.foot), if high then s.roof else topY(c[i]), c[i])
		end
		local shade = C3(0.97, 0.97, 0.97)
		local glass = if lod then function(p, out, _, _)
			face(b, p, { GLASS0, GLASS0, GLASS1, GLASS1 }, out)
		end else function(p, out, how, seed)
			pane(b, p, out, how, seed)
		end
		for side = -1, 1, 2 do
			if not lod then
				bar(m, P(1, side), P(2, side), 0.24, 0.3, shade)
				bar(m, P(3, side), P(4, side), 0.3, 0.34, shade)
				bar(m, P(2, side), P(3, side), 0.3, 0.2, WHITE)
			end
			-- side windows, one between each two posts
			local posts = table.clone(s.posts)
			table.insert(posts, 1, c[2])
			table.insert(posts, c[3])
			for i = 1, #posts - 1 do
				local z0, z1 = posts[i], posts[i + 1]
				local f0, f1 = if i == 1 then c[1] else z0, if i == #posts - 1 then c[4] else z1
				local p = { V(side * s.foot, topY(f0), f0), V(side * s.foot, topY(f1), f1), V(side * s.head, s.roof, z1), V(side * s.head, s.roof, z0) }
				if s.panel and z0 >= s.panel - 0.01 then
					face(m, p, { C3(0.93, 0.93, 0.93), C3(0.93, 0.93, 0.93), WHITE, WHITE }, V(side, 0.2, 0))
				elseif not (s.door and side < 0 and i == 1) then
					glass(p, V(side, 0.25, 0), s.panes[(if side < 0 then "l" else "r") .. i] or "whole", i * 7 + side)
				elseif s.door then
					-- (only the little pane before the door)
					glass({ p[1], V(-s.foot, topY(DOOR[1]), DOOR[1]), V(-s.head, s.roof, z0 + 0.1), p[4] }, V(side, 0.25, 0), "whole", 3)
				end
				if i > 1 and not lod then
					bar(m, V(side * (s.foot + 0.02), topY(z0), z0), V(side * (s.head + 0.02), s.roof, z0), 0.2, 0.34, C3(0.5, 0.48, 0.48))
				end
			end
		end
		glass({ P(1, 1), P(1, -1), P(2, -1), P(2, 1) }, V(0, 0.6, -1), s.panes.front or "whole", 21)
		if s.panes.back ~= "open" then
			glass({ P(4, -1), P(4, 1), P(3, 1), P(3, -1) }, V(0, 0.6, 1), s.panes.back or "whole", 33)
		end
		local nz = if lod then 1 else 4
		for i = 0, nz - 1 do
			for k = 1, #cols - 1 do
				local function p(u: number, x: number): Vector3
					local z = F.lerp(c[2] - 0.12, c[3] + 0.12, u)
					return V(x * (s.head + 0.1), s.roof + 0.1 + 0.22 * (1 - x * x) * (1 - (2 * u - 1) ^ 4 * 0.6), z)
				end
				face(m, { p(i / nz, cols[k]), p(i / nz, cols[k + 1]), p((i + 1) / nz, cols[k + 1]), p((i + 1) / nz, cols[k]) }, WHITE, Y)
				if not lod and i == 0 then -- (its lining, seen from below)
					face(b, { p(0, cols[k]), p(0, cols[k + 1]), p(1, cols[k + 1]), p(1, cols[k]) }, rgb(112, 98, 90), -Y)
				end
			end
		end
		-- wheels
		for i, w in s.wheels do
			for side = -1, 1, 2 do
				if lod then
					rod(b, V(side * (W2 - 0.9), s.r, w), V(side * (W2 - 0.1), s.r, w), s.r, s.r * 0.95, 7, RUBBER)
					face(b, { V(side * (W2 - 0.1), s.r * 1.8, w), V(side * (W2 - 0.1), s.r, w - s.r * 0.8), V(side * (W2 - 0.1), s.r * 0.2, w), V(side * (W2 - 0.1), s.r, w + s.r * 0.8) }, dim(RIM, 0.6), V(side, 0, 0))
				else
					wheel(b, side * (W2 - 0.16), s.r - (if s.flat == i * side then s.r * 0.26 else 0), w, s.r, 0.85, side, s.flat == i * side)
				end
			end
		end
		-- lamps, bumpers, plates
		for _, e in { -1, 1 } do
			local z = e * L2
			for side = -1, 1, 2 do
				local y = topY(z) - 0.42
				local p = at(z, y, side * 0.72) + V(0, 0, e * 0.2)
				face(b, { p + V(-0.68, -0.26, 0), p + V(0.68, -0.26, 0), p + V(0.6, 0.26, 0), p + V(-0.6, 0.26, 0) }, if e < 0 then rgb(206, 196, 184) else rgb(146, 26, 24), V(0, 0, e))
			end
			if not lod then
				box(b, CF(0, s.sill + 0.28, z + e * 0.12), V(s.W * 0.82, 0.5, 0.5), rgb(44, 42, 44))
				face(b, { V(-0.75, s.sill + 0.62, z + e * 0.42), V(0.75, s.sill + 0.62, z + e * 0.42), V(0.75, s.sill + 1, z + e * 0.42), V(-0.75, s.sill + 1, z + e * 0.42) }, rgb(190, 182, 168), V(0, 0, e))
			end
		end
		if lod then
			return
		end
		box(b, CF(0, topY(-L2) - 0.5, -L2 - 0.16), V(s.W * 0.4, 0.5, 0.2), rgb(30, 29, 32))
		-- inside: a floor, seats, a wheel to steer with
		box(b, CF(0, s.sill + 0.05, (c[1] + c[4]) / 2), V(s.W * 0.88, 0.2, c[4] - c[1] + 1), IN, { ["y-"] = true })
		box(b, CF(0, topY(c[1]) - 0.35, c[1] + 0.7), V(s.foot * 1.9, 0.7, 1.1), rgb(34, 32, 36))
		for side = -1, 1, 2 do
			box(b, CF(side * 1.35, s.sill + 0.95, c[1] + 2.9), V(1.5, 0.7, 1.6), SEAT, { ["y-"] = true })
			box(b, CF(side * 1.35, s.sill + 2.1, c[1] + 3.85) * CFrame.Angles(0.2, 0, 0), V(1.45, 2, 0.45), SEAT)
			box(b, CF(side * 1.35, s.sill + 3.35, c[1] + 4.15), V(0.8, 0.5, 0.3), SEAT)
			-- a mirror
			local p = V(side * (s.foot + 0.42), topY(c[1]) + 0.3, c[1] + 0.75)
			box(b, CF(p), V(0.62, 0.42, 0.26), rgb(40, 38, 42))
		end
		if not s.panel then
			box(b, CF(0, s.sill + 0.95, c[1] + 6.1), V(s.foot * 1.75, 0.8, 1.5), SEAT, { ["y-"] = true })
			box(b, CF(0, s.sill + 2.1, c[1] + 7) * CFrame.Angles(0.2, 0, 0), V(s.foot * 1.75, 1.7, 0.4), SEAT)
		end
		local last = nil
		local o = CF(-1.35, topY(c[1]) + 0.12, c[1] + 1.55) * CFrame.Angles(-0.45, 0, 0)
		for k = 0, 8 do
			local a = k / 8 * 2 * pi
			local p = o * V(cos(a) * 0.62, sin(a) * 0.62, 0)
			if last then
				bar(b, last, p, 0.11, 0.11, rgb(30, 28, 30))
			end
			last = p
		end
		-- the seams of the doors on the sides that stay shut
		for side = -1, 1, 2 do
			for _, z in s.seams do
				if not (s.door and side < 0 and z < DOOR[2] + 0.1) then
					local p, q = at(z, s.sill + 0.1, side), at(z, topY(z) - 0.04, side)
					local o2 = V(side * 0.03, 0, 0)
					local mid = at(z, s.crease, side)
					for _, e in { { p, mid }, { mid, q } } do
						face(b, { e[1] + o2 - V(0, 0, 0.035), e[1] + o2 + V(0, 0, 0.035), e[2] + o2 + V(0, 0, 0.035), e[2] + o2 - V(0, 0, 0.035) }, rgb(30, 28, 30), V(side, 0, 0))
					end
				end
			end
			for _, z in s.handles do
				local p = at(z, topY(z) - 0.42, side)
				box(b, CF(p + V(side * 0.06, 0, 0)), V(0.12, 0.14, 0.62), rgb(150, 144, 140))
			end
		end
	end

	local SEDAN = {
		L = 15, W = 6.3, top = { { -7.5, 2.5 }, { -6.9, 2.82 }, { -4.6, 3.1 }, { -2.5, 3.3 }, { 1.15, 3.36 }, { 5, 3.42 }, { 7, 3.3 }, { 7.5, 2.9 } },
		sill = 0.82, crease = 2.1, wheels = { -4.7, 4.6 }, r = 1.12, arch = 1.34, cab = { -2.5, -0.6, 3.1, 5.2 }, roof = 4.95, foot = 2.82, head = 2.2,
		posts = { 1.15 }, door = true, seams = { DOOR[1], DOOR[2], 3.9 }, handles = { 0.7, 3.4 }, flat = 1, panes = { front = "star", l2 = "gone", r1 = "gone", back = "whole" },
	}
	local WAGON = table.clone(SEDAN)
	WAGON.top = { { -7.5, 2.6 }, { -6.9, 2.95 }, { -4.6, 3.2 }, { -2.5, 3.3 }, { 1.15, 3.36 }, { 5, 3.5 }, { 7, 3.5 }, { 7.5, 3.4 } }
	WAGON.cab, WAGON.roof, WAGON.posts, WAGON.flat = { -2.5, -0.6, 6.5, 7.3 }, 5.3, { 1.15, 4.1 }, 2
	WAGON.panes = { front = "gone", r2 = "star", back = "gone" }
	local function kept(s: any): (any, any)
		if not s.made then
			local m, b = new(), new()
			car(m, b, s)
			s.made = { m, b }
		end
		return s.made[1], s.made[2]
	end
	add("brSedan", nil, function()
		return (kept(SEDAN))
	end)
	add("brSedanT", nil, function()
		return select(2, kept(SEDAN))
	end)
	add("brWagon", nil, function()
		return (kept(WAGON))
	end)
	add("brWagonT", nil, function()
		return select(2, kept(WAGON))
	end)
	-- the door: its own place in the car's side, hinge at 0
	add("brDoor", nil, function()
		local m = new()
		local s = SEDAN
		local o = Cars.HINGE
		local function side(y: number, inn: number): (Vector3, Vector3)
			local k = if y < s.crease then F.lerp(0.95, 1, (y - s.sill) / (s.crease - s.sill)) else F.lerp(1, 0.94, clamp((y - s.crease) / 1.3, 0, 1))
			local x = -s.W / 2 * k + inn
			return V(x, y, DOOR[1] + 0.04) - o, V(x, y, DOOR[2] - 0.04) - o
		end
		local ys = { s.sill + 0.06, s.crease, 3.34 }
		for i = 1, 2 do
			local a0, b0 = side(ys[i], 0)
			local a1, b1 = side(ys[i + 1], 0)
			face(m, { a0, b0, b1, a1 }, if i == 1 then { C3(0.72, 0.7, 0.68), C3(0.72, 0.7, 0.68), C3(0.92, 0.92, 0.92), C3(0.92, 0.92, 0.92) } else C3(0.97, 0.97, 0.97), V(-1, 0, 0))
			local c0, d0 = side(ys[i], 0.34)
			local c1, d1 = side(ys[i + 1], 0.34)
			face(m, { c0, d0, d1, c1 }, rgb(58, 52, 52), V(1, 0, 0))
			face(m, { a0, a1, c1, c0 }, C3(0.7, 0.7, 0.7), V(0, 0, -1))
			face(m, { b0, b1, d1, d0 }, C3(0.7, 0.7, 0.7), V(0, 0, 1))
		end
		local a, b = side(ys[1], 0)
		local c, d = side(ys[1], 0.34)
		face(m, { a, b, d, c }, C3(0.5, 0.5, 0.5), V(0, -1, 0))
		-- its frame and what is left of its glass
		local A, B = V(-s.foot, 3.34, DOOR[1] + 0.1) - o, V(-s.foot, 3.36, DOOR[2] - 0.1) - o
		local A2, B2 = V(-s.head, s.roof - 0.04, s.cab[2] + 0.1) - o, V(-s.head, s.roof - 0.04, DOOR[2] - 0.1) - o
		for _, q in { { A, A2 }, { A2, B2 }, { B2, B } } do
			bar(m, q[1], q[2], 0.16, 0.18, C3(0.6, 0.58, 0.58))
		end
		pane(m, { A, B, B2, A2 }, V(-1, 0.2, 0), "gone", 5)
		box(m, CF(V(-3.05, 2.92, 0.7) - o), V(0.12, 0.14, 0.62), C3(0.7, 0.68, 0.66))
		return m
	end)
	add("brCarFar", nil, function()
		local m = new()
		local s = table.clone(SEDAN)
		s.door, s.made = false, nil
		car(m, m, s, true)
		return m
	end)
	-- a delivery van, its nose pushed in, its rear doors open and what it carried on the road behind it
	add("brVan", nil, function(less: boolean?)
		local m = new()
		car(m, m, {
			L = 18.4, W = 7.2, top = { { -9.2, 3.1 }, { -8.6, 3.6 }, { -6.3, 4.1 }, { -2.2, 4.1 }, { 4, 4.1 }, { 9.2, 4.1 } },
			sill = 0.95, crease = 2.5, wheels = { -5.9, 5.7 }, r = 1.3, arch = 1.56, cab = { -6.3, -4.1, 9.0, 9.2 }, roof = 8.1, foot = 3.34, head = 3.02,
			posts = { -1.6 }, panel = -1.6, seams = { -1.7, 2.6 }, handles = { -2.3, 2 }, panes = { front = "gone", l1 = "star", back = "open" }, dent = 1.5, dentSide = 1,
		}, less)
		-- a stripe along it, and its load room, black
		for side = -1, 1, 2 do
			face(m, { V(side * 3.66, 2.5, -1.4), V(side * 3.66, 2.5, 9), V(side * 3.6, 3.1, 9), V(side * 3.6, 3.1, -1.4) }, rgb(150, 84, 58), V(side, 0, 0))
			-- its two doors, each on its hinge
			local a = side * (if side < 0 then 1.9 else 2.45)
			local cf = CF(side * 3.15, 4.5, 9.3) * CFrame.Angles(0, a, 0)
			box(m, cf * CF(-side * 1.5, 0, 0), V(3, 6.6, 0.26), C3(0.94, 0.94, 0.94))
			box(m, cf * CF(-side * 1.5, 1.7, 0), V(1.9, 1.7, 0.34), GLASS0)
		end
		face(m, { V(-3, 1.1, 9.34), V(3, 1.1, 9.34), V(2.9, 7.7, 9.1), V(-2.9, 7.7, 9.1) }, rgb(14, 12, 14), V(0, 0, 1))
		for i, q in { { -1.6, 1.9, 9.9, 1.7 }, { 0.9, 1.6, 10.2, 1.4 }, { -0.4, 3.3, 9.6, 1.5 } } do
			box(m, CF(q[1], q[2], q[3]) * CFrame.Angles(0.1 * i, i * 0.7, 0), V(q[4] * 1.3, q[4], q[4]), rgb(138, 104, 74))
		end
		for i, q in { { -2.4, 14, 1.7 }, { 1.2, 15.6, 1.4 }, { 3, 12.4, 1.2 } } do
			box(m, CF(q[1], q[3] / 2, q[2]) * CFrame.Angles(0, i * 1.1, 0), V(q[3] * 1.3, q[3], q[3]), dim(rgb(138, 104, 74), 0.9))
		end
		return m
	end, true)
	-- a city bus: rounded corners, a band of windows, doors folded open, its front glass starred
	add("brBus", nil, function()
		local m = new()
		local L2, W2, H, low = 18.6, 4.4, 10.4, 1.25
		local paint, trim = rgb(184, 150, 96), rgb(58, 52, 54)
		local pale = rgb(206, 190, 164)
		-- across: how far out at each height; its roof is bowed
		local prof = { { W2 * 0.97, low }, { W2, 2.4 }, { W2, 4.5 }, { W2 * 0.985, 8 }, { W2 * 0.95, 9.3 }, { W2 * 0.8, 10 }, { 0, H } }
		local function at(z: number, i: number, side: number): Vector3
			local k = abs(z) / L2
			local inn = if k > 0.97 then 0.9 else 1
			return V(side * prof[i][1] * inn, prof[i][2], z)
		end
		local zs = { -L2, -L2 * 0.97, -15.1, -11.9, -8, -4, 0, 4, 8, 11, 14.2, L2 * 0.97, L2 }
		for side = -1, 1, 2 do
			for i = 1, #zs - 1 do
				local z0, z1 = zs[i], zs[i + 1]
				local wheelHere = (z0 == -11.9 and false) or (z0 == 11 and z1 == 14.2) or (z0 == -15.1)
				local door = side > 0 and z0 == -L2 * 0.97
				for k = 1, 6 do
					local c = if k == 1 then dim(paint, 0.8) elseif k == 2 then paint elseif k == 3 then nil elseif k == 4 then pale else dim(pale, 1.05)
					local p = { at(z0, k, side), at(z1, k, side), at(z1, k + 1, side), at(z0, k + 1, side) }
					if door and k <= 3 then
						-- (its door: a dark way in, two leaves folded out)
						if k == 1 then
							face(m, { at(z0, 1, side), at(z1, 1, side), at(z1, 4, side), at(z0, 4, side) }, rgb(16, 14, 16), V(side, 0, 0))
							for e = 0, 1 do
								box(m, CF(side * (W2 + 0.75), 4.7, if e == 0 then z0 + 0.25 else z1 - 0.25) * CFrame.Angles(0, if e == 0 then 0.25 else -0.3, 0), V(1.5, 6.3, 0.2), trim)
								box(m, CF(side * (W2 + 0.75), 5.3, if e == 0 then z0 + 0.25 else z1 - 0.25) * CFrame.Angles(0, if e == 0 then 0.25 else -0.3, 0), V(1, 4, 0.26), GLASS1)
							end
							box(m, CF(side * (W2 - 0.4), 1.9, (z0 + z1) / 2), V(1.4, 0.3, 2.6), rgb(96, 88, 84))
						end
					elseif k == 3 then
						local e = z1 - z0
						local a, b = V(0, 0, 0.16), V(0, 0.16, 0)
						face(m, p, trim, V(side, 0, 0))
						if e > 1.5 then
							local o = V(side * 0.05, 0, 0)
							pane(m, { p[1] + a + b + o, p[2] - a + b + o, p[3] - a - b + o, p[4] + a - b + o }, V(side, 0, 0), if (i * 3 + side) % 5 == 0 then "star" else "whole", i + side * 20)
							if (i + side) % 4 == 1 then -- (a pane that is gone: the dark inside, shards round it)
								face(m, { p[1] + a + b + o * 1.5, p[2] - a + b + o * 1.5, p[3] - a - b + o * 1.5, p[4] + a - b + o * 1.5 }, rgb(18, 15, 17), V(side, 0, 0))
								pane(m, { p[1] + a + b + o * 2, p[2] - a + b + o * 2, p[3] - a - b + o * 2, p[4] + a - b + o * 2 }, V(side, 0, 0), "gone", i + side * 30)
							end
						end
					else
						face(m, p, c, V(side, if k >= 5 then 1.4 else 0, 0))
					end
				end
				if wheelHere then
					-- its wheel and the black house round it
					local z = (z0 + z1) / 2
					local pts, c = {}, rgb(18, 17, 19)
					for k = 0, 8 do
						local a = k / 8 * pi
						pts[k + 1] = V(side * (W2 + 0.03), max(low, 1.5 + sin(a) * 1.95), z - cos(a) * 1.95)
					end
					face(m, pts, c, V(side, 0, 0))
					wheel(m, side * (W2 + 0.06), 1.5, z, 1.5, 0.9, side, false)
				end
			end
			-- a line along it and the lamp of its flank
			face(m, { V(side * (W2 + 0.04), 3.3, -L2 * 0.9), V(side * (W2 + 0.04), 3.3, L2 * 0.96), V(side * (W2 + 0.04), 3.75, L2 * 0.96), V(side * (W2 + 0.04), 3.75, -L2 * 0.9) }, rgb(120, 52, 42), V(side, 0, 0))
		end
		for _, e in { -1, 1 } do
			local function q(x: number, y: number): Vector3
				return V(x * W2 * 0.9, y, e * (L2 + 0.18 * (1 - x * x)))
			end
			for _, r in { { low, 4.3, paint }, { 4.3, 8.5, trim }, { 8.5, 9.9, pale } } do
				for k = -1, 0 do
					face(m, { q(k, r[1]), q(k + 1, r[1]), q(k + 1, r[2]), q(k, r[2]) }, r[3], V(0, 0, e))
				end
			end
			face(m, { q(-0.8, 9.9), q(0.8, 9.9), V(0, H, e * L2) }, pale, V(0, 0, e))
			local o = V(0, 0, e * 0.1)
			if e < 0 then
				pane(m, { q(0.92, 4.5) + o, q(0.03, 4.5) + o, q(0.03, 8.3) + o, q(0.92, 8.3) + o }, V(0, 0, e), "star", 71)
				pane(m, { q(-0.03, 4.5) + o, q(-0.92, 4.5) + o, q(-0.92, 8.3) + o, q(-0.03, 8.3) + o }, V(0, 0, e), "gone", 72)
				face(m, { q(-0.6, 8.75) + o, q(0.6, 8.75) + o, q(0.6, 9.6) + o, q(-0.6, 9.6) + o }, rgb(38, 32, 30), V(0, 0, e))
			else
				pane(m, { q(-0.85, 5.2) + o, q(0.85, 5.2) + o, q(0.85, 8.2) + o, q(-0.85, 8.2) + o }, V(0, 0, e), "whole", 73)
				box(m, CF(0, 2.9, e * (L2 + 0.14)), V(5.6, 1.7, 0.2), trim)
			end
			for side = -1, 1, 2 do
				face(m, { q(side * 0.85, 2.4) + o, q(side * 0.55, 2.4) + o, q(side * 0.55, 3.2) + o, q(side * 0.85, 3.2) + o }, if e < 0 then rgb(214, 202, 184) else rgb(146, 28, 24), V(0, 0, e))
			end
			box(m, CF(0, low + 0.35, e * (L2 + 0.2)), V(W2 * 1.8, 0.8, 0.5), trim)
		end
		-- on its roof: what cools it, two hatches
		box(m, CF(0, H + 0.25, 6), V(5, 0.9, 7.5), dim(pale, 0.86))
		box(m, CF(0, H + 0.78, 6), V(3.6, 0.2, 5.6), dim(pale, 0.66))
		for _, z in { -8, -2 } do
			box(m, CF(0, H + 0.1, z) * CFrame.Angles(if z < -5 then 0.3 else 0, 0, 0), V(2.6, 0.24, 2.4), dim(pale, 0.8))
		end
		for side = -1, 1, 2 do
			bar(m, V(side * W2, 7.6, -L2), V(side * (W2 + 1), 7.4, -L2 - 1.1), 0.14, 0.14, trim)
			box(m, CF(side * (W2 + 1), 6.5, -L2 - 1.1), V(0.7, 1.7, 0.25), trim)
		end
		return m
	end)
	return Cars
end
