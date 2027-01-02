--[[
	THE PLACE UNDER THE WORLD (docs/DUNGEON_BENEATH.md): what holds people up and what stops them, in as few plain blocks
	as it takes. Where everything stands: Shared/Beneath/Ways (the three stretches) and Beneath/Lay (the plate). How it
	looks is client/Beneath/Place, which lays its stone over these and hides them.

		Place.layout(spec) -> layout     for Dungeon.create; the same table as Plain.layout gives, and with it
			plinths     { { top = CFrame, foot, wakes?, tall, i, zone } }   every statue's place; the k-th that wakes is
			            rooms[z].spawns[k], the others never move
			ways        Ways.plan's table, `at` is its origin in the world
			backAt(p, last?) -> Vector3       where somebody who fell is put (HunterLive/DungeonFall)
			pullAt(p) -> number               what you fall by at a place (the world's own where nothing else is)

	IT HAS A COUNTRY OF ITS OWN, far from every other Gate's lanes: nothing may be seen from the plate for 900 studs.
	A FALL. In the Well and the gallery it is over as soon as there is nothing to land on near you, not at the bottom:
	nobody falls for ten seconds, and nobody skips half the way by stepping off.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local V, CF = Vector3.new, CFrame.new

local Place = {}
Place.LANES, Place.EACH = 5, 2200
Place.COUNTRY = V(-14000, -1600, -1000)
Place.DROP = 36 -- studs a floor may lie under you and still be one you can land on
Place.SIDE = 44 -- (and so far to the side)
Place.STONE, Place.DARK = Color3.fromRGB(44, 43, 52), Color3.fromRGB(26, 26, 33)
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)
local lane = 0

function Place.layout(spec: any): any
	local Shared = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Beneath")
	local Ways = require(Shared:WaitForChild("Ways")) :: any
	local Lay = require(Shared:WaitForChild("Lay")) :: any
	local Tiles = require(script.Parent:WaitForChild("Tiles")) :: any
	local P = Ways.plan(spec.seed)
	lane = lane % Place.LANES + 1
	local o = if spec.here then spec.origin else Place.COUNTRY - V(lane * Place.EACH, 0, 0)
	local model = Instance.new("Model")
	model.Name = "Beneath"
	model:SetAttribute("Origin", o)
	model:SetAttribute("Seed", tonumber(spec.seed) or 0)
	model:SetAttribute("SysPlace", "dark")
	-- (client/DungeonMood and WorldLight: whose light it is. Without it a place has any dungeon's, and the city's sky)
	model:SetAttribute("Theme", "beneath")
	model:SetAttribute("Rank", tonumber(spec.rank) or 6)
	model:SetAttribute("RoomTint", Color3.fromRGB(176, 168, 226))
	local first = Instance.new("Part")
	first.Name, first.Anchored, first.CanCollide, first.CanQuery, first.CanTouch, first.Transparency = "Origin", true, false, false, false, 1
	first.Size, first.CFrame = V(1, 1, 1), CF(o)
	first.Parent = model

	-- ── the stretches ──
	local grounds: { { any } } = { {}, {}, {} }
	local obstacles: { { any } } = { {}, {}, {} }
	for n, b in P.blocks do
		local p = Instance.new("Part") :: any
		p.Name = b.name
		p.Anchored, p.CanTouch = true, false
		p.Material = Enum.Material.Slate
		p.Color = if b.floor or b.look == "pillar" then Place.STONE else Place.DARK
		local cf = CF(o) * b.cf
		if b.round then
			p.Shape = Enum.PartType.Cylinder
			p.Size, p.CFrame = V(b.size.Y, b.size.X, b.size.Z), cf * UPRIGHT
		else
			p.Size, p.CFrame = b.size, cf
		end
		p:SetAttribute("N", n) -- (its place in Ways.plan's blocks: client/Beneath/Place)
		if b.floor then
			p:SetAttribute("Floor", true)
			local c = cf.Position
			table.insert(grounds[b.zone], { x = c.X, z = c.Z, y = c.Y + b.size.Y / 2, hx = b.size.X / 2, hz = b.size.Z / 2, round = b.round == true, plinth = b.look == "plinth" })
		end
		if b.look == "pillar" or b.look == "plinth" then
			local c = cf.Position
			table.insert(obstacles[b.zone], { x = c.X, z = c.Z, r = if b.look == "pillar" then 8.5 else 7 })
		end
		p.Parent = model
	end
	for _, q in P.pulls do
		local p = Instance.new("Part") :: any
		p.Name = "Pull"
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.Transparency = true, false, false, false, false, 1
		p.Size, p.CFrame = q.size, CF(o) * q.cf
		p:SetAttribute("G", q.G)
		p:SetAttribute("Max", q.max)
		if q.push then
			p:SetAttribute("Push", q.push)
			p:SetAttribute("Top", o.Y + q.top)
		end
		p:AddTag("BeneathPull")
		p.Parent = model
	end

	-- ── the plate ──
	local centre = o + P.plate
	local plate = Instance.new("Folder")
	plate.Name = "Plate"
	plate.Parent = model
	local T = Tiles.new(plate, centre)

	-- ── the ground, for the fall net ──
	local hallEnd = o.Z - Ways.HALL.long - 22
	local wellEnd = o.Z + Ways.WELL.to
	local doorsEnd = o.Z + Ways.GALLERY.from - Ways.GALLERY.long
	local function zone(p: Vector3): number
		return if p.Z > hallEnd then 1 elseif p.Z > wellEnd then 2 elseif p.Z > doorsEnd - 400 then 3 else 4
	end
	local function off(g: any, p: Vector3): number -- (how far beside it: 0 over it)
		if g.round then
			return math.max(0, math.sqrt((p.X - g.x) ^ 2 + (p.Z - g.z) ^ 2) - g.hx)
		end
		local x, z = math.max(0, math.abs(p.X - g.x) - g.hx), math.max(0, math.abs(p.Z - g.z) - g.hz)
		return math.sqrt(x * x + z * z)
	end
	local function pullOf(p: Vector3): any
		for _, q in P.pulls do
			local d = (CF(o) * q.cf):PointToObjectSpace(p)
			if math.abs(d.X) <= q.size.X / 2 + 3 and math.abs(d.Y) <= q.size.Y / 2 + 6 and math.abs(d.Z) <= q.size.Z / 2 + 3 then
				return q
			end
		end
		return nil
	end
	local function groundAt(p: Vector3): number?
		local z = zone(p)
		if z == 4 then
			return T.ground(p)
		end
		local best, near = nil, false
		for k = z, math.min(3, z + 1) do -- (at the end of one the next one's first floor is near)
			for _, g in grounds[k] do
				if g.y <= p.Y + 1 and p.Y - g.y < (if z == 1 then 400 else Place.DROP) then
					local d = off(g, p)
					if d <= 0 then
						if best == nil or g.y > best then
							best = g.y
						end
					elseif d < Place.SIDE and z ~= 1 then
						near = true
					end
				end
			end
		end
		if best then
			return best
		end
		if near then
			return p.Y - 60 -- (nothing right under them, but something they can still land on: no fall yet)
		end
		local q = z == 3 and pullOf(p)
		return if q then p.Y - 60 else nil
	end
	local function firmAt(p: Vector3): boolean
		return if zone(p) == 4 then T.firm(p) else true
	end
	local function backAt(p: Vector3, last: Vector3?): Vector3
		local z = zone(p)
		if z == 4 then
			if last and T.firm(last + V(0, 3, 0)) and T.at(last + V(0, 3, 0)) then
				return last
			end
			return T.safe(p)
		end
		if last and zone(last) ~= 4 then
			return last
		end
		-- (they never stood anywhere yet: the nearest floor, one under them before one over them)
		local best, bd = nil, math.huge
		for _, g in grounds[z] do
			if not g.plinth then
				local d = off(g, p) + math.abs(g.y - p.Y) * (if g.y > p.Y + 4 then 2 else 1)
				if d < bd then
					best, bd = g, d
				end
			end
		end
		if not best then
			return o
		end
		if best.round then
			return V(best.x, best.y, best.z)
		end
		local mx, mz = math.max(0, best.hx - 6), math.max(0, best.hz - 6)
		return V(math.clamp(p.X, best.x - mx, best.x + mx), best.y, math.clamp(p.Z, best.z - mz, best.z + mz))
	end

	-- ── the rooms, as the Gate walks them ──
	local rooms = {}
	for i, r in P.rooms do
		local spawns = {}
		if i == 2 then
			for _, a in P.air do
				table.insert(spawns, o + a)
			end
		else
			for _, q in P.plinths do
				if q.zone == i and q.wakes then
					spawns[q.wakes] = o + q.top.Position
				end
			end
		end
		local list = {}
		for k = 1, 12 do
			if spawns[k] then
				table.insert(list, spawns[k])
			end
		end
		rooms[i] = {
			center = o + r.center, size = r.size, floorY = o.Y + r.floorY, height = r.height, H = r.height, near = o + r.near, spawns = list,
			name = (spec.stages[i] or {}).name, obstacles = obstacles[i],
		}
	end
	local wide = Lay.REACH * 2 + 40
	table.insert(rooms, {
		center = centre, size = Vector2.new(wide, wide), floorY = centre.Y, height = 220, H = 220, name = "Beneath", near = centre + V(Lay.START[1], 0, Lay.START[2]),
		bossSpot = centre + V(Lay.STAND[1], 0, Lay.STAND[2]), spawns = { centre }, open = true,
	})
	local plinths = {}
	for _, q in P.plinths do
		local c = table.clone(q)
		c.top, c.foot = CF(o) * q.top, o + q.foot
		table.insert(plinths, c)
	end
	model.Parent = spec.parent
	return {
		model = model, kind = "beneath", entry = CF(o) * P.entry, exit = o + P.exit, rooms = rooms, tiles = T,
		doorsBox = { cf = CF(o) * P.doors.box.cf, size = P.doors.box.size }, doorsAt = CF(o) * P.doors.cf, plate = centre,
		groundAt = groundAt, firmAt = firmAt, backAt = backAt, plinths = plinths, ways = P, at = o,
		pullAt = function(p: Vector3): number
			local q = pullOf(p)
			return if q then q.G else -196.2
		end,
	}
end

return Place
