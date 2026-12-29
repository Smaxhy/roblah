--[[
	DOES IT STAND? (a tool for the ground tests) Every part's real corners against what is under it.
		Seat.read(root, isGround, isLoose, slack?, earth?) -> report
	isGround(part): the earth itself. isLoose(part): needs nothing (water, foam, a hanging light's own business).
	earth: { slab(part) -> boolean, hollow(x, z) -> boolean? }: a slab of ground stands for the solid earth under
	it (the rock nobody ever sees isn't built, server/HunterLive/IslandLand), except where the land is hollow.
	A part that wears a mesh of the World kit (attribute WorldRole) is solid though it is see-through itself:
	its box is the mesh's.
	report.floating : pieces that touch nothing that leads back to the ground, { name, at, gap }
	report.hanging  : pieces resting on the ground with a corner of their foot over nothing
	A box's eight corners are its real vertices; a cylinder's are a ring of twelve at each end; a
	ball's its lowest point. Works on the engine's own types (@lune/roblox).
]]
local roblox = require("@lune/roblox")
local V3 = roblox.Vector3

local Seat = {}
local CELL = 40

local function corners(p: any): { any }
	local h, cf, out = p.Size / 2, p.CFrame, {}
	local shape = if p:IsA("WedgePart") then "Wedge" elseif p.ClassName == "Part" then p.Shape.Name else "Block"
	if shape == "Cylinder" then
		local r = math.min(h.Y, h.Z)
		for s = -1, 1, 2 do
			for k = 0, 11 do
				local a = k / 12 * math.pi * 2
				table.insert(out, cf * V3.new(s * h.X, math.cos(a) * r, math.sin(a) * r))
			end
		end
	elseif shape == "Ball" then
		local r = math.min(h.X, h.Y, h.Z)
		for _, d in { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } } do
			table.insert(out, cf.Position + V3.new(d[1], d[2], d[3]) * r)
		end
	else
		for x = -1, 1, 2 do
			for y = -1, 1, 2 do
				for z = -1, 1, 2 do
					if not (shape == "Wedge" and y == 1 and z == -1) then
						table.insert(out, cf * V3.new(x * h.X, y * h.Y, z * h.Z))
					end
				end
			end
		end
	end
	return out
end
Seat.corners = corners

-- two boxes, by the separating axes; slack: how near counts as touching
local function touch(a: any, b: any, slack: number): boolean
	local d = b.pos - a.pos
	if d.Magnitude > a.r + b.r + slack then
		return false
	end
	local function apart(ax: any): boolean
		local m = ax.Magnitude
		if m < 1e-4 then
			return false
		end
		ax = ax / m
		local ra = math.abs(a.x:Dot(ax)) * a.h.X + math.abs(a.y:Dot(ax)) * a.h.Y + math.abs(a.z:Dot(ax)) * a.h.Z
		local rb = math.abs(b.x:Dot(ax)) * b.h.X + math.abs(b.y:Dot(ax)) * b.h.Y + math.abs(b.z:Dot(ax)) * b.h.Z
		return math.abs(d:Dot(ax)) > ra + rb + slack
	end
	for _, ax in { a.x, a.y, a.z, b.x, b.y, b.z } do
		if apart(ax) then
			return false
		end
	end
	for _, p in { a.x, a.y, a.z } do
		for _, q in { b.x, b.y, b.z } do
			if apart(p:Cross(q)) then
				return false
			end
		end
	end
	return true
end

function Seat.read(root: any, isGround: (any) -> boolean, isLoose: (any) -> boolean, slack: number?, earth: any?): any
	local slack = slack or 0.12
	local list, grid = {}, {}
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and (p.Transparency < 0.98 or p:GetAttribute("WorldRole") ~= nil) then
			local cf = p.CFrame
			local e = { part = p, name = p.Name, pos = cf.Position, x = cf.RightVector, y = cf.UpVector, z = cf.LookVector, h = p.Size / 2, r = p.Size.Magnitude / 2, ground = isGround(p), loose = isLoose(p), slab = earth ~= nil and earth.slab(p), c = corners(p) }
			local x0, x1, z0, z1, low = math.huge, -math.huge, math.huge, -math.huge, math.huge
			for _, v in e.c do
				x0, x1, z0, z1, low = math.min(x0, v.X), math.max(x1, v.X), math.min(z0, v.Z), math.max(z1, v.Z), math.min(low, v.Y)
			end
			e.low = low
			table.insert(list, e)
			e.i = #list
			for i = math.floor((x0 - 1) / CELL), math.floor((x1 + 1) / CELL) do
				for j = math.floor((z0 - 1) / CELL), math.floor((z1 + 1) / CELL) do
					local k = i * 8192 + j
					grid[k] = grid[k] or {}
					table.insert(grid[k], e)
				end
			end
		end
	end
	-- what holds what
	local seen, links = {}, {}
	for _, cell in grid do
		for i = 1, #cell do
			for j = i + 1, #cell do
				local a, b = cell[i], cell[j]
				if a.ground and b.ground or a.loose or b.loose then
					continue
				end
				local k = math.min(a.i, b.i) * 65536 + math.max(a.i, b.i)
				if not seen[k] then
					seen[k] = true
					if touch(a, b, slack) then
						links[a.i] = links[a.i] or {}
						links[b.i] = links[b.i] or {}
						table.insert(links[a.i], b)
						table.insert(links[b.i], a)
					end
				end
			end
		end
	end
	local held, queue = {}, {}
	for _, e in list do
		if e.ground then
			held[e.i] = true
			table.insert(queue, e)
		end
	end
	local head = 1
	while head <= #queue do
		for _, n in links[queue[head].i] or {} do
			if not held[n.i] then
				held[n.i] = true
				table.insert(queue, n)
			end
		end
		head += 1
	end
	-- how far down from a point to something solid (0: it is inside something)
	local function below(v: any, own: any): number
		if v.Y < -1 then
			return 0 -- (under the sea)
		end
		local best = math.huge
		for _, e in grid[math.floor(v.X / CELL) * 8192 + math.floor(v.Z / CELL)] or {} do
			if e ~= own and not e.loose and held[e.i] then
				local q = v - e.pos
				if e.slab and q.Y <= e.h.Y and math.abs(q:Dot(e.x)) <= e.h.X and math.abs(q:Dot(e.z)) <= e.h.Z and not (earth.hollow and earth.hollow(v.X, v.Z)) then
					return 0 -- (inside the earth)
				end
				local t0, t1 = 0, math.huge
				for _, s in { { e.x, e.h.X }, { e.y, e.h.Y }, { e.z, e.h.Z } } do
					local o, d, h = q:Dot(s[1]), -s[1].Y, s[2]
					if math.abs(d) < 1e-6 then
						if math.abs(o) > h then
							t0 = math.huge
						end
					else
						local a, b = (-h - o) / d, (h - o) / d
						t0, t1 = math.max(t0, math.min(a, b)), math.min(t1, math.max(a, b))
					end
				end
				if t0 <= t1 and t0 < best then
					best = t0
				end
			end
		end
		return best
	end
	local floating, hanging = {}, {}
	for _, e in list do
		if e.ground or e.loose then
			continue
		end
		-- (a crown on its trunk, a cap on its rock: held by what is under it)
		local onGround, carried = false, false
		for _, n in links[e.i] or {} do
			onGround = onGround or n.ground and n.name ~= "Water"
			carried = carried or (not n.ground and n.low < e.low - 0.5)
		end
		onGround = onGround and not carried
		if not held[e.i] then
			local gap = math.huge
			for _, v in e.c do
				gap = math.min(gap, below(v, e))
			end
			table.insert(floating, { name = e.name, part = e.part, at = e.pos, gap = gap })
		elseif onGround and math.abs(e.y.Y) > 0.9 then
			-- (standing upright on the earth: each low corner should have something under it)
			local worst, off, of = 0, 0, 0
			for _, v in e.c do
				if (v - e.pos):Dot(e.y) * e.y.Y < 0 then
					of += 1
					local g = below(v, e)
					if g > 0.6 then
						off += 1
						worst = math.max(worst, g)
					end
				end
			end
			if off > 0 then
				table.insert(hanging, { name = e.name, part = e.part, at = e.pos, gap = worst, off = off, of = of })
			end
		end
	end
	return { floating = floating, hanging = hanging, count = #list }
end

return Seat
