--[[
	THE DROP (server/HunterLive/DungeonBuilder's halls, some of them): a hall whose floor ends in places.

	Two great holes in the floor of a hall, with the way on running between them, or one and then the other, or
	one long one down a side. Their edges burn, posts of light stand at their corners, and past the edge the floor's
	colour stops: rock going down into the dark. The way through the middle is as wide as ever and there is a
	walk round behind each. Whoever falls in is put back where they stood (DungeonFall), a little bruised.

	And they are good for something: an ordinary foe that is knocked over the edge is gone (Thrown lets it go
	over), with everything it would have left you lying at the edge. An elite climbs out again, hurt.

		Drops.may(counts, forced) -> boolean?     for this life: false never, true always, nil left to chance
		Drops.choose(plan, info, rank, rand)      which halls of a plan have it (stage.drop = its kind)
		Drops.fit(room)                           room.pits = { { x0, x1, z0, z1 } }, before it is dressed
		Drops.floor(x0, x1, z0, z1, pits)         the slabs a floor is laid in round them
		Drops.build(b, room, S, dark)             what they look like
		Drops.sweep(room, parts) -> n             nothing that lies on a floor lies over one of them
		Drops.round(pits, from, goal, size?)      where to walk next, round them; Drops.guide(MonsterAI): everybody does
		Drops.stop(pits, from, to)                a straight run, ended short of the first one in its way
		Drops.mayRun(pits, way, from, at)         may a pack begin that attack of its own there (PackWays run straight)
		Drops.over(pits, x, z, by?) -> pit?       is this point over one (pits in the world's own x and z)
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local Drops = {}
Drops.KINDS = { "twins", "turns", "side" }
-- (and "scales": from wall to wall, for a story's hall whose way over it is its own: server/HunterLive/Measure/Halls)
Drops.CHANCE = 0.4 -- (of a Gate laid out so that it could have one: one raid Gate in four. Two of its halls at A and S)
Drops.LEAST = 2 -- (never at E-rank)
Drops.YOUNG = 10 -- (nor in a life that hasn't cleared this many Gates)
Drops.LAYOUTS = { linear = true, branch = true, descent = true, gauntlet = true, loop = true, field = true, hub = true }
Drops.SHAPES = { hall = true, gallery = true, cavern = true, long = true, court = true, pillars = true, alcoves = true, ledge = true }
Drops.EVENTS = { surge = true, ambush = true, rescue = true, hazard = true }
Drops.DEEP = 15
Drops.SPAN = 62 -- (how far across the "scales" one is)
Drops.LANE = 17 -- (studs either side of the middle that are always floor)
Drops.WALK = 25 -- (and the walk behind them)
Drops.CLIMB = 0.16 -- (of a strong one's Health: what falling in costs it)
Drops.OVER = 2 -- (a foe this many ranks above whoever threw it is a strong one to them: it climbs out again)
Drops.AGAIN = 6 -- (seconds before falling in costs the same strong one anything again)
Drops.LINE = "The floor ends here. Knock them over the edge!"

-- counts: HW.state(life).counts (raids: the Gates this life has cleared); forced: the mod menu's or a test's
function Drops.may(counts: any, forced: boolean?): boolean?
	if forced ~= nil then
		return forced
	end
	return if (type(counts) == "table" and tonumber(counts.raids) or 0) < Drops.YOUNG then false else nil
end

function Drops.choose(out: { any }, layout: string, info: any, rank: number, rand: any): number
	if not Drops.LAYOUTS[layout] or info.first or not (info.kind == nil or info.kind == "raid") then
		return 0
	end
	local always = info.drop == true
	if not always and (info.drop == false or rank < Drops.LEAST or rand() > Drops.CHANCE) then
		return 0
	end
	local list = {}
	for p, st in out do
		local after = out[p + 1]
		if st.kind == "halls" and not st.mid and not st.branch and not st.maze and not st.cell and (st.event == nil or Drops.EVENTS[st.event])
			and (st.shape == nil or Drops.SHAPES[st.shape]) and not (type(st.hub) == "table" and not st.hub.j) and after then
			table.insert(list, p)
		end
	end
	local n = 0
	local turn = math.floor(rand() * 3)
	while #list > 0 and n < (if rank >= 5 then 2 else 1) do
		-- (the first hall only when no other will do)
		local from = if #list > 1 and list[1] == 1 then 2 else 1
		local p = table.remove(list, from + math.floor(rand() * (#list - from + 1)) % (#list - from + 1))
		out[p].drop = Drops.KINDS[(turn + n) % 3 + 1]
		n += 1
	end
	return n
end

-- where they lie in this hall (nil: it has no room for them)
function Drops.fit(room: any)
	local kind = room.drop
	local W, D = room.W, room.D
	if not kind or room.kind ~= "halls" or room.wide or room.islands or room.annex or room.landing or room.hole or room.midSpot or room.grove or W < 124 or D < 124 then
		return
	end
	local g = room.gaps or {}
	local out = {}
	local function pit(side: number, z0: number, z1: number, w: number?)
		if #(g[if side < 0 then "left" else "right"] or {}) > 0 then
			-- (a way through that wall: the floor before it stays)
			for _, off in g[if side < 0 then "left" else "right"] do
				if off > z0 - 16 and off < z1 + 16 then
					if off - 18 - z0 > z1 - off - 18 then
						z1 = off - 18
					else
						z0 = off + 18
					end
				end
			end
		end
		local x0 = Drops.LANE
		local x1 = math.min(W / 2 - Drops.WALK, x0 + (w or 48))
		z0, z1 = math.max(z0, if room.index == 1 then 64 else 40), math.min(z1, D - 40)
		-- (a way in or out that isn't in the middle of its wall: nobody has to walk round a hole to get to it)
		for key, zEnd in { near = 0, far = D } do
			for _, off in g[key] or {} do
				if off * side > x0 - 12 then
					-- (it ends short of where the straight way there comes over to its side)
					local t = math.max(0, x0 - 12) / (off * side)
					if key == "far" then
						z1 = math.min(z1, D / 2 + (zEnd - D / 2) * t - 10)
					else
						z0 = math.max(z0, D / 2 + (zEnd - D / 2) * t + 10)
					end
				end
			end
		end
		if x1 - x0 >= 18 and z1 - z0 >= 22 then
			table.insert(out, { x0 = math.min(side * x0, side * x1), x1 = math.max(side * x0, side * x1), z0 = z0, z1 = z1 })
		end
	end
	local first = if (room.index or 1) % 2 == 0 then 1 else -1
	if kind == "scales" then
		table.insert(out, { x0 = -W / 2, x1 = W / 2, z0 = math.floor(D * 0.36), z1 = math.floor(D * 0.36) + Drops.SPAN, whole = true })
	elseif kind == "twins" then
		pit(-1, D * 0.3, D * 0.7)
		pit(1, D * 0.3, D * 0.7)
	elseif kind == "turns" then
		pit(first, D * 0.2, D * 0.47)
		pit(-first, D * 0.53, D * 0.8)
	else
		pit(first, D * 0.22, D * 0.78, 62)
	end
	if #out > 0 then
		room.pits = out
		room.cuts = false -- (no walls and side rooms stood in it as well)
	end
end

-- the floor between x0 and x1, z0 and z1, in slabs round the pits
function Drops.floor(x0: number, x1: number, z0: number, z1: number, pits: { any }?): { { number } }
	if not pits or #pits == 0 then
		return { { x0, x1, z0, z1 } }
	end
	local cuts = { z0, z1 }
	for _, p in pits do
		table.insert(cuts, p.z0)
		table.insert(cuts, p.z1)
	end
	table.sort(cuts)
	local out = {}
	for i = 1, #cuts - 1 do
		local a, c = cuts[i], cuts[i + 1]
		if c - a < 0.05 then
			continue
		end
		local mid = (a + c) / 2
		local over = {}
		for _, p in pits do
			if p.z0 < mid and p.z1 > mid then
				table.insert(over, p)
			end
		end
		table.sort(over, function(p, q)
			return p.x0 < q.x0
		end)
		local at = x0
		for _, p in over do
			table.insert(out, { at, p.x0, a, c })
			at = p.x1
		end
		table.insert(out, { at, x1, a, c })
	end
	return out
end

function Drops.over(pits: { any }?, x: number, z: number, by: number?): any?
	local m = by or 0
	for _, p in pits or {} do
		if x > p.x0 - m and x < p.x1 + m and z > p.z0 - m and z < p.z1 + m then
			return p
		end
	end
	return nil
end

function Drops.build(b: any, room: any, S: any)
	if not room.pits then
		return
	end
	local deep = Drops.DEEP
	local rock, mat = S.wall[1], S.wall[2]
	local low = rock:Lerp(rgb(6, 7, 12), 0.45)
	local edge = b:rimColor(S)
	local light = S.light:Lerp(rgb(255, 255, 255), 0.12)
	local function deco(size: Vector3, cf: CFrame, c: Color3, m: Enum.Material, name: string, clear: number?): any
		return b:deco(size, cf, c, m, { name = name, role = false, transparency = clear, shadow = false })
	end
	for _, p in room.pits do
		local w, d = p.x1 - p.x0, p.z1 - p.z0
		local cx, cz = (p.x0 + p.x1) / 2, (p.z0 + p.z1) / 2
		-- (going down: its own four walls, a line of light part of the way)
		for s = -1, 1, 2 do
			deco(V3(0.8, deep, d), room:cf(cx + s * (w / 2 - 0.4), -deep / 2 - 0.3, cz), low, mat, "PitWall")
			deco(V3(w, deep, 0.8), room:cf(cx, -deep / 2 - 0.3, cz + s * (d / 2 - 0.4)), low, mat, "PitWall")
			-- the edge: a kerb of pale stone, and a line of light along it
			deco(V3(1.8, 0.3, d + 3.6), room:cf(cx + s * (w / 2 + 0.9), 0.12, cz), edge, M.Slate, "PitKerb"):SetAttribute("Rim", true)
			deco(V3(w, 0.3, 1.8), room:cf(cx, 0.12, cz + s * (d / 2 + 0.9)), edge, M.Slate, "PitKerb"):SetAttribute("Rim", true)
			deco(V3(0.55, 0.5, d + 1), room:cf(cx + s * (w / 2 + 0.2), 0.16, cz), light, M.Neon, "PitLine")
			deco(V3(w + 1, 0.5, 0.55), room:cf(cx, 0.16, cz + s * (d / 2 + 0.2)), light, M.Neon, "PitLine")
			for k = -1, 1, 2 do
				local foot = room:cf(cx + s * (w / 2 + 1.6), 0, cz + k * (d / 2 + 1.6))
				b:deco(V3(1.5, 4.4, 1.5), foot * CFrame.new(0, 2.2, 0), edge, M.Slate, { name = "PitPost", role = "bar_post" })
				deco(V3(1.2, 1.5, 1.2), foot * CFrame.new(0, 5, 0), light, M.Neon, "PitLamp")
			end
		end
		b:depth(room, cx, cz, w - 1, d - 1, S)
		if not S.water then
			-- (a glow from far down, and rock that sticks out of its walls: a place, not a black square)
			deco(V3(w - 2, 0.3, d - 2), room:cf(cx, -deep + 0.5, cz), S.light:Lerp(rgb(4, 6, 12), 0.62), M.Neon, "PitGlow", 0.25)
			for k = -1, 1 do
				local s = if k == 0 then 1 else -1
				local h = 4 + (k + 1) * 1.6
				b:deco(V3(7 + k, h, 8 - k), room:cf(cx + s * (w / 2 - 3), -5.5 - (k + 1) * 2.4, cz + k * d * 0.3) * CFrame.Angles(0.2 * k, k * 0.9 + 0.4, s * 0.25), low:Lerp(rock, 0.4), mat, { name = "PitRock", role = "rock_mass" })
			end
		end
		-- (for whoever lays the hall out: nothing stands here, and what walks goes round)
		local mark = deco(V3(w, 0.2, d), room:cf(cx, -1.2, cz), rgb(0, 0, 0), M.SmoothPlastic, "Pit", 1)
		mark:SetAttribute("Pit", true)
		table.insert(room.blocks, { cf = room:cf(cx, 4, cz), half = V3(w / 2, 4, d / 2), part = mark, pit = true })
	end
end

local OWN = { PitWall = true, PitKerb = true, PitLine = true, PitPost = true, PitLamp = true, Pit = true, PitGlow = true, PitRock = true, Depth = true }
function Drops.sweep(room: any, parts: { any }): number
	if not room.pits then
		return 0
	end
	local n = 0
	for _, p in parts do
		if p:IsA("BasePart") and not p.CanCollide and not OWN[p.Name] then
			local q = p.CFrame.Position
			local y = q.Y - room.floorY
			if y > -14 and y < 1.6 then
				local ax, ay = p.CFrame.RightVector, p.CFrame.UpVector
				local az = p.CFrame.LookVector
				local s = p.Size / 2
				local hx = math.abs(ax.X) * s.X + math.abs(ay.X) * s.Y + math.abs(az.X) * s.Z
				local hz = math.abs(ax.Z) * s.X + math.abs(ay.Z) * s.Y + math.abs(az.Z) * s.Z
				local x, z = q.X - room.cx, room.zNear - q.Z
				for _, pit in room.pits do
					if x + hx > pit.x0 + 1 and x - hx < pit.x1 - 1 and z + hz > pit.z0 + 1 and z - hz < pit.z1 - 1 then
						p:Destroy()
						n += 1
						break
					end
				end
			end
		end
	end
	return n
end

-- ── ROUND IT ── where to walk next from `from` to `goal` without going over the edge: the goal itself when nothing is in
-- the way, else the corner the shortest way round goes by. (Circles down the middle of a long hole didn't do: who
-- came at it end on walked straight in.)
local function crosses(p: any, a: Vector3, c: Vector3, by: number): boolean
	local x0, x1, z0, z1 = p.x0 - by, p.x1 + by, p.z0 - by, p.z1 + by
	local ax, az = a.X, a.Z
	local dx, dz = c.X - ax, c.Z - az
	local t0, t1 = 0, 1
	if math.abs(dx) < 1e-6 then
		if ax <= x0 or ax >= x1 then
			return false
		end
	else
		local u, v = (x0 - ax) / dx, (x1 - ax) / dx
		t0, t1 = math.max(t0, math.min(u, v)), math.min(t1, math.max(u, v))
	end
	if math.abs(dz) < 1e-6 then
		if az <= z0 or az >= z1 then
			return false
		end
	else
		local u, v = (z0 - az) / dz, (z1 - az) / dz
		t0, t1 = math.max(t0, math.min(u, v)), math.min(t1, math.max(u, v))
	end
	return t1 - t0 > 1e-4
end
-- (a point that is over one, or on its very edge: the nearest ground beside it)
local function beside(pits: { any }, q: Vector3, by: number): Vector3
	for _, p in pits do
		if q.X > p.x0 - by and q.X < p.x1 + by and q.Z > p.z0 - by and q.Z < p.z1 + by then
			local l, r, n, f = q.X - (p.x0 - by), (p.x1 + by) - q.X, q.Z - (p.z0 - by), (p.z1 + by) - q.Z
			local least = math.min(l, r, n, f) + 0.1
			return if least > l then V3(q.X - least, q.Y, q.Z) elseif least > r then V3(q.X + least, q.Y, q.Z) elseif least > n then V3(q.X, q.Y, q.Z - least) else V3(q.X, q.Y, q.Z + least)
		end
	end
	return q
end
Drops.EDGE = 0.8 -- (this near an edge is as near as anybody walks)
function Drops.round(pits: { any }, from: Vector3, goal: Vector3, size: number?): Vector3
	local E = Drops.EDGE
	-- (one from wall to wall: nobody walks round it. As near as this side of it goes)
	for _, p in pits do
		if p.whole then
			local near = from.Z > (p.z0 + p.z1) / 2
			goal = V3(goal.X, goal.Y, if near then math.max(goal.Z, p.z1 + E + 0.2) else math.min(goal.Z, p.z0 - E - 0.2))
		end
	end
	local to = beside(pits, goal, E)
	local at = beside(pits, from, E)
	if at ~= from then
		return at -- (on the edge itself: a step back first)
	end
	local function free(a: Vector3, c: Vector3): boolean
		for _, p in pits do
			if crosses(p, a, c, E - 0.05) then
				return false
			end
		end
		return true
	end
	if free(from, to) then
		return to
	end
	local by = 2.6 + (size or 1)
	local spots = { from, to }
	for _, p in pits do
		for _, x in { p.x0 - by, p.x1 + by } do
			for _, z in { p.z0 - by, p.z1 + by } do
				table.insert(spots, V3(x, from.Y, z))
			end
		end
	end
	-- (the shortest way over the corners: ten points at the most)
	local n = #spots
	local far, by_, done = table.create(n, math.huge), {}, {}
	far[1] = 0
	for _ = 1, n do
		local k = nil
		for i = 1, n do
			if not done[i] and far[i] < math.huge and (k == nil or far[i] < far[k]) then
				k = i
			end
		end
		if not k or k == 2 then
			break
		end
		done[k] = true
		for i = 2, n do
			if not done[i] then
				local d = far[k] + V3(spots[i].X - spots[k].X, 0, spots[i].Z - spots[k].Z).Magnitude
				if d < far[i] and free(spots[k], spots[i]) then
					far[i], by_[i] = d, k
				end
			end
		end
	end
	if far[2] == math.huge then
		return to
	end
	local i = 2
	while by_[i] and by_[i] ~= 1 do
		i = by_[i]
	end
	return spots[i]
end
-- everybody who walks by MonsterAI.steer (foes, and the party's own: AllyMind) goes round them, and then round
-- whatever stands in the hall, a hole's own circles left out
function Drops.stop(pits: { any }, from: Vector3, to: Vector3): Vector3
	local E = Drops.EDGE
	local at = beside(pits, from, E)
	if at ~= from then
		return at
	end
	for _, p in pits do
		-- (halving it: a run is forty studs at the most, and only in a hall like this)
		if crosses(p, from, to, E - 0.05) then
			local a, b = 0, 1
			for _ = 1, 7 do
				local mid = (a + b) / 2
				if crosses(p, from, from + (to - from) * mid, E - 0.05) then
					b = mid
				else
					a = mid
				end
			end
			to = from + (to - from) * a
		end
	end
	return to
end
-- what several of a pack do together runs in straight lines (server/HunterLive/PackWays2): the line between two of them and
-- the row that charges need room before and behind you, a hopper the way to you, a volley the ground its rings lie on
Drops.RUN = { chain = { 15, 14, 11 }, rank = { 15, 15, 11 }, volley = { 1, 1, 10 }, hop = { 0, 0, 0 }, swarm = { 0, 0, 0 } }
function Drops.mayRun(pits: { any }, way: string?, from: Vector3, at: Vector3): boolean
	local R = way and Drops.RUN[way]
	if not R then
		return true
	end
	local away = V3(from.X - at.X, 0, from.Z - at.Z)
	away = if away.Magnitude > 0.5 then away.Unit else V3(0, 0, 1)
	local side = V3(-away.Z, 0, away.X)
	for _, p in pits do
		if crosses(p, from, at, 1.5) then
			return false
		end
		for k = -2, 2 do
			local off = side * (R[3] * k / 2)
			if R[3] > 0 and crosses(p, at + away * R[1] + off, at - away * R[2] + off, 1.5) then
				return false
			end
		end
	end
	return true
end
function Drops.guide(AI: any, ctx: any?)
	if AI.roundPits then
		return
	end
	AI.roundPits = true
	-- (nobody who runs in a straight line runs over the edge of one)
	if ctx and ctx.move then
		local move = ctx.move
		ctx.move = function(m: any, to: Vector3)
			local r = m.pits and m.model and m.model.PrimaryPart
			move(m, if r then Drops.stop(m.pits, r.CFrame.Position, to) else to)
		end
	end
	local Pack = AI.Pack
	if Pack and Pack.way then
		local way = Pack.way
		Pack.way = function(m: any, kind: any, target: any, pos: Vector3, dist: number, now: number, c: any): any
			local r = m.pits and m.model.PrimaryPart
			if not r then
				return way(m, kind, target, pos, dist, now, c)
			end
			-- (too far off for it, and no archer sees you: that is all a pack has to know)
			local pits = m.pits
			local v = m.pitView
			if not v or v.c ~= c then
				local nav = c.navigation
				v = { c = c, ctx = setmetatable({
					navigation = setmetatable({ visible = function(a: Vector3, b: Vector3): boolean
						return Drops.mayRun(pits, "volley", a, b) and (nav == nil or nav.visible(a, b))
					end }, { __index = nav }),
				}, { __index = c }) }
				m.pitView = v
			end
			return way(m, kind, target, pos, if Drops.mayRun(pits, Pack.wayOf(m), r.CFrame.Position, pos) then dist else math.huge, now, v.ctx)
		end
	end
	local steer = AI.steer
	local solids = setmetatable({}, { __mode = "k" }) :: any
	AI.steer = function(m: any, from: Vector3, goal: Vector3): Vector3
		if not m.pits or #m.pits == 0 then
			return steer(m, from, goal)
		end
		local next_ = Drops.round(m.pits, from, goal, m.def and m.def.size)
		local all = m.obstacles
		if not all then
			return steer(m, from, next_)
		end
		local kept = solids[all]
		if not kept or kept.n ~= #all then
			kept = { n = #all, list = {} }
			for _, o in all do
				if not o.pit then
					table.insert(kept.list, o)
				end
			end
			solids[all] = kept
		end
		m.obstacles = kept.list
		local ok, to = pcall(steer, m, from, next_)
		m.obstacles = all
		-- (what stands in the way beside a hole isn't gone round over the hole)
		return if ok then Drops.round(m.pits, from, to, m.def and m.def.size) else next_
	end
end

-- this hall's, in the world's own x and z (layout.rooms[i].pits)
function Drops.world(room: any): { any }?
	if not room.pits then
		return nil
	end
	local out = {}
	for _, p in room.pits do
		table.insert(out, { x0 = room.cx + p.x0, x1 = room.cx + p.x1, z0 = room.zNear - p.z1, z1 = room.zNear - p.z0, whole = p.whole })
	end
	return out
end

return Drops
