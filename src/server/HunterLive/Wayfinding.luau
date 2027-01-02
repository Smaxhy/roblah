--[[
	FINDING YOUR WAY (BitLeveling, server). From where you step out into the city, a coloured line
	runs along the pavement to each place a Hunter needs, the way a hospital does it: follow your
	colour. At the corners where a line turns, a finger post points down each street with the name
	and the distance.

		Forge          orange    the weaponsmith's stall at the market gate
		Shops          coral     Market Street
		Association    blue      the headquarters' door
		Guild          gold      the nearest guild tower
		Home           green     Garden Court: your home and the guild halls
		Station        teal      the metro, for the taxi and the ferry

	The lines follow the walking graph (Map.waypoints), so they cross where people cross. Thin parts
	nobody can touch, streamed with the streets.

		Wayfinding.build(folder, Map, signText) -> { routes = { [name] = { pos } }, parts, posts }
		Wayfinding.PLACES                       names, colours, marks
]]

local Wayfinding = {}

local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material

Wayfinding.PLACES = {
	{ id = "Forge", mark = "forge", color = C(238, 132, 58) },
	{ id = "Shops", mark = "market_gate", color = C(228, 92, 96) },
	{ id = "Association", mark = "hq_entrance", color = C(70, 142, 236) },
	{ id = "Guild", mark = "guild", color = C(236, 190, 74) },
	{ id = "Home", mark = "home", color = C(92, 190, 116) },
	{ id = "Station", mark = "station", color = C(58, 184, 184) },
}
local DASH, GAP = 5.2, 8.4 -- a dash, and the gap to the next
local LANE = 0.78 -- studs between two colours side by side

local function flat(v: Vector3): Vector3
	return V(v.X, 0, v.Z)
end

-- the shortest walk between two points of the graph
local function path(Map: any, from: number, to: number): { number }?
	local W, L = Map.waypoints, Map.links
	local dist, prev, done = { [from] = 0 }, {}, {}
	-- (a plain heap: a few thousand points)
	local heap = { { 0, from } }
	local function push(e)
		table.insert(heap, e)
		local i = #heap
		while i > 1 do
			local p = i // 2
			if heap[p][1] <= heap[i][1] then
				break
			end
			heap[p], heap[i] = heap[i], heap[p]
			i = p
		end
	end
	local function pop()
		local top = heap[1]
		local last = table.remove(heap)
		if #heap > 0 then
			heap[1] = last
			local i = 1
			while true do
				local c = i * 2
				if c > #heap then
					break
				end
				if c < #heap and heap[c + 1][1] < heap[c][1] then
					c += 1
				end
				if heap[i][1] <= heap[c][1] then
					break
				end
				heap[c], heap[i] = heap[i], heap[c]
				i = c
			end
		end
		return top
	end
	while #heap > 0 do
		local e = pop()
		local a = e[2]
		if a == to then
			break
		end
		if done[a] then
			continue
		end
		done[a] = true
		for _, b in L[a] do
			-- (a turn costs a little: a route with few corners is easier to follow than a shorter zigzag)
			local d = dist[a] + (W[a] - W[b]).Magnitude
			local p = prev[a]
			if p then
				local u, v = flat(W[a] - W[p]), flat(W[b] - W[a])
				if u.Magnitude > 0.1 and v.Magnitude > 0.1 and u.Unit:Dot(v.Unit) < 0.7 then
					d += 26
				end
			end
			if dist[b] == nil or d < dist[b] - 1e-6 then
				dist[b], prev[b] = d, a
				push({ d, b })
			end
		end
	end
	if to ~= from and prev[to] == nil then
		return nil
	end
	local out = { to }
	while out[1] ~= from do
		table.insert(out, 1, prev[out[1]])
	end
	return out
end
Wayfinding.path = path

local function nearest(Map: any, pos: Vector3): number?
	local best, bestD = nil, math.huge
	for i, p in Map.waypoints do
		if math.abs(p.Y - 0.7) < 0.2 and #Map.links[i] > 0 then
			local d = flat(p - pos).Magnitude
			if d < bestD then
				best, bestD = i, d
			end
		end
	end
	return best
end

-- the pavement's height, or the road's: the lines lie on whichever is there
local function groundY(Map: any, p: Vector3): number
	local i, j = Map.cellAt(p)
	local c = Map.blockCenter(i, j)
	local half = Map.BLOCK / 2
	if math.abs(p.X - c.X) <= half and math.abs(p.Z - c.Z) <= half then
		return 0.6
	end
	-- (the river's upper walk and the bridges' pavements)
	if Map.kindOf(i, j) == "river" then
		return 0.6
	end
	-- (between two blocks of one place, or on the market street: paved over)
	for _, g in Map.GROUPS do
		if i >= g.i0 - 1 and i <= g.i1 and j >= g.j0 - 1 and j <= g.j1 then
			local a, b = Map.blockCenter(g.i0, g.j0), Map.blockCenter(g.i1, g.j1)
			if p.X >= a.X - half and p.X <= b.X + half and p.Z >= a.Z - half and p.Z <= b.Z + half then
				return 0.6
			end
		end
	end
	local mk = Map.MARKET
	local z = Map.line(mk.row)
	if math.abs(p.Z - z) < Map.ROAD / 2 and p.X > Map.line(mk.k0) + Map.ROAD / 2 and p.X < Map.line(mk.k1) - Map.ROAD / 2 then
		return 0.6
	end
	return 0
end
Wayfinding.groundY = groundY

function Wayfinding.build(folder: Instance, Map: any, signText: any): any
	local model = Instance.new("Model")
	model.Name = "Wayfinding"
	model.Parent = folder
	local out = { routes = {}, parts = 0, posts = 0, turns = {} }
	local function put(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, into: Instance?): BasePart
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = name, true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material or M.SmoothPlastic
		p.Parent = into or model
		out.parts += 1
		return p
	end
	local start = Map.stops and Map.stops.Association and Map.stops.Association.pos or Map.spawns[1]
	local from = start and nearest(Map, start)
	if not from then
		return out
	end
	-- (the nearest guild tower to where you start)
	local marks = table.clone(Map.marks)
	marks.home = Map.home
	local bestG = math.huge
	for _, g in Map.GUILDS do
		local at = Map.blockCenter(g.i, g.j) + V(0, 0.6, -44)
		if (at - start).Magnitude < bestG then
			bestG = (at - start).Magnitude
			marks.guild = at
		end
	end
	-- (and the nearest station)
	local bestS = math.huge
	for name, at in Map.marks do
		if string.sub(name, 1, 7) == "subway_" and (at - start).Magnitude < bestS then
			bestS = (at - start).Magnitude
			marks.station = at + V(0, 0, -17)
		end
	end
	local posts: { [number]: { any } } = {}
	for k, P in Wayfinding.PLACES do
		local goal = marks[P.mark]
		local to = goal and nearest(Map, goal)
		local way = to and path(Map, from, to)
		if not way then
			continue
		end
		local W = Map.waypoints
		local pts = {}
		for _, i in way do
			table.insert(pts, W[i])
		end
		out.routes[P.id] = pts
		-- how far there is still to go from each corner
		local left = {}
		left[#pts] = (goal - pts[#pts]).Magnitude
		for i = #pts - 1, 1, -1 do
			left[i] = left[i + 1] + (pts[i + 1] - pts[i]).Magnitude
		end
		local offset = (k - (#Wayfinding.PLACES + 1) / 2) * LANE
		local carry = 0
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local d = flat(b - a)
			local len = d.Magnitude
			if len < 0.5 then
				continue
			end
			local dir = d.Unit
			local right = V(-dir.Z, 0, dir.X)
			-- (a little apart from the others, so six colours read as six)
			local s = carry
			while s < len do
				local e = math.min(len, s + DASH)
				local mid = a + dir * ((s + e) / 2) + right * offset
				local y = groundY(Map, mid) + 0.09 + k * 0.004
				if e - s > 1 then
					local yaw = math.atan2(-dir.X, -dir.Z)
					local dash = put("Route " .. P.id, V(0.6, 0.06, e - s), CFrame.new(mid.X, y, mid.Z) * CFrame.Angles(0, yaw, 0), P.color)
					dash:SetAttribute("Route", P.id)
				end
				s += DASH + GAP
			end
			carry = math.max(0, s - len)
			-- a post where the way starts and at every corner it turns
			local turn = i == 1
			if i > 1 then
				local u = flat(pts[i] - pts[i - 1])
				turn = u.Magnitude > 0.1 and u.Unit:Dot(dir) < 0.8
			end
			if turn then
				local id = way[i]
				posts[id] = posts[id] or {}
				table.insert(posts[id], { place = P, dir = dir, left = left[i] })
				table.insert(out.turns, { route = P.id, at = a })
			end
		end
	end
	-- the finger posts: beside the walking line, a blade a colour, each along its street
	for id, list in posts do
		local at = Map.waypoints[id]
		local i, j = Map.cellAt(at)
		local c = Map.blockCenter(i, j)
		-- (toward the block's corner or edge: between the line people walk and the kerb)
		local off = V(math.sign(math.floor((at.X - c.X) / 20 + 0.5)), 0, math.sign(math.floor((at.Z - c.Z) / 20 + 0.5)))
		if off.Magnitude < 0.5 then
			off = V(1, 0, 0)
		end
		local foot = V(at.X, 0.6, at.Z) + off.Unit * 1.9
		local post = Instance.new("Model")
		post.Name = "FingerPost"
		post.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		post.Parent = model
		out.posts += 1
		local tall = 8.6 + #list * 1.5
		put("Post", V(0.42, tall, 0.42), CFrame.new(foot + V(0, tall / 2, 0)), C(38, 46, 58), M.Metal, post)
		put("Foot", V(1.3, 0.4, 1.3), CFrame.new(foot + V(0, 0.2, 0)), C(38, 46, 58), M.Metal, post)
		put("Cap", V(0.7, 0.7, 0.7), CFrame.new(foot + V(0, tall + 0.3, 0)) * CFrame.Angles(0, math.pi / 4, 0), C(226, 196, 128), M.Metal, post)
		for n, e in list do
			local y = tall - 0.4 - (n - 1) * 1.5
			local dir = e.dir
			-- (its X along the street: read from both pavements)
			local x = dir
			local z = x:Cross(V(0, 1, 0))
			local cf = CFrame.fromMatrix(foot + V(0, y, 0) + x * 3.6, x, V(0, 1, 0), z)
			local blade = put("Blade", V(6.6, 1.24, 0.22), cf, C(24, 34, 48), M.SmoothPlastic, post)
			put("Tip", V(0.9, 0.9, 0.2), cf * CFrame.new(3.3, 0, 0) * CFrame.Angles(0, 0, math.pi / 4), e.place.color, M.SmoothPlastic, post)
			put("Band", V(0.7, 1.26, 0.26), cf * CFrame.new(-2.9, 0, 0), e.place.color, M.SmoothPlastic, post)
			local far = math.max(10, math.floor(e.left / 10 + 0.5) * 10)
			local name = string.upper(e.place.id)
			local pale = C(244, 246, 250)
			for face, text in { [Enum.NormalId.Back] = string.format("%s  %dm  →", name, far), [Enum.NormalId.Front] = string.format("←  %s  %dm", name, far) } do
				local label = signText(blade, face, text, pale, C(24, 34, 48), Vector2.new(520, 96))
				-- (between the colour band at one end and the tip at the other)
				label.Position, label.Size = UDim2.fromScale(0.125, 0.09), UDim2.fromScale(0.75, 0.82)
			end
		end
	end
	return out
end

return Wayfinding
