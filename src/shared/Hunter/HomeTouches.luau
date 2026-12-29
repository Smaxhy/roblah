--[[
	HOW A HOME IS DONE UP (BitLeveling, shared): what fills it between the furniture of its floor plan
	(Hunter/HomePlans), in three steps a player buys (Games/BitLeveling/Property.FINISH), and the
	colours they pick for the whole house. All of it shows the moment it is bought.

		1  lived in    pictures, little tables with a lamp, vases, a carpet in every bare room
		2  well kept   panelling along the walls, a moulding under the ceiling, shelves, wall lamps
		3  splendid    beams, chandeliers, statues, long banners in the house's colours

		HomeTouches.LOOKS                                { { id, name, style }, ... }   the first: the home's own
		HomeTouches.style(home's own style, look id)     -> style      (Hunter/HomeThings.STYLE's fields)
		HomeTouches.things(plan, things, finish)         -> more things for the same plan, each in a free
		                                                    place: never in a doorway, on a stair, before a
		                                                    window or in anyone's way (tests/home_plans_check)
		HomeTouches.trim(b, plan, style, finish, rooms)  the panelling, mouldings, beams and carpets
		HomeTouches.lamp(b, x, top, z, style, finish, tall) -> the lit part
]]

local RoomShell: any = require(script.Parent:WaitForChild("RoomShell"))
local HomeThings: any = require(script.Parent:WaitForChild("HomeThings"))

local HomeTouches = {}
local C, M = Color3.fromRGB, Enum.Material
local LEAF = C(82, 130, 78)

HomeTouches.LOOKS = {
	{ id = "own", name = "As it came" },
	{ id = "birch", name = "White birch", style = { wood = C(214, 188, 150), dark = C(148, 122, 96), cloth = C(128, 156, 172), accent = C(226, 164, 92), metal = C(166, 172, 180), top = C(244, 242, 236), wall = C(228, 226, 218), floor = C(206, 178, 140) } },
	{ id = "oak", name = "Warm oak", style = { wood = C(176, 126, 80), dark = C(92, 62, 44), cloth = C(158, 74, 58), accent = C(228, 176, 88), metal = C(178, 146, 92), top = C(236, 226, 206), wall = C(222, 196, 160), floor = C(158, 108, 68) } },
	{ id = "forest", name = "Forest", style = { wood = C(134, 96, 64), dark = C(58, 50, 42), cloth = C(172, 140, 78), accent = C(214, 184, 112), metal = C(168, 146, 96), top = C(232, 228, 212), wall = C(104, 134, 108), floor = C(132, 94, 62) } },
	{ id = "river", name = "River blue", style = { wood = C(168, 132, 98), dark = C(56, 66, 84), cloth = C(58, 96, 140), accent = C(236, 184, 104), metal = C(150, 158, 170), top = C(240, 242, 244), wall = C(142, 176, 198), floor = C(170, 138, 104) } },
	{ id = "rose", name = "Rose garden", style = { wood = C(188, 142, 118), dark = C(112, 72, 72), cloth = C(180, 92, 108), accent = C(238, 196, 150), metal = C(196, 160, 116), top = C(246, 236, 230), wall = C(226, 184, 180), floor = C(178, 132, 104) } },
	{ id = "night", name = "Night city", style = { wood = C(88, 76, 74), dark = C(38, 38, 48), cloth = C(92, 74, 140), accent = C(232, 188, 104), metal = C(206, 174, 108), top = C(206, 204, 212), wall = C(74, 80, 106), floor = C(84, 74, 74) } },
	{ id = "dojo", name = "Old dojo", style = { wood = C(120, 80, 52), dark = C(44, 36, 34), cloth = C(156, 48, 44), accent = C(222, 198, 146), metal = C(92, 92, 98), top = C(234, 226, 206), wall = C(232, 220, 194), floor = C(192, 170, 122) } },
}
HomeTouches.BY_ID = {}
for _, l in HomeTouches.LOOKS do
	HomeTouches.BY_ID[l.id] = l
end
function HomeTouches.style(own: any, look: any): any
	local l = if type(look) == "string" then HomeTouches.BY_ID[look] else nil
	return l and l.style or own
end

-- ── the pieces that go in the gaps ──────────────────────────────────────────
-- kind, from which step, how many (one for every so many studs of wall), only in rooms this big,
-- and never more than so many in one room (a great hall is not a shop)
local PIECES = {
	{ "tapestry", 3, 80, 12, 3 }, { "bust", 3, 90, 12, 2 }, { "bigshelf", 2, 90, 9, 1 }, { "sidetable", 1, 58, 9, 1 }, { "vase", 1, 62, 9, 1 }, { "art", 1, 34, 6, 3 }, { "walllamp", 2, 40, 6, 4 },
}
local HANGS = { art = true, tapestry = true, walllamp = true, bigshelf = true }

local function boxOf(cf: CFrame, w: number, d: number): { number }
	local a, b = cf * Vector3.new(-w / 2, 0, 0), cf * Vector3.new(w / 2, 0, -d)
	return { math.min(a.X, b.X), math.max(a.X, b.X), math.min(a.Z, b.Z), math.max(a.Z, b.Z) }
end

local made: { [any]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any
function HomeTouches.things(plan: any, list: { any }, finish: number?): { any }
	local n = math.clamp(math.floor(tonumber(finish) or 0), 0, 3)
	if n == 0 then
		return {}
	end
	-- (the same home, the same rooms: the same places. Worked out once)
	local sign = #list .. ":" .. n
	for _, t in list do
		if t.need or t.before then
			sign ..= t.kind
		end
	end
	made[plan] = made[plan] or {}
	if made[plan][sign] then
		return made[plan][sign]
	end
	-- everything that has to stay free, by floor
	local taken: { any } = {}
	local by: { [string]: any } = {}
	for _, r in plan.rooms do
		by[r.id] = r
	end
	local function keep(y: number, b: { number })
		table.insert(taken, { b[1], b[2], b[3], b[4], y = y })
	end
	for _, t in list do
		local s = HomeThings.SIZE[t.kind]
		if not s.flat then
			local r = by[t.room]
			keep(r.y or 0, boxOf(t.cf, s.w, s.d))
		end
	end
	for _, st in plan.stairs or {} do
		local z0, z1 = math.min(st.from, st.to), math.max(st.from, st.to)
		keep(st.y0, { st.x0 - 0.6, st.x1 + 0.6, z0 - 4.4, z1 + 4.4 })
		keep(st.y1, { st.x0 - 0.6, st.x1 + 0.6, z0 - 4.4, z1 + 4.4 })
	end
	for _, h in plan.holes do
		local mid, half = (h.from + h.to) / 2, (h.to - h.from) / 2
		local deep = if h.kind == "window" or h.kind == "glass" or h.kind == "rail" or h.kind == "gate" then 1.6 else 3.2
		-- (curtains hang a little past their window)
		local wide = half + (if h.kind == "window" then 1.8 else 0.4)
		keep(h.y or 0, if h.axis == "x" then { mid - wide, mid + wide, h.line - deep, h.line + deep } else { h.line - deep, h.line + deep, mid - wide, mid + wide })
	end
	local function person(p: any, half: number)
		local r = by[p[1]]
		local x, z = (r.x0 + r.x1) / 2 + p[2], (r.z0 + r.z1) / 2 + p[3]
		keep(r.y or 0, { x - half, x + half, z - half, z + half })
	end
	person(plan.spawn, 2.4)
	person(plan.trouble, 2.6)
	for _, group in { plan.family, plan.wait } do
		for _, p in group do
			person(p, 1.4)
		end
	end
	-- (plain numbers from here on: this runs on the server the moment somebody comes home)
	local walls = RoomShell.walls(plan)
	local T = RoomShell.T
	local out: { any } = {}
	for _, r in plan.rooms do
		if r.out then
			continue
		end
		local y, w, d = r.y or 0, r.x1 - r.x0, r.z1 - r.z0
		local mx, mz = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2
		local wet = r.id == "bath" or r.id == "garage" or r.id == "bay" or r.id == "work" or r.id == "training"
		local here: { any } = {}
		for _, o in taken do
			if o.y == y and o[1] < r.x1 + 1 and o[2] > r.x0 - 1 and o[3] < r.z1 + 1 and o[4] > r.z0 - 1 then
				table.insert(here, o)
			end
		end
		-- its four sides: along which axis, from the middle, how long, where the wall's inner face is
		-- and which way the room lies
		local sides = {
			{ "N", "x", r.z0, w, r.z0 + T / 2, 1 }, { "S", "x", r.z1, w, r.z1 - T / 2, -1 },
			{ "W", "z", r.x0, d, r.x0 + T / 2, 1 }, { "E", "z", r.x1, d, r.x1 - T / 2, -1 },
		}
		local whole: { [string]: { any } } = {}
		-- (the stretches of a side's wall that are whole from the floor up to `high`)
		local function stretches(side: any, high: number): { any }
			local key = side[1] .. high
			if not whole[key] then
				local got = {}
				for _, wall in walls do
					if wall.axis == side[2] and wall.line == side[3] then
						for _, sp in wall.spans do
							if sp[1] <= y + 0.1 and sp[2] >= y + high then
								table.insert(got, { wall.a, wall.b })
							end
						end
					end
				end
				whole[key] = got
			end
			return whole[key]
		end
		for _, p in PIECES do
			local kind, from, every, room = p[1], p[2], p[3], p[4]
			local s = HomeThings.SIZE[kind]
			if n < from or math.min(w, d) < room or s.h > (r.h or 12) or (wet and not HANGS[kind]) then
				continue
			end
			-- (what stands on the floor also needs room before it)
			local deep = if HANGS[kind] then s.d + 0.3 else s.d + (if math.min(w, d) < 24 then 1.9 else 2.6)
			for _ = 1, math.clamp(math.floor((w + d) * 2 / every + 0.4), 1, p[5]) do
				local best, side_, along_, box_ = 0.1, nil, 0, nil
				for _, side in sides do
					local long = side[2] == "x"
					local mid = if long then mx else mz
					local face, way = side[5], side[6]
					local lo, hi = math.min(face, face + way * deep), math.max(face, face + way * deep)
					local blo, bhi = math.min(face, face + way * s.d), math.max(face, face + way * s.d)
					local whole_ = stretches(side, math.min(s.h, 8))
					if #whole_ == 0 then
						continue
					end
					local block = {}
					for _, o in here do
						if (if long then o[3] else o[1]) < hi - 0.05 and (if long then o[4] else o[2]) > lo + 0.05 then
							table.insert(block, if long then { o[1], o[2] } else { o[3], o[4] })
						end
					end
					local reach = side[4] / 2 - s.w / 2 - 0.7
					local step = if reach > 9 then 1 else 0.5
					for i = 0, math.floor(math.max(0, reach) / step) * 2 do
						-- (from the middle of the wall outwards)
						local along = (if i % 2 == 0 then 1 else -1) * math.ceil(i / 2) * step
						if math.abs(along) > reach then
							continue
						end
						local a0, a1 = mid + along - s.w / 2, mid + along + s.w / 2
						local free = true
						for _, q in block do
							if a0 < q[2] - 0.05 and a1 > q[1] + 0.05 then
								free = false
								break
							end
						end
						if not free then
							continue
						end
						local held = 0
						for _, q in whole_ do
							held += math.max(0, math.min(q[2], a1) - math.max(q[1], a0))
						end
						if held < s.w - 0.05 then
							continue
						end
						-- (well apart from everything, and rather in the middle of its wall)
						local near = 99
						for _, o in here do
							local u0, u1, v0, v1 = o[1], o[2], o[3], o[4]
							if not long then
								u0, u1, v0, v1 = v0, v1, u0, u1
							end
							near = math.min(near, math.max(u0 - a1, a0 - u1, 0) + math.max(v0 - bhi, blo - v1, 0))
						end
						local score = math.min(near, 5) - math.abs(along) * 0.03
						if score > best then
							best, side_, along_ = score, side[1], along
							box_ = if long then { a0, a1, blo, bhi } else { blo, bhi, a0, a1 }
						end
					end
				end
				if not side_ then
					break
				end
				table.insert(here, box_)
				table.insert(out, { kind = kind, room = r.id, side = side_, along = along_, cf = RoomShell.place(r, side_, along_), k = #out % 4 + 1 })
			end
		end
	end
	made[plan][sign] = out
	return out
end

-- ── what runs along the walls and over the floor ────────────────────────────
local BARE = { rug = true, mat = true, ringrune = true, circle = true, path = true, dining = true, island = true, ride = true, pool = true }
function HomeTouches.trim(b: any, plan: any, P: any, finish: number?, things: { any })
	local n = math.clamp(math.floor(tonumber(finish) or 0), 0, 3)
	if n == 0 then
		return
	end
	local T = RoomShell.T
	local full = {}
	for _, t in things do
		if BARE[t.kind] then
			full[t.room] = true
		end
	end
	local area = 0
	for _, r in plan.rooms do
		area += if r.out then 0 else (r.x1 - r.x0) * (r.z1 - r.z0)
	end
	local small = area < 2000 -- (a room or two: its walls are full already, so the first step hangs from above)
	for _, r in plan.rooms do
		if r.out then
			continue
		end
		local y, h, w, d = r.y or 0, r.h or 12, r.x1 - r.x0, r.z1 - r.z0
		local mx, mz = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2
		-- plants that hang in the corners, and in a small home a string of warm lights round the room
		local climbs = false
		for _, st in plan.stairs or {} do
			if st.x0 < r.x1 and st.x1 > r.x0 and math.min(st.from, st.to) < r.z1 and math.max(st.from, st.to) > r.z0 then
				climbs = true
			end
		end
		if not climbs and h >= 10 and math.min(w, d) >= 9 then
			local corners: { { number } } = if small then { { -1, -1 }, { 1, -1 }, { 1, 1 } } else { { -1, -1 } }
			for _, q in corners do
				local x, z, py = mx + q[1] * (w / 2 - 1.7), mz + q[2] * (d / 2 - 1.7), y + h - 2.6
				b("PlantCord", x, y + h - 1.1, z, 0.1, 2.2, 0.1, P.dark, M.Fabric)
				b("PlantPot", x, py + 0.2, z, 1, 0.9, 1, P.accent, M.Slate)
				b("PlantHang", x, py + 0.5, z, 1.7, 0.7, 1.7, LEAF, M.Grass, false, CFrame.Angles(0, math.rad(45), 0))
				b("PlantTrail", x + q[1] * 0.45, py - 0.5, z + q[2] * 0.2, 0.5, 1.9, 0.5, LEAF, M.Grass)
				b("PlantTrail", x - q[1] * 0.35, py - 0.2, z - q[2] * 0.45, 0.45, 1.3, 0.45, LEAF, M.Grass)
			end
		end
		if small and h >= 9 then
			for _, s in { -1, 1 } do
				local wide = w >= d
				local long = (if wide then w else d) - T
				local off = s * ((if wide then d else w) / 2 - T / 2 - 0.07)
				local cy = y + h - 1.25
				b("LightCord", if wide then mx else mx + off, cy, if wide then mz + off else mz, if wide then long else 0.1, 0.1, if wide then 0.1 else long, P.dark, M.Fabric)
				local count = math.floor(long / 2.6)
				for k = 1, count do
					local along = -long / 2 + long * (k - 0.5) / count
					local drop = if k % 2 == 0 then 0.2 else 0.32
					b("LightBulb", if wide then mx + along else mx + off - s * 0.1, cy - drop, if wide then mz + off - s * 0.1 else mz + along, 0.3, 0.42, 0.3, C(255, 214, 150), M.Neon)
				end
			end
		end
		-- a carpet where the floor is bare (a long one down a passage)
		local clear = not full[r.id] and r.floor == nil and math.min(w, d) >= 5
		for _, st in plan.stairs or {} do
			if (st.y0 == y or st.y1 == y) and st.x0 < r.x1 and st.x1 > r.x0 and math.min(st.from, st.to) < r.z1 and math.max(st.from, st.to) > r.z0 then
				clear = false
			end
		end
		if clear then
			local cw, cd = math.min(w - 3, if w > d * 2 then w * 0.8 else 13), math.min(d - 3, if d > w * 2 then d * 0.8 else 10)
			b("CarpetEdge", mx, y + 0.04, mz, cw, 0.08, cd, P.cloth:Lerp(P.dark, 0.35), M.Fabric)
			b("Carpet", mx, y + 0.06, mz, cw - 1, 0.1, cd - 1, P.cloth, M.Fabric)
			if n >= 2 and math.min(cw, cd) > 6 then
				b("CarpetHeart", mx, y + 0.08, mz, cw * 0.45, 0.1, cd * 0.45, P.accent:Lerp(P.cloth, 0.35), M.Fabric)
			end
		end
		if n >= 2 then
			-- a moulding under the ceiling
			local my, inset = y + h - 0.35, T / 2 + 0.2
			for _, s in { -1, 1 } do
				b("Moulding", mx, my, mz + s * (d / 2 - inset), w - T, 0.7, 0.4, P.top, M.Wood)
				b("Moulding", mx + s * (w / 2 - inset), my, mz, 0.4, 0.7, d - T, P.top, M.Wood)
				if n >= 3 and math.min(w, d) >= 18 then
					b("GoldLine", mx, my - 0.42, mz + s * (d / 2 - inset + 0.05), w - T, 0.14, 0.3, P.metal, M.Metal)
					b("GoldLine", mx + s * (w / 2 - inset + 0.05), my - 0.42, mz, 0.3, 0.14, d - T, P.metal, M.Metal)
				end
			end
		end
		if n >= 3 and math.min(w, d) >= 12 then
			-- beams across the shorter way
			local long = math.max(w, d)
			local count = math.clamp(math.floor(long / 11), 1, 4)
			for k = 1, count do
				local off = -long / 2 + long * (k - 0.5) / count + long / count / 2
				if k == count and count > 1 then
					break
				end
				off = if count == 1 then long * 0.25 else off
				if w >= d then
					b("Beam", mx + off, y + h - 0.45, mz, 0.9, 0.9, d - T, P.dark, M.Wood)
				else
					b("Beam", mx, y + h - 0.45, mz + off, w - T, 0.9, 0.9, P.dark, M.Wood)
				end
			end
		end
	end
	if n >= 2 then
		-- panelling, as high as a chair's back: it runs along behind everything
		local floors, seen = {}, {}
		for _, r in plan.rooms do
			local y = r.y or 0
			if not r.out and not seen[y] then
				seen[y] = true
				table.insert(floors, y)
			end
		end
		local tone = P.wall:Lerp(P.dark, if n >= 3 then 0.55 else 0.3)
		-- (stretches that meet become one: a wall is cut at every window over it)
		local runs, open = {}, {}
		for _, w in RoomShell.walls(plan) do
			for _, y in floors do
				for _, sp in w.spans do
					if sp[1] <= y + 0.1 and sp[2] >= y + 3 then
						local key = w.axis .. w.line .. ":" .. y .. ":"
						local was = open[key .. w.a]
						if was then
							was.b = w.b
							open[key .. w.b] = was
						else
							local run = { axis = w.axis, line = w.line, y = y, a = w.a, b = w.b }
							open[key .. w.b] = run
							table.insert(runs, run)
						end
						break
					end
				end
			end
		end
		for _, w in runs do
			local mid, len, y = (w.a + w.b) / 2, w.b - w.a, w.y
			if len >= 1.2 then
				if w.axis == "x" then
					b("Panel", mid, y + 1.55, w.line, len, 1.8, T + 0.14, tone, M.Wood)
					b("PanelCap", mid, y + 2.55, w.line, len, 0.24, T + 0.34, P.dark, M.Wood)
				else
					b("Panel", w.line, y + 1.55, mid, T + 0.14, 1.8, len, tone, M.Wood)
					b("PanelCap", w.line, y + 2.55, mid, T + 0.34, 0.24, len, P.dark, M.Wood)
				end
			end
		end
	end
end

-- a lamp under a ceiling: a plain light, a drum of cloth, a chandelier
function HomeTouches.lamp(b: any, x: number, top: number, z: number, P: any, finish: number?, tall: boolean?): Part
	local n = math.clamp(math.floor(tonumber(finish) or 0), 0, 3)
	local glow = C(250, 244, 234)
	if n <= 1 then
		return b("Lamp", x, top - 0.25, z, 2.2, 0.5, 2.2, glow, M.Neon)
	elseif n == 2 or not tall then
		b("LampCord", x, top - 0.6, z, 0.24, 1.2, 0.24, P.metal, M.Metal)
		local lamp = b("Lamp", x, top - 1.5, z, 1.7, 0.9, 1.7, glow, M.Neon)
		b("LampRing", x, top - 1.98, z, 2, 0.16, 2, P.accent, M.Fabric)
		return lamp
	end
	b("LampPlate", x, top - 0.1, z, 1.6, 0.2, 1.6, P.metal, M.Metal)
	b("LampCord", x, top - 0.9, z, 0.2, 1.6, 0.2, P.metal, M.Metal)
	b("ChandelierArm", x, top - 1.8, z, 5, 0.24, 0.24, P.metal, M.Metal)
	b("ChandelierArm", x, top - 1.8, z, 0.24, 0.24, 5, P.metal, M.Metal)
	for _, a in { { 2.3, 0 }, { -2.3, 0 }, { 0, 2.3 }, { 0, -2.3 } } do
		b("Candle", x + a[1], top - 1.4, z + a[2], 0.45, 0.7, 0.45, C(255, 222, 170), M.Neon)
	end
	return b("Lamp", x, top - 2.2, z, 1, 0.7, 1, glow, M.Neon)
end

return HomeTouches
