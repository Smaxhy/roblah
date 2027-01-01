--[[
	WHERE EACH WEAPON'S EFFECTS START (Hunter/WeaponKit's Attachments), on @lune/roblox:
		lune run tests/weapon_points_check [-- all | <weapon id>...]
	Every weapon is built on an R6 rig and each of its marks is measured against its own meshes
	(tools/blender/out/weapon_mesh.json.gz), on each arm:
	  - every weapon has Tip, Grip, EdgeBase and EdgeTip; what shoots has a Muzzle, what casts a Focus
	  - a mark is on (or just off) the model, never left at a part's or an arm's middle
	  - Tip is at the far end; a trail runs along the striking part, from near the hand outward
	  - a mark that points somewhere (its LookVector) points away from the hand, or where it shoots
	  - the left hand's weapon has its own marks; a shield's trail is on the shield
	"all" prints every wrong one, not only the first few.
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("./loader")
process.env.LIFESIM_PACK = "BitLeveling"
Loader.globals = {
	Instance = roblox.Instance, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Weapons = Loader.require(shared.Hunter.Weapons)
local WeaponKit = Loader.require(shared.Hunter.WeaponKit)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local MESH = serde.decode("json", serde.decompress("gzip", fs.readFile("tools/blender/out/weapon_mesh.json.gz")))
-- (and those packed after them: Hunter/WeaponPack/More, Hunter/WeaponPack/Carnival)
for _, beside in { "more", "carnival", "sky" } do
	for role, m in serde.decode("json", serde.decompress("gzip", fs.readFile("tools/blender/out/weapon_mesh_" .. beside .. ".json.gz"))) do
		MESH[role] = m
	end
end

local all, only = false, {}
for _, a in process.args do
	if a == "all" then
		all = true
	elseif a ~= "--" then
		only[a] = true
	end
end

-- the distance from a point to a triangle (Ericson)
local function toTri(px, py, pz, a, b, c)
	local abx, aby, abz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	local acx, acy, acz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
	local apx, apy, apz = px - a[1], py - a[2], pz - a[3]
	local d1, d2 = abx * apx + aby * apy + abz * apz, acx * apx + acy * apy + acz * apz
	local v, w = 0, 0
	local bpx, bpy, bpz = px - b[1], py - b[2], pz - b[3]
	local d3, d4 = abx * bpx + aby * bpy + abz * bpz, acx * bpx + acy * bpy + acz * bpz
	local cpx, cpy, cpz = px - c[1], py - c[2], pz - c[3]
	local d5, d6 = abx * cpx + aby * cpy + abz * cpz, acx * cpx + acy * cpy + acz * cpz
	local va, vb, vc = d3 * d6 - d5 * d4, d5 * d2 - d1 * d6, d1 * d4 - d3 * d2
	if d1 <= 0 and d2 <= 0 then
		-- a
	elseif d3 >= 0 and d4 <= d3 then
		v = 1
	elseif vc <= 0 and d1 >= 0 and d3 <= 0 then
		v = d1 / (d1 - d3)
	elseif d6 >= 0 and d5 <= d6 then
		w = 1
	elseif vb <= 0 and d2 >= 0 and d6 <= 0 then
		w = d2 / (d2 - d6)
	elseif va <= 0 and d4 - d3 >= 0 and d5 - d6 >= 0 then
		w = (d4 - d3) / ((d4 - d3) + (d5 - d6))
		v = 1 - w
	else
		local s = va + vb + vc
		if s ~= 0 then
			v, w = vb / s, vc / s
		end
	end
	local dx, dy, dz = apx - abx * v - acx * w, apy - aby * v - acy * w, apz - abz * v - acz * w
	return dx * dx + dy * dy + dz * dz
end

local wrong, wrongIds, nWrong = {}, {}, 0
local function bad(id, what)
	nWrong += 1
	if not wrongIds[id] then
		wrongIds[id] = {}
	end
	table.insert(wrongIds[id], what)
end
local SHOOT = { bow = true, longbow = true, recurve = true, compound = true, crossbow = true, arbalest = true, handbows = true, blowgun = true }
local CAST = { spell = true, heal = true, gust = true }
-- (their point isn't their far end)
-- how far off the model each mark may be (a glow's middle may be a hollow's; a Tip or a Muzzle just ahead of it)
local AFLOAT = { palm = true, palmpair = true, hover = true, book = true } -- (over the palm: the hand holds air)
local HOOKED = { scythe = true, sickles = true, warpick = true, kusarigama = true, karambit = true, axes = true, axe = true, greataxe = true, bardiche = true, halberd = true, throwingaxes = true, chakram = true, shuriken = true, whip = true, bolas = true }
local OFF = { EdgeBase = 0.2, EdgeTip = 0.2, Tip = 0.3, Grip = 0.3, OffGrip = 0.2, Muzzle = 0.4, Focus = 0.6, StrikeFace = 0.25, ShieldFace = 0.35, KnuckleL = 0.35, KnuckleR = 0.35, Gem = 0.3, Star = 0.6, Core = 0.6, Halo = 0.9, RingPivot = 0.9, HammerCore = 0.6, Furnace = 0.4, Spine = 0.3, TrailTop = 0.35, TrailBottom = 0.35 }
local seen, marks = 0, 0
for _, w in Weapons.list do
	if next(only) and not only[w.id] then
		continue
	end
	local d = WeaponKit.of(w)
	if not d then
		bad(w.id, "has no design")
		continue
	end
	seen += 1
	local rig = R6Rig.build({}, { weapon = { base = w.id, stars = 1, shiny = false } })
	local fx = Weapons.FAMILIES[w.family].fx
	-- which arm a piece is on: up its weld (or its pivot's joint) to the wrist
	local function up(p)
		local j = p:FindFirstChildOfClass("WeldConstraint") or p:FindFirstChildOfClass("Motor6D")
		return j and j.Part0
	end
	local function armOf(p)
		local n = 0
		while p and p:GetAttribute("WeaponPiece") and n < 6 do
			p, n = up(p), n + 1
		end
		return if not p then "none" elseif string.find(p.Name, "Left") then "left" elseif string.find(p.Name, "Right") then "right" else "body"
	end
	local arms = {}
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("WeaponPiece") then
			local a = armOf(p)
			local g = arms[a]
			if not g then
				g = { tris = {}, still = {}, marks = {}, limb = rig:FindFirstChild(if a == "left" then "Left Arm" else "Right Arm"), focus = {} }
				arms[a] = g
			end
			if p:GetAttribute("KitWeapon") then
				local m = MESH[p:GetAttribute("MeshRole")]
				local vs = {}
				-- (a bow is measured drawn, its arrow turned straight)
				local cf, on = p.CFrame, up(p)
				local j = on and on:GetAttribute("WeaponPivot") and on:FindFirstChildOfClass("Motor6D")
				if j and j:GetAttribute("Rest") then
					cf = j.Part0.CFrame * j.C0 * on.CFrame:ToObjectSpace(cf)
				end
				for i = 1, #m.v, 3 do
					local q = cf * roblox.Vector3.new(m.v[i] * p.Size.X, m.v[i + 1] * p.Size.Y, m.v[i + 2] * p.Size.Z)
					table.insert(vs, { q.X, q.Y, q.Z })
				end
				for i = 1, #m.t, 3 do
					local t = { vs[m.t[i] + 1], vs[m.t[i + 1] + 1], vs[m.t[i + 2] + 1] }
					table.insert(g.tris, t)
					if not j or not on:GetAttribute("WeaponPivot") then
						table.insert(g.still, t)
					end
				end
			end
			if p:GetAttribute("WeaponFocus") then
				table.insert(g.focus, p)
			end
			for _, at in p:GetChildren() do
				if at:IsA("Attachment") then
					g.marks[at.Name] = { cf = p.CFrame * at.CFrame, own = at.CFrame, part = p }
				end
			end
		end
	end
	for a, g in arms do
		if a == "none" then
			bad(w.id, "has loose pieces")
		end
		if #g.tris == 0 and a ~= "none" then
			continue
		end
		local shield = a == "left" and string.sub(d.hold, 1, 6) == "shield"
		local where = if a == "left" and d.hold ~= "bow" then "left " else ""
		local tag = if a == "left" and not d.both and d.hold ~= "bow" then "L" else "R"
		-- (built upright: the limb's frame times the hold's is the design's own space)
		local frame = g.limb.CFrame * WeaponKit.frame(d, tag)
		local function near(p)
			local best = math.huge
			for _, t in g.tris do
				local q = toTri(p.X, p.Y, p.Z, t[1], t[2], t[3])
				if q < best then
					best = q
				end
			end
			return math.sqrt(best)
		end
		local ahead = if d.hold == "bow" then roblox.Vector3.new(0, 0, -1) elseif d.hold == "worn" or d.hold == "shieldfist" or (d.hold == "chain" and a == "left") then roblox.Vector3.new(0, -1, 0) else roblox.Vector3.new(0, 1, 0)
		if shield then
			ahead = roblox.Vector3.new(1, 0, 0)
		end
		local far, lo, hi = -math.huge, { 9, 9, 9 }, { -9, -9, -9 }
		-- (the far end of what is on the arm: sparks and pages that float past it don't count)
		for _, t in if #g.still > 0 then g.still else g.tris do
			for _, v in t do
				local q = frame:PointToObjectSpace(roblox.Vector3.new(v[1], v[2], v[3]))
				far = math.max(far, q:Dot(ahead))
				for k, n in { q.X, q.Y, q.Z } do
					lo[k], hi[k] = math.min(lo[k], n), math.max(hi[k], n)
				end
			end
		end
		local long = math.max(hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3])
		local at = {}
		for name, m in g.marks do
			marks += 1
			local p = m.cf.Position
			if p ~= p then
				bad(w.id, where .. name .. " is nowhere")
				continue
			end
			at[name] = frame:PointToObjectSpace(p)
			local off = near(p)
			local most = if name == "Grip" and AFLOAT[d.hold] then 0.6 else OFF[name]
			if not most then
				bad(w.id, where .. name .. " is a mark nobody knows")
			elseif off > most then
				bad(w.id, string.format("%s%s is %.2f off the model", where, name, off))
			end
			if name ~= "TrailTop" and name ~= "TrailBottom" then
				local look = frame:VectorToObjectSpace(m.cf.LookVector)
				local want = if name == "StrikeFace" then roblox.Vector3.new(0, 0, -1) elseif name == "ShieldFace" then roblox.Vector3.new(1, 0, 0) else ahead
				if look:Dot(want) < 0.9 then
					bad(w.id, where .. name .. " points the wrong way")
				end
			end
		end
		local need = if shield then { "ShieldFace" } else { "Tip", "Grip", "EdgeBase", "EdgeTip" }
		if SHOOT[w.family] then
			table.insert(need, "Muzzle")
		elseif CAST[fx] and w.family ~= "parasol" then
			table.insert(need, "Focus")
		end
		for _, n in need do
			if not at[n] then
				bad(w.id, where .. "has no " .. n)
			end
		end
		if at.Tip and not shield and not HOOKED[w.family] and at.Tip:Dot(ahead) < far - math.max(0.35, long * 0.12) then
			bad(w.id, string.format("%sTip is %.2f short of the end (%.2f)", where, far - at.Tip:Dot(ahead), far))
		end
		local T, B = at.TrailTop, at.TrailBottom
		if not T or not B then
			bad(w.id, where .. "has no trail")
		else
			local len = (T - B).Magnitude
			if len < math.min(0.4, long * 0.4) then
				bad(w.id, string.format("%strail is only %.2f long of %.2f", where, len, long))
			end
			if not shield and not HOOKED[w.family] and not SHOOT[w.family] and d.hold ~= "worn" and d.hold ~= "shieldfist" and d.hold ~= "tonfa" and T:Dot(ahead) <= B:Dot(ahead) then
				bad(w.id, where .. "trail runs backwards")
			end
		end
		if #g.focus == 0 then
			bad(w.id, where .. "has nothing its aura comes from")
		end
	end
	rig:Destroy()
end
local ids = {}
for id in wrongIds do
	table.insert(ids, id)
end
table.sort(ids)
for i, id in ids do
	if all or i <= 12 then
		print("  FAIL  " .. id .. ": " .. table.concat(wrongIds[id], "; "))
	end
end
print(string.format("%s %d weapons, %d marks measured: %d wrong on %d weapons", if nWrong == 0 then "  ok   " else "  FAIL ", seen, marks, nWrong, #ids))
if nWrong > 0 then
	process.exit(1)
end
