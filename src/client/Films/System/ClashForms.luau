--!native
--!optimize 2
--[[
	THE SHAPES OF THE FIRST FIGHT (film "system", System/Clash): what a cut leaves in the air, the columns that come out of
	the plate, the block that is split in two. Worked out here, no ids. Own designs.
		ClashForms.shapes(Shapes)     adds them (once)
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V = Vector3.new
local sin, cos, pi, rad, abs, floor, max = math.sin, math.cos, math.pi, math.rad, math.abs, math.floor, math.max
local h, hs = F.h, F.hs

local ClashForms = {}
local done: any = setmetatable({}, { __mode = "k" })
function ClashForms.shapes(Shapes: any)
	if done[Shapes] then
		return
	end
	done[Shapes] = true
	local T = Shapes.tools
	local new, vert, quad, flat = T.new, T.vert, T.quad, T.flat
	-- a strip between two edges with a ridge on both its faces; row(k) -> outer, inner, thick
	local function strip(m: any, n: number, row: (number) -> (Vector3, Vector3, number), side: Vector3, shade: { number })
		local last: any = nil
		for i = 0, n do
			local a, b, w = row(i / n)
			local mid = a:Lerp(b, 0.38)
			local now = { vert(m, a, shade[1]), vert(m, mid + side * w, shade[2]), vert(m, b, shade[3]), vert(m, mid - side * w, shade[2]) }
			if last then
				for j = 1, 4 do
					local k = j % 4 + 1
					quad(m, last[j], last[k], now[k], now[j])
				end
			end
			last = now
		end
	end
	-- a bow of a circle of 1 about 0, in the plane x y, its back to +Y: how wide it reaches round, how deep it is, how torn
	local function bow(n: number, round: number, wide: number, torn: number, thick: number, seed: number, shade: { number })
		local m = new()
		strip(m, n, function(k)
			local a = k * 2 - 1
			local w = a * rad(round)
			local full = (1 - a * a) ^ 0.8
			local i = floor(k * n + 0.5)
			local tear = 1 + torn * (0.55 * hs(i, seed) + 0.45 * (if i % 3 == 0 then 1 else -0.5) * h(i, seed + 2))
			local d = V(sin(w), cos(w), 0)
			return d, d * (1 - 0.003 - wide * full * tear), thick * full + 0.001
		end, V(0, 0, 1), shade)
		return m
	end
	Shapes.add("clashBow", function()
		return bow(54, 104, 0.055, 0.2, 0.012, 3, { 1, 1, 1 })
	end)
	Shapes.add("clashTorn", function()
		return bow(84, 98, 0.2, 1.1, 0.008, 8, { 1, 0.45, 0.1 })
	end)
	-- a length of air cut straight through: 1 long along y, a needle with a belly
	Shapes.add("clashLine", function()
		local m = new()
		strip(m, 8, function(k)
			local w = 0.5 * (1 - abs(k * 2 - 1) ^ 1.7) + 0.01
			return V(w, k - 0.5, 0), V(-w, k - 0.5, 0), w * 0.5
		end, V(0, 0, 1), { 1, 1, 1 })
		return m
	end)
	-- a six-sided column: 1 wide and 1 high when it is given as V(w, h, w), its foot at 0: drums of stone that don't sit quite
	-- true, a cut edge on each, a cap
	Shapes.add("clashColumn", function()
		local m = new()
		local function ring(y: number, r: number, turn: number, x: number, z: number): { Vector3 }
			local out = {}
			for k = 1, 6 do
				local a = k * pi / 3 + turn
				out[k] = V(x + cos(a) * r, y, z - sin(a) * r)
			end
			return out
		end
		local function band(a: { Vector3 }, b: { Vector3 }, shade: number)
			for k = 1, 6 do
				local j = k % 6 + 1
				flat(m, { a[k], a[j], b[j], b[k] }, shade * (0.84 + 0.16 * h(k, floor(a[1].Y * 90))))
			end
		end
		local n, y = 7, 0
		for i = 1, n do
			local high = 1 / n * (0.8 + 0.4 * h(i, 1))
			if i == n then
				high = 1 - y
			end
			local r, turn, x, z = 0.5 - 0.03 * h(i, 2), 0.05 * hs(i, 3), 0.014 * hs(i, 4), 0.014 * hs(i, 5)
			local c = 0.006
			local a, b = ring(y + c, r, turn, x, z), ring(y + high - c, r, turn, x, z)
			if i > 1 then
				band(ring(y, r - 0.035, turn, x, z), a, 0.5)
			end
			band(a, b, 0.86)
			local top = ring(y + high, r - 0.035, turn, x, z)
			band(b, top, 1.15)
			if i == n then
				flat(m, top, 1)
			end
			y += high
		end
		return m
	end)
	-- a block of the cathedral, 1 by 1 by 1 about 0, cut from one side to the other: its two halves. The cut runs down it a
	-- little aslant; on its face you see the stone as it is inside
	local CUT = { V(0.07, 0.5, 0), V(0.03, 0.18, 0), V(-0.01, -0.16, 0), V(-0.06, -0.5, 0) }
	for s = -1, 1, 2 do
		Shapes.add(if s < 0 then "clashHalfL" else "clashHalfR", function()
			local m = new()
			-- (the outline of it, seen from the front: worn on the outside, straight where it was cut)
			local out = if s < 0
				then { V(-0.47, 0.5, 0), V(-0.5, 0.3, 0), V(-0.465, 0.05, 0), V(-0.5, -0.26, 0), V(-0.44, -0.5, 0) }
				else { V(0.45, 0.5, 0), V(0.5, 0.22, 0), V(0.47, -0.04, 0), V(0.5, -0.33, 0), V(0.46, -0.5, 0) }
			local n = #out
			local function face(z: number, shade: number, turned: boolean)
				-- rows from the worn edge to the cut, top to bottom
				for i = 1, n - 1 do
					local k0, k1 = (i - 1) / (n - 1) * 3, i / (n - 1) * 3
					local function cut(k: number): Vector3
						local j = math.min(floor(k), 2)
						return CUT[j + 1]:Lerp(CUT[j + 2], k - j)
					end
					local bump = V(0, 0, z * (0.97 + 0.05 * h(i, s + 4)))
					local a, b, c, d = out[i] + bump * 0.96, cut(k0) + bump, cut(k1) + bump, out[i + 1] + bump * 0.96
					local q = { a, b, c, d }
					if turned ~= (s > 0) then
						q = { d, c, b, a }
					end
					flat(m, q, shade * (0.84 + 0.2 * h(i, s + 9)))
				end
			end
			face(0.5, 0.95, true)
			face(-0.5, 0.8, false)
			local function wall(list: { Vector3 }, shade: number, turned: boolean, rough: number)
				for i = 1, #list - 1 do
					local a, b = list[i], list[i + 1]
					local z = V(0, 0, 0.5)
					local q = { a + z, b + z, b - z, a - z }
					if turned then
						q = { a - z, b - z, b + z, a + z }
					end
					flat(m, q, shade * (1 - rough * h(i, s + 20)))
				end
			end
			wall(out, 0.8, s < 0, 0.25)
			wall(CUT, 1.3, s > 0, 0.05)
			-- its top and its foot
			for _, e in { 1, -1 } do
				local a = if e > 0 then out[1] else out[n]
				local b = if e > 0 then CUT[1] else CUT[4]
				local z = V(0, 0, 0.5)
				local q = { a + z, b + z, b - z, a - z }
				if (e > 0) == (s > 0) then
					q = { a - z, b - z, b + z, a + z }
				end
				flat(m, q, if e > 0 then 1.1 else 0.5)
			end
			return m
		end)
	end
end
-- (used by tests: nothing of it may be larger than the films' own shapes)
ClashForms.NAMES = { "clashBow", "clashTorn", "clashLine", "clashColumn", "clashHalfL", "clashHalfR" }
ClashForms.most = max(1, #ClashForms.NAMES)
return ClashForms
