--[[
	THE DROP (server/HunterLive/DungeonBuilder's halls, some of them): a hall whose floor ends in places.

	Two great holes in the floor of a hall, with the way on running between them, or one and then the other, or
	one long one down a side. Their edges burn, posts of light stand at their corners, and past the edge the floor's
	colour stops: rock going down into the dark. The way through the middle is as wide as ever and there is a
	walk round behind each. Whoever falls in is put back where they stood (DungeonFall), a little bruised.

	And they are good for something: an ordinary foe that is knocked over the edge is gone (Thrown lets it go
	over), with everything it would have left you lying at the edge. An elite climbs out again, hurt.

		Drops.choose(plan, info, rank, rand)      which halls of a plan have it (stage.drop = its kind)
		Drops.fit(room)                           room.pits = { { x0, x1, z0, z1 } }, before it is dressed
		Drops.floor(x0, x1, z0, z1, pits)         the slabs a floor is laid in round them
		Drops.build(b, room, S, dark)             what they look like
		Drops.sweep(room, parts) -> n             nothing that lies on a floor lies over one of them
		Drops.over(pits, x, z, by?) -> pit?       is this point over one (pits in the world's own x and z)
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local Drops = {}
Drops.KINDS = { "twins", "turns", "side" }
Drops.CHANCE = 0.75 -- (of a Gate having one: two of its halls at A and S)
Drops.LAYOUTS = { linear = true, branch = true, descent = true, gauntlet = true, loop = true, field = true, hub = true }
Drops.SHAPES = { hall = true, gallery = true, cavern = true, long = true, court = true, pillars = true, alcoves = true, ledge = true }
Drops.EVENTS = { surge = true, ambush = true, rescue = true, hazard = true }
Drops.DEEP = 15
Drops.LANE = 17 -- (studs either side of the middle that are always floor)
Drops.WALK = 25 -- (and the walk behind them)
Drops.CLIMB = 0.16 -- (of an elite's Health: what falling in costs it)
Drops.LINE = "The floor ends here. Knock them over the edge!"

function Drops.choose(out: { any }, layout: string, info: any, rank: number, rand: any): number
	if not Drops.LAYOUTS[layout] or info.first or not (info.kind == nil or info.kind == "raid") then
		return 0
	end
	local always = info.drop == true
	if not always and (info.drop == false or rand() > Drops.CHANCE) then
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
		if x1 - x0 >= 18 and z1 - z0 >= 22 then
			table.insert(out, { x0 = math.min(side * x0, side * x1), x1 = math.max(side * x0, side * x1), z0 = z0, z1 = z1 })
		end
	end
	local first = if (room.index or 1) % 2 == 0 then 1 else -1
	if kind == "twins" then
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

-- this hall's, in the world's own x and z (layout.rooms[i].pits)
function Drops.world(room: any): { any }?
	if not room.pits then
		return nil
	end
	local out = {}
	for _, p in room.pits do
		table.insert(out, { x0 = room.cx + p.x0, x1 = room.cx + p.x1, z0 = room.zNear - p.z1, z1 = room.zNear - p.z0 })
	end
	return out
end

return Drops
