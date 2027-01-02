--!optimize 2
--[[
	THE KITS WHERE NO MESH MAY BE BUILT (BitLeveling). Every model of the game is built on the player's
	device out of the data the place carries (Hunter/KitFromData), and a place only may do that with Game
	Settings > Security > Allow Mesh / Image APIs on. Where it is off, weapons and what stands in the city
	and the dungeons used to stay the plain blocks they are built from. Now each is drawn with Roblox's own
	shapes: the same model as a few dozen blocks, balls, rods and wedges (Hunter/Solids), fitted to its mesh
	ahead of time (tools/blender/fit_arms.py and fit_props.py write Hunter/WeaponSolids and Hunter/PropSolids).
	Nothing here needs a permission or an upload. (Monsters: Hunter/MonsterKit. People: Hunter/GarbWedges.)

		SolidKit.start()              KitFromData calls it once Roblox has said no: from then on MeshLibrary and
		                              WorldKit lay these where they would have laid a mesh
		SolidKit.arm(p, level)        a weapon's piece (WeaponKit sets its KitPiece: "design:hand:number")
		                              -> its first solid, the others its children; nil: nothing of it is drawn
		SolidKit.prop(name)           -> { list, size }? a city or dungeon mesh, and the size it was fitted at
		SolidKit.layProp(prop, o)     o: parent, frame, size, color, material, transparency, reflect, shadow,
		                              weldTo -> how many solids
		SolidKit.put(m, what, v)      a laid piece's Color, Material, Transparency... changed, all its solids with it

		SolidKit.detail(d)            how many a city or dungeon mesh `d` studs from the camera may have (NEAR)

	HOW MANY. Your own weapon and a menu's wear them all (up to 40), someone else's near you 16, and past
	KitDresser.ARM_RADIUS its plain blocks; the world's 20 a mesh near you and fewer farther off, the nearest
	first, under the dresser's own cap (KitDresser.CAP counts every solid).
]]
local SolidKit = {}

SolidKit.ARM = { full = 40, lite = 16 }
SolidKit.PROP = 20 -- (all there are: an arch of 19 shapes that got 16 stood on one leg)
SolidKit.NEAR = { { 60, 20 }, { 130, 10 }, { math.huge, 5 } } -- { nearer than, so many }: of a thing a Hunter's height or two
SolidKit.most = SolidKit.PROP -- (for what is laid next: the dresser sets it, a scene gets them all)
SolidKit.on = false

local Solids: any = nil
local function solids(): any
	Solids = Solids or require(script.Parent:WaitForChild("Solids"))
	return Solids
end

-- ── weapons ──
local arms: any = nil
local taken: { [string]: { [string]: any } } = { full = {}, lite = {} }
-- the rods that keep a weapon in one piece where the shapes between were left out (a chain's links)
local ties: any = nil
function SolidKit.ties(t: any?)
	ties = t
	taken = { full = {}, lite = {} }
end
local function tie(out: { [number]: { any } }, text: string)
	for row in string.gmatch(text, "[^;]+") do
		local v = {}
		for x in string.gmatch(row, "%S+") do
			table.insert(v, tonumber(x) :: number)
		end
		local a, b = Vector3.new(v[2], v[3], v[4]) / 1000, Vector3.new(v[5], v[6], v[7]) / 1000
		local w, along = v[8] / 1000, (b - a).Unit
		local side = along:Cross(if math.abs(along.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis).Unit
		out[v[1]] = out[v[1]] or {}
		table.insert(out[v[1]], {
			shape = "Cylinder", group = v[1] - 1, paint = v[1] - 1, tone = v[9] / 1000, keep = true, clear = 0, look = "",
			cframe = CFrame.fromMatrix((a + b) / 2, along, side), size = Vector3.new((b - a).Magnitude + w * 0.5, w, w),
		})
	end
end
-- a whole weapon's solids, no more than its level has, by the piece they belong to
local function armOf(name: string, level: string): { [number]: { any } }?
	local have = taken[level] and taken[level][name]
	if have ~= nil then
		return have or nil
	end
	local home = script.Parent:FindFirstChild("WeaponSolids")
	if arms == nil then
		arms = table.clone(require(script.Parent:WaitForChild("WeaponSolids")))
		-- (the second pack's, the grave's, the Measure's and the carnival's, each in an index of their own)
		for _, name in { "More", "Late", "Measure", "System", "Carnival", "Sky" } do
			local more = home and home:FindFirstChild(name)
			for id, page in if more then (require :: any)(more) else {} do
				arms[id] = page
			end
		end
	end
	if ties == nil then
		local more = home and home:FindFirstChild("Ties")
		ties = if more then (require :: any)(more) else {}
	end
	local file = arms[name]
	local page = file and home and home:FindFirstChild(string.format("Arms%02d", file))
	local list = page and solids().of((require :: any)(page), name)
	local out: any = false
	if list then
		out = {}
		local mine = ties[name]
		mine = mine and mine[level]
		-- (a hand never has more than its level: the rods come instead of what counts least)
		local _, rods = string.gsub(mine or "", "[^;]+", "")
		for _, s in solids().take(list, if level == "full" then SolidKit.ARM.full - rods else SolidKit.ARM[level]) do
			local g = s.group + 1
			out[g] = out[g] or {}
			table.insert(out[g], s)
		end
		if mine then
			tie(out, mine)
		end
	end
	taken[level][name] = out
	return out or nil
end
SolidKit.armOf = armOf

local function mark(p: BasePart, tone: number)
	p:SetAttribute("Dressed", true) -- (Hunter/MeshLibrary and client/KitDresser leave it alone)
	p:SetAttribute("WorldPiece", "solid")
	if math.abs(tone - 1) > 0.004 then
		p:SetAttribute("Tone", tone)
	end
end
-- a colour as a solid of that tone wears it (what is made of light has no shade)
local function tint(c: Color3, tone: any, lit: boolean): Color3
	return if type(tone) == "number" and not lit then solids().shade(c.R, c.G, c.B, tone) else c
end

function SolidKit.arm(p: BasePart, level: string?): (BasePart?, boolean)
	local id, hand, n = string.match(tostring(p:GetAttribute("KitPiece") or ""), "^(.-):(%u):(%d+)$")
	if not id then
		return nil, false
	end
	local whole = armOf(if hand == "L" then id .. "@L" else id, if level == "lite" then "lite" else "full")
	if not whole then
		return nil, false
	end
	local d = (require(script.Parent:WaitForChild("WeaponKit")) :: any).design(id)
	local piece = d and d.meshes[tonumber(n)]
	local mine = whole[tonumber(n) :: number]
	if not piece or not mine then
		return nil, piece ~= nil -- (too small a piece to be drawn at this level: the weapon is whole without it)
	end
	local k = p.Size.Magnitude / math.max(0.001, piece.size.Magnitude)
	local lit = p.Material == Enum.Material.Neon
	local parts = solids().build(mine, {
		weldTo = p, scale = k, at = CFrame.new(-piece.at[1] * k, -piece.at[2] * k, -piece.at[3] * k), name = "Solid",
		colour = function(s: any): (Color3, Enum.Material, number)
			return tint(p.Color, s.tone, lit), p.Material, 0
		end,
	})
	local lead = parts[1]
	for i, q in parts do
		q.Reflectance = p.Reflectance
		q.CastShadow = p.CastShadow and i <= 6 and not lit
		mark(q, mine[i].tone)
		if i > 1 then
			q.Parent = lead
		end
	end
	lead:SetAttribute("Solids", #parts)
	return lead, true
end

-- what changes on a piece changes on every solid of it
function SolidKit.put(m: BasePart, what: string, v: any)
	local lit = m.Material == Enum.Material.Neon
	local function one(q: BasePart)
		if what == "Color" then
			q.Color = tint(v, q:GetAttribute("Tone"), lit)
		elseif what ~= "CastShadow" and what ~= "Size" then
			(q :: any)[what] = v
		end
	end
	one(m)
	for _, q in m:GetChildren() do
		if q:IsA("BasePart") then
			one(q)
		end
	end
end

-- ── the city and the dungeons ──
-- (a mesh made of boxes and rods is there as it is, piece by piece, for each of NEAR's distances: Hunter/PropShapes;
-- the rest, what is round or broken, as the few shapes fitted to it: Hunter/PropSolids)
local exact: any = nil
local function digits(t: string, at: number): number
	local function one(i: number): number
		local b = string.byte(t, i)
		return if b > 92 then b - 36 else b - 35
	end
	return (one(at) * 91 + one(at + 1)) / 4140
end
local function shapesOf(t: string, size: Vector3): { any }
	local out, i, long = {}, 1, math.max(size.X, size.Y, size.Z)
	while i < #t do
		local k = string.sub(t, i, i)
		local at = Vector3.new((digits(t, i + 1) - 1) * size.X, (digits(t, i + 3) - 1) * size.Y, (digits(t, i + 5) - 1) * size.Z)
		local s = Vector3.new(digits(t, i + 7), digits(t, i + 9), digits(t, i + 11))
		local cf = CFrame.new(at)
		if k == "B" then
			s *= size
			i += 13
		else
			s *= long
			local x = Vector3.new(digits(t, i + 13) - 1, digits(t, i + 15) - 1, digits(t, i + 17) - 1).Unit
			local y = Vector3.new(digits(t, i + 19) - 1, digits(t, i + 21) - 1, digits(t, i + 23) - 1)
			cf = CFrame.fromMatrix(at, x, (y - x * x:Dot(y)).Unit)
			i += 25
		end
		table.insert(out, { shape = if k == "c" then "Cylinder" elseif k == "o" then "Ball" else "Block", size = s, cframe = cf, paint = 0, group = 0, tone = 1, clear = 0, look = "", keep = false })
	end
	return out
end
local props: any = nil
local kept: { [string]: any } = {}
function SolidKit.prop(name: string): any?
	local have = kept[name]
	if have ~= nil then
		return have or nil
	end
	props = props or require(script.Parent:WaitForChild("PropSolids"))
	if exact == nil then
		local home = script.Parent:FindFirstChild("PropShapes")
		exact = if home then (require :: any)(home) else {}
	end
	local row = props[name]
	local mine = row and exact[name]
	if mine then
		local size = Vector3.new(row[4], row[5], row[6])
		local near = shapesOf(mine[1], size)
		local mid = if mine[2] == 0 then near else shapesOf(mine[2], size)
		local far = if mine[3] == 0 then mid else shapesOf(mine[3], size)
		kept[name] = { list = near, size = size, exact = { near, mid, far } }
		return kept[name]
	end
	local list = row and solids().of(props, name)
	local out: any = false
	if list and #list > 0 then
		out = { list = solids().take(list, SolidKit.PROP), size = Vector3.new(row[4], row[5], row[6]) }
	end
	kept[name] = out
	return out or nil
end

-- (`size`: what is greater is as plain to see from farther off. A gate or an arch lost its legs at sixty studs, and was
-- another thing when you came near)
function SolidKit.detail(d: number, size: Vector3?): number
	if size then
		d *= math.clamp(11 / math.max(size.X, size.Y, size.Z), 0.25, 1)
	end
	for _, e in SolidKit.NEAR do
		if d < e[1] then
			return e[2]
		end
	end
	return SolidKit.PROP
end

function SolidKit.layProp(prop: any, o: any): number
	local fit = prop.size
	local k = Vector3.new(o.size.X / fit.X, o.size.Y / fit.Y, o.size.Z / fit.Z)
	local lit = o.material == Enum.Material.Neon
	local list = if prop.exact then prop.exact[if SolidKit.most >= SolidKit.NEAR[1][2] then 1 elseif SolidKit.most >= SolidKit.NEAR[2][2] then 2 else 3] elseif #prop.list > SolidKit.most then solids().take(prop.list, SolidKit.most) else prop.list
	local parts = solids().build(list, {
		weldTo = o.weldTo, at = if o.weldTo then o.weldTo.CFrame:ToObjectSpace(o.frame) else o.frame, anchored = o.weldTo == nil, scale = k, name = o.name,
		colour = function(s: any): (Color3, Enum.Material, number)
			return tint(o.color, s.tone, lit), o.material, o.transparency
		end,
	})
	for i, q in parts do
		q.Reflectance = o.reflect or 0
		q.CastShadow = o.shadow == true and i <= 5 and q.Size.Magnitude > 2.5
		mark(q, list[i].tone)
		q.Parent = o.parent
	end
	return #parts
end

-- every mesh name of the world's, asked for as WorldKit asks its own list
local world = setmetatable({}, {
	__index = function(_, name: any): any
		return if type(name) == "string" then SolidKit.prop(name) else nil
	end,
})
function SolidKit.start()
	if SolidKit.on then
		return
	end
	SolidKit.on = true
	local home = script.Parent
	if home:FindFirstChild("WeaponSolids") then
		require(home:WaitForChild("MeshLibrary")).solids = SolidKit
	end
	if home:FindFirstChild("PropSolids") then
		require(home:WaitForChild("WorldKit")).useSolids(SolidKit, world)
	end
end
-- (tests) as if it had never been asked for
function SolidKit.stop()
	SolidKit.on = false
	require(script.Parent:WaitForChild("MeshLibrary")).solids = nil
	require(script.Parent:WaitForChild("WorldKit")).useSolids(nil, nil)
end

return SolidKit
