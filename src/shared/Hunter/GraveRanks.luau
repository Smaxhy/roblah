--[[
	WHERE EACH OF THE RAISED STANDS (BitLeveling, ORIGINAL): pure geometry, no services. Nobody stands in
	anybody, nor in their Hunter: server/HunterLive/Risen asks where to go, tests/raised_room_check holds it.

		GraveRanks.field(wides, room?) -> { { side, back } }
		    behind and beside their Hunter, one place for each half width in `wides` (studs). The small ones
		    nearest, the big ones outside and behind. `room` = { left, right, back } is how far the walls are:
		    in a narrow hall they walk in a column. The middle behind you stays free for the camera while
		    there is room.
		GraveRanks.ring(foe, r, at, wide, taken, most?) -> Vector3, radius
		    a place round a foe for one of them: r studs off or a little further, as near to `at` as there is room
		GraveRanks.free(at, wide, taken, ok?) -> Vector3
		    the nearest place to `at` with room for one that wide
		GraveRanks.apart(here, goal, wide, others) -> Vector3
		    the same way, but round whoever stands in it
	taken, others = { { p = Vector3, w = half width } }
]]
local GraveRanks = {}
GraveRanks.GAP = 0.8 -- between two of them
GraveRanks.OWN = 3.4 -- and round their Hunter
GraveRanks.LANE = 2.2 -- the camera's way, to each side of the middle

local V = Vector3.new
local GAP, OWN, LANE = GraveRanks.GAP, GraveRanks.OWN, GraveRanks.LANE

local function clear(x: number, z: number, w: number, taken: { any }, gap: number): boolean
	for _, o in taken do
		local dx, dz, need = o.p.X - x, o.p.Z - z, o.w + w + gap
		if dx * dx + dz * dz < need * need then
			return false
		end
	end
	return true
end

-- angles from straight behind (0) to beside (90) and a little before (115), the best ones first
local ANGLES = { 55, 70, 40, 85, 28, 100, 18, 115, 8 }
function GraveRanks.field(wides: { number }, room: any?): { { number } }
	local left, right = if room then room.left or 99 else 99, if room then room.right or 99 else 99
	local back = if room then room.back or 99 else 99
	local order = {}
	for i in wides do
		table.insert(order, i)
	end
	table.sort(order, function(a, b)
		return if wides[a] == wides[b] then a < b else wides[a] < wides[b]
	end)
	local out: { { number } } = {}
	local taken: { any } = {}
	local deep = 0
	local flip = 1
	for _, i in order do
		local w = wides[i]
		local best, bs = nil, math.huge
		local near = OWN + w
		for ring = 0, 14 do
			local r = near + ring * 1.5
			if r >= bs then
				break
			end
			for n, a in ANGLES do
				local rad = math.rad(a)
				for _, s in { flip, -flip } do
					local x, z = math.sin(rad) * r * s, math.cos(rad) * r
					local score = r + n * 0.5 + (if s == flip then 0 else 0.3)
					if score < bs and x + w <= right and -x + w <= left and z + w * 0.5 <= back and clear(x, z, w, taken, GAP) then
						-- (in the camera's way only when there is nowhere else)
						if z > 0 and math.abs(x) < w + LANE then
							score += 14
						end
						if score < bs then
							best, bs = { x, z }, score
						end
					end
				end
			end
		end
		if not best then
			-- (walls on both sides: in a column, one behind the other)
			local z = math.max(OWN, deep + GAP) + w
			local lo, hi = -math.max(0, left - w), math.max(0, right - w)
			best = { math.clamp(0, math.min(lo, hi), hi), z }
		end
		local b = best :: { number }
		out[i] = b
		deep = math.max(deep, b[2] + w)
		table.insert(taken, { p = V(b[1], 0, b[2]), w = w })
		flip = -flip
	end
	return out
end

function GraveRanks.ring(foe: Vector3, r: number, at: Vector3, wide: number, taken: { any }, most: number?): (Vector3, number)
	local off = V(at.X - foe.X, 0, at.Z - foe.Z)
	local a0 = if off.Magnitude > 0.05 then math.atan2(off.Z, off.X) else 0
	for ring = 0, 6 do
		local R = r + ring * 2.5
		if most and R > most and ring > 0 then
			break
		end
		local step = math.max(0.16, 1.4 / R)
		for k = 0, math.ceil(math.pi / step) do
			for _, s in if k == 0 then { 1 } else { 1, -1 } do
				local a = a0 + k * step * s
				local x, z = foe.X + math.cos(a) * R, foe.Z + math.sin(a) * R
				if clear(x, z, wide, taken, GAP * 0.5) then
					return V(x, at.Y, z), R
				end
			end
		end
	end
	return GraveRanks.free(at, wide, taken), r
end

function GraveRanks.free(at: Vector3, wide: number, taken: { any }, ok: ((Vector3) -> boolean)?): Vector3
	local loose: Vector3? = nil
	for ring = 0, 12 do
		local r = ring * 1.6
		local n = if ring == 0 then 1 else math.min(16, 4 + ring * 2)
		for k = 1, n do
			local a = (k + ring * 0.37) / n * math.pi * 2
			local x, z = at.X + math.cos(a) * r, at.Z + math.sin(a) * r
			if clear(x, z, wide, taken, GAP * 0.5) then
				local p = V(x, at.Y, z)
				if not ok or ok(p) then
					return p
				end
				loose = loose or p
			end
		end
	end
	return loose or at
end

function GraveRanks.apart(here: Vector3, goal: Vector3, wide: number, others: { any }): Vector3
	local on = V(goal.X - here.X, 0, goal.Z - here.Z)
	local far = on.Magnitude
	local push = Vector3.zero
	for _, o in others do
		local off = V(here.X - o.p.X, 0, here.Z - o.p.Z)
		local need = o.w + wide + GAP
		local d = off.Magnitude
		if d < need then
			-- (the smaller one makes way; two on one spot part sideways)
			local way = if d > 0.05 then off / d else V(math.cos(wide * 7), 0, math.sin(wide * 7))
			push += way * (need - d) * (0.6 + 1.2 * o.w / (o.w + wide))
			if far > 1 and off:Dot(on) < 0 then
				-- (it stands right in the way: round it)
				local side = V(-on.Z, 0, on.X) / far
				push += side * (if side:Dot(way) >= 0 then 1 else -1) * (need - d)
			end
		end
	end
	if push.Magnitude < 0.05 then
		return goal
	end
	local step = if far > 0.05 then on / far * math.min(far, 5) else Vector3.zero
	local to = step + (if push.Magnitude > 7 then push.Unit * 7 else push)
	return V(here.X + to.X, goal.Y, here.Z + to.Z)
end
return GraveRanks
