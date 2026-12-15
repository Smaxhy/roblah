--[[
	EVERY HAIRCUT UNDER EVERY HAT (BitLeveling): the hair as the player sees it (the kit's sculpted
	cuts, as tools/blender/out/kit_mesh.json draws them) against the Outfit's headwear (Hunter/Outfit:
	the meshes the client lofts over their invisible parts), on @lune/roblox instances:
		lune run tests/hair_fit_check
	For every sculpted cut, under every headwear that doesn't hide the hair, on a plain look and on
	some class gear:
	  1. no hair comes out through a hat (a gat's crown and brim, a mage's cone, a beret, a mitre, a
	     veil, a straw hat): above the hat's lower edge, no point of the hair further out from the
	     hat's middle than the hat's own surface that way (an open front, a veil's, shows what's in it)
	  2. a band round the head (a circlet, a crown, a bandana) sits on the hair: none of the hair
	     out past it at its height (all round: a tail, a crest or a lock may come out from under
	     it), and it isn't out in the air either (its inside within 0.12 of the hair, or of the head
	     where there's none, at least half of the way round: a band rests on the widest of an uneven
	     cut, a bob's sides or a head of locs, and clears the thinner parts between)
	  3. a halo floats over the hair, and the round head never comes through a hat
	  4. the hair is there (a cut under a hat is squashed or tucked, never lost: a cut with its sides
	     bare may go under a hat whole), and only once: with a sculpted cut, no block piece's
	     feature mesh (a spike, a tail, a bun) is drawn over it as well
	A broken pairing is listed with what broke and how much.
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local V3 = roblox.Vector3

Loader.globals = {
	Instance = I, Vector3 = V3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum,
	UDim = roblox.UDim, UDim2 = roblox.UDim2, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function()
		return {}
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Looks = Loader.require(shared.Hunter.Looks)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local Outfit = Loader.require(shared.Hunter.Outfit)

local fails = 0
local function check(ok: boolean, what: string, detail: string?)
	if ok then
		print("  ok    " .. what)
	else
		fails += 1
		print("  FAIL  " .. what .. (if detail then "\n        " .. detail else ""))
	end
end

local meshJson = serde.decode("json", fs.readFile("tools/blender/out/kit_mesh.json"))
local kit = I.new("Model")
kit.Name = MeshLibrary.KIT_NAME
for _, role in MeshLibrary.ROLES do
	local m = I.new("MeshPart")
	m.Name = role
	m.Parent = kit
end

-- the points of a dressed kit mesh (its vertices in its part's box), in the head's space
local function kitPoints(head: BasePart, p: BasePart, out: { Vector3 })
	local m = meshJson.roles[p:GetAttribute("KitRole")]
	if not m then
		return
	end
	local rel = head.CFrame:ToObjectSpace(p.CFrame)
	local v, s = m.v, p.Size
	for i = 1, #v, 3 do
		table.insert(out, rel * V3.new(v[i] * s.X, v[i + 1] * s.Y, v[i + 2] * s.Z))
	end
end
-- the points of an Outfit piece's mesh, and over its faces, in the head's space
local function outfitPoints(head: BasePart, p: BasePart, out: { Vector3 })
	local s = Outfit.shape(p:GetAttribute("OutfitShape"))
	local rel = head.CFrame:ToObjectSpace(p.CFrame)
	local k = V3.new(p.Size.X / math.max(s.size.X, 1e-6), p.Size.Y / math.max(s.size.Y, 1e-6), p.Size.Z / math.max(s.size.Z, 1e-6))
	local pts = {}
	for i, q in s.pts do
		pts[i] = rel * ((q - s.centre) * k)
	end
	-- (sampled finer than the map's cells, however big the face)
	local function tri(a: Vector3, b: Vector3, c: Vector3)
		local n = math.clamp(math.ceil(math.max((b - a).Magnitude, (c - a).Magnitude, (c - b).Magnitude) / 0.02), 1, 80)
		for u = 0, n do
			for w = 0, n - u do
				local x, y = u / n, w / n
				table.insert(out, a + (b - a) * x + (c - a) * y)
			end
		end
	end
	for _, q in s.quads do
		tri(pts[q[1]], pts[q[2]], pts[q[3]])
		tri(pts[q[1]], pts[q[3]], pts[q[4]])
	end
	for _, t in s.caps do
		tri(pts[t[1]], pts[t[2]], pts[t[3]])
	end
end

-- the faces of an Outfit piece's mesh, in the head's space
local function outfitTris(head: BasePart, p: BasePart, out: { { Vector3 } })
	local s = Outfit.shape(p:GetAttribute("OutfitShape"))
	local rel = head.CFrame:ToObjectSpace(p.CFrame)
	local k = V3.new(p.Size.X / math.max(s.size.X, 1e-6), p.Size.Y / math.max(s.size.Y, 1e-6), p.Size.Z / math.max(s.size.Z, 1e-6))
	local pts = {}
	for i, q in s.pts do
		pts[i] = rel * ((q - s.centre) * k)
	end
	for _, q in s.quads do
		table.insert(out, { pts[q[1]], pts[q[2]], pts[q[3]] })
		table.insert(out, { pts[q[1]], pts[q[3]], pts[q[4]] })
	end
	for _, t in s.caps do
		table.insert(out, { pts[t[1]], pts[t[2]], pts[t[3]] })
	end
end

-- the hat seen from a point inside it: its faces filed by direction (cells of DEG degrees), so a
-- ray out through a point of the hair meets only the faces that way; how far out the hat's
-- furthest face is along it (nil: the hat isn't that way: the hair shows there, rightly)
local DEG = 6
local function dirCell(d: Vector3): (number, number)
	local r = d.Magnitude
	local lat = math.deg(math.asin(math.clamp(d.Y / math.max(r, 1e-9), -1, 1))) + 90
	local lon = math.deg(math.atan2(d.Z, d.X)) + 180
	return math.floor(lat / DEG), math.floor(lon / DEG)
end
local NLON = 360 // DEG
local function hatMap(tris: { { Vector3 } }, c: Vector3): any
	local cells: { [number]: { number } } = {}
	for i, t in tris do
		local la0, la1, lo0, lo1 = math.huge, -math.huge, math.huge, -math.huge
		local lons = {}
		for _, v in t do
			local a, b = dirCell(v - c)
			la0, la1 = math.min(la0, a), math.max(la1, a)
			table.insert(lons, b)
		end
		table.sort(lons)
		-- (the shortest run of longitudes that holds all three: across the seam, or all round
		-- near the poles)
		local wrap = lons[3] - lons[1] > NLON / 2
		if wrap then
			lo0, lo1 = lons[2], lons[1] + NLON
			if lons[3] - lons[2] > NLON / 2 then
				lo0, lo1 = lons[3], lons[2] + NLON
			end
			if lo1 - lo0 > NLON / 2 then
				lo0, lo1 = 0, NLON - 1
			end
		else
			lo0, lo1 = lons[1], lons[3]
		end
		if la1 >= 180 // DEG - 2 or la0 <= 1 then
			lo0, lo1 = 0, NLON - 1
		end
		for la = la0 - 1, la1 + 1 do
			for lo = lo0 - 1, lo1 + 1 do
				local id = la * 1000 + (lo % NLON)
				cells[id] = cells[id] or {}
				table.insert(cells[id], i)
			end
		end
	end
	return { cells = cells, tris = tris, c = c }
end
-- (Moller-Trumbore: how far along d from o the face is met, or nil)
local function hit(o: Vector3, d: Vector3, t: { Vector3 }): number?
	local e1, e2 = t[2] - t[1], t[3] - t[1]
	local p = d:Cross(e2)
	local det = e1:Dot(p)
	if math.abs(det) < 1e-9 then
		return nil
	end
	local inv = 1 / det
	local s = o - t[1]
	local u = s:Dot(p) * inv
	if u < -1e-6 or u > 1 + 1e-6 then
		return nil
	end
	local q = s:Cross(e1)
	local v = d:Dot(q) * inv
	if v < -1e-6 or u + v > 1 + 1e-6 then
		return nil
	end
	local dist = e2:Dot(q) * inv
	return if dist > 0 then dist else nil
end
-- (and how square on the ray meets that face: a point just over a flat brim, seen along a ray
-- that skims it, is far past it along the ray but only just off its face)
local function hatFar(map: any, q: Vector3): (number?, number)
	local d = q - map.c
	local la, lo = dirCell(d)
	local list = map.cells[la * 1000 + lo]
	if not list then
		return nil, 1
	end
	local u = d.Unit
	local far, cos = nil, 1
	for _, i in list do
		local tri = map.tris[i]
		local t = hit(map.c, u, tri)
		if t and t > (far or 0) then
			far = t
			local n = (tri[2] - tri[1]):Cross(tri[3] - tri[1])
			cos = if n.Magnitude > 1e-9 then math.abs(u:Dot(n.Unit)) else 1
		end
	end
	return far, cos
end

local hairCuts = {}
for _, h in Looks.HAIR do
	if h.kit then
		table.insert(hairCuts, h)
	end
end
local hats = {}
for _, hw in Looks.HEADWEAR do
	if hw.id ~= "none" and not hw.hidesHair and Outfit.HEADWEAR[hw.id] then
		table.insert(hats, hw.id)
	end
end
table.sort(hats)
-- (how each Outfit headwear piece meets the hair: its lids close over it, its bands go round it,
-- a halo floats over it; the rest ride on those)
local KIND = {
	cap_dome = "lid", brim = "lid", brim_wide = "lid", hat_tall = "lid", hat_cone = "lid", hat_sedge = "lid", mitre = "lid",
	beret = "lid", fur_hat = "lid", veil = "lid", hood_up = "lid", hood_peak = "lid", helm_dome = "lid", helm_full = "lid",
	bandana = "ring", circlet = "ring", crown = "ring", helm_rim = "ring", halo = "float",
}
local FEATURE = { hair_spike = true, hair_puff = true, hair_lock = true, hair_tied = true, hair_crest = true, hair_fall = true }

local BASE = { skin = "light", face = "calm", eyes = "brown", top = "hoodie", topColor = "charcoal", trim = "mana", bottom = "cargo", bottomColor = "black", shoes = "boots" }
-- (a plain look, and two classes' gear sets: their collars, mantles and hoods down round the hair)
local WEARS = {
	{ "plain", nil, {} },
	{ "mage S", { "mage", 6, 1 }, { class = "mage", rank = 6 } },
	{ "fighter B", { "fighter", 4, 2 }, { class = "fighter", rank = 4 } },
}
local only = process.args[1] ~= "--" and process.args[1] or process.args[2]

print("== every haircut under every hat that shows the hair")
print(("   %d sculpted cuts x %d headwear x %d looks"):format(#hairCuts, #hats, #WEARS))
local broken: { [string]: { string } } = { lid = {}, ring = {}, float = {}, head = {}, missing = {}, double = {} }
local worst: { [string]: number } = {}
local built = 0
for _, wear in WEARS do
	for _, hatId in hats do
		if only and only ~= hatId then
			continue
		end
		for _, cut in hairCuts do
			local look = table.clone(BASE)
			if wear[2] then
				local g = Looks.gearSet(wear[2][1], wear[2][2], wear[2][3])
				look = if g then Looks.wearSet(look, g) else look
			end
			look.hair, look.hairDye, look.headwear = cut.id, "jet", hatId
			MeshLibrary.setKit(kit)
			local o = { weapon = false, npc = true, class = wear[3].class, rank = wear[3].rank }
			local ok, rig = pcall(R6Rig.build, look, o)
			MeshLibrary.setKit(nil)
			local tag = cut.kit .. " / " .. hatId .. " / " .. wear[1]
			if not ok then
				table.insert(broken.missing, tag .. " (didn't build: " .. tostring(rig) .. ")")
				continue
			end
			built += 1
			local head = rig:FindFirstChild("Head")
			local hair, extra = {}, {}
			local lids, rings, floats = {}, {}, {}
			local hairShown, sculpted = false, false
			-- (a band on a hat (a mage's hat's band, a mitre's) is the hat's: on it, not on the hair)
			local hatted = false
			for _, p in rig:GetChildren() do
				if p:IsA("BasePart") and KIND[p:GetAttribute("OutfitShape") or ""] == "lid" then
					hatted = true
				end
			end
			for _, p in rig:GetDescendants() do
				if not p:IsA("BasePart") then
					continue
				end
				local role = p:GetAttribute("KitRole")
				if p:IsA("MeshPart") and type(role) == "string" and string.sub(role, 1, 5) == "hair_" and p.Transparency < 0.98 then
					if role == cut.kit or role == "hair_shell" or role == "hair_tied" and not FEATURE[cut.kit] then
						hairShown = true
					end
					if role == cut.kit then
						sculpted = true
					end
					if FEATURE[role] and role ~= cut.kit then
						table.insert(extra, role)
					end
					kitPoints(head, p, hair)
				end
				local key = p:GetAttribute("OutfitShape")
				if type(key) == "string" and Outfit.SHAPES[key] and Outfit.SHAPES[key].limb == "head" then
					local kind = KIND[key]
					if kind == "lid" then
						table.insert(lids, p)
						hatted = true
					elseif kind == "ring" and not hatted then
						table.insert(rings, p)
					elseif kind == "float" then
						table.insert(floats, p)
					end
				end
			end
			-- 4: there, and once
			local bare = R6Rig.BLOCK_STYLES[cut.fallback] and R6Rig.BLOCK_STYLES[cut.fallback].bare
			if not hairShown and not (bare and #lids > 0) then
				table.insert(broken.missing, tag)
			end
			if #extra > 0 and sculpted then
				table.insert(broken.double, tag .. " (" .. table.concat(extra, ", ") .. ")")
			end
			-- 1, 3: out through a hat
			if #lids > 0 then
				local tris = {}
				local rim = math.huge
				for _, p in lids do
					outfitTris(head, p, tris)
				end
				for _, t in tris do
					rim = math.min(rim, t[1].Y, t[2].Y, t[3].Y)
				end
				-- (seen from the head's axis at the hat's lower edge)
				local map = hatMap(tris, V3.new(0, rim, 0))
				local c = map.c
				local function through(points: { Vector3 }, tol: number): (number, number)
					local n, most = 0, 0
					for _, q in points do
						if q.Y > rim + 0.04 then
							local f, cos = hatFar(map, q)
							if f then
								-- (how far off the hat's face it is)
								local over = ((q - c).Magnitude - f) * cos
								if over > tol then
									n += 1
									most = math.max(most, over)
								end
							end
						end
					end
					return n, most
				end
				local n, most = through(hair, 0.03)
				if n >= 6 then
					table.insert(broken.lid, ("%s (%d points, up to %.2f)"):format(tag, n, most))
					worst[tag] = most
				end
				-- (the round head, sampled)
				local headPts = {}
				for y = -0.6, 0.62, 0.04 do
					local r = R6Rig.headRadius(y)
					for a = 0, 350, 10 do
						table.insert(headPts, V3.new(r * math.cos(math.rad(a)), y, r * math.sin(math.rad(a))))
					end
				end
				local hn, hmost = through(headPts, 0.02)
				if hn >= 4 then
					table.insert(broken.head, ("%s (%d points, up to %.2f)"):format(tag, hn, hmost))
				end
			end
			-- 2: bands on the hair
			for _, p in rings do
				local rp = {}
				outfitPoints(head, p, rp)
				local lo, hi = math.huge, -math.huge
				local outR: { [number]: number } = {}
				local inR: { [number]: number } = {}
				for _, q in rp do
					lo, hi = math.min(lo, q.Y), math.max(hi, q.Y)
				end
				for _, q in rp do
					local b = math.floor((math.deg(math.atan2(q.Z, q.X)) + 180) / 10)
					local r = math.sqrt(q.X * q.X + q.Z * q.Z)
					outR[b] = math.max(outR[b] or 0, r)
					inR[b] = math.min(inR[b] or math.huge, r)
				end
				local hairR: { [number]: number } = {}
				local n, most = 0, 0
				local sunkBins: { [number]: boolean } = {}
				for _, q in hair do
					if q.Y > lo + 0.02 and q.Y < hi - 0.02 then
						local b = math.floor((math.deg(math.atan2(q.Z, q.X)) + 180) / 10)
						local r = math.sqrt(q.X * q.X + q.Z * q.Z)
						hairR[b] = math.max(hairR[b] or 0, r)
						if outR[b] and r > outR[b] + 0.03 then
							sunkBins[b] = true
							n += 1
							most = math.max(most, r - outR[b])
						end
					end
				end
				local gap, airy = 0, 0
				local rHead = R6Rig.headRadius(math.clamp(lo, -0.6, 0.6))
				for b, r in inR do
					local under = math.max(hairR[b] or 0, rHead)
					if r - under > 0.12 then
						airy += 1
						gap = math.max(gap, r - under)
					end
				end
				-- (all round it, not one tail, crest or lock coming out from under it, as hair does)
				local spread = 0
				for _ in sunkBins do
					spread += 1
				end
				if n >= 6 and spread >= 8 then
					table.insert(broken.ring, ("%s: %s sunk in the hair (%d points, up to %.2f)"):format(tag, p.Name, n, most))
				end
				if airy > 18 then
					table.insert(broken.ring, ("%s: %s out in the air (%d of 36 ways round, up to %.2f off)"):format(tag, p.Name, airy, gap))
				end
			end
			for _, p in floats do
				local fp = {}
				outfitPoints(head, p, fp)
				local low = math.huge
				for _, q in fp do
					low = math.min(low, q.Y)
				end
				local top = -9
				for _, q in hair do
					if math.sqrt(q.X * q.X + q.Z * q.Z) < 0.6 then
						top = math.max(top, q.Y)
					end
				end
				if low < top + 0.02 then
					table.insert(broken.float, ("%s: %s in the hair (%.2f under its top)"):format(tag, p.Name, top - low))
				end
			end
			rig:Destroy()
		end
	end
end
print(("   %d rigs built"):format(built))
local function list(key: string): string?
	local l = broken[key]
	if #l == 0 then
		return nil
	end
	local shown = {}
	for i = 1, math.min(#l, 40) do
		shown[i] = l[i]
	end
	return table.concat(shown, "\n        ") .. (if #l > 40 then ("\n        ... and %d more"):format(#l - 40) else "")
end
check(#broken.lid == 0, ("no hair comes out through a hat (%d pairings broken)"):format(#broken.lid), list("lid"))
check(#broken.ring == 0, ("every band round the head sits on the hair, not in it or out in the air (%d broken)"):format(#broken.ring), list("ring"))
check(#broken.float == 0, ("halos float over the hair (%d broken)"):format(#broken.float), list("float"))
check(#broken.head == 0, ("the round head never comes through a hat (%d broken)"):format(#broken.head), list("head"))
check(#broken.missing == 0, ("the cut is there under every headwear (%d missing)"):format(#broken.missing), list("missing"))
check(#broken.double == 0, ("a sculpted cut's spikes, tails and buns are drawn once (%d drawn twice)"):format(#broken.double), list("double"))

print(if fails == 0 then "\nhair_fit_check: all ok" else ("\nhair_fit_check: %d failed"):format(fails))
process.exit(if fails == 0 then 0 else 1)
