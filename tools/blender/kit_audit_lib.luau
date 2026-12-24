--[[
	THE KITS' COVERAGE, COUNTED (tools/blender/kit_audit.luau prints it; tests/kit_coverage_check
	fails on it). Four lists, each with numbers:
	  (a) made     every mesh the Blender scripts make: the character kit's roles (kit.py's ROLES,
	               the draped garments: out/kit.json) and the world kit's roles and
	               meshes (world.py: out/world.json)
	  (b) packed   every mesh in the place (Hunter/KitPack's index), with its triangles and bytes
	  (c) asked    every role the game's code asks for: (static) a role's name written in the game's
	               Luau outside the lists that only declare them (MeshLibrary.ROLES, WorldKit.ROLES,
	               the generated tables), names made by joining ("horn_" .. axis), MeshRole /
	               MeshStyle / WorldRole set to a name; (built) what Hunter/MeshLibrary.roleOf gives
	               every part of everything built here, and every WorldRole set on a place's parts
	  (d) parts    what the game builds from parts with no mesh of its own: every monster kind, every
	               boss's look, every weapon, every outfit preset, the city, every dungeon kind, the
	               Double Dungeon's rooms, a broken street and the shop shutters. A part with no role,
	               or with only the stand-in a part of its shape gets (a soft box, a slab, a stud),
	               is counted by what it is.
	Then: made but not packed, packed but never asked for, asked for with no mesh packed.

		local Audit = require("tools/blender/kit_audit_lib")
		local r = Audit.run({ built = true, world = true })   -- (built: build the models; world: the places)
		r.made, r.packed, r.asked, r.parts, r.gaps
]]

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Loader = require("../../tests/loader")
local I = roblox.Instance
local V3, CF = roblox.Vector3, roblox.CFrame

local Audit = {}

-- asked for in code, with no mesh on purpose (each says why); tests/kit_coverage_check allows these
Audit.ALLOW_ASKED = {
	-- (a Model's tag, server/AuctionHouse/Stand: the stand's parts carry roles of their own)
	auction_house = true,
}
-- packed, and asked for by nothing in the code on purpose
Audit.ALLOW_UNUSED = {}

local ROOT = "."

-- ── files ────────────────────────────────────────────────────────────────────
local function readText(path: string): string
	local ok, t = pcall(fs.readFile, ROOT .. "/" .. path)
	return if ok then t else ""
end
local function walk(dir: string, out: { string })
	local ok, names = pcall(fs.readDir, ROOT .. "/" .. dir)
	if not ok then
		return out
	end
	table.sort(names)
	for _, n in names do
		local p = dir .. "/" .. n
		if fs.isDir(ROOT .. "/" .. p) then
			walk(p, out)
		elseif string.sub(n, -5) == ".luau" then
			table.insert(out, p)
		end
	end
	return out
end
local function keys(t: { [string]: any }): { string }
	local out = {}
	for k in t do
		table.insert(out, k)
	end
	table.sort(out)
	return out
end
local function count(t: { [any]: any }): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
Audit.keys, Audit.count = keys, count

-- the text of a Luau file without its comments (a role named in a comment asks for nothing)
local function stripComments(src: string): string
	src = string.gsub(src, "%-%-%[(=*)%[.-%]%1%]", "")
	src = string.gsub(src, "%-%-[^\n]*", "")
	return src
end
-- a table literal `head = { ... }` cut out of the text (the lists that only declare roles)
local function cutBlock(src: string, head: string): (string, string)
	local a = string.find(src, head, 1, true)
	if not a then
		return src, ""
	end
	local depth, i = 0, a + #head - 1
	local open = string.find(src, "{", a, true) :: number
	i = open
	while i <= #src do
		local c = string.sub(src, i, i)
		if c == "{" then
			depth += 1
		elseif c == "}" then
			depth -= 1
			if depth == 0 then
				break
			end
		elseif c == '"' then
			local e = string.find(src, '"', i + 1, true)
			i = e or #src
		end
		i += 1
	end
	return string.sub(src, 1, a - 1) .. string.sub(src, i + 1), string.sub(src, a, i)
end
local function strings(src: string): { string }
	local out = {}
	for s in string.gmatch(src, '"([%w_]+)"') do
		table.insert(out, s)
	end
	return out
end

-- ── (a) made: what the Blender scripts write ─────────────────────────────────
function Audit.made(): any
	local serde = require("@lune/serde")
	local kit, world, meshes = {}, {}, {}
	local okK, kj = pcall(function()
		return serde.decode("json", readText("tools/blender/out/kit.json"))
	end)
	if okK and kj then
		for name, s in kj.roles do
			kit[name] = { tris = s.tris }
		end
	end
	local okW, wj = pcall(function()
		return serde.decode("json", readText("tools/blender/out/world.json"))
	end)
	if okW and wj then
		for name, r in wj.roles do
			world[name] = r
		end
		for name, m in wj.meshes do
			meshes[name] = { tris = m.tris }
		end
	end
	-- (kit.py's own lists, read as written: a role added since kit.json was made shows here)
	local src = readText("tools/blender/kit.py")
	local script = {}
	for _, head in { "\nROLES = {", "\nPLAYER_ROLES = {" } do
		local _, block = cutBlock(src, head)
		for name in string.gmatch(block, '"([%w_]+)"%s*:') do
			script[name] = true
		end
	end
	-- (hair.py's first cuts are gone from the kit: haircuts are Hunter/GarbPack's own)
	local _, g = cutBlock(src, "\nGARMENTS = {")
	for _, v in string.gmatch(g, '"([%w_]+)"%s*:%s*"([%w_]+)"') do
		script[v] = true
	end
	return { kit = kit, world = world, worldMeshes = meshes, kitScript = script }
end

-- ── (b) packed: Hunter/KitPack's index ───────────────────────────────────────
function Audit.packed(): any
	local src = readText("src/shared/Hunter/KitPack/init.luau")
	local out = { kit = {}, world = {}, order = { kit = {}, world = {} } }
	local kitName = nil
	for line in string.gmatch(src, "[^\n]+") do
		local k = string.match(line, "^\t(%a+) = {$")
		if k then
			kitName = k
		end
		local name, mod, bytes, raw, nv, nt, tier = string.match(line, '^\t\t{ "([%w_]+)", "(%w+)", (%d+), (%d+), (%d+), (%d+), (%d+)')
		if name and kitName and out[kitName] then
			out[kitName][name] = { module = mod, bytes = tonumber(bytes), raw = tonumber(raw), verts = tonumber(nv), tris = tonumber(nt), tier = tonumber(tier) }
			table.insert(out.order[kitName], name)
		end
	end
	local text = 0
	for _, f in fs.readDir(ROOT .. "/src/shared/Hunter/KitPack") do
		text += #readText("src/shared/Hunter/KitPack/" .. f)
	end
	out.luauBytes = text
	return out
end

-- the world kit's role table (generated by world.py): role -> the meshes it lays
local function worldRoleMeshes(): { [string]: { string } }
	local src = readText("src/shared/Hunter/WorldKitMeshes.luau")
	local out = {}
	for line in string.gmatch(src, "[^\n]+") do
		local role, rest = string.match(line, "^\t\t([%w_]+) = (.*)$")
		if role then
			local list = {}
			if string.find(rest, "by = ", 1, true) then
				for m in string.gmatch(rest, '"([%w_]+)"') do
					if m ~= "x" and m ~= "y" and m ~= "z" and m ~= "hash" then
						table.insert(list, m)
					end
				end
				out[role] = { variants = list }
			else
				for m in string.gmatch(rest, '{ "([%w_]+)", "[%w_]+",') do
					table.insert(list, m)
				end
				out[role] = { meshes = list }
			end
		end
	end
	-- (a variant names other roles: their meshes)
	for role, e in out do
		if e.variants then
			local list = {}
			for _, v in e.variants do
				for _, m in (out[v] and out[v].meshes) or { v } do
					table.insert(list, m)
				end
			end
			e.meshes = list
		end
	end
	local flat = {}
	for role, e in out do
		flat[role] = e.meshes or {}
	end
	return flat
end
Audit.worldRoleMeshes = worldRoleMeshes

-- ── (c) asked, from the code ─────────────────────────────────────────────────
-- the game's code: what runs in the place (not the tools, the tests, the Studio plugin or the
-- generated tables)
local SKIP = { ["src/shared/Hunter/WorldKitMeshes.luau"] = true, ["src/shared/Hunter/MeshIds.luau"] = true, ["src/shared/Hunter/MeshData.luau"] = true }
function Audit.codeFiles(): { string }
	local out = {}
	for _, f in walk("src", {}) do
		if not SKIP[f] and not string.find(f, "^src/plugin/") and not string.find(f, "/KitPack/") and not string.find(f, "/FxTexturePack/") then
			table.insert(out, f)
		end
	end
	return out
end

-- a role is asked for by the code if its name is written there (or made by joining a prefix and
-- an axis or a side); `known`: every name to look for
function Audit.static(kitNames: { [string]: boolean }, worldNames: { [string]: boolean }): any
	local kitAsked, worldAsked = {}, {}
	local unknown = {} -- names set as a role that no kit has
	local prefixes = {}
	local function add(t, name, file)
		t[name] = t[name] or {}
		t[name][file] = true
	end
	for _, f in Audit.codeFiles() do
		local src = stripComments(readText(f))
		if f == "src/shared/Hunter/MeshLibrary.luau" then
			src = cutBlock(src, "MeshLibrary.ROLES = {")
		elseif f == "src/shared/Hunter/WorldKit.luau" then
			src = cutBlock(src, "WorldKit.ROLES = {")
		end
		for _, s in strings(src) do
			if kitNames[s] then
				add(kitAsked, s, f)
			end
			if worldNames[s] then
				add(worldAsked, s, f)
			end
		end
		-- names made by joining: "horn_" .. axis, longAxis("grip", size)
		for p in string.gmatch(src, '"([%w]+_)"%s*%.%.') do
			prefixes[p] = prefixes[p] or {}
			prefixes[p][f] = true
		end
		for p in string.gmatch(src, 'longAxis%(%s*"([%w_]+)"') do
			prefixes[p .. "_"] = prefixes[p .. "_"] or {}
			prefixes[p .. "_"][f] = true
		end
		-- a role set by name that no kit makes
		-- (the literal must be the whole name: `"body_arm_" .. side` is a prefix, counted above)
		for _, pat in { 'SetAttribute%(%s*"MeshRole"%s*,%s*"([%w_]+)"%s*([^%s])', 'SetAttribute%(%s*"MeshStyle"%s*,%s*"([%w_]+)"%s*([^%s])', 'SetAttribute%(%s*"WorldRole"%s*,%s*"([%w_]+)"%s*([^%s])', 'roleFor%(%s*"([%w_]+)"%s*([^%s])', 'MeshRole%s*=%s*"([%w_]+)"%s*([^%s])', 'MeshStyle%s*=%s*"([%w_]+)"%s*([^%s])' } do
			for s, after in string.gmatch(src, pat) do
				if after == "." then
					continue
				end
				if not kitNames[s] and not worldNames[s] then
					add(unknown, s, f)
				end
			end
		end
		if string.find(src, "WorldRole", 1, true) or string.find(f, "/Themes/", 1, true) then
			for s in string.gmatch(src, '[^%w_]role%s*=%s*"([%w_]+)"') do
				if not worldNames[s] and not kitNames[s] then
					add(unknown, s, f)
				end
			end
		end
	end
	for p, files in prefixes do
		for _, t in { { kitNames, kitAsked }, { worldNames, worldAsked } } do
			for name in t[1] do
				if string.sub(name, 1, #p) == p and #name > #p then
					for file in files do
						add(t[2], name, file)
					end
				end
			end
		end
	end
	return { kit = kitAsked, world = worldAsked, unknown = unknown, prefixes = prefixes }
end

-- ── (c) and (d), built: everything the game builds, here ───────────────────
-- the roles a part of only its shape gets (MeshLibrary's byShape): a stand-in, not its own mesh
Audit.GENERIC = { soft_box = true, soft_disc = true, panel = true, panel_x = true, plaque = true, strip = true, stud = true, seam = true, band = true, band_cord = true, band_wide = true, brim = true, tube = true, gem = true }
-- a place's parts that are the place itself (walls, floors, glows, floor marks): never a mesh
Audit.STRUCTURE = {
	Wall = true, Floor = true, Ceiling = true, Lid = true, Stair = true, Ramp = true, Landing = true, FloorMark = true, Light = true, Shaft = true,
	Roof = true, Ground = true, Road = true, Sidewalk = true, Lane = true, Water = true, Base = true, Platform = true, Island = true, Edge = true,
	Pool = true, Mist = true, Glow = true, Haze = true, Beam = true, Block = true, Slab = true, Kerb = true, Grass = true, Plaza = true,
}

local booted: any = nil
local delayed = {}
local function boot(): any
	if booted then
		return booted
	end
	local RandomStub = {}
	RandomStub.__index = RandomStub
	function RandomStub.new(seed)
		return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
	end
	function RandomStub:NextNumber(a, b)
		self.s = (self.s * 48271) % 2147483647
		local r = self.s / 2147483647
		return (a or 0) + r * ((b or 1) - (a or 0))
	end
	function RandomStub:NextInteger(a, b)
		return a + math.floor(self:NextNumber() * (b - a + 1))
	end
	function RandomStub:NextUnitVector()
		return V3.new(0, 1, 0)
	end
	local workspace = I.new("Folder")
	workspace.Name = "Workspace"
	Loader.globals.Instance = I
	for k, v in {
		NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
		ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2,
		Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
		Random = RandomStub, workspace = workspace,
		task = { spawn = function(f, ...)
			f(...)
		end, delay = function(_t, f, ...)
			-- (kept until Audit.flushDelays: a shutter settles once it has rolled down)
			table.insert(delayed, { f, table.pack(...) })
		end, defer = function() end, wait = function()
			return 0
		end },
		warn = function() end,
		tick = os.clock,
	} do
		Loader.globals[k] = v
	end
	local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
	Loader.globals.game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function(_, n)
				return if n == "LifeSim" then shared else nil
			end, ChildAdded = { Connect = function() end } }
		elseif name == "Workspace" then
			return workspace
		elseif name == "RunService" then
			return { IsServer = function()
				return true
			end, IsClient = function()
				return false
			end, IsStudio = function()
				return false
			end, Heartbeat = { Connect = function() end } }
		elseif name == "TweenService" then
			return { Create = function(_, obj, _info, goal)
				return { Play = function()
					for k, v in goal do
						pcall(function()
							obj[k] = v
						end)
					end
				end, Completed = { Connect = function() end } }
			end }
		end
		return setmetatable({}, { __index = function()
			return function() end
		end })
	end }
	local server = Loader.preload(Loader.node("src/server", "Server", nil))
	booted = { shared = shared, server = server, workspace = workspace }
	return booted
end
Audit.boot = boot

-- run what was put off with task.delay since the last flush (each in a pcall), or with drop, forget it
function Audit.flushDelays(drop: boolean?): number
	local list = delayed
	delayed = {}
	if drop then
		return 0
	end
	for _, d in list do
		pcall(d[1], table.unpack(d[2], 1, d[2].n))
	end
	return #list
end

local function baseName(n: string): string
	n = string.gsub(n, "[%-%d]+$", "")
	return n
end

-- every part of what's built: its role (kit or world), or what it is with none
function Audit.built(opts: any?): any
	opts = opts or {}
	local B = boot()
	local H = B.shared.Hunter
	local MeshLibrary = Loader.require(H.MeshLibrary)
	local Monsters = Loader.require(H.Monsters)
	local BossLooks = Loader.require(H.BossLooks)
	local R6Rig = Loader.require(H.R6Rig)
	local Looks = Loader.require(H.Looks)
	local Weapons = Loader.require(H.Weapons)
	local creatureNames = MeshLibrary.CREATURE_NAMES or {}
	local out = {
		kit = {}, world = {}, setUnknown = {},
		parts = { monsters = {}, bosses = {}, weapons = {}, rigs = {}, world = {} },
		standin = { monsters = {}, bosses = {}, weapons = {}, rigs = {} },
		counts = { monsters = 0, designs = 0, bosses = 0, weapons = 0, rigs = 0, places = {} },
		byFamily = {},
	}
	local function tally(t, k, n)
		t[k] = (t[k] or 0) + (n or 1)
	end
	local function noteSet(p)
		for _, a in { "MeshRole", "MeshStyle" } do
			local v = p:GetAttribute(a)
			if type(v) == "string" then
				out.setUnknown[v] = out.setUnknown[v] or {}
			end
		end
	end
	local function isBall(p): boolean
		return p:IsA("Part") and p.Shape == roblox.Enum.PartType.Ball
	end
	-- a model's parts: each its role, or (by what it is) none or only its shape's stand-in
	local function modelParts(model, gait, group, label, filter)
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Name ~= "FacePlate" and p.Name ~= "Head" or (p:IsA("BasePart") and p.Name == "Head" and gait ~= nil) then
				if filter and not filter(p) then
					continue
				end
				noteSet(p)
				local seen = p.Transparency < 0.95 or p:GetAttribute("KitOnly") == true
				if not seen or p:GetAttribute("CoveredBy") ~= nil or p:GetAttribute("MeshCover") ~= nil then
					continue
				end
				local role = MeshLibrary.roleOf(p, gait)
				local asked = p:GetAttribute("MeshRole") or p:GetAttribute("MeshStyle")
				local stays = p:GetAttribute("Dressed") == true and asked == nil -- (a boss's look piece the kit leaves be)
				if role and not stays then
					tally(out.kit, role)
				end
				local name = baseName(p.Name)
				local generic = role ~= nil and Audit.GENERIC[role] and asked == nil and MeshLibrary.RIG_NAMES[name] == nil and creatureNames[name] == nil
				if (role == nil or stays) and isBall(p) then
					continue -- (a ball is round already)
				end
				if role == nil or stays then
					tally(out.parts[group], label .. " · " .. name .. (if p:IsA("WedgePart") then " (wedge)" else ""))
				elseif generic then
					tally(out.standin[group], label .. " · " .. name .. " (" .. role .. ")")
				end
			end
		end
	end
	-- every monster kind
	for _, kind in Monsters.ORDER do
		local d = Monsters.DEFS[kind]
		local ok, m = pcall(Monsters.build, kind)
		if ok and m then
			out.counts.monsters += 1
			-- (a kind with a model of its own, Hunter/MonsterKit, wears none of the kit:
			-- tests/monster_models_check measures those)
			if m:GetAttribute("MonsterDesign") then
				out.counts.designs += 1
			else
				modelParts(m, d.gait, "monsters", d.family)
			end
			tally(out.byFamily, d.family)
			m:Destroy()
		end
	end
	-- every boss's look
	local ids = BossLooks.ids()
	local step = opts.bossStep or 1
	for i = 1, #ids, step do
		local id = ids[i]
		local info = BossLooks.info(id)
		local ok, m = pcall(function()
			local model = Monsters.build(info and info.kind or "warlord")
			BossLooks.apply(model, id, { rank = info and info.rank or 4 })
			return model
		end)
		if ok and m then
			out.counts.bosses += 1
			local gait = m:GetAttribute("Gait")
			modelParts(m, gait, "bosses", "look", function(p)
				return p:GetAttribute("BossPiece") == true
			end)
			m:Destroy()
		end
	end
	-- every weapon, in a hand
	for _, w in Weapons.list do
		local ok, rig = pcall(R6Rig.build, {}, { weapon = { base = w.id, stars = 1 } })
		if ok and rig then
			out.counts.weapons += 1
			modelParts(rig, nil, "weapons", w.family, function(p)
				return string.sub(p.Name, 1, 6) == "Weapon"
			end)
			rig:Destroy()
		end
	end
	-- every outfit preset, and the people with looks of their own
	for _, pr in Looks.PRESETS do
		local ok, rig = pcall(R6Rig.build, Looks.applyPreset(Looks.DEFAULT, pr.id), { rank = 4, weapon = false })
		if ok and rig then
			out.counts.rigs += 1
			modelParts(rig, nil, "rigs", "outfit")
			rig:Destroy()
		end
	end
	for _, h in Looks.HAIR do
		if h.id ~= 0 then
			local ok, rig = pcall(R6Rig.build, Looks.clean({ hair = h.id }), { rank = 2, weapon = false, kit = true })
			if ok and rig then
				out.counts.rigs += 1
				modelParts(rig, nil, "rigs", "hair " .. tostring(h.id))
				rig:Destroy()
			end
		end
	end
	if opts.world then
		Audit.places(out, opts)
	end
	return out
end

-- the places: every part with a WorldRole, and what's left without one (by what it is)
function Audit.places(out: any, opts: any)
	local B = boot()
	local S = B.server.HunterLive
	local function tally(t, k, n)
		t[k] = (t[k] or 0) + (n or 1)
	end
	out.counts.covered = out.counts.covered or {}
	local function scan(root, label, only)
		local n, hid = 0, 0
		for _, p in root:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and (only == nil or only(p)) then
				local role = p:GetAttribute("WorldRole")
				if type(role) == "string" then
					tally(out.world, role)
					n += 1
				elseif p:GetAttribute("WorldCover") == true then
					-- (there for the parts-built look: the mesh of the role round it draws it)
					hid += 1
				elseif p.Transparency < 0.95 and p:GetAttribute("Gait") == nil and p:FindFirstAncestorWhichIsA("Model") == nil or (p.Transparency < 0.95 and type(role) ~= "string" and (p.Parent and p.Parent:GetAttribute("Gait") == nil and p.Parent:GetAttribute("R6Look") == nil)) then
					local name = baseName(p.Name)
					if not Audit.STRUCTURE[name] and not (p:IsA("Part") and p.Shape == roblox.Enum.PartType.Ball and p.Material == roblox.Enum.Material.Neon) then
						tally(out.parts.world, label .. " · " .. name)
					end
				end
			end
		end
		out.counts.places[label] = n
		out.counts.covered[label] = hid
	end
	local Map = Loader.require(S.Map)
	local DB = Loader.require(S.DungeonBuilder)
	-- the city
	local okC, city = pcall(function()
		local root = I.new("Folder")
		return Map.build(root)
	end)
	if okC and city then
		scan(city, "city")
		-- the shop shutters down round a Gate
		pcall(function()
			local shop = Map.shops[1]
			if shop then
				Audit.flushDelays(true)
				Map.closeShops("audit", shop.door, 60)
				-- (once rolled down, each is the world kit's roller shutter)
				Audit.flushDelays()
				scan(city, "shutters", function(p)
					return p.Name == "Shutter"
				end)
				Map.openShops("audit")
			end
		end)
	end
	-- the sparring hall
	pcall(function()
		local Arena = Loader.require(S.Arena)
		local model = Arena.build(V3.new(0, 0, 0), false)
		scan(model, "hall")
		model:Destroy()
	end)
	-- every dungeon kind (three rooms and its boss's), and the Double Dungeon
	local themes = table.clone(DB.themes)
	for _, theme in themes do
		local ok, world = pcall(function()
			local w = I.new("Model")
			DB.build({ theme = theme, rank = 4, seed = 7, origin = V3.new(0, 0, 0), parent = w, stages = if theme == "street" then { { kind = "break" } } else { { kind = "halls" }, { kind = "halls" }, { kind = "boss" } } })
			return w
		end)
		if ok and world then
			scan(world, theme)
			world:Destroy()
		end
	end
	pcall(function()
		local w = I.new("Model")
		DB.build({ theme = "crypt", rank = 5, seed = 11, origin = V3.new(0, 0, 0), parent = w, kind = "double", stages = { { kind = "halls", event = "quiet", layout = "double" }, { kind = "halls", event = "rules", shape = "rules", layout = "double" }, { kind = "halls", layout = "double" }, { kind = "boss", layout = "double" } } })
		scan(w, "double")
		w:Destroy()
	end)
end

-- the parts a builder names in a stretch of its code (`Name = "X"` in a part's properties), and
-- whether each is given a world role there (a broken street, the shop shutters: built inside the
-- live server, so read here, and built by tests/events_check)
function Audit.namedParts(file: string, from: string, to: string): { [string]: boolean }
	local src = stripComments(readText(file))
	local a = string.find(src, from, 1, true)
	local b = a and string.find(src, to, a + #from, true)
	local out = {}
	if not a or not b then
		return out
	end
	for line in string.gmatch(string.sub(src, a, b), "[^\n]+") do
		local name = string.match(line, 'Name%s*=%s*"([%w_]+)"')
		if name then
			out[name] = (out[name] or false) or (string.find(line, "WorldRole", 1, true) ~= nil or string.find(line, "WorldCover", 1, true) ~= nil or string.find(line, "Role%s*=") ~= nil)
		end
	end
	return out
end

-- ── everything together ──────────────────────────────────────────────────────
function Audit.run(opts: any?): any
	opts = opts or {}
	local made = Audit.made()
	local packed = Audit.packed()
	local kitNames, worldNames = {}, {}
	for _, t in { made.kit, made.kitScript, packed.kit } do
		for n in t do
			kitNames[n] = true
		end
	end
	local roleMeshes = worldRoleMeshes()
	for _, t in { made.world, roleMeshes } do
		for n in t do
			worldNames[n] = true
		end
	end
	-- (MeshLibrary.ROLES and WorldKit.ROLES: declared)
	local ml = readText("src/shared/Hunter/MeshLibrary.luau")
	local _, decl = cutBlock(stripComments(ml), "MeshLibrary.ROLES = {")
	local declaredKit = {}
	for _, s in strings(decl) do
		declaredKit[s] = true
		kitNames[s] = true
	end
	local wk = readText("src/shared/Hunter/WorldKit.luau")
	local _, wdecl = cutBlock(stripComments(wk), "WorldKit.ROLES = {")
	local declaredWorld = {}
	for _, s in strings(wdecl) do
		declaredWorld[s] = true
		worldNames[s] = true
	end
	local static = Audit.static(kitNames, worldNames)
	local built = if opts.built ~= false then Audit.built(opts) else nil
	-- asked: the code's and what was built
	local askedKit, askedWorld = {}, {}
	for n, files in static.kit do
		askedKit[n] = { files = files }
	end
	for n, files in static.world do
		askedWorld[n] = { files = files }
	end
	if built then
		for n, c in built.kit do
			askedKit[n] = askedKit[n] or {}
			askedKit[n].built = c
		end
		for n, c in built.world do
			askedWorld[n] = askedWorld[n] or {}
			askedWorld[n].built = c
		end
	end
	-- the world meshes a role asked for lays
	local usedWorldMesh = {}
	for role in askedWorld do
		for _, m in roleMeshes[role] or {} do
			usedWorldMesh[m] = true
		end
	end
	local gaps = { madeNotPacked = { kit = {}, world = {} }, packedUnused = { kit = {}, world = {} }, askedNoMesh = { kit = {}, world = {} }, declaredNoMesh = { kit = {}, world = {} } }
	for n in made.kit do
		if not packed.kit[n] then
			table.insert(gaps.madeNotPacked.kit, n)
		end
	end
	for n in made.kitScript do
		if not packed.kit[n] and not made.kit[n] then
			table.insert(gaps.madeNotPacked.kit, n .. " (in kit.py, not yet modelled)")
		end
	end
	for n in made.worldMeshes do
		if not packed.world[n] then
			table.insert(gaps.madeNotPacked.world, n)
		end
	end
	for n in packed.kit do
		-- (a far version is asked for by its full one: MeshLibrary.liteOf)
		if not askedKit[n] and not askedKit[(string.gsub(n, "_lite$", ""))] and not Audit.ALLOW_UNUSED[n] then
			table.insert(gaps.packedUnused.kit, n)
		end
	end
	for n in packed.world do
		if not usedWorldMesh[n] and not Audit.ALLOW_UNUSED[n] then
			table.insert(gaps.packedUnused.world, n)
		end
	end
	for n, a in askedKit do
		if not packed.kit[n] and not Audit.ALLOW_ASKED[n] and (a.built or declaredKit[n]) then
			table.insert(gaps.askedNoMesh.kit, n)
		end
	end
	for n, a in askedWorld do
		local meshes = roleMeshes[n]
		local ok = meshes ~= nil and #meshes > 0
		for _, m in meshes or {} do
			ok = ok and packed.world[m] ~= nil
		end
		if not ok and not Audit.ALLOW_ASKED[n] then
			table.insert(gaps.askedNoMesh.world, n)
		end
	end
	for n in declaredKit do
		if not packed.kit[n] and not Audit.ALLOW_ASKED[n] then
			table.insert(gaps.declaredNoMesh.kit, n)
		end
	end
	for n in declaredWorld do
		if not roleMeshes[n] and not Audit.ALLOW_ASKED[n] then
			table.insert(gaps.declaredNoMesh.world, n)
		end
	end
	-- names set as a role (in code, or on a part built here) that no kit has
	local unknown = {}
	for n, files in static.unknown do
		if not Audit.ALLOW_ASKED[n] then
			unknown[n] = keys(files)
		end
	end
	if built then
		for n in built.setUnknown do
			-- (w1, w2...: a weapon's own meshes, Hunter/WeaponPack; tests/weapon_kit_check)
			if not kitNames[n] and not Audit.ALLOW_ASKED[n] and not string.match(n, "^w%d+$") then
				unknown[n] = unknown[n] or { "(built)" }
			end
		end
	end
	gaps.unknownNames = keys(unknown)
	for _, g in { gaps.madeNotPacked, gaps.packedUnused, gaps.askedNoMesh, gaps.declaredNoMesh } do
		table.sort(g.kit)
		table.sort(g.world)
	end
	local tris = { kit = 0, world = 0 }
	for k in tris do
		for _, e in packed[k] do
			tris[k] += e.tris
		end
	end
	return {
		made = made, packed = packed, static = static, built = built, roleMeshes = roleMeshes,
		askedKit = askedKit, askedWorld = askedWorld, usedWorldMesh = usedWorldMesh, declaredKit = declaredKit, declaredWorld = declaredWorld,
		gaps = gaps, tris = tris, unknown = unknown,
	}
end

return Audit
