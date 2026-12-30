--[[
	SOMEBODY DRESSED WITHOUT ONE MESH (each client). Where this place may not build meshes (Experience
	Settings > Security > Allow Mesh / Image APIs is off), and in the moments before a figure's meshes
	are made, its clothes, armour and hair stand here in Roblox's own blocks, wedges, balls and rods, from
	their real shapes (Hunter/GarbWedgePack, made by tools/avatar/garb_wedges.py; Hunter/MeshWedges and
	Hunter/Solids). A sleeve is a block round its arm, a cape its folds, a pauldron two balls and a cap, a
	crown its rods, hair its locks over a round scalp. The face is Hunter/R6Rig's plain
	one. A figure has so many parts and no more: they go where each makes most of the picture right.

		GarbWedges.plan(look, most, breathe?) -> { { limb, shape, size, cf, color, glow } }   plain data
			(look: Hunter/GarbFar.read(model)); cf from the limb; never more than `most`
		GarbWedges.build(model, most, breathe?) -> Folder?, { BasePart }    the same as parts, welded to the
			limbs, its face among them (and one part of each limb); not in the model yet: whoever asked
			puts it there in one go, and hides the square limbs under it (Hunter/GarbClient)
		GarbWedges.still(model, most) -> Model?    a copy of that figure that stands still by itself, made at
			once: what a window shows until the real one is ready (client/FigureReady)
		GarbWedges.most(kind) -> how many parts: "you" (and a figure in a window), "near", "crowd", "small"

	Nothing is moved by script afterwards: each part is welded once.
]]
local GarbFar: any = require(script.Parent:WaitForChild("GarbFar"))
local KitCodec: any = require(script.Parent:WaitForChild("KitCodec"))
local MeshWedges: any = require(script.Parent:WaitForChild("MeshWedges"))
local Solids: any = require(script.Parent:WaitForChild("Solids"))
local function garb(): any return (require :: any)(script.Parent:WaitForChild("Garb")) end

local GarbWedges = {}
GarbWedges.NAME = "GarbWedges"
GarbWedges.MOST = { you = 450, near = 180, crowd = 40, small = 120 } :: { [string]: number } -- (small: a list's little picture)
GarbWedges.THICK = 0.045
GarbWedges.KEEP = 900 -- shapes kept cut, at the sizes they're worn

function GarbWedges.most(kind: string): number
	local most = garb().most -- (client/Graphics: on Low nobody else is drawn in full)
	return (GarbWedges.MOST[kind] or GarbWedges.MOST.near) // (if most and most[1] <= 0 then 2 else 1)
end

-- ── the shapes ────────────────────────────────────────────────────────────────
local V3 = Vector3.new
local pack: any, pages: { [number]: any } = nil, {}
-- { how much of the picture it is, its middle shade, its blocks round the limb or false, ways to make it, the
-- finest first: { parts, how unlike the real one, 0 cut | 1 those blocks (and more) | 2 solids, text } }
-- (rest: a page of the pack is read when somebody first wears something in it, then this takes a breath)
local function rowOf(shape: string, rest: (() -> ())?): any
	local home = script.Parent:FindFirstChild("GarbWedgePack")
	if pack == nil then
		local ok, p = pcall(function() return (require :: any)(home) end)
		pack = if ok and type(p) == "table" then p else {}
		-- (and the second pack's and the carnival's: tools/avatar/garb_wedges.py more, carnival)
		for _, beside in { "More", "Late", "Carnival", "Sky" } do
			local ok2, more = pcall(function() return (require :: any)((home :: Instance):FindFirstChild(beside)) end)
			if ok2 and type(more) == "table" then
				pack = table.clone(pack)
				for name, page in more do pack[name] = page end
			end
		end
	end
	local n = pack[shape]
	if not n then return nil end
	if pages[n] == nil then
		local ok, p = pcall(function() return (require :: any)((home :: Instance):FindFirstChild(string.format("W%02d", n))) end)
		pages[n] = if ok and type(p) == "table" then p else {}
		if rest then rest() end
	end
	return pages[n][shape]
end
GarbWedges.row = rowOf
-- a plate is a whole board: where the thing it stands for (a wing, a coat's tail) runs out to a point, the
-- board's corner went past it. What sticks out of the part's box is cut off at that end -> its three corners
local EDGE = 0.53 -- (of the part's box, from its middle: a hair more than the real shape)
local function trimmed(a: Vector3, x: Vector3, y: Vector3): (Vector3, Vector3, Vector3)
	for _, axis in { V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1) } do
		for way = -1, 1, 2 do
			local n = axis * way
			local far = math.max(a:Dot(n), x:Dot(n), y:Dot(n), (x + y - a):Dot(n)) - EDGE
			if far > 1e-3 then
				local u, v = x - a, y - a
				local du, dv = u:Dot(n), v:Dot(n)
				-- (along the side that runs further that way: the least is lost)
				local long = math.abs(du) >= math.abs(dv)
				local d, side = if long then du else dv, if long then u else v
				local cut = side * math.min(0.45, far / math.max(math.abs(d), 1e-3))
				if d > 0 then
					if long then x -= cut else y -= cut end
				else
					a += cut
					if long then y += cut else x += cut end
				end
			end
		end
	end
	return a, x, y
end

local meshes: { [string]: any } = {}
-- a way's triangles and plates -> { pos (in the part's unit box), tri, shade, plates = { { corner, corner,
-- corner, thick, shade } } }
local function meshOf(text: string): any
	local m = meshes[text]
	if m == nil then
		local b = KitCodec.fromText(text)
		local u, w = buffer.readu8, buffer.readu16
		local nv, nt, np = u(b, 0), u(b, 1), u(b, 2)
		local all = nv + np * 3
		m = { pos = table.create(nv), tri = table.create(nt * 3), shade = table.create(nv), plates = table.create(np) }
		local function at(i: number): Vector3
			return V3(w(b, 3 + i * 2) / 65535 - 0.5, w(b, 3 + (all + i) * 2) / 65535 - 0.5, w(b, 3 + (all * 2 + i) * 2) / 65535 - 0.5) * 1.125
		end
		local o = 3 + all * 6
		for i = 0, nv - 1 do
			m.pos[i + 1] = at(i)
			m.shade[i + 1] = u(b, o + i) / 255
		end
		for i = 0, np - 1 do
			local c1, c2, c3 = trimmed(at(nv + i * 3), at(nv + i * 3 + 1), at(nv + i * 3 + 2))
			m.plates[i + 1] = { c1, c2, c3, 0, u(b, o + nv + i) / 255 }
		end
		o += nv + np
		for i = 0, nt * 3 - 1 do m.tri[i + 1] = u(b, o + i) + 1 end
		o += nt * 3
		for i = 0, np - 1 do m.plates[i + 1][4] = u(b, o + i) / 200 end
		meshes[text] = m
	end
	return m
end

-- one of a figure's pieces, cut at the size and the place it's worn (kept: people share their clothes)
local cuts: { [string]: any } = {}
local cutN = 0
local function cutOf(b: any, way: any, rest: () -> ()): { any }
	if not way or not way[4] then return {} end
	local s, p, up = b.size, b.cf.Position, b.cf.UpVector
	local key = string.format("%s@%d.%d%s%s%s|%.2f,%.2f,%.2f|%.2f,%.2f,%.2f|%.2f,%.2f", b.shape, way[3], way[1], if b.flip then "~" else "", if b.fem then "f" else "", if b.tuck then "^" else "",
		s.X, s.Y, s.Z, p.X, p.Y, p.Z, up.X, up.Z)
	local got = cuts[key]
	if got then return got end
	local place = GarbFar.placer(b)
	got = {}
	if way[3] == 2 then
		-- (made for its place on the plain figure: from there to here, each side as far as it goes)
		local e = garb().row(b.shape)
		if not e then return got end
		local mid, k = V3(e[7], e[8], e[9]), V3(1 / math.max(e[10], 0.01), 1 / math.max(e[11], 0.01), 1 / math.max(e[12], 0.01))
		for _, q in Solids.list(KitCodec.fromText(way[4])) do
			local cf = q.cframe
			local c = (cf.Position - mid) * k
			local at = place(c.X, c.Y, c.Z)
			local function side(v: Vector3, l: number): Vector3
				local t = c + v * k * (l / 2)
				return place(t.X, t.Y, t.Z) - at
			end
			local x, y, z = side(cf.XVector, q.size.X), side(cf.YVector, q.size.Y), side(cf.ZVector, q.size.Z)
			if x:Cross(y):Dot(z) < 0 then
				-- (mirrored: a corner wedge changes its two sides, anything else is its own mirror image)
				if q.shape == "CornerWedge" then x, z = -z, -x else x = -x end
			end
			local size = V3(x.Magnitude, y.Magnitude, z.Magnitude) * 2
			local uy = y.Unit
			local uz = (z - uy * uy:Dot(z)).Unit
			table.insert(got, { shape = q.shape, size = size, cframe = CFrame.fromMatrix(at, uy:Cross(uz), uy, uz), shade = q.tone, solid = true })
		end
	else
		local m = meshOf(way[4])
		if #m.tri > 0 then
			local pos = table.create(#m.pos)
			for i, v in m.pos do pos[i] = place(v.X, v.Y, v.Z) end
			local tri = m.tri
			if b.flip then
				-- (mirrored: turned round again, or its inside would be its outside)
				tri = table.clone(tri)
				for i = 1, #tri, 3 do tri[i + 1], tri[i + 2] = tri[i + 2], tri[i + 1] end
			end
			got = MeshWedges.pieces(pos, tri, { most = 1e6, thick = GarbWedges.THICK, shade = m.shade, breathe = rest })
		end
		for _, q in m.plates do
			local a, x, y = place(q[1].X, q[1].Y, q[1].Z), place(q[2].X, q[2].Y, q[2].Z), place(q[3].X, q[3].Y, q[3].Z)
			local mid = (x + y) / 2
			x, y = x - a, y - a
			if x.Magnitude < 1e-3 or y.Magnitude < 1e-3 then continue end
			local ux = x.Unit
			local n = ux:Cross(y)
			if n.Magnitude < 1e-4 then continue end
			n = n.Unit
			if n:Dot(mid) < 0 then n = -n end
			-- (its outer face at +X, as MeshWedges')
			table.insert(got, { shape = "Block", size = V3(q[4], y.Magnitude, x.Magnitude), cframe = CFrame.fromMatrix(mid - n * (q[4] / 2), n, ux:Cross(n), ux), shade = q[5] })
		end
	end
	cutN += 1
	if cutN > GarbWedges.KEEP then
		table.clear(cuts)
		cutN = 1
	end
	cuts[key] = got
	return got
end

-- what goes round a limb: its blocks there -> { { lo, hi } } in the limb's space
local function blocksOf(b: any): { any }
	local row = rowOf(b.shape)
	local e = garb().row(b.shape)
	if not row or not row[3] or not e then return {} end
	local out = {}
	local place = GarbFar.placer(b)
	local l = row[3]
	-- (made for its place on the plain figure: to the part's unit box, and back onto this one)
	for i = 1, #l, 6 do
		local lo = V3((l[i] / 100 - e[7]) / e[10], (l[i + 1] / 100 - e[8]) / e[11], (l[i + 2] / 100 - e[9]) / e[12])
		local hi = V3((l[i + 3] / 100 - e[7]) / e[10], (l[i + 4] / 100 - e[8]) / e[11], (l[i + 5] / 100 - e[9]) / e[12])
		local mid = (lo + hi) / 2
		local x0, x1 = place(lo.X, mid.Y, mid.Z).X, place(hi.X, mid.Y, mid.Z).X
		local z0, z1 = place(mid.X, mid.Y, lo.Z).Z, place(mid.X, mid.Y, hi.Z).Z
		local y0, y1 = place(mid.X, lo.Y, mid.Z).Y, place(mid.X, hi.Y, mid.Z).Y
		-- (wide: on the plain figure, whatever the waist here; what is wider there is over the other)
		table.insert(out, { lo = V3(math.min(x0, x1), math.min(y0, y1), math.min(z0, z1)), hi = V3(math.max(x0, x1), math.max(y0, y1), math.max(z0, z1)),
			wide = (l[i + 3] - l[i] + l[i + 5] - l[i + 2]) / 100 })
	end
	return out
end

-- what lies on a garment lies ON it: a trim or a line that has sunk into its cloth's boards comes out of
-- them, the short way, away from the body -> how far
local function risen(at: Vector3, on: { any }): Vector3
	local by = V3(0, 0, 0)
	for _, k in on do
		local l = k.cf:PointToObjectSpace(at + by)
		local h = k.size / 2
		if math.abs(l.X) < h.X and math.abs(l.Y) < h.Y and math.abs(l.Z) < h.Z then
			local least, way = math.huge, V3(0, 0, 0)
			for i = 1, 3 do
				local axis = if i == 1 then k.cf.XVector elseif i == 2 then k.cf.YVector else k.cf.ZVector
				local half, x = if i == 1 then h.X elseif i == 2 then h.Y else h.Z, if i == 1 then l.X elseif i == 2 then l.Y else l.Z
				-- (away from the limb's middle)
				local s = if axis.X * at.X + axis.Z * at.Z >= 0 then 1 else -1
				local d = half - x * s
				if math.abs(axis.Y) < 0.8 and d < least then least, way = d, axis * s end
			end
			if least < 0.16 and by.Magnitude < 0.1 then by += way * (least + 0.012) end
		end
	end
	return by
end

-- ── a figure ──────────────────────────────────────────────────────────────────
export type Piece = { limb: string, shape: string, size: Vector3, cf: CFrame, color: Color3, glow: boolean }

local function apart(a: Color3, b: Color3): number
	return math.min(1, (math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B)) / 1.2)
end
local function shaded(c: Color3, shade: number, glow: boolean): Color3
	if glow then return c end
	local k = 0.35 + 0.65 * shade
	return Color3.new(c.R * k, c.G * k, c.B * k)
end

function GarbWedges.plan(look: any, most: number, breathe: (() -> ())?): { Piece }
	local rest = breathe or function() end
	local rich, crowd = most >= 300, most < 90
	local hair: any = nil
	local round: { [string]: { any } } = {} -- (a limb -> what goes round it)
	local worn: { any } = {}
	local bare = 0
	for limb, part in look.limbs do
		round[limb] = {}
		if limb ~= "Head" then
			round[limb][1] = { lo = part.Size * -0.47, hi = part.Size * 0.47, color = part.Color, glow = false, body = true }
			bare += 1
		end
	end
	for _, b in look.bits do
		if not b.part or not b.part:GetAttribute("GarbMesh") or string.find(b.shape, "^f%l_") then
			continue
		end
		local kind = string.sub(b.shape, 1, 5)
		if kind == "hair_" then
			hair = b
		elseif kind == "body_" then
			-- (the body's own limb, rounded: a touch inside its box)
			local h = b.size / 2 * V3(0.95, 1, 0.95)
			if string.sub(b.shape, -5) ~= "under" then round[b.limb][1] = { lo = b.cf.Position - h, hi = b.cf.Position + h, color = b.color, glow = false, body = true } end
		else
			local row = rowOf(b.shape, rest)
			if row and #row > 3 then
				-- (of: the garment this is a part of, its trim beside its cloth)
				local e = { b = b, row = row, now = 0, off = 1, boxes = blocksOf(b), of = b.limb .. string.match(b.shape, "^[^%.]*") .. (if b.flip then "~" else "") }
				for _, q in e.boxes do q.color, q.glow, q.real, q.of = shaded(b.color, row[2], b.glow), b.glow, b.size.X + b.size.Z, e.of end
				table.insert(worn, e)
			end
		end
	end
	rest()

	-- HOW MUCH EACH IS WORTH: the same colour close on what is under it changes little; standing off it, it's
	-- the outline; what glows and what's at the head is looked at first
	for _, e in worn do
		local b = e.b
		local p, h = b.cf.Position, b.size / 2
		local low = round[b.limb][1]
		local wide = 0
		for _, o in worn do
			if o ~= e and o.b.limb == b.limb then
				for _, q in o.boxes do
					local w = q.hi.X - q.lo.X
					if q.lo.Y <= p.Y and q.hi.Y >= p.Y and w > wide and (w < h.X * 2 or q.hi.X - q.lo.X < h.X * 2 + 0.3) then low, wide = q, w end
				end
			end
		end
		local off, other = 1, 1
		if low then
			local d = math.max(p.X + h.X - low.hi.X, low.lo.X - p.X + h.X, p.Y + h.Y - low.hi.Y, p.Z + h.Z - low.hi.Z, low.lo.Z - p.Z + h.Z)
			off, other = math.clamp(d / 0.4, 0, 1), apart(b.color, low.color)
		end
		local s = garb().row(b.shape)
		local grown = if s then math.max(b.size.X * b.size.Y, b.size.Y * b.size.Z, b.size.X * b.size.Z) / math.max(s[10] * s[11], s[11] * s[12], s[10] * s[12], 1e-3) else 1
		e.worth = math.max(e.row[1], 0.01) * grown * (0.15 + math.max(off * 0.75, other) + (if b.glow then 0.5 else 0) + (if b.limb == "Head" then 0.4 else 0))
		-- (hanging cloth is most of an outline: its folds come before anybody's buckles)
		if e.row[1] * grown > 1.1 and not e.row[3] then e.worth *= 1.6 end
	end

	-- WHAT EACH IS MADE OF: one step up at a time, whatever makes most of the picture right for its parts
	local hairRow = if hair then rowOf(hair.shape, rest) else nil
	local hairList = if hairRow then cutOf(hair, hairRow[if rich then 4 elseif crowd then #hairRow else math.min(5, #hairRow)], rest) else {}
	if #hairList > (most - bare) * 0.6 then
		-- (so few parts in all: the scalp, which comes first, and the biggest locks)
		hairList = table.move(hairList, 1, math.max(4, (most - bare) * 0.6 // 1), 1, {})
	end
	local left = most - bare - #hairList
	rest()
	local function step(e: any): (number, number)
		local had, was = if e.now > 0 then e.row[e.now][1] else 0, if e.now > 0 then e.row[e.now][2] else 1
		local best, which = 0, 0
		for i = 4, #e.row do
			local way = e.row[i]
			local more = way[1] - had
			if more > 0 and more <= left then
				local rate = (was - way[2]) * e.worth / more
				if rate > best then best, which = rate, i end
			end
		end
		return best, which
	end
	local least = if crowd then 0.02 elseif rich then 0.0006 else 0.003 -- (a part has to do this much, or it stays away)
	while true do
		local best, which, on = least, 0, nil
		for _, e in worn do
			local rate, i = step(e)
			if rate > best then best, which, on = rate, i, e end
		end
		if not on then break end
		left -= on.row[which][1] - (if on.now > 0 then on.row[on.now][1] else 0)
		on.now = which
	end

	-- ROUND THE LIMBS: the outermost of what is in one place; never two sides in one plane
	local out: { Piece } = {}
	local under: { [string]: any } = {}
	for _, e in worn do
		if e.now > 0 and e.row[e.now][3] == 1 then
			for _, q in e.boxes do table.insert(round[e.b.limb], q) end
		end
	end
	for limb, list in round do
		if #list == 0 then continue end
		table.sort(list, function(a, b)
			if a.body ~= b.body then return a.body == true end
			if a.body or math.abs(a.wide - b.wide) < 1e-4 then return a.lo.Y < b.lo.Y end
			return a.wide < b.wide
		end)
		-- (as good as equally wide, a vest and its shirt: the one that is wider in truth is over the other)
		for _ = 1, 2 do
			for i = 1, #list - 1 do
				local a, b = list[i], list[i + 1]
				if not a.body and a.real > b.real + 0.02 and b.wide < a.wide + 0.06 then list[i], list[i + 1] = b, a end
			end
		end
		local kept = {}
		for i, a in list do
			local gone = false
			for k = i + 1, #list do
				local b = list[k]
				if a.lo.Y >= b.lo.Y - 0.03 and a.hi.Y <= b.hi.Y + 0.03 and a.lo.X >= b.lo.X - 0.01 and a.hi.X <= b.hi.X + 0.01 and a.lo.Z >= b.lo.Z - 0.01 and a.hi.Z <= b.hi.Z + 0.01 then
					gone = true
					break
				end
			end
			if not gone then table.insert(kept, a) end
		end
		for i, a in kept do
			for k = 1, i - 1 do
				local b = kept[k]
				if a.lo.Y < b.hi.Y and b.lo.Y < a.hi.Y then
					-- (it's over that one: a hair further out, wherever it was a hair further in)
					-- (no skin past a shirt: over the body itself, wherever it was further in)
					local reach = if b.body then 1 else 0.09
					local function low(x: number, y: number): number return if x > y - 0.012 and x < y + reach then y - 0.014 else x end
					local function high(x: number, y: number): number return if x < y + 0.012 and x > y - reach then y + 0.014 else x end
					a.lo = V3(low(a.lo.X, b.lo.X), a.lo.Y, low(a.lo.Z, b.lo.Z))
					a.hi = V3(high(a.hi.X, b.hi.X), a.hi.Y, high(a.hi.Z, b.hi.Z))
				end
			end
			a.size, a.cf = a.hi - a.lo, CFrame.new((a.lo + a.hi) / 2)
			table.insert(out, { limb = limb, shape = "Block", size = a.size, cf = a.cf, color = a.color, glow = a.glow })
		end
		under[limb] = kept
	end
	local function add(b: any, list: { any }, dyed: ((number, any) -> Color3)?)
		for i, q in list do
			table.insert(out, { limb = b.limb, shape = q.shape, size = q.size, cf = q.cframe, color = shaded(if dyed then dyed(i, q) else b.color, q.shade or 1, b.glow), glow = b.glow })
		end
	end
	if hair then
		local mode, second = garb().tintOf(hair.tint)
		local y, h = hair.cf.Position.Y, hair.size.Y / 2
		add(hair, hairList, if mode and second then function(i: number, q: any): Color3
			-- (two colours: a lock has the one just past its middle)
			local at, s = q.cframe.Position, q.size
			local v = (if s.X >= s.Y and s.X >= s.Z then q.cframe.XVector * s.X elseif s.Y >= s.Z then q.cframe.YVector * s.Y else q.cframe.ZVector * s.Z) * 0.32
			local crown = V3(0, 0.3, 0)
			if (at - v - crown).Magnitude > (at + v - crown).Magnitude then v = -v end
			local scalp = math.min(s.X, s.Y, s.Z) > 0.6 or math.max(s.X, s.Y, s.Z) > 1.2 and at.Magnitude < 0.5
			local tip = if scalp then 0 else math.clamp(((at + v * 0.4 - crown).Magnitude - 0.72) / 0.5, 0, 0.85)
			local e = if scalp then at else at + v * 0.5
			return hair.color:Lerp(second, garb().tintAt(mode, e.X, e.Y, e.Z, y - h, y + h, tip, if i % 5 == 0 and not scalp then 1 else 0))
		end else nil)
	end

	-- WHAT STANDS OFF THEM
	table.sort(worn, function(a, b)
		if a.worth ~= b.worth then return a.worth > b.worth end
		return a.b.shape < b.b.shape
	end)
	local laid: { [string]: { any } } = {} -- (a garment -> what of it is there already, the bigger pieces)
	for _, e in worn do
		if e.now == 0 then continue end
		local list = {}
		local own = laid[e.of]
		-- (what it's worn over: its own cloth, and the blocks round the limb that are narrower than its own)
		local on = if own then table.clone(own) else {}
		for _, k in under[e.b.limb] or {} do
			if k.of == e.of or e.boxes[1] and (k.body or k.wide < e.boxes[1].wide) then table.insert(on, k) end
		end
		for _, q0 in cutOf(e.b, e.row[e.now], rest) do
			local q = q0
			if #on > 0 then
				local by = risen(q.cframe.Position, on)
				if by.Magnitude > 0 then
					q = table.clone(q0)
					q.cframe = q0.cframe + by
				end
			end
			-- (inside a block: nobody sees it)
			local p = if q.solid then q.cframe.Position else q.cframe * V3(q.size.X / 2, 0, 0)
			local h = V3(0, 0, 0)
			if q.solid then
				local a, b, c = q.cframe.XVector * (q.size.X / 2), q.cframe.YVector * (q.size.Y / 2), q.cframe.ZVector * (q.size.Z / 2)
				h = V3(math.abs(a.X) + math.abs(b.X) + math.abs(c.X), math.abs(a.Y) + math.abs(b.Y) + math.abs(c.Y), math.abs(a.Z) + math.abs(b.Z) + math.abs(c.Z))
			end
			local hid = false
			for _, k in under[e.b.limb] or {} do
				if p.X - h.X > k.lo.X + 0.005 and p.X + h.X < k.hi.X - 0.005 and p.Y - h.Y > k.lo.Y and p.Y + h.Y < k.hi.Y and p.Z - h.Z > k.lo.Z + 0.005 and p.Z + h.Z < k.hi.Z - 0.005 then
					hid = true
					break
				end
			end
			if not hid then table.insert(list, q) end
		end
		if #out + #list <= most then
			add(e.b, list)
			if e.row[1] > 0.4 then
				own = own or {}
				for _, q in list do
					local z = q.size
					if math.max(z.X * z.Y, z.Y * z.Z, z.X * z.Z) > 0.12 then table.insert(own, { size = z, cf = q.cframe }) end
				end
				laid[e.of] = own
			end
		end
		rest()
	end
	return out
end

local PLASTIC, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon
local function mark(p: BasePart)
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
	p:SetAttribute("GarbLaid", true) -- (laid by the clothes: nothing to dress, client/KitDresser)
	p:SetAttribute("Dressed", true)
	p:SetAttribute("WorldPiece", "garb")
end
-- the face in its simple parts; the further off, the less of it
local function faceOf(model: Instance, box: Instance, most: number): number
	pcall(function()
		(require :: any)(script.Parent:WaitForChild("R6Rig")).plainFace(model, box)
	end)
	local n, eyes = 0, 0
	for _, p in box:GetChildren() do
		if p:IsA("BasePart") then
			local kind, area = p:GetAttribute("FaceKind"), p.Size.X * p.Size.Y
			local iris = kind == "iris" or kind == "glow"
			if iris then eyes += 1 end
			if most < 90 and not (kind == "white" or iris and eyes % 2 == 1) or most < 300 and most ~= GarbWedges.MOST.small and area < 0.0024 and kind ~= "mouth" and kind ~= "brow" then
				p:Destroy()
				continue
			end
			mark(p)
			n += 1
		end
	end
	return n
end
local function piece(q: Piece): BasePart
	local p: BasePart
	if q.shape == "Wedge" then
		p = Instance.new("WedgePart") :: any
	elseif q.shape == "Block" then
		p = Instance.new("Part")
	else
		p = Solids.part(q, q.size)
	end
	p.Name = "GarbWedge"
	mark(p)
	p.CastShadow = not q.glow and math.max(q.size.Y * q.size.Z, q.size.X * q.size.Z, q.size.X * q.size.Y) > 0.7
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = q.size
	p.Color = q.color
	p.Material = if q.glow then NEON else PLASTIC
	return p
end

function GarbWedges.build(model: Instance, most: number, breathe: (() -> ())?): (Folder?, { BasePart })
	local rest = breathe or function() end
	local look = GarbFar.read(model)
	rest()
	local box = Instance.new("Folder")
	box.Name = GarbWedges.NAME
	local one: { [string]: BasePart } = {} -- (a part of each limb)
	local face = if look.limbs.Head then faceOf(model, box, most) else 0
	one.Head = box:FindFirstChild("FaceBit") :: BasePart
	rest()
	for i, q in GarbWedges.plan(look, most - face, breathe) do
		local limb = look.limbs[q.limb]
		if not limb then continue end
		local p = piece(q)
		p:SetAttribute("Limb", q.limb)
		p.Anchored = false
		p.CFrame = limb.CFrame * q.cf
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = limb, p, q.cf
		w.Parent = p
		p.Parent = box
		if not one[q.limb] and not q.glow then one[q.limb] = p end
		if i % 12 == 0 then rest() end
	end
	local list = {}
	for _, p in one do table.insert(list, p) end
	if #box:GetChildren() == face then
		box:Destroy()
		return nil, {}
	end
	return box, list
end

function GarbWedges.still(model: Instance, most: number): Model?
	local box = GarbWedges.build(model, most)
	if not box then return nil end
	local out = Instance.new("Model")
	out.Name = "PlainBody"
	for _, p in box:GetChildren() do
		if p:IsA("BasePart") then
			for _, w in p:GetChildren() do
				if w:IsA("Weld") or w:IsA("WeldConstraint") then w:Destroy() end
			end
			p.Anchored = true
			p.Parent = out
		end
	end
	box:Destroy()
	return out
end

return GarbWedges
