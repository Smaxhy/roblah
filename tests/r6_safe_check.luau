--[[
	THE CLOTHES NEVER BREAK THE BODY:
		lune run tests/r6_safe_check
	  1. whatever anyone wears (every option, preset, class set, armour, accessory, for a player, a
	     townsperson and an actor), the character under it is the plain R6 one: tests/r6_contract
	  2. every pose in the game (runs, dashes, rolls, every weapon family's strings and heavy blows,
	     casts, guard, falls, the saddle, Roblox's own walk and seat) keeps each limb in its socket
	  3. on the heaviest outfits, no sleeve or shoulder piece goes through the face in any of them
	  4. the street's own walkers and fighters (client/StreetMotion) only ever turn their joints
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local I, V3 = roblox.Instance, roblox.Vector3
local Lib = require("./pose_lib")
local contract = require("./r6_contract")
local Loader = require("./loader")
local shared = Lib.setup()
local R6Rig = Lib.R6Rig
local Looks = Loader.require(shared.Hunter.Looks)
local GarbSets = Loader.require(shared.Hunter.GarbSets)
local Garb = Loader.require(shared.Hunter.Garb)
local GarbFar = Loader.require(shared.Hunter.GarbFar)
local Accessories = Loader.require(shared.Hunter.Accessories)
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local Weapons = Loader.require(shared.Hunter.Weapons)
GarbFar.use(Garb.row, Garb.bend)
local kit = I.new("Model")
kit.Name = MeshLibrary.KIT_NAME
for _, role in MeshLibrary.ROLES do
	local m = I.new("MeshPart")
	m.Name = role
	m.Parent = kit
end
MeshLibrary.setKit(kit)

local fails = 0
local function check(ok: any, what: string, detail: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if not ok and detail then "\n        " .. detail else ""))
	if not ok then fails += 1 end
end
local function list(t: { string }): string
	return table.concat(t, "; ", 1, math.min(12, #t)) .. (if #t > 12 then " (+" .. #t - 12 .. " more)" else "")
end

-- ── 1. the body under every look ──
do
	local bad, n = {}, 0
	local function look(name: string, l: any, opts: any)
		n += 1
		local rig = R6Rig.build(l, opts)
		for _, f in contract(rig) do table.insert(bad, name .. ": " .. f) end
		rig:Destroy()
	end
	local base = table.clone(Looks.DEFAULT)
	local PLAYER, TOWN = { rank = 4, class = "fighter", weapon = { base = "jr_licence_blade", stars = 1 } }, { npc = true, civilian = true }
	for list, field in { TOPS = "top", BOTTOMS = "bottom", SHOES = "shoes", GLOVES = "gloves", ARMOR = "armor", HEADWEAR = "headwear", BACK = "back", EXTRAS = "extra", BUILD = "build", FIGURE = "figure", BEARD = "beard", HAIR = "hair", FACE = "face", MARKS = "marks", AURA = "aura" } do
		for _, d in Looks[list] do
			local l = table.clone(base)
			l[field] = d.id
			look(field .. " " .. tostring(d.id), l, PLAYER)
			look(field .. " " .. tostring(d.id) .. " (in town)", l, TOWN)
		end
	end
	for id in GarbSets.WORN_ARMOR do look("armor " .. id, base, { rank = 4, class = "tanker", armorGear = id }) end
	for _, a in Accessories.list do
		local l = table.clone(base)
		l.accessories = { a.id }
		look("accessory " .. a.id, l, PLAYER)
	end
	for _, p in Looks.PRESETS do look("preset " .. tostring(p.id), Looks.applyPreset(base, p.id), PLAYER) end
	for _, c in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
		for tier = 1, 6 do
			for style = 1, 3 do look(c .. " " .. tier .. "/" .. style, Looks.wearSet(base, Looks.gearSet(c, tier, style)), { class = c, rank = tier, npc = true }) end
		end
	end
	check(#bad == 0, n .. " looks: under each, the plain R6 body (six limbs, six joints, classic names, sizes, C0 and C1), and nothing worn weighs, blocks or answers a ray", list(bad))
end

-- ── the heaviest outfits ──
local HEAVY = {}
local function outfit(name: string, l: any, opts: any)
	opts.npc = true
	table.insert(HEAVY, { name = name, look = l, opts = opts })
end
do
	local base = table.clone(Looks.DEFAULT)
	for _, p in { "sable", "tor", "ione", "lyra", "vesper", "rook", "redline" } do
		if Looks.find("PRESETS", p) then outfit(p, Looks.applyPreset(base, p), {}) end
	end
	for _, c in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
		for style = 1, 3 do outfit("S " .. c .. " " .. style, Looks.wearSet(base, Looks.gearSet(c, 6, style)), { class = c, rank = 6 }) end
	end
	for _, b in { "slim", "big" } do
		local l = Looks.applyPreset(base, "tor")
		l.build = b
		outfit("tor, " .. b, l, {})
	end
end

-- the clothes of a limb as points in the limb's own space, and the head's own shape
local function clothes(rig: any): { [string]: { any } }
	local look = GarbFar.read(rig)
	local out = {}
	for limb, g in GarbFar.join(look, 1) do
		local pts = {}
		for _, m in g do
			for i = 1, #m.pos do table.insert(pts, m.pos[i]) end
		end
		out[limb] = pts
	end
	return out
end
-- how far into the round head a point is (its own space)
local function inHead(p: any): number
	if math.abs(p.Y) > 0.6 then return 0 end
	return math.max(0, 0.6 - math.sqrt(p.X * p.X + p.Z * p.Z))
end

-- one weapon to a family
local byFamily = {}
for _, w in Weapons.list or Weapons.LIST or {} do
	if not byFamily[w.family] then byFamily[w.family] = w.id end
end
local families = {}
for f in Lib.Grips.FAMILIES do table.insert(families, f) end
table.sort(families)

local worst: { [string]: { any } } = {} -- joint = { gap, act }
local LIMIT = { Neck = 0.12, ["Right Shoulder"] = 0.3, ["Left Shoulder"] = 0.3, ["Right Hip"] = 0.3, ["Left Hip"] = 0.3 }
local loose, frames, acts = {}, 0, 0
local faces: { [string]: { any } } = {}
local function socket(rig: any, act: any, joints: any)
	local ms = Lib.base(rig)
	frames += 1
	for name, cap in LIMIT do
		local gap = (joints[name].Position - (Lib.rest :: any)[name]).Magnitude
		if not worst[name] or gap > worst[name][1] then worst[name] = { gap, act.name } end
		if gap > cap then loose[act.name .. ": " .. name] = true end
		if joints[name].Position ~= joints[name].Position then loose[act.name .. ": " .. name .. " is nowhere"] = true end
	end
end
do
	local rig = R6Rig.build({}, { npc = true, weapon = false })
	Lib.rest, Lib.turn = {}, {}
	for name, m in Lib.base(rig) do Lib.rest[name], Lib.turn[name] = m.C0.Position, m.C0 end
end

-- ── 2. every pose, every family ──
local extreme = {} -- the frames where an arm comes nearest the head, kept for the clothes: { act, frames }
do
	local still = {}
	local function run(rig: any, act: any)
		acts += 1
		local best, at = math.huge, nil
		local turned = 0
		Lib.play(rig, act, function(k, joints)
			socket(rig, act, joints)
			for name, j in joints do turned = math.max(turned, (j.LookVector - (Lib.turn :: any)[name].LookVector).Magnitude, (j.UpVector - (Lib.turn :: any)[name].UpVector).Magnitude) end
			local f = Lib.frames(joints, rig)
			local head = f.Head.Position
			for _, limb in { "Right Arm", "Left Arm" } do
				-- (the arm's middle and its top: where shoulder pieces are)
				for _, y in { 1, 0.4, -0.6 } do
					local d = (f[limb] * V3.new(0, y, 0) - head).Magnitude
					if d < best then best, at = d, f end
				end
			end
		end)
		if turned < 0.02 then table.insert(still, act.name) end
		if at then table.insert(extreme, { act.name, at, best }) end
	end
	local first = true
	for _, family in families do
		local base = byFamily[family]
		local rig = R6Rig.build({}, { npc = true, weapon = if base then { base = base, stars = 1 } else false })
		rig:SetAttribute("WeaponFamily", family)
		local all = Lib.acts(family)
		for i, act in all do
			-- (the moves without the weapon in them: once for each way of holding one is plenty)
			if act.classic and not first then continue end
			run(rig, act)
		end
		if first then
			for _, act in Lib.shared() do run(rig, act) end
		end
		first = false
	end
	local bad = {}
	for what in loose do table.insert(bad, what) end
	table.sort(bad)
	check(#still == 0, "and every move moves it", list(still))
	local said = {}
	for name, w in worst do table.insert(said, string.format("%s %.2f (%s)", name, w[1], w[2])) end
	table.sort(said)
	check(#bad == 0, string.format("%d moves of %d weapon families, %d frames: every limb stays in its socket", acts, #families, frames), list(bad))
	print("        furthest any came from it, in studs: " .. table.concat(said, ", "))
end

-- ── 3. the clothes in them ──
do
	table.sort(extreme, function(a, b) return a[3] < b[3] end)
	-- (an arm swung across the chin brushes it with nothing on: what counts is what the clothes add)
	local through = {}
	local n, deepest = 0, { 0, "" }
	local plain = table.clone(Looks.DEFAULT)
	plain.top = "tank"
	table.insert(HEAVY, 1, { name = "bare arms", look = plain, opts = { npc = true } })
	local bare: { [string]: number } = {}
	for _, o in HEAVY do
		o.opts.weapon = false
		local rig = R6Rig.build(o.look, o.opts)
		local worn = clothes(rig)
		for i = 1, #extreme do
			local e = extreme[i]
			local f = e[2]
			local toHead = f.Head:Inverse()
			for _, limb in { "Right Arm", "Left Arm" } do
				local pts = worn[limb]
				if not pts then continue end
				local m = toHead * f[limb]
				local deep, count = 0, 0
				for k = 1, #pts, 2 do
					local q = m * pts[k]
					-- (the face: the front of the head, below the hair)
					if q.Z < -0.1 and q.Y < 0.35 then
						local d = inHead(q)
						if d > 0.12 then count += 1 end
						if d > deep then deep = d end
					end
				end
				n += 1
				local share = count * 2 / math.max(1, #pts)
				if deep > deepest[1] then deepest = { deep, o.name .. ", " .. e[1] } end
				if o == HEAVY[1] then bare[e[1] .. limb] = share end
				if share > bare[e[1] .. limb] + 0.25 then table.insert(through, string.format("%s's %s in %s: %d%% of it", o.name, limb, e[1], share * 100)) end
			end
		end
		rig:Destroy()
	end
	check(#through == 0, string.format("%d outfits in the %d poses that bring an arm nearest the head: no sleeve or shoulder piece goes into the face more than a quarter of it past what a bare arm does", #HEAVY, #extreme), list(through))
	print(string.format("        the deepest any point goes in: %.2f studs (%s)", deepest[1], deepest[2]))
end

-- ── 4. the street's own motion ──
do
	local bad, n = {}, 0
	for _, class in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
		-- (and what they do when they neither walk nor swing: client/NpcPoses, every one of them)
		local acts = { "none", "strike", "cast", "ultimate", "down" }
		for id in Lib.Poses.ONCE do
			table.insert(acts, id)
		end
		for id in Lib.Poses.LOOP do
			table.insert(acts, "doing:" .. id)
		end
		for _, action in acts do
			local doing = string.match(action, "^doing:(.+)$")
			local rig = R6Rig.build({}, { npc = true, weapon = false })
			-- (a joint's Transform isn't kept by Lune: stood in for, one table a rig)
			local moved = {}
			local ms = Lib.base(rig)
			local stand: any = { PrimaryPart = nil }
			local function fake(j) return setmetatable({}, { __index = function(_, k) if k == "C0" or k == "C1" then return j[k] end return moved[j.Name] end, __newindex = function(_, k, v) if k == "Transform" then moved[j.Name] = v end end }) end
			local joints = {}
			for name, j in ms do joints[name] = fake(j) end
			local root: any = { Position = V3.zero, CFrame = roblox.CFrame.new(), AssemblyLinearVelocity = V3.zero, Parent = true, FindFirstChild = function(_, k) return joints[k] end }
			local torso = { FindFirstChild = function(_, k) return joints[k] end }
			joints.Neck = setmetatable({ Parent = true }, getmetatable(joints.Neck))
			stand.PrimaryPart = root
			stand.FindFirstChild = function(_, k) return if k == "Torso" then torso elseif k == "HumanoidRootPart" then root else nil end
			stand.FindFirstChildOfClass = function() return nil end
			stand.Name = "Somebody"
			stand.GetAttribute = function(_, k) return if k == "Class" then class elseif k == "ActionPose" then (if doing then nil else action) elseif k == "ActionAt" or k == "DoingAt" then 0 elseif k == "Doing" then doing elseif k == "LookAt" then V3.new(20, 4, -6) elseif k == "Down" then action == "down" else nil end
			for i = 1, 60 do
				Lib.now = i / 30
				-- (somebody busy stands; anybody else walks past)
				root.Position = V3.new(0, 0, if doing then 0 else -i * 0.5)
				root.CFrame = roblox.CFrame.new(root.Position)
				local ok, err = pcall(Lib.Street, stand, V3.zero, 1 / 30, Lib.now)
				if not ok then table.insert(bad, class .. " " .. action .. ": " .. tostring(err)) break end
				n += 1
				for name, cf in moved do
					if name ~= "RootJoint" and cf.Position.Magnitude > 0.3 then table.insert(bad, class .. " " .. action .. ": " .. name .. " by " .. string.format("%.2f", cf.Position.Magnitude)) end
				end
			end
			rig:Destroy()
		end
	end
	check(#bad == 0, n .. " frames of the street's own walkers, fighters and people who do something: their limbs stay in their sockets", list(bad))
end

print(if fails == 0 then "\nR6 all the way through, and nothing worn gets in its way." else "\n" .. fails .. " check(s) failed.")
if fails > 0 then process.exit(1) end
