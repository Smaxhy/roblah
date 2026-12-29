--[[
	WHERE THE LAVA'S SHAPES GO (BitLeveling, shared): the list of everything Hunter/LavaSkin draws on an island of lava,
	from what the server laid there and Games/BitLeveling/LavaRules. client/LavaWorld builds these and moves them;
	tools/blender/island_shots draws the same list.

		Lay.all(rules, land, parts) -> { { kind, b, mat, color?, cf, scale, field?, layer?, part? } }
			land   what Hunter/LandSkin read (the mountain's veins lie on it)
			parts  the server's own parts named in Lay.HIDES: { name, cf, size, plate }
		Lay.HIDES[name]     those parts aren't seen where their shapes are
]]
local LavaSkin = require(script.Parent:WaitForChild("LavaSkin")) :: any
local LandSkin = require(script.Parent:WaitForChild("LandSkin")) :: any
local Boilover = require(script.Parent:WaitForChild("Boilover")) :: any
local KettleSkin = require(script.Parent:WaitForChild("KettleSkin")) :: any

local Lay = {}
Lay.HIDES = { CrustPlate = true, LavaFall = true, GlassTrunk = true, HeldStone = true, KettleHex = true }
Lay.LAYERS = 2 -- (the crust on a field drifts in so many sheets)

local V = Vector3.new
local ONE = V(1, 1, 1)

function Lay.crust(rules: any): { any }
	local out = {}
	for _, f in rules.FIELDS do
		if not f.own or f.idle then
			for k = 1, Lay.LAYERS do
				table.insert(out, { kind = "crust", b = LavaSkin.crust(rules, f, k, Lay.LAYERS, f.plates), mat = "Basalt", cf = CFrame.new(0, f.rest, 0), scale = ONE, field = f.id, layer = k })
			end
		end
	end
	return out
end
-- THE CRATER: the pillars of its floor (hex: which of Rules.HEXES), and what stands round the lake. top(k) -> how high
local kettle: { [string]: any } = {}
local function once(kind: string, n: number): any
	local key = kind .. n
	kettle[key] = kettle[key] or KettleSkin[kind](n)
	return kettle[key]
end
function Lay.hexes(rules: any, top: ((k: number) -> number)?): { any }
	local out = {}
	for k, q in rules.HEXES do
		local v = k % KettleSkin.HEXES + 1
		local y = if top then top(k) else rules.hexRest(k)
		table.insert(out, { kind = "hex", hex = k, v = v, b = once("hex", v), mat = "Basalt", cf = CFrame.new(q.x, y, q.z) * CFrame.Angles(0, (k * 5 % 6) * math.pi / 3, 0), scale = ONE })
	end
	return out
end
function Lay.round(rules: any): { any }
	local out = {}
	local lake = rules.BY.kettle.rest
	for _, q in KettleSkin.AT.hoops do
		table.insert(out, { kind = "hoop", v = q[1], b = once("hoop", q[1]), mat = "CorrodedMetal", cf = CFrame.new(0, lake, 0) * q[2], scale = ONE })
	end
	for k, q in KettleSkin.AT.organs do
		local v = k % KettleSkin.ORGANS + 1
		table.insert(out, { kind = "organ", v = v, b = once("organ", v), mat = "Basalt", cf = CFrame.new(q[1], lake, q[2]) * CFrame.Angles(0, q[3], 0), scale = V(q[4] * 0.9, q[4], q[4] * 0.9) })
	end
	return out
end
function Lay.veins(rules: any, land: any): { any }
	local out = {}
	for k, line in rules.VEINS do
		local pts = {}
		for _, p in line do
			table.insert(pts, { V(p[1], LandSkin.over(land, p[1], p[2]), p[2]), p[3] })
		end
		local s = LavaSkin.vein(pts)
		table.insert(out, { kind = "vein", b = s.crust, mat = "Basalt", cf = CFrame.identity, scale = ONE, layer = k })
		table.insert(out, { kind = "vein", b = s.warm, mat = "Neon", color = LavaSkin.WARM, cf = CFrame.identity, scale = ONE, layer = k })
		table.insert(out, { kind = "vein", b = s.hot, mat = "Neon", color = LavaSkin.HOT, cf = CFrame.identity, scale = ONE, layer = k })
	end
	return out
end
function Lay.fall(p: any, k: number): { any }
	local s = LavaSkin.fall(p.size.X, p.size.Y, k)
	return {
		{ kind = "fall", b = s.warm, mat = "Neon", color = LavaSkin.WARM, cf = p.cf, scale = ONE, part = p },
		{ kind = "fall", b = s.hot, mat = "Neon", color = LavaSkin.HOT, cf = p.cf, scale = ONE, part = p },
		{ kind = "fall", b = s.crust, mat = "Basalt", cf = p.cf, scale = ONE, part = p },
	}
end
local trees: { any } = {}
function Lay.tree(p: any, n: number): { any }
	local k = n % LavaSkin.TREES + 1
	trees[k] = trees[k] or LavaSkin.tree(k)
	-- (the server's trunk stands 0.72 of the tree; it is turned as the trunk is)
	local h = p.size.Y / 0.72
	local cf = p.cf * CFrame.new(0, -p.size.Y / 2, 0)
	return {
		{ kind = "tree", b = trees[k].char, mat = "Wood", cf = cf, scale = ONE * h, part = p, variant = k },
		{ kind = "tree", b = trees[k].glass, mat = "Glass", cf = cf, scale = ONE * h, part = p, variant = k },
	}
end
-- THE PLUME: lumps of ash that climb out of the crater, open as they climb and lean away with the wind.
-- u: how far up this one is, 0..1 -> where it is and how wide
Lay.PLUME = { n = 34, from = V(0, 372, -190), high = 860, lean = V(-420, 0, -160), wide = { 96, 470 } }
function Lay.plume(k: number, u: number): (Vector3, number)
	local P = Lay.PLUME
	local a = k * 2.399
	local wide = P.wide[1] + (P.wide[2] - P.wide[1]) * u ^ 0.8
	local off = wide * (0.1 + 0.34 * u) * (0.4 + 0.6 * math.abs(math.sin(k * 1.7)))
	local at = P.from + V(math.cos(a) * off, P.high * u ^ 0.86, math.sin(a) * off) + P.lean * u ^ 1.9
	return at, wide * (0.8 + 0.34 * math.sin(k * 2.7))
end
-- THE HAZE: banks of old smoke that lie on the sea all round, low and wide, and hide where the sky begins
Lay.HAZE = { n = 13, far = 2150 }
local banks: { any } = {}
function Lay.bank(n: number): (any, number)
	local k = n % LavaSkin.PUFFS + 1
	banks[k] = banks[k] or LavaSkin.puff(k + 5, true)
	return banks[k], k
end
function Lay.haze(k: number): (CFrame, Vector3)
	local H = Lay.HAZE
	local h = math.abs(math.sin(k * 12.9898) * 43758.5453) % 1
	local a = (k + h * 0.7) / H.n * math.pi * 2
	local wide = 760 + 520 * h
	return CFrame.new(math.cos(a) * (H.far + 260 * h), 34 + 46 * ((h * 7) % 1), math.sin(a) * (H.far + 260 * h)) * CFrame.Angles(0, k * 1.9, 0), V(wide, 120 + 110 * ((h * 13) % 1), wide * 0.6)
end
local puffs: { any } = {}
function Lay.puff(n: number): (any, number)
	local k = n % LavaSkin.PUFFS + 1
	puffs[k] = puffs[k] or LavaSkin.puff(k)
	return puffs[k], k
end
local plates: { any } = {}
function Lay.plate(n: number): any
	local k = n % LavaSkin.PLATES + 1
	plates[k] = plates[k] or LavaSkin.plate(k)
	return plates[k], k
end
-- THE BOILOVER, the wave of stone over the south shore
function Lay.wave(low: boolean?): { any }
	local out = {}
	for _, m in Boilover.shapes(low) do
		table.insert(out, { kind = "wave", name = m.name, b = m.b, mat = m.mat, cf = Boilover.frame, scale = ONE, shine = m.shine, color = m.color })
	end
	return out
end
-- swell: how far the lava stands up, -1..1 (for a picture)
function Lay.all(rules: any, land: any, parts: { any }, swell: number?): { any }
	local out = {}
	local function take(list: { any })
		for _, m in list do
			table.insert(out, m)
		end
	end
	take(Lay.crust(rules))
	for _, m in out do
		local f = rules.BY[m.field]
		m.cf = CFrame.new(0, rules.offset(f, 0, if f.own then f.idle else swell or 0), 0)
	end
	if land then
		take(Lay.veins(rules, land))
	end
	take(Lay.wave())
	take(Lay.hexes(rules))
	take(Lay.round(rules))
	local k = 0
	for _, p in parts do
		if p.name == "LavaFall" then
			k += 1
			take(Lay.fall(p, k))
		elseif p.name == "GlassTrunk" then
			take(Lay.tree(p, p.tree or 1))
		elseif p.name == "CrustPlate" then
			table.insert(out, { kind = "plate", b = Lay.plate(p.plate or 1), mat = "Basalt", cf = p.cf, scale = p.size, part = p })
		end
	end
	for n = 1, Lay.HAZE.n do
		local at, s = Lay.haze(n)
		table.insert(out, { kind = "haze", b = Lay.bank(n), mat = "SmoothPlastic", cf = at, scale = s, layer = n })
	end
	for n = 1, Lay.PLUME.n do
		local at, wide = Lay.plume(n, (n - 0.5) / Lay.PLUME.n)
		wide *= math.min(1, (n - 0.5) / Lay.PLUME.n * 9) -- (it starts small: client/LavaWorld)
		table.insert(out, { kind = "puff", b = Lay.puff(n), mat = "SmoothPlastic", cf = CFrame.new(at) * CFrame.Angles(0, n * 1.3, 0), scale = V(wide, wide * 0.84, wide), layer = n })
	end
	return out
end

return Lay
