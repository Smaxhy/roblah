--!optimize 2
--[[
	A WEAPON IN SOMEONE ELSE'S HAND AS ONE OR TWO MESHES (BitLeveling, client). Hunter/WeaponKit's weapons are 3 to 22
	pieces, each of one color, and each is one more thing to draw and to move; in a street of thirty that was most of
	what a person cost. Here the pieces that never move against each other (a hand's, and each floating part's) are put
	together in their own colors: what shines, what is metal, and the rest. Made once for a weapon in its colors, and
	shared by everyone who carries it so.
		"lite"  its lighter meshes, near by        "box"  its plain blocks, far off (the same blocks, as one)
	The sockets, their marks and their joints stay as they are, so grips, holsters, trails and lights know nothing of it.
	Your own weapon, a menu's and a film's keep their pieces (client/KitDresser says whose are joined).

		ArmJoin.sets(model, way)    -> { { hand, parts, lanes = { { key, list, lead, size, at, ... } } } }
		ArmJoin.make(lane, rest)    a lane's mesh, for Hunter/KitFromData.fill
		ArmJoin.lay(model, way, L)  -> laid, { [MeshId] = true } that wait for theirs, missed     (Hunter/MeshLibrary.dress)
]]
local ArmJoin = {}
local WeaponKit = require(script.Parent:WaitForChild("WeaponKit")) :: any
local KitCodec = require(script.Parent:WaitForChild("KitCodec")) :: any

-- (weapons that come apart while they are used: client/ArchFx/Arms colors THE SYSTEM's six piece by piece, and
-- client/GearFx throws a piece of these)
ArmJoin.APART = { antler_axe = true, first_key = true, skiff_anchor = true, bell_jelly_lamp = true, toadstool_parasol = true, lantern_on_a_chain = true }
function ArmJoin.may(id: string): boolean
	return not ArmJoin.APART[id] and string.sub(id, 1, 3) ~= "bn_"
end

local V3 = Vector3.new
local function v3(t: any): Vector3
	return V3(t[1], t[2], t[3])
end

function ArmJoin.sets(model: Instance, way: string): { any }
	local box = way == "box"
	local hands: { [string]: any } = {}
	local order = {}
	if model:GetAttribute("ArmsApart") then
		return order
	end
	for _, p in model:GetChildren() do
		local mine = p:GetAttribute(if box then "KitBox" else "KitPiece")
		if type(mine) ~= "string" or not p:GetAttribute(if box then "KitBlock" else "KitWeapon") then
			continue
		end
		local id, tag, n = string.match(mine, "^(.-):(%u):(%d+)$")
		local hand = string.match(tostring(p:GetAttribute(if box then "MeshCover" else "MeshId")), "^Kit%d+_")
		local d = id and ArmJoin.may(id) and WeaponKit.design(id)
		local row = d and (if box then d.boxes else d.meshes)[tonumber(n) :: number]
		if not row or not hand then
			continue
		end
		local h = hands[hand]
		if not h then
			h = { hand = hand, parts = {}, lanes = {}, by = {}, all = 0, dressed = 0 }
			for _, r in if box then d.boxes else d.meshes do
				h.all += if r.arm == tag then 1 else 0
			end
			hands[hand] = h
			table.insert(order, h)
		end
		table.insert(h.parts, p)
		h.dressed += if p:GetAttribute("Dressed") then 1 else 0
		local look = if (p :: BasePart).Material == Enum.Material.Neon then "N" elseif (p :: BasePart).Material == Enum.Material.Metal then "M" else "S"
		local at = (row.pivot or "-") .. look
		local lane = h.by[at]
		if not lane then
			lane = { way = way, look = look, list = {}, text = { way, id, tag, at } }
			h.by[at] = lane
			table.insert(h.lanes, lane)
		end
		table.insert(lane.list, { p = p, row = row, n = tonumber(n), role = if box then nil else row.lite or row.mesh, color = (p :: BasePart).Color, refl = (p :: BasePart).Reflectance })
	end
	for _, h in order do
		for _, lane in h.lanes do
			table.sort(lane.list, function(a, b)
				return a.n < b.n
			end)
			local lo, hi, big, sum, shine = V3(1e9, 1e9, 1e9), V3(-1e9, -1e9, -1e9), 0, 0, 0
			for _, e in lane.list do
				local at, s = v3(e.row.at), e.row.size
				lo, hi = lo:Min(at - s / 2), hi:Max(at + s / 2)
				local area = s.X * s.Y + s.Y * s.Z + s.X * s.Z
				sum += area
				shine += area * e.refl
				if area > big then
					big, lane.lead = area, e
				end
				lane.shadow = lane.shadow or (e.p :: BasePart).CastShadow
				table.insert(lane.text, e.n .. e.color:ToHex())
			end
			lane.at, lane.size = (lo + hi) / 2, (hi - lo):Max(V3(0.001, 0.001, 0.001))
			lane.refl = math.round(shine / math.max(sum, 1e-6) * 100) / 100
			lane.key = table.concat(lane.text, " ")
		end
	end
	return order
end

local BOX = { 0, 2, 3, 0, 3, 1, 4, 5, 7, 4, 7, 6, 0, 1, 5, 0, 5, 4, 2, 6, 7, 2, 7, 3, 0, 4, 6, 0, 6, 2, 1, 3, 7, 1, 7, 5 }
local function boxOf(): any
	local buf, tri, which = buffer.create(48), buffer.create(144), buffer.create(12)
	for i = 0, 7 do
		for k = 0, 2 do
			buffer.writeu16(buf, k * 16 + i * 2, if bit32.band(i, 2 ^ k) ~= 0 then 65535 else 0)
		end
	end
	for i, v in BOX do
		buffer.writeu32(tri, (i - 1) * 4, v)
	end
	return { buf = buf, nv = 8, nt = 12, offX = 0, offY = 16, offZ = 32, tri = tri, which = which, colours = { { 255, 255, 255 } } }
end
-- how many triangles it will have (before anything is unpacked)
function ArmJoin.tris(lane: any): (number, number)
	local nt, nv = 0, 0
	for _, e in lane.list do
		local row = e.role and KitCodec.arms()[e.role]
		nv += if row then row[5] else 8
		nt += if row then row[6] else 12
	end
	return nt, nv
end
function ArmJoin.make(lane: any, rest: (() -> ())?): any
	local got, nv, nt = {}, 0, 0
	for i, e in lane.list do
		local m = if e.role then KitCodec.load(KitCodec.arms()[e.role], rest) else boxOf()
		got[i] = m
		nv += m.nv
		nt += m.nt
		if rest then
			rest()
		end
	end
	local buf, tri, which = buffer.create(nv * 6), buffer.create(nt * 12), buffer.create(nt)
	local colours, known = {}, {} :: { [number]: number }
	local v0, t0 = 0, 0
	local lo, size = lane.at - lane.size / 2, lane.size
	for i, e in lane.list do
		local m = got[i]
		local from, s = v3(e.row.at) - e.row.size / 2 - lo, e.row.size
		for k, axis in { "X", "Y", "Z" } do
			local a = (from :: any)[axis] / (size :: any)[axis] * 65535
			local b = (s :: any)[axis] / (size :: any)[axis]
			local src = if k == 1 then m.offX elseif k == 2 then m.offY else m.offZ
			local to = (k - 1) * 2 * nv + v0 * 2
			for q = 0, (m.nv - 1) * 2, 2 do
				buffer.writeu16(buf, to + q, math.clamp(math.floor(a + buffer.readu16(m.buf, src + q) * b + 0.5), 0, 65535))
			end
		end
		local T = KitCodec.triangles(m)
		for q = 0, m.nt * 3 - 1 do
			buffer.writeu32(tri, (t0 * 3 + q) * 4, buffer.readu32(T, q * 4) + v0)
		end
		-- its shades, in its own color
		local map = {}
		for k, c in m.colours or { { 255, 255, 255 } } do
			local r, g, b = math.round(c[1] * e.color.R), math.round(c[2] * e.color.G), math.round(c[3] * e.color.B)
			local key = r * 65536 + g * 256 + b
			local at = known[key]
			if not at then
				if #colours < 256 then
					table.insert(colours, { r, g, b })
					at = #colours
				else
					local off = math.huge
					for n, o in colours do
						local far = math.abs(o[1] - r) + math.abs(o[2] - g) + math.abs(o[3] - b)
						if far < off then
							at, off = n, far
						end
					end
				end
				known[key] = at
			end
			map[k - 1] = at - 1
		end
		for q = 0, m.nt - 1 do
			buffer.writeu8(which, t0 + q, map[if m.which then buffer.readu8(m.which, q) else 0])
		end
		v0 += m.nv
		t0 += m.nt
		if rest then
			rest()
		end
	end
	return {
		buf = buf, nv = nv, nt = nt, flags = 8 + 16 + 32, scale = { size.X, size.Y, size.Z },
		offX = 0, offY = 2 * nv, offZ = 4 * nv, offI = 0, tri = tri, colours = colours, which = which,
	}
end

-- ── on a model ───────────────────────────────────────────────────────────────
-- (the names its meshes are kept under, beside the pieces': Hunter/KitFromData.arm)
local names: { [string]: string } = {}
local count = 0
local LOOK = { N = Enum.Material.Neon, M = Enum.Material.Metal, S = Enum.Material.SmoothPlastic }
function ArmJoin.lay(model: Instance, way: string, L: any): (number, { [string]: boolean }, boolean)
	local laid, wait, missed = 0, {}, false
	for _, h in ArmJoin.sets(model, way) do
		-- (a hand that is there in part, still streaming in, or dressed already, is left to its pieces)
		if h.dressed > 0 or #h.parts ~= h.all then
			continue
		end
		local have, off = {}, false
		for i, lane in h.lanes do
			local name = names[lane.key]
			if not name then
				count += 1
				name = "J" .. count
				names[lane.key] = name
			end
			lane.name = name
			have[i] = L.template(name)
			off = off or L.failed(name)
		end
		if off then
			continue
		end
		local whole = true
		for i, lane in h.lanes do
			if not have[i] then
				whole = false
				-- (what it is made from: no parts, they may be gone by then)
				local list = table.create(#lane.list)
				for k, e in lane.list do
					list[k] = { row = e.row, role = e.role, color = e.color }
				end
				local nt, nv = ArmJoin.tris(lane)
				local of = { list = list, at = lane.at, size = lane.size }
				L.ask(lane.name, nv, nt, function(rest)
					return ArmJoin.make(of, rest)
				end)
			end
		end
		if not whole then
			missed = true
			for _, p in h.parts do
				if way == "lite" then
					wait[p:GetAttribute("MeshId")] = true
				end
			end
			continue
		end
		for i, lane in h.lanes do
			local lead = lane.lead
			local p = lead.p :: BasePart
			local k = p.Size.Magnitude / math.max(0.001, lead.row.size.Magnitude)
			local m = have[i]:Clone()
			m.Name = p.Name .. "Mesh"
			m:SetAttribute("KitRole", lane.name)
			m:SetAttribute("ArmJoin", way)
			m.Anchored, m.CanCollide, m.CanTouch, m.CanQuery, m.Massless = false, false, false, false, true
			m.Size = lane.size * k
			m.CFrame = p.CFrame * CFrame.new((lane.at - v3(lead.row.at)) * k)
			m.Color = Color3.new(1, 1, 1)
			m.Material = LOOK[lane.look]
			m.Reflectance = lane.refl
			m.Transparency = 0
			m.CastShadow = lane.shadow and lane.look ~= "N"
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = p, m
			w.Parent = m
			L.wear(lane.name, m)
			m.Parent = p.Parent
			for _, e in lane.list do
				e.p:SetAttribute("Dressed", true)
				e.p:SetAttribute("ArmJoined", way)
				L.hide(e.p, if e == lead then m else nil)
			end
			laid += 1
		end
	end
	return laid, wait, missed
end

return ArmJoin
