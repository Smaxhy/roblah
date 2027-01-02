--!optimize 2
--[[
	EVERY MONSTER AS ROBLOX'S OWN SHAPES (BitLeveling). tools/blender/mk_solids.py fits every kind, boss,
	summoned beast and ride with balls, rods, wedges, corner wedges and blocks in its own colours, and packs
	them into Hunter/MonsterSolidPack: a wolf is a wolf where a place may not build meshes, while its meshes
	are still being made, and far off. Nothing here needs a permission or an upload. Hunter/MonsterKit says
	when a monster wears them; this reads the pack and puts them on its joints (they turn with it, and stop
	nobody: no collisions, no touches).

		MonsterSolids.has(id)              -- is there a list for this design?
		MonsterSolids.list(id, way)        -> { Solid }, set?     what a monster shown that way is made of
		MonsterSolids.lay(model, d, way, o) -> { { part, phase, clear } }
		    d     Hunter/MonsterKit's design (its joints; in a boss's own tint)
		    way   "near": all of it   "weak": all of it, for a weak device   "far": what makes it out from afar
		    o     { base = the design without its tint, hurt = is it badly hurt? (or the name of its look), stone = a statue?,
		            from, to = only these of the list (it is laid a few a frame), parent = false: held back,
		            ink = function(colour, look, tone) -> colour, material, transparency: in other colours
		            (client/CalledBodies) }
]]
local MonsterSolids = {}

local Solids = require(script.Parent:WaitForChild("Solids")) :: any

-- How much of its list each way takes. A ball costs what thirty blocks do and a rod what eight do, so on a
-- weak device and from afar only the biggest stay round: the other balls are rods or blocks, the other rods
-- blocks, as long and as wide
MonsterSolids.WAYS = {
	near = {},
	weak = { balls = 6, rods = 12 },
	far = { first = true, balls = 3, rods = 5 },
	-- (one of a called pack on a weak device, its head round before anything else: client/CalledBodies)
	few = { first = true, balls = 2, rods = 2, heads = 6 },
	least = { first = true, balls = 1, rods = 2, heads = 6 }, -- (and one of four or more)
} :: { [string]: any }
MonsterSolids.SHADOW = 1.1 -- studs: what is at least this long and wide casts one, near by

local V3 = Vector3.new

-- ── the pack ─────────────────────────────────────────────────────────────────
-- (the monsters', and those that came later in a pack of their own: tools/blender/mk_carnival.py)
MonsterSolids.PACKS = { "MonsterSolidPack", "CarnivalSolids", "LavaSolids" }
local books: { [string]: any } = {}
local askAt = 0
local function open()
	if os.clock() < askAt then
		return
	end
	local missing = false
	for _, name in MonsterSolids.PACKS do
		if not books[name] then
			local f = script.Parent:FindFirstChild(name)
			local ok, own = pcall(function()
				return f and require(f)
			end)
			if ok and type(own) == "table" and own.format == 1 then
				books[name] = { folder = f, page = own.page }
			else
				missing = true
			end
		end
	end
	askAt = if missing then os.clock() + 0.5 else math.huge -- (not all of the place has come down yet: asked again)
end
local function bookOf(id: string): any
	open()
	for _, name in MonsterSolids.PACKS do
		local p = books[name]
		if p and p.page[id] then
			return p
		end
	end
	return nil
end

function MonsterSolids.has(id: string?): boolean
	return type(id) == "string" and bookOf(id) ~= nil
end
function MonsterSolids.ids(): { string }
	local out = {}
	open()
	for _, p in books do
		for id in p.page do
			table.insert(out, id)
		end
	end
	table.sort(out)
	return out
end

local sets: { [string]: any } = {}
local order: { string } = {}
MonsterSolids.KEEP = 90 -- lists kept read (the oldest go first)

-- a design's list and what goes with it: { list, first, inks = { Color3 }, looks, groups = { { joint, rank, phase } } }
function MonsterSolids.of(id: string): any
	local set = sets[id]
	if set then
		return set
	end
	local p = bookOf(id)
	local page = p and p.folder:FindFirstChild(string.format("S%02d", p.page[id]))
	if not page then
		return nil
	end
	local rows = require(page) :: any
	local row = rows[id]
	if not row then
		return nil
	end
	set = { list = Solids.of(rows, id), first = row[4], inks = {}, looks = {}, groups = {}, ways = {} }
	for r, g, b, mark in string.gmatch(row[5], "(%x%x)(%x%x)(%x%x)([*~]?)") do
		table.insert(set.inks, Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)))
		table.insert(set.looks, if mark == "*" then "glow" elseif mark == "~" then "clear" else "")
	end
	for w in string.gmatch(row[6], "%S+") do
		local at = string.split(w, ":")
		table.insert(set.groups, { joint = at[1], rank = tonumber(at[2]) or 0, phase = tonumber(at[3]) or 0 })
	end
	sets[id] = set
	table.insert(order, id)
	if #order > MonsterSolids.KEEP then
		sets[table.remove(order, 1) :: string] = nil
	end
	return set
end

-- ── plainer shapes ───────────────────────────────────────────────────────────
local AXES = { "X", "Y", "Z" }
local function plainer(s: any): any
	local p = table.clone(s)
	if s.shape == "Cylinder" then
		p.shape, p.size = "Block", V3(s.size.X, s.size.Y * 0.88, s.size.Z * 0.88)
		return p
	end
	local size = { s.size.X, s.size.Y, s.size.Z }
	local k = if size[1] >= size[2] and size[1] >= size[3] then 1 elseif size[2] >= size[3] then 2 else 3
	local i, j = k % 3 + 1, (k + 1) % 3 + 1
	if math.min(size[i], size[j]) > 0.55 * math.max(size[i], size[j]) and size[k] > 1.15 * math.max(size[i], size[j]) then
		-- (a rod lies along its own X)
		local d = math.sqrt(size[i] * size[j]) * 0.92
		local cf = s.cframe
		local function axis(n: number): Vector3
			return (cf :: any)[AXES[n] .. "Vector"]
		end
		p.shape, p.size = "Cylinder", V3(size[k] * 0.94, d, d)
		p.cframe = CFrame.fromMatrix(cf.Position, axis(k), axis(i), axis(j))
	else
		p.shape, p.size = "Block", s.size * 0.84
	end
	return p
end

local function fewer(list: { any }, shape: string, most: number, set: any, heads: number?): { any }
	local all = {}
	for i, s in list do
		if s.shape == shape then
			local a, b, c = s.size.X, s.size.Y, s.size.Z
			local big, least = math.max(a, b, c), math.min(a, b, c)
			local mid = a + b + c - big - least
			-- (a long ball is as good as a rod; what is about round is better round)
			local v = big * mid * (if shape == "Ball" and big > 1.6 * mid then 0.4 else 1)
			if heads and string.find(set.groups[s.group + 1].joint, "^Head") then
				v *= heads
			end
			table.insert(all, { i = i, v = v })
		end
	end
	table.sort(all, function(a, b)
		return if a.v ~= b.v then a.v > b.v else a.i < b.i
	end)
	local out = table.clone(list)
	for n = most + 1, #all do
		out[all[n].i] = plainer(list[all[n].i])
	end
	return out
end

function MonsterSolids.list(id: string, way: string): ({ any }?, any)
	local set = MonsterSolids.of(id)
	if not set then
		return nil, nil
	end
	local list = set.ways[way]
	if not list then
		local W = MonsterSolids.WAYS[way] or MonsterSolids.WAYS.near
		list = set.list
		if W.first and set.first < #list then
			list = table.move(list, 1, set.first, 1, table.create(set.first))
		end
		if W.balls then
			list = fewer(fewer(list, "Ball", W.balls, set, W.heads), "Cylinder", W.rods, set)
		end
		set.ways[way] = list
	end
	return list, set
end

-- ── a boss in its own tint ───────────────────────────────────────────────────
-- the colours of a list on a design in other colours (Hunter/MonsterKit's "goblin#608246>a02020"): each is
-- the one its own slot has there
local function inksOf(set: any, d: any, base: any): { Color3 }
	if not base or d == base then
		return set.inks
	end
	set.tints = set.tints or setmetatable({}, { __mode = "k" })
	local got = set.tints[d]
	if got then
		return got
	end
	got = {}
	for k, c in set.inks do
		local r, g, b = c.R * 255, c.G * 255, c.B * 255
		local best, off = nil, 7
		for slot, own in base.colours do
			local far = math.abs(own[1] - r) + math.abs(own[2] - g) + math.abs(own[3] - b)
			if far < off then
				best, off = slot, far
			end
		end
		local t = best and d.colours[best]
		if d.risen then -- (one that got up again: what shone has another light in it, and all of it is dark)
			t = if set.looks[k] == "glow" then d.risen({ r, g, b }, "glow") else t or d.risen({ r, g, b })
		end
		got[k] = if t then Color3.fromRGB(t[1], t[2], t[3]) else c
	end
	set.tints[d] = got
	return got
end

-- ── on its joints ────────────────────────────────────────────────────────────
local STONE = Color3.fromRGB(120, 126, 144)
function MonsterSolids.lay(model: Model, d: any, way: string, o: any?): { any }
	o = o or {}
	local base = o.base or d
	local list, set = MonsterSolids.list(base.id, way)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not list or not root then
		return {}
	end
	local s = root.Size.Y / d.root.Y
	local rank = model:GetAttribute("MonsterRank") or 9
	local inks = inksOf(set, d, base)
	local at, hosts, joints = {}, {}, {}
	for _, j in d.joints do
		joints[j.name] = j
	end
	for g, x in set.groups do
		local j = joints[x.joint]
		if x.rank <= rank and j and j.rest then
			local host = model:FindFirstChild(x.joint)
			if host then
				local to = j.rest:Inverse()
				hosts[g - 1], at[g - 1] = host, CFrame.new(to.Position * s) * to.Rotation
			end
		end
	end
	local mine = {}
	for i = o.from or 1, math.min(o.to or #list, #list) do
		if hosts[list[i].group] then
			table.insert(mine, list[i])
		end
	end
	local parts = Solids.build(mine, {
		weldTo = hosts, at = at, scale = s, name = "Shape", shadow = if way == "near" then MonsterSolids.SHADOW else nil,
		colour = function(q: any): (Color3?, Enum.Material?, number?)
			if o.stone then
				return STONE, Enum.Material.Slate, nil
			end
			local k = q.paint + 1
			local c = inks[k] or STONE
			local look = set.looks[k]
			if o.ink then
				return o.ink(c, look, q.tone)
			end
			local calm = look == "glow" and o.calm and o.calm(c, q.size, d.root.Y * 2.6, d.risen)
			if calm then
				return calm, Enum.Material.SmoothPlastic, 0
			end
			return if q.tone == 1 then c else Solids.shade(c.R, c.G, c.B, q.tone), if look == "glow" then Enum.Material.Neon else Enum.Material.SmoothPlastic, if look == "clear" then 0.45 else 0
		end,
	})
	local out = {}
	for i, p in parts do
		local phase = set.groups[mine[i].group + 1].phase
		local clear = p.Transparency
		p:SetAttribute("KitRole", "monster")
		if set.looks[mine[i].paint + 1] == "glow" and p.Material ~= Enum.Material.Neon then
			p:SetAttribute("Calm", true) -- (it shone: MonsterKit.calm)
		end
		if phase ~= 0 and o.shows and not o.shows(phase, o.hurt or false) then
			p.Transparency = 1
		end
		if o.parent ~= false then
			p.Parent = model
		end
		table.insert(out, { part = p, phase = phase, clear = clear })
	end
	return out
end

table.insert(MonsterSolids.PACKS, "SteppeSolids") -- (the Hollow Steppe's: tools/blender/mk_steppe.py)
table.insert(MonsterSolids.PACKS, "GotAwaySolids") -- (the ones that got away: tools/blender/mk_gotaway.py)
table.insert(MonsterSolids.PACKS, "SkySolids") -- (the Shattered Sky's: tools/blender/mk_sky.py)
table.insert(MonsterSolids.PACKS, "SystemSolids") -- (what is beneath: tools/blender/mk_system.py)

return MonsterSolids
