--[[
	ROOMS FROM A FLOOR PLAN (BitLeveling, shared by every inside a player owns). Plain parts, no assets.
	A plan is rectangles; this puts up their floors, ceilings and walls once (a wall between two rooms
	is one wall), cuts the doors and windows, builds the stairs, and hangs a view outside: a window
	always has something in it.

		plan.rooms   { { id, x0, z0, x1, z1, y = 0, h = 12, floor = Color3?, mat?, out = "parapet" |
		               "glass" | "hedge" | "fence" (open to the sky, with that round it) } }
		plan.holes   { { axis = "x" | "z", line, from, to, y = 0, kind, h? } }   axis: which way the wall runs;
		             line: its z (axis x) or its x (axis z)
		             kind   door     a doorway with a frame
		                    open     nothing there at all, h high (the whole wall if nil)
		                    rail     a rail instead of a wall (looking down into a hall)
		                    window   glass from 3 to 9, curtains
		                    glass    glass from the floor up, h high
		                    slide    the same, with a way through its middle
		                    front    the front door        gate   a roller gate, shut
		plan.stairs  { { x0, x1, from, to, y0, y1 } }   climbs along z, from -> to
		plan.tall    how high over the street its ground floor is, if a view is "high"; plan.open: the river lies before it
		plan.views   { S = "street" | "roofs" | "high" | "river" | "garden" | "sea" | "field", N = ..., W = ..., E = ... }

		RoomShell.build(b, plan, look) -> { door = Part? }     b: a pen (Hunter/PlaceInside.pen)
		RoomShell.view(model, base, plan)                      what the windows show
		RoomShell.place(plan, room, side, along, y?) -> CFrame  a spot on the floor against a wall
		look   { wall, trim, floor, mat, frame, cloth, door, railGlass = you can see through the rails }
]]

local RoomShell = {}
local HighCity = require(script.Parent:WaitForChild("HighCity"))

local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material
local rad = math.rad
local UP = CFrame.Angles(0, 0, rad(90))
local ROD = Enum.PartType.Cylinder
local INK, PEARL, IRON = C(44, 48, 58), C(236, 232, 222), C(70, 74, 82)
local LEAF, GRASS = C(74, 118, 72), C(96, 138, 82)
RoomShell.T = 0.8 -- (a wall's thickness)
RoomShell.DOOR_H = 8.6

-- ── the walls ───────────────────────────────────────────────────────────────
-- every stretch of wall there is: { axis, line, a, b, y0, y1, out }
local function edges(plan: any): { any }
	local list = {}
	for _, r in plan.rooms do
		local y0, y1 = r.y or 0, (r.y or 0) + (r.h or 12)
		for _, e in { { "x", r.z0, r.x0, r.x1 }, { "x", r.z1, r.x0, r.x1 }, { "z", r.x0, r.z0, r.z1 }, { "z", r.x1, r.z0, r.z1 } } do
			table.insert(list, { axis = e[1], line = e[2], a = e[3], b = e[4], y0 = y0, y1 = y1, out = r.out })
		end
	end
	return list
end

function RoomShell.walls(plan: any): { any }
	local by: { [string]: any } = {}
	for _, e in edges(plan) do
		local k = e.axis .. ":" .. e.line
		by[k] = by[k] or { axis = e.axis, line = e.line, segs = {}, holes = {} }
		table.insert(by[k].segs, e)
	end
	for _, h in plan.holes or {} do
		local g = by[h.axis .. ":" .. h.line]
		if g then
			table.insert(g.holes, h)
		end
	end
	local out = {}
	for _, g in by do
		local cuts, seen = {}, {}
		local function cut(v: number)
			if not seen[v] then
				seen[v] = true
				table.insert(cuts, v)
			end
		end
		for _, s in g.segs do
			cut(s.a)
			cut(s.b)
		end
		for _, h in g.holes do
			cut(h.from)
			cut(h.to)
		end
		table.sort(cuts)
		local last = nil
		for i = 1, #cuts - 1 do
			local a, b = cuts[i], cuts[i + 1]
			local spans, fence = {}, nil
			for _, s in g.segs do
				if s.a <= a and s.b >= b then
					if s.out then
						fence = s
					else
						table.insert(spans, { s.y0, s.y1 })
					end
				end
			end
			table.sort(spans, function(p, q)
				return p[1] < q[1]
			end)
			-- (a floor between two storeys doesn't cut the wall)
			local joined = {}
			for _, s in spans do
				local top = joined[#joined]
				if top and s[1] <= top[2] + 1.01 then
					top[2] = math.max(top[2], s[2])
				else
					table.insert(joined, { s[1], s[2] })
				end
			end
			for _, h in g.holes do
				if h.from <= a and h.to >= b then
					local y0 = h.y or 0
					local lo, hi = RoomShell.cutOf(h)
					local next_ = {}
					for _, s in joined do
						if h.kind == "open" and h.h == nil then
							-- (the whole storey)
							lo, hi = y0, y0 + 12.5
						end
						if hi <= s[1] or lo >= s[2] then
							table.insert(next_, s)
						else
							if lo > s[1] + 0.05 then
								table.insert(next_, { s[1], lo })
							end
							if hi < s[2] - 0.05 then
								table.insert(next_, { hi, s[2] })
							end
						end
					end
					joined = next_
					if fence and math.abs(fence.y0 - y0) < 0.5 then
						fence = nil
					end
				end
			end
			local bits = {}
			for _, s in joined do
				table.insert(bits, s[1] .. "-" .. s[2])
			end
			local sig = table.concat(bits, ",") .. (if #spans == 0 and fence then "f" .. fence.out .. fence.y0 else "")
			if last and last.sig == sig and last.b == a then
				last.b = b
			elseif sig ~= "" then
				last = { axis = g.axis, line = g.line, a = a, b = b, spans = joined, sig = sig, fence = if #spans == 0 and fence then fence.out else nil, y = fence and fence.y0 }
				table.insert(out, last)
			else
				last = nil
			end
		end
	end
	return out
end
-- how high a hole is cut: from, to
function RoomShell.cutOf(h: any): (number, number)
	local y = h.y or 0
	if h.kind == "window" then
		return y + (h.sill or 3), y + (h.sill or 3) + (h.h or 6)
	elseif h.kind == "rail" then
		return y - 0.5, y + (h.h or 12)
	end
	return y, y + (h.h or RoomShell.DOOR_H)
end

function RoomShell.build(b: any, plan: any, look: any): any
	local T = RoomShell.T
	local got: any = {}
	-- a box along a wall: u along it, v out from its middle line
	local function bar(name: string, axis: string, line: number, u: number, y: number, v: number, l: number, h: number, t: number, col: Color3, mat: any, solid: boolean?): Part
		if axis == "x" then
			return b(name, u, y, line + v, l, h, t, col, mat, solid)
		end
		return b(name, line + v, y, u, t, h, l, col, mat, solid)
	end
	local ground = 0
	for _, r in plan.rooms do
		local y, h = r.y or 0, r.h or 12
		local w, d = r.x1 - r.x0, r.z1 - r.z0
		local mx, mz = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2
		local thick = if y > 0 then 0.5 else 1
		b("Floor", mx, y - thick / 2, mz, w, thick, d, r.floor or look.floor, r.mat or look.mat, true)
		if not r.out then
			b("Ceiling", mx, y + h + 0.25, mz, w, 0.5, d, look.ceiling or PEARL, nil, true)
		end
		if y == 0 then
			ground += 1
		end
	end
	for _, w in RoomShell.walls(plan) do
		local mid, len = (w.a + w.b) / 2, w.b - w.a
		for _, s in w.spans do
			-- (a hair past each end, so two walls close their corner)
			bar("Wall", w.axis, w.line, mid, (s[1] + s[2]) / 2, 0, len + (if s[1] <= 0.1 or s[2] - s[1] > 5 then T * 0.9 else 0), s[2] - s[1], T, look.wall, look.wallMat, true)
			if s[1] % 13 < 0.1 and s[2] - s[1] > 8 then
				bar("Skirting", w.axis, w.line, mid, s[1] + 0.35, 0, len, 0.7, T + 0.3, look.trim, M.Wood)
			end
		end
		if w.fence then
			local y = w.y or 0
			if w.fence == "glass" then
				bar("RailGlass", w.axis, w.line, mid, y + 1.9, 0, len, 3.2, 0.3, C(150, 184, 200), M.Glass, true).Transparency = 0.6
				bar("RailTop", w.axis, w.line, mid, y + 3.6, 0, len + 0.4, 0.3, 0.5, look.metal or IRON, M.Metal)
				bar("RailFoot", w.axis, w.line, mid, y + 0.15, 0, len + 0.4, 0.3, 0.5, look.metal or IRON, M.Metal)
			elseif w.fence == "hedge" then
				bar("Hedge", w.axis, w.line, mid, y + 2.4, 0, len + 1.6, 4.8, 2, LEAF, M.Grass, true)
			elseif w.fence == "fence" then
				bar("GardenWall", w.axis, w.line, mid, y + 2.6, 0, len + 0.8, 5.2, 0.9, look.fence or look.wall, M.Brick, true)
				bar("GardenCap", w.axis, w.line, mid, y + 5.35, 0, len + 1.2, 0.3, 1.4, look.trim, M.Slate)
			else
				bar("Parapet", w.axis, w.line, mid, y + 1.7, 0, len + 0.8, 3.4, 0.9, look.fence or look.wall, M.Concrete, true)
				bar("ParapetCap", w.axis, w.line, mid, y + 3.55, 0, len + 1.2, 0.3, 1.4, look.trim, M.Slate)
			end
		end
	end
	-- what is in the holes
	for _, h in plan.holes or {} do
		local mid, len = (h.from + h.to) / 2, h.to - h.from
		local lo, hi = RoomShell.cutOf(h)
		local tall = hi - lo
		local frame = look.frame or look.trim
		if h.kind == "door" or h.kind == "front" then
			for _, s in { -1, 1 } do
				bar("DoorPost", h.axis, h.line, mid + s * (len / 2 - 0.2), lo + tall / 2, 0, 0.4, tall, T + 0.4, frame, M.Wood)
			end
			bar("DoorHead", h.axis, h.line, mid, hi - 0.2, 0, len, 0.4, T + 0.4, frame, M.Wood)
			if h.kind == "front" then
				local door = bar("FrontDoor", h.axis, h.line, mid, lo + tall / 2 - 0.2, 0, len - 0.8, tall - 0.4, 0.5, look.door or look.trim, M.Wood, true)
				bar("DoorPane", h.axis, h.line, mid, lo + 6, 0, len * 0.45, 2.2, 0.6, C(196, 214, 222), M.Glass)
				bar("DoorKnob", h.axis, h.line, mid + len * 0.34, lo + 3.9, -0.5, 0.4, 0.4, 0.6, look.metal or IRON, M.Metal)
				got.door = door
			end
		elseif h.kind == "gate" then
			bar("RollerGate", h.axis, h.line, mid, lo + tall / 2, 0, len, tall, 0.6, C(150, 158, 166), M.DiamondPlate, true)
			for k = 1, 3 do
				bar("GateLine", h.axis, h.line, mid, lo + tall * k / 4, 0, len, 0.25, 0.7, IRON, M.Metal)
			end
		elseif h.kind == "rail" then
			bar("RailTop", h.axis, h.line, mid, (h.y or 0) + 3.4, 0, len, 0.35, 0.6, look.trim, M.Wood)
			local panel = bar("Rail", h.axis, h.line, mid, (h.y or 0) + 1.6, 0, len, 3.2, 0.25, look.railing or look.wall, if look.railGlass then M.Glass else nil, true)
			if look.railGlass then
				panel.Transparency = 0.7
				for k = 0, 4 do
					bar("RailPost", h.axis, h.line, h.from + 0.3 + (len - 0.6) * k / 4, (h.y or 0) + 1.7, 0, 0.35, 3.4, 0.4, look.trim, M.Metal)
				end
			end
			bar("FloorEdge", h.axis, h.line, mid, (h.y or 0) - 0.5, 0, len, 1, 0.9, look.trim, M.Wood)
		elseif h.kind == "window" or h.kind == "glass" or h.kind == "slide" then
			local gap = if h.kind == "slide" then 6 else 0
			for _, s in if gap > 0 then { -1, 1 } else { 0 } do
				local l = if gap > 0 then (len - gap) / 2 else len
				bar("Pane", h.axis, h.line, mid + s * (gap / 2 + l / 2), lo + tall / 2, 0, l, tall, 0.25, C(164, 196, 212), M.Glass, true).Transparency = 0.72
			end
			bar("WindowHead", h.axis, h.line, mid, hi - 0.15, 0, len, 0.3, T + 0.2, frame, M.Wood)
			if h.kind == "window" then
				bar("WindowSill", h.axis, h.line, mid, lo + 0.05, 0, len + 0.6, 0.3, T + 0.9, frame, M.Wood)
				bar("WindowBar", h.axis, h.line, mid, lo + tall / 2, 0, 0.25, tall, 0.4, frame, M.Wood)
			else
				local n = math.max(2, math.floor(len / 6))
				for k = 0, n do
					local u = h.from + len * k / n
					if gap == 0 or math.abs(u - mid) >= gap / 2 - 0.1 then
						bar("Mullion", h.axis, h.line, u, lo + tall / 2, 0, 0.3, tall, 0.5, frame, M.Metal)
					end
				end
			end
			-- (curtains, on the inside: h.inside says which side of the wall that is)
			if h.inside and h.kind == "window" then
				local v = h.inside * 0.75
				bar("CurtainRail", h.axis, h.line, mid, hi + 0.6, v, len + 3, 0.2, 0.2, look.metal or IRON, M.Metal)
				for _, s in { -1, 1 } do
					bar("Curtain", h.axis, h.line, mid + s * (len / 2 + 0.6), (lo + hi) / 2 - 0.2, v, 1.5, tall + 1.8, 0.4, look.cloth, M.Fabric)
				end
			end
		end
	end
	for _, s in plan.stairs or {} do
		local rise = s.y1 - s.y0
		local n = math.ceil(rise)
		local run = (s.to - s.from) / n
		for k = 1, n do
			local top = rise * k / n
			b("Stair", (s.x0 + s.x1) / 2, s.y0 + top / 2, s.from + run * (k - 0.5), s.x1 - s.x0, top, math.abs(run), if k % 2 == 0 then look.stair or look.floor else (look.stair or look.floor):Lerp(INK, 0.08), M.WoodPlanks, true)
		end
		if s.runner then
			for k = 1, n do
				b("StairRunner", (s.x0 + s.x1) / 2, s.y0 + rise * k / n + 0.03, s.from + run * (k - 0.5), (s.x1 - s.x0) * 0.6, 0.06, math.abs(run), s.runner, M.Fabric)
			end
		end
		-- (a hand rail on the open side: s.open is its x)
		for _, x in s.open or {} do
			local a, z = math.atan2(rise, math.abs(s.to - s.from)), (s.from + s.to) / 2
			b("HandRail", x, s.y0 + rise / 2 + 3.6, z, 0.4, 0.4, math.sqrt(rise * rise + (s.to - s.from) ^ 2), look.trim, M.Wood, false, CFrame.Angles(if s.to < s.from then a else -a, 0, 0))
			for k = 0, 3 do
				local f = 0.06 + k * 0.29
				b("RailPost", x, s.y0 + rise * f + 2, s.from + (s.to - s.from) * f, 0.3, 3.6, 0.3, look.trim, M.Wood)
			end
		end
	end
	return got
end

-- ── what the windows show ───────────────────────────────────────────────────
-- (the sky gives its own light: lit by the room's lamps it was a grey wall)
local SKY, HAZE = C(128, 166, 204), C(214, 222, 226)
local HOUSES = { C(196, 156, 124), C(168, 178, 172), C(206, 192, 164), C(140, 104, 88), C(150, 164, 186) }
function RoomShell.bounds(plan: any): (number, number, number, number)
	local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
	for _, r in plan.rooms do
		x0, z0, x1, z1 = math.min(x0, r.x0), math.min(z0, r.z0), math.max(x1, r.x1), math.max(z1, r.z1)
	end
	return x0, z0, x1, z1
end
local VIEW: { [string]: any } = {}
-- (each is drawn looking out along -Z from the middle of that side; w: how wide the side is)
function VIEW.street(b, w)
	b("ViewPavement", 0, -0.7, -5, w, 0.6, 10, C(172, 168, 160), M.Concrete)
	b("ViewRoad", 0, -0.9, -17, w, 0.6, 14, C(84, 88, 96), M.Asphalt)
	b("ViewLine", 0, -0.58, -17, w, 0.1, 0.4, C(226, 214, 170))
	b("ViewPavement", 0, -0.7, -27, w, 0.6, 6, C(172, 168, 160), M.Concrete)
	local n = math.max(3, math.floor(w / 22))
	for k = 1, n do
		local x = (k - (n + 1) / 2) * (w / n)
		local h = 18 + (k * 7 % 4) * 6
		local tone = HOUSES[k % #HOUSES + 1]
		b("ViewHouse", x, h / 2 - 0.6, -36, w / n - 1.2, h, 12, tone, M.Brick)
		b("ViewRoof", x, h, -36, w / n - 0.4, 1, 13, tone:Lerp(INK, 0.5))
		b("ViewShop", x, 3.4, -29.9, w / n * 0.7, 5.6, 0.3, C(232, 206, 158):Lerp(HOUSES[(k + 2) % #HOUSES + 1], 0.25))
		b("ViewAwning", x, 7, -29.2, w / n * 0.76, 0.6, 1.8, HOUSES[(k + 3) % #HOUSES + 1]:Lerp(C(176, 74, 62), 0.5), M.Fabric)
		for y = 10.5, h - 3, 6 do
			b("ViewWindows", x, y, -29.9, w / n * 0.72, 2.8, 0.2, C(108, 138, 160))
		end
	end
	for _, s in { -1, 1 } do
		b("ViewLamp", s * w * 0.21, 5.6, -8.6, 0.4, 12, 0.4, IRON, M.Metal)
		b("ViewLampHead", s * w * 0.21, 11.6, -9.8, 0.8, 0.5, 2.8, C(255, 228, 176), M.Neon)
		b("ViewTrunk", s * w * 0.36, 2.4, -7, 0.9, 6, 0.9, C(110, 82, 62), M.Wood)
		b("ViewTree", s * w * 0.36, 8, -7, 5, 5.4, 5, LEAF, M.Grass, false, CFrame.Angles(0, rad(45), 0))
	end
end
local function towers(b, w, far: number, base: number, low: number, high: number, n: number, seed: number)
	for k = 1, n do
		local x = (k - (n + 1) / 2) * (w / n)
		local h = low + ((k * 13 + seed * 5) % 7) / 6 * (high - low)
		local tone = HOUSES[(k + seed) % #HOUSES + 1]:Lerp(HAZE, 0.3 + far / 160)
		local wide = w / n * (0.62 + (k * 5 % 3) * 0.12)
		b("ViewTower", x, base + h / 2, -far - (k * 3 % 4) * 2, wide, h, 6, tone)
		for y = base + 6, base + h - 4, math.max(7, h / 4) do
			b("ViewWindows", x, y, -far - (k * 3 % 4) * 2 + 3.1, wide * 0.78, 2.4, 0.2, C(104, 132, 158))
		end
	end
end
function VIEW.roofs(b, w)
	b("ViewGround", 0, -26, -30, w, 1, 60, C(110, 112, 116), M.Concrete)
	for k = 1, 5 do
		local x = (k - 3) * w / 5
		local h = 12 + (k * 7 % 5) * 2.4
		local tone = HOUSES[k % #HOUSES + 1]
		b("ViewHouse", x, -26 + h / 2, -10 - (k % 2) * 4, w / 5 - 3, h, 13, tone, M.Brick)
		b("ViewRoof", x, -26 + h, -10 - (k % 2) * 4, w / 5 - 2, 0.8, 14, if k % 2 == 0 then C(92, 128, 104) else tone:Lerp(INK, 0.45), M.Slate)
		b("ViewTank", x + 3, -26 + h + 2, -10 - (k % 2) * 4, 3, 3, 3, C(76, 128, 168), nil, false, UP, ROD)
	end
	towers(b, w, 40, -26, 24, 50, 7, 2)
end
function VIEW.river(b, w)
	b("ViewBank", 0, -30.6, -4, w, 1, 8, GRASS, M.Grass)
	b("ViewWater", 0, -31, -30, w, 1, 46, C(84, 134, 158), M.Glass)
	b("ViewShine", w * 0.12, -30.4, -30, 7, 0.1, 44, C(190, 214, 220))
	b("ViewBank", 0, -30.4, -52, w, 1.4, 6, GRASS, M.Grass)
	b("ViewBridge", -w * 0.24, -22, -30, 6, 1.6, 50, C(168, 172, 176), M.Concrete)
	for k = 0, 2 do
		b("ViewPier", -w * 0.24, -27, -14 - k * 15, 4, 9, 2, C(168, 172, 176), M.Concrete)
	end
	towers(b, w, 54, -30, 20, 56, 8, 3)
end
function VIEW.garden(b, w)
	b("ViewLawn", 0, -0.8, -18, w, 0.8, 36, GRASS, M.Grass)
	for k = 1, 6 do
		local x = (k - 3.5) * w / 6
		b("ViewTrunk", x, 3, -9 - (k * 5 % 3) * 3, 1.2, 7.4, 1.2, C(110, 82, 62), M.Wood)
		b("ViewTree", x, 10, -9 - (k * 5 % 3) * 3, 9, 9, 9, LEAF:Lerp(C(120, 150, 80), (k % 3) * 0.2), M.Grass, false, CFrame.Angles(0, rad(20 + k * 25), 0))
	end
	b("ViewHill", -w * 0.2, -6, -32, w * 0.8, 26, 8, C(104, 138, 112), M.Grass)
	b("ViewHill", w * 0.26, -8, -34, w * 0.7, 40, 6, C(124, 152, 140), M.Grass)
end
function VIEW.sea(b, w)
	b("ViewSand", 0, -0.9, -5, w, 0.8, 10, C(222, 206, 164), M.Sand)
	b("ViewWater", 0, -1.2, -34, w, 0.8, 50, C(72, 144, 172), M.Glass)
	for k = 1, 4 do
		b("ViewWave", (k * 37 % 90 - 45) / 100 * w, -0.75, -12 - k * 7, w * 0.14, 0.1, 0.5, C(206, 230, 234))
	end
	b("ViewIsland", -w * 0.2, 2, -52, 30, 9, 8, C(116, 146, 110), M.Grass, false, CFrame.Angles(0, 0, rad(4)))
	b("ViewIsland", -w * 0.2 + 9, 5, -53, 14, 10, 7, C(128, 156, 124), M.Grass)
	b("ViewBoat", w * 0.13, 0.3, -30, 6, 1.6, 2, C(196, 84, 70), M.Wood)
	b("ViewSail", w * 0.13, 4.6, -30, 0.3, 7, 0.3, C(110, 82, 62), M.Wood)
	b("ViewSail", w * 0.13 + 1.6, 4.8, -30, 2.8, 5, 0.2, C(238, 234, 222), M.Fabric)
end
function VIEW.field(b, w)
	b("ViewApron", 0, -0.8, -12, w, 0.8, 24, C(150, 152, 156), M.Concrete)
	b("ViewLawn", 0, -0.8, -33, w, 0.8, 18, GRASS, M.Grass)
	for k = -3, 3 do
		b("ViewLine", k * 5, -0.36, -14, 2.6, 0.08, 0.6, C(238, 220, 140))
	end
	b("ViewShed", -w * 0.2, 5, -38, 22, 12, 6, C(166, 174, 182), M.Metal)
	b("ViewShedDoor", -w * 0.2, 4, -34.9, 14, 9, 0.3, C(108, 118, 130), M.Metal)
	b("ViewControl", w * 0.16, 11, -40, 4, 24, 4, C(214, 212, 204), M.Concrete)
	b("ViewControlTop", w * 0.16, 24, -40, 8, 4, 8, C(90, 118, 142), M.Glass)
	b("ViewHill", 0, -8, -45, w, 26, 4, C(124, 152, 140), M.Grass)
end
local DEEP = { street = 44, roofs = 54, river = 66, garden = 38, sea = 60, field = 48 }
-- drawn once for each side that has a view, just past the last wall on that side
function RoomShell.view(pen: any, model: Instance, base: CFrame, plan: any)
	local x0, z0, x1, z1 = RoomShell.bounds(plan)
	local mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
	local top = 34
	for _, r in plan.rooms do
		top = math.max(top, (r.y or 0) + (r.h or 12) + 14)
	end
	local side = {
		N = { CFrame.new(mx, 0, z0 - 1), x1 - x0 }, S = { CFrame.new(mx, 0, z1 + 1) * CFrame.Angles(0, math.pi, 0), x1 - x0 },
		W = { CFrame.new(x0 - 1, 0, mz) * CFrame.Angles(0, math.pi / 2, 0), z1 - z0 }, E = { CFrame.new(x1 + 1, 0, mz) * CFrame.Angles(0, -math.pi / 2, 0), z1 - z0 },
	}
	-- (far up there is one city all round, and each client builds its own: Hunter/HighCity)
	local high = ""
	for _, at in { "N", "E", "S", "W" } do
		high ..= if (plan.views or {})[at] == "high" then at else ""
	end
	if high ~= "" then
		local roof, r0, r1, q0, q1 = 0, math.huge, -math.huge, math.huge, -math.huge
		for _, r in plan.rooms do
			if not r.out then
				roof, r0, r1 = math.max(roof, (r.y or 0) + (r.h or 12)), math.min(r0, r.z0), math.max(r1, r.z1)
				q0, q1 = math.min(q0, r.x0), math.max(q1, r.x1)
			end
		end
		HighCity.mark(model, base, { x0, z0, x1, z1 }, { tall = plan.tall, sides = high, roof = V(roof, r0 - mz, r1 - mz), roofX = Vector2.new(q0 - mx, q1 - mx), seed = plan.seed, open = plan.open })
	end
	local lowest = -2
	for at, kind in plan.views or {} do
		if kind == "high" then
			continue
		end
		local s = side[at]
		local far = DEEP[kind]
		local w = s[2] + far * 1.7
		local b = pen(model, base * s[1])
		VIEW[kind](b, w)
		local low = if kind == "street" or kind == "garden" or kind == "sea" or kind == "field" then -2 else -56
		-- (the sky behind it all is the box below; a side beside a high one has its own)
		if high ~= "" then
			b("ViewSky", 0, (low + top) / 2 + 6, -far, w + 8, top - low + 12, 0.5, SKY, M.Neon):SetAttribute("Sky", true)
		end
		lowest = math.min(lowest, low)
		b("ViewHaze", 0, low + (if low < -2 then 44 else 8), -far + 0.4, w + 8, if low < -2 then 26 else 20, 0.2, HAZE).Transparency = 0.55
	end
	-- SHUT ALL ROUND. Each side's picture ends somewhere: past its edge, over its sky and under its ground stood the real
	-- city, from below (the insides lie 900 studs under it). So the whole of it stands in one box: ground, sky, lid
	if high == "" then
		local b = pen(model, base)
		local out, floor = 76, -1.5
		for _, r in plan.rooms do
			floor = math.min(floor, (r.y or 0) - 1.6)
		end
		floor = if lowest < -2 then lowest + 23 else floor
		local roof = top + 40
		local w, d, h = x1 - x0 + out * 2, z1 - z0 + out * 2, roof - floor
		b("ViewFloor", mx, floor - 0.5, mz, w, 1, d, if lowest < -2 then C(118, 122, 124) else C(122, 148, 116), if lowest < -2 then M.Concrete else M.Grass)
		b("ViewLid", mx, roof + 0.5, mz, w, 1, d, SKY:Lerp(C(96, 142, 200), 0.5), M.Neon):SetAttribute("Sky", true)
		for _, s in { -1, 1 } do
			b("ViewSky", mx + s * w / 2, (floor + roof) / 2, mz, 1, h, d, SKY, M.Neon):SetAttribute("Sky", true)
			b("ViewSky", mx, (floor + roof) / 2, mz + s * d / 2, w, h, 1, SKY, M.Neon):SetAttribute("Sky", true)
		end
	end
end

-- ── where things stand ──────────────────────────────────────────────────────
-- a spot on a room's floor against a wall: N, S, W, E (a piece's back is at its +Z, it looks along -Z).
-- along: how far from the middle of that wall. Side C: the middle of the room, dx, dz and a turn.
function RoomShell.place(room: any, side: string, along: number, dz: number?, turn: number?): CFrame
	local y = room.y or 0
	local mx, mz = (room.x0 + room.x1) / 2, (room.z0 + room.z1) / 2
	local t = RoomShell.T / 2
	if side == "N" then
		return CFrame.new(mx + along, y, room.z0 + t) * CFrame.Angles(0, math.pi, 0)
	elseif side == "S" then
		return CFrame.new(mx + along, y, room.z1 - t)
	elseif side == "W" then
		return CFrame.new(room.x0 + t, y, mz + along) * CFrame.Angles(0, -math.pi / 2, 0)
	elseif side == "E" then
		return CFrame.new(room.x1 - t, y, mz + along) * CFrame.Angles(0, math.pi / 2, 0)
	end
	return CFrame.new(mx + along, y, mz + (dz or 0)) * CFrame.Angles(0, rad(turn or 0), 0)
end

return RoomShell
