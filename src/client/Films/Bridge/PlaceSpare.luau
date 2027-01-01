--!native
--!optimize 2
--[[
	THE BRIDGE WITHOUT MESHES (client/Films/Bridge/Place). A computer may refuse to make them; then none of the real shapes is
	there, and the bridge stands here in straight pieces: blocks, wedges and round rods, each in the color and at the place
	of what it stands for, moved by the same numbers. Where meshes are made, none of this exists (Kit: def.instead).
		local S = Spare.new(own, name)        own(def) makes a pool, name(shape) says what it is called here (on a weak phone)
		S.still(lay)                          all that stands still: lay(pool, { { cf, size, color } })
		local c = S.cars({ "sedan", .. })     c(i, cf, scale, paint): the i-th of them
		S.plates()                            a pool, and { middle, size } of the flat pieces the road breaks into
	A pool has .none where it is not wanted: whoever moves it can spare himself the sums.
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Plan = require(script.Parent:WaitForChild("Plan"))
local Forms = require(script.Parent:WaitForChild("PlaceForms"))
local V, CF, A, C3, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.new, Color3.fromRGB
local pi, max, min, abs, clamp = math.pi, math.max, math.min, math.abs, math.clamp
local h, hs, mix = F.h, F.hs, F.mix
local ROAD, TOWER, BAY = Plan.ROAD, Plan.TOWER, Forms.BAY

local Spare: any = {}
local function dim(c: Color3, k: number): Color3
	return C3(clamp(c.R * k, 0, 1), clamp(c.G * k, 0, 1), clamp(c.B * k, 0, 1))
end
local STEEL, STONE, LINE = dim(Plan.C.steel, 1.36), dim(Plan.C.road, 1.5), dim(Plan.C.line, 0.86)
local DARK, GLASS, RIM = rgb(36, 32, 36), rgb(52, 56, 72), rgb(150, 142, 138)
local PAINT = "paint"

-- a straight rod from a to b (a cylinder lies along X)
local function rod(a: Vector3, b: Vector3, thick: number): (CFrame, Vector3)
	local d = b - a
	local x = d.Unit
	local side = if abs(x.Y) > 0.95 then V(0, 0, 1) else V(0, 1, 0)
	local z = x:Cross(side).Unit
	return CFrame.fromMatrix((a + b) / 2, x, z:Cross(x), z), V(d.Magnitude, thick, thick)
end
Spare.rod = rod
-- a beam from a to b (its length along Z)
local function beam(a: Vector3, b: Vector3, w: number, t: number): (CFrame, Vector3)
	return CFrame.lookAt((a + b) / 2, b), V(w, t, (b - a).Magnitude)
end
Spare.beam = beam
-- a block between two corners
local function slab(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, c: any): any
	return { CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V(x1 - x0, y1 - y0, z1 - z0), c }
end

-- ══ THE CARS ═══ { shape, where, how large, color } (a nose is at -Z; a wedge rises toward +Z)
local BACK = A(0, pi, 0)
local function axle(z: number, r: number, wide: number, c: any?): any
	return { "cyl", CF(0, r, z), V(wide, r * 2, r * 2), c or DARK }
end
local function hub(z: number, r: number, wide: number): any
	local q = axle(z, r * 0.56, wide + 0.06, RIM)
	q[2] = CF(0, r, z)
	return q
end
local function block(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, c: any): any
	local q = slab(x0, x1, y0, y1, z0, z1, c)
	return { "block", q[1], q[2], c }
end
local function slant(w: number, y0: number, y1: number, z0: number, z1: number, back: boolean, c: any): any
	return { "Wedge", CF(0, (y0 + y1) / 2, (z0 + z1) / 2) * (if back then BACK else CF()), V(w, y1 - y0, z1 - z0), c }
end
local function car(roofTo: number, backTo: number, roof: number): any
	return {
		block(-3.1, 3.1, 1.25, 3.2, -7.4, 7.4, PAINT), block(-3.16, 3.16, 0.8, 1.3, -7.6, 7.6, DARK), axle(-4.7, 1.15, 6.34), axle(4.6, 1.15, 6.34), hub(-4.7, 1.15, 6.34), hub(4.6, 1.15, 6.34),
		block(-2.6, 2.6, 3.2, roof - 0.25, -0.7, roofTo, GLASS), slant(5.2, 3.2, roof - 0.25, -2.7, -0.7, false, GLASS), slant(5.2, 3.2, roof - 0.25, roofTo, backTo, true, GLASS),
		block(-2.45, 2.45, roof - 0.3, roof, -0.8, roofTo + 0.1, PAINT),
	}
end
local PARTS: { [string]: any } = {
	sedan = car(3.1, 5.3, 4.95), wagon = car(6.4, 7.3, 5.3),
	far = { block(-3.1, 3.1, 1.2, 3.2, -7.4, 7.4, PAINT), block(-2.9, 2.9, 0.1, 1.2, -6, 6, DARK), block(-2.6, 2.6, 3.2, 4.7, -2, 4.6, GLASS), block(-2.4, 2.4, 4.6, 4.95, -1, 3.6, PAINT) },
	van = {
		block(-3.5, 3.5, 1.4, 4.1, -9, -1.5, PAINT), block(-3.6, 3.6, 1.4, 8.1, -1.6, 9.2, PAINT), block(-3.66, 3.66, 2.5, 3.1, -1.5, 9.1, rgb(150, 84, 58)), block(-3.55, 3.55, 0.9, 1.45, -9.2, 9.3, DARK),
		slant(6.6, 4.1, 8, -6.4, -4, false, GLASS), block(-3.3, 3.3, 4.1, 8.05, -4, -1.5, GLASS), axle(-5.9, 1.3, 7.3), axle(5.7, 1.3, 7.3), hub(-5.9, 1.3, 7.3), hub(5.7, 1.3, 7.3),
	},
	bus = { block(-4.4, 4.4, 1.3, 4.5, -18.5, 18.5, rgb(184, 150, 96)), block(-4.3, 4.3, 4.5, 8, -18.4, 18.4, GLASS), block(-4.4, 4.4, 8, 10.2, -18.5, 18.5, rgb(206, 190, 164)), axle(-13.5, 1.6, 8.9), axle(12.6, 1.6, 8.9) },
}
local NAMES = { sedan = "brSedan", wagon = "brWagon", far = "brCarFar", van = "brVan", bus = "brBus" }

function Spare.new(own: any, name: (string) -> string): any
	local S: any = {}
	-- pieces that are there where the shape `of` could not be made
	local function spare(of: string, shape: string, n: number, mat: string?, o: any?): any
		local d: any = { shape = shape, n = n, mat = mat or "SmoothPlastic", color = STEEL, cast = false, instead = name(of) }
		for a, b in o or {} do
			d[a] = b
		end
		return own(d)
	end
	S.spare = spare

	-- { kind, .. } -> set(i, cf, scale, paint)
	function S.cars(cars: { any }): any
		local sets = {}
		for kind, parts in PARTS do
			local who = {}
			for i, c in cars do
				if c == kind then
					table.insert(who, i)
				end
			end
			if #who == 0 then
				continue
			end
			local many = {}
			for _, q in parts do
				many[q[1]] = (many[q[1]] or 0) + 1
			end
			local pools = {}
			for shape, n in many do
				pools[shape] = spare(NAMES[kind], shape, n * #who, "SmoothPlastic", { cast = kind ~= "far", shine = 0.25 })
			end
			for k, i in who do
				local nth: { [string]: number } = {}
				local list = {}
				for _, q in parts do
					nth[q[1]] = (nth[q[1]] or 0) + 1
					table.insert(list, { pool = pools[q[1]], i = (k - 1) * many[q[1]] + nth[q[1]], at = q[2], p = q[2].Position, turn = q[2].LookVector.Z > 0, size = q[3], color = if q[4] == PAINT then nil else q[4] })
				end
				sets[i] = list
			end
		end
		return function(i: number, cf: CFrame, s: any, paint: Color3)
			local list = sets[i]
			if list[1].pool.none then
				return
			end
			local whole = type(s) == "number"
			for _, q in list do
				local at = if whole then q.at elseif q.turn then CF(q.p * s) * BACK else CF(q.p * s)
				q.pool:set(q.i, cf * at, if whole then q.size else q.size * s, q.color or paint)
			end
		end
	end

	-- ══ WHAT STANDS STILL ═══
	function S.still(lay: any)
		local function put(of: string, shape: string, mat: string?, list: { any }, o: any?)
			lay(spare(of, shape, #list, mat, o), list)
		end
		local lit, deep = dim(STEEL, 1.14), dim(STEEL, 0.74)
		-- the towers: legs, beams across, crossed braces
		local list: any = {}
		for i, z in TOWER.z do
			local near = i == 2 -- (of the one behind the lens only what it ever sees)
			for s = if near then 1 else -1, 1, 2 do
				local x = s * TOWER.x
				table.insert(list, slab(x - 5.5, x + 5.5, -96, 52, z - 8, z + 8, STEEL))
				table.insert(list, slab(x - 4.5, x + 4.5, 52, TOWER.high - 4, z - 6.4, z + 6.4, lit))
				if not near then
					table.insert(list, slab(x - 5.4, x + 5.4, TOWER.high - 6, TOWER.high - 2, z - 7.2, z + 7.2, deep))
				end
			end
			local I = TOWER.x - 4
			for _, q in if near then { { 47, 11 } } else { { 47, 11 }, { 98, 7 }, { 141, 7 }, { 163, 8 }, { -20, 8 } } do
				table.insert(list, slab(-I, I, q[1], q[1] + q[2], z - 4, z + 4, if q[1] == 47 then lit else STEEL))
			end
			for _, q in if near then { { 58, 98 } } else { { 58, 98 }, { 105, 141 } } do
				for s = -1, 1, 2 do
					local cf, size = beam(V(-I * s, q[1], z), V(I * s, q[2], z), 2.4, 2.4)
					table.insert(list, { cf, size, deep })
				end
			end
		end
		put("brTower", "block", nil, list, { cast = true })
		-- the great cables, in straight pieces, and what hangs from them
		list = {}
		local rope = dim(STEEL, 0.9)
		for s = -1, 1, 2 do
			local function line(z0: number, z1: number, n: number, last: number)
				for i = 1, last do
					local a, b = z0 + (z1 - z0) * (i - 1) / n, z0 + (z1 - z0) * i / n
					local cf, size = rod(V(s * TOWER.x, Forms.cable(a), a), V(s * TOWER.x, Forms.cable(b), b), 2.7)
					table.insert(list, { cf, size + V(0.5, 0, 0), rope })
				end
			end
			line(TOWER.z[1], TOWER.z[2], 16, if s < 0 then 12 else 15)
			line(ROAD.far, TOWER.z[1], 4, 4)
		end
		put("brCable", "cyl", nil, list)
		for s = -1, 1, 2 do
			list = {}
			for i = 1, if s < 0 then 17 else 19 do
				local z = TOWER.z[1] + BAY * i
				if not (s > 0 and i == Forms.LOOSE) and Forms.cable(z) > 8 then
					local cf, size = rod(V(s * TOWER.x, -2, z), V(s * TOWER.x, Forms.cable(z), z), 0.6)
					table.insert(list, { cf, size, deep })
				end
			end
			put(if s < 0 then "brHangL" else "brHangR", "cyl", nil, list)
		end
		-- what carries the road
		list = {}
		local z0, z1 = ROAD.far, 150
		for s = -1, 1, 2 do
			for _, y in { -3.2, -19 } do
				table.insert(list, slab(s * 34.4 - 0.85, s * 34.4 + 0.85, y - 1, y + 1, z0, z1, STEEL))
			end
		end
		put("brDeck", "block", nil, list)
		-- the road round the piece that breaks, and what is painted on it
		local B = Forms.BREAK
		put("brRoad", "block", "Asphalt", { slab(-31, B.x0, -2.6, 0, B.z0, B.z1, STONE), slab(-31, 31, -2.6, 0, B.z1, z1, STONE), slab(-31, 31, -2.6, 0, z0, B.z0, STONE) })
		list = {}
		local gold = dim(mix(LINE, rgb(206, 158, 74), 0.7), 0.8)
		for _, x in { -0.75, 0.75, -28.2, 28.2 } do
			local w = if abs(x) < 1 then 0.28 else 0.3
			table.insert(list, slab(x - w, x + w, 0, 0.06, B.z1, z1 - 20, if abs(x) < 1 then gold else LINE))
			table.insert(list, slab(x - w, x + w, 0, 0.06, z0 + 160, B.z0, if abs(x) < 1 then gold else LINE))
		end
		for z = math.ceil((B.z0 - 100) / 16.6) * 16.6, 70, 16.6 do
			if z > B.z1 or z + 7 < B.z0 then
				for _, x in { -14.5, 14.5 } do
					table.insert(list, slab(x - 0.3, x + 0.3, 0, 0.06, z, z + 7, LINE))
				end
			end
		end
		put("brRoad", "block", "SmoothPlastic", list)
		-- the railing: long rails, a kerb, posts; the two bays at the hand are not in this list
		list = {}
		local rail = dim(STEEL, 1.05)
		local cut0, cut1 = Forms.TORN - BAY, Forms.TORN + BAY
		for s = -1, 1, 2 do
			local x = s * ROAD.rail
			for _, q in if s < 0 then { { z0, 112 } } else { { z0, cut0 }, { cut1, 112 } } do
				table.insert(list, slab(x - 0.28, x + 0.28, 4.05, 4.45, q[1], q[2], rail))
				table.insert(list, slab(x - 0.14, x + 0.14, 2.6, 2.85, q[1], q[2], rail))
				table.insert(list, slab(x - 0.14, x + 0.14, 1.05, 1.3, q[1], q[2], rail))
				table.insert(list, slab(x - 2.4, x + 2.4, -2, 0.62, q[1], q[2], rgb(138, 126, 116)))
			end
			local z = 60
			while z > -240 do
				if s < 0 or z > cut1 or z < cut0 then
					table.insert(list, slab(x - 0.3, x + 0.3, 0.5, 4.3, z - 0.35, z + 0.35, deep))
				end
				z -= if z > -80 then BAY / 2 else BAY * 2
			end
		end
		put("brRailFar", "block", nil, list)
		-- the sun on the water
		list = {}
		local a = math.rad(Forms.City.SUN)
		for i = 1, 11 do
			local r = 150 * 1.18 ^ i
			local b = a + 0.05 * hs(i, 3)
			table.insert(list, { CFrame.lookAt(Forms.City.at(math.deg(b), r, ROAD.water + 0.6), V(0, ROAD.water + 0.6, 0)), V(r * (0.05 + 0.07 * h(i, 4)), 0.3, 1 + r * 0.008), rgb(255, 214, 150) })
		end
		put("brGlint", "block", "Neon", list, { clear = 0.25 })
		-- the city
		for shape, q in Forms.City.blocks() do
			put("brShore", shape, if shape == "lit" then "Neon" else "SmoothPlastic", q, if shape == "lit" then { shape = "block" } else nil)
		end
	end

	-- ══ THE ROAD WHERE IT BREAKS ═══ about two dozen flat pieces: { middle, size }
	function S.plates(): (any, { any })
		local B = Forms.BREAK
		local list = {}
		local rows = 6
		for j = 1, rows do
			local za, zb = B.z0 + (B.z1 - B.z0) * (j - 1) / rows, B.z0 + (B.z1 - B.z0) * j / rows
			local xs = { B.x0 }
			for i = 1, 3 do
				xs[i + 1] = B.x0 + (B.x1 - B.x0) * (i + 0.34 * hs(j, i)) / 4
			end
			xs[5] = B.x1
			for i = 1, 4 do
				table.insert(list, { mid = V((xs[i] + xs[i + 1]) / 2, 0, (za + zb) / 2), size = V(xs[i + 1] - xs[i], 1.6, zb - za), tone = dim(STONE, 0.94 + 0.12 * h(j, i + 5)) })
			end
		end
		return spare("brPlates", "block", #list, "Asphalt", { color = STONE, cast = true }), list
	end
	return S
end
return Spare
