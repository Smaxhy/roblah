--[[
	THE PART LAYOUTS FOR BLENDER (tools/blender/kit.py reads this): every monster, every weapon and
	every outfit preset, built by the game's own builders on real Roblox instance types, as JSON:
	each part's name, role (Hunter/MeshLibrary.roleOf: the same function the game uses), size,
	CFrame (relative to the model's root, or to the right arm for a weapon), colour, material,
	shape and transparency.
		lune run tools/blender/dump_layout.luau        -> tools/blender/out/layout.json
]]

local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Loader = require("../../tests/loader")
local I = roblox.Instance

Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2,
	Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
-- (Monsters finds the mesh library through ReplicatedStorage.LifeSim)
Loader.globals.game = { GetService = function(_, name)
	if name == "ReplicatedStorage" then
		return { WaitForChild = function()
			return shared
		end, FindFirstChild = function()
			return nil
		end }
	end
	return {}
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Looks = Loader.require(shared.Hunter.Looks)
local Weapons = Loader.require(shared.Hunter.Weapons)
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local Monsters = Loader.require(server.HunterLive.Monsters)
-- (the layouts a place with the kit gets: one box for the head that holds ears, beard, horns or mane)
Monsters.MESH_LAYOUT = true
Loader.require(shared.Hunter.WeaponModels).MESH_LAYOUT = true

local function shapeOf(p): string
	if p:IsA("WedgePart") then
		return "Wedge"
	end
	if p:IsA("Part") then
		return tostring(p.Shape.Name)
	end
	return "Block"
end

local function partsOf(model, origin, gait, filter)
	local out = {}
	-- the limbs on joints (Motor6D Part1 -> the joint, in the root's space) and what rides on them
	local joints = {}
	for _, m in model:GetDescendants() do
		if m:IsA("Motor6D") and m.Part1 then
			local j = (origin:Inverse() * m.Part0.CFrame * m.C0).Position
			joints[m.Part1.Name] = { j.X, j.Y, j.Z }
		end
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Name ~= "FacePlate" and (filter == nil or filter(p)) then
			local rel = origin:Inverse() * p.CFrame
			local c = { rel:GetComponents() }
			table.insert(out, {
				name = p.Name,
				role = MeshLibrary.roleOf(p, gait),
				size = { p.Size.X, p.Size.Y, p.Size.Z },
				cf = c,
				color = { math.floor(p.Color.R * 255 + 0.5), math.floor(p.Color.G * 255 + 0.5), math.floor(p.Color.B * 255 + 0.5) },
				material = p.Material.Name,
				shape = shapeOf(p),
				transparency = p.Transparency,
				-- a socket (one kit mesh drawn, without the kit, by its MeshCover parts) and the
				-- outfit detail a kit mesh already has (CoveredBy): the previews hide them as the game does
				meshId = p:GetAttribute("MeshId"),
				meshCover = p:GetAttribute("MeshCover"),
				coveredBy = p:GetAttribute("CoveredBy"),
				kitOnly = p:GetAttribute("KitOnly"),
				-- (a SpecialMesh shaping it: a sphere stretched to its box, the classic head)
				mesh = (function()
					local sm = p:FindFirstChildOfClass("SpecialMesh")
					return if sm then { type = sm.MeshType.Name, scale = { sm.Scale.X, sm.Scale.Y, sm.Scale.Z } } else nil
				end)(),
				-- (a part that rides a kit-only part when the kit draws it: MeshLibrary.dress)
				rides = p:GetAttribute("Rides"),
				rideAt = (function()
					local v = p:GetAttribute("RideAt")
					return if typeof(v) == "Vector3" then { v.X, v.Y, v.Z } else nil
				end)(),
				rideTurn = (function()
					local v = p:GetAttribute("RideTurn")
					return if typeof(v) == "Vector3" then { v.X, v.Y, v.Z } else nil
				end)(),
				joint = joints[p.Name],
				follows = (function()
					local w = p:FindFirstChildOfClass("WeldConstraint")
					local base = w and w.Part0
					return if base and joints[base.Name] then base.Name else nil
				end)(),
			})
		end
	end
	return out
end

-- `-- dungeon [themes]`: the dungeons the server builds (server/HunterLive/DungeonBuilder), each as
-- three rooms with its boss standing in the last and a few of its monsters in the first, every
-- part and light in the world, with cameras: from above (roofs off), from a character's eye at
-- the entry, in the second room and in the boss room -> out/dungeon.json (preview.py dungeon).
if table.find(require("@lune/process").args, "dungeon") then
	local argv = require("@lune/process").args
	Monsters.MESH_LAYOUT = false
	Loader.require(shared.Hunter.WeaponModels).MESH_LAYOUT = false
	Loader.globals.task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, defer = function() end, wait = function()
		return 0
	end }
	Loader.globals.warn = print
	Loader.globals.typeof = function(v)
		return typeof(v)
	end
	local DB = Loader.require(server.HunterLive.DungeonBuilder)
	local BossScenes = Loader.require(shared.Games.BitLeveling.BossScenes)
	local V3, CF = roblox.Vector3, roblox.CFrame
	local BOSS = { cavern = "goblin_chief", mine = "kobold_tunnel_boss", nest = "brood_mother", fort = "orc_warlord", crypt = "bone_captain", ruin = "naga_matriarch", grove = "elf_huntmaster", ice = "frost_bear", forge = "forge_lord", hive = "hive_matron", throne = "demon_noble", snowfield = "frost_jarl", ridge = "wyvern_queen", lair = "dragonkin_tyrant" }
	local PACK = { cavern = "goblin", mine = "kobold", nest = "spider", fort = "orc", crypt = "skeleton", ruin = "lizardman", grove = "dire_wolf", ice = "frost_wolf", forge = "dwarf_axeguard", hive = "ant_soldier", throne = "demon_soldier", snowfield = "ice_elf_hunter", ridge = "harpy", lair = "dragonkin_drakeling", street = "dire_wolf" }
	-- (the other places, DungeonTypes: their own boss at the lowest rank they open at, their monsters)
	for _, t in DB.Types.list do
		if not BOSS[t.id] and t.ranks and t.ranks[1] then
			BOSS[t.id] = DB.Types.bossFor(t.id, t.ranks[1], false)
		end
		if not PACK[t.id] and t.ranks and t.ranks[1] then
			PACK[t.id] = DB.monstersFor(t.id, t.ranks[1])[1]
		end
	end
	-- (layout=<kind>: the walked raid laid out that way)
	-- (seed=N: another walk of the same place)
	local askLayout, askSeed = nil, nil
	for _, a in argv do
		local l = string.match(a, "^layout=(%a+)$")
		if l then
			askLayout = l
		end
		local s = string.match(a, "^seed=(%d+)$")
		if s then
			askSeed = tonumber(s)
		end
	end
	local wanted = {}
	-- (rank=N: that rank's rooms; walk: the raid as it's walked, every hall and the boss room)
	local askRank, walk = nil, false
	for _, a in argv do
		if string.match(a, "^rank=%d$") then
			askRank = tonumber(string.sub(a, 6))
		elseif a == "walk" then
			walk = true
		elseif a ~= "dungeon" and a ~= "--" and not string.find(a, "=", 1, true) then
			for id in string.gmatch(a, "[^,%s]+") do
				table.insert(wanted, id)
			end
		end
	end
	if #wanted == 0 then
		wanted = table.clone(DB.themes)
	end
	local function dumpParts(root, skip)
		local out, lights = {}, {}
		for _, p in root:GetDescendants() do
			local sm = if p:IsA("BasePart") then p:FindFirstChildOfClass("SpecialMesh") else nil
			if p:IsA("BasePart") and p.Transparency < 0.97 and p.Name ~= "HumanoidRootPart" and not (sm and sm.Scale.Magnitude < 0.02) and not (skip and skip(p)) then
				table.insert(out, {
					name = p.Name,
					mesh = if sm then sm.MeshType.Name else nil,
					size = { p.Size.X, p.Size.Y, p.Size.Z },
					cf = { p.CFrame:GetComponents() },
					color = { math.floor(p.Color.R * 255 + 0.5), math.floor(p.Color.G * 255 + 0.5), math.floor(p.Color.B * 255 + 0.5) },
					material = p.Material.Name,
					shape = shapeOf(p),
					transparency = p.Transparency,
				})
			elseif p:IsA("PointLight") or p:IsA("SpotLight") or p:IsA("SurfaceLight") then
				local host = p.Parent
				if host and host:IsA("BasePart") and p.Enabled and p.Brightness > 0.01 then
					local at = host.CFrame.Position
					table.insert(lights, { pos = { at.X, at.Y, at.Z }, color = { p.Color.R, p.Color.G, p.Color.B }, range = p.Range, brightness = p.Brightness })
				end
			end
		end
		return out, lights
	end
	local scenes = {}
	for _, theme in wanted do
		local world = I.new("Model")
		local street = theme == "street"
		local stages = if street then { { kind = "break" } } else { { kind = "halls" }, { kind = "halls" }, { kind = "boss", boss = BOSS[theme] } }
		local rank = askRank or (if BOSS[theme] and BossScenes.bosses[BOSS[theme]] then BossScenes.bosses[BOSS[theme]].rank else 4)
		if walk and not street then
			stages = DB.plan({ rank = rank, kind = "raid", seed = askSeed or (7 + rank + #theme * 5), theme = theme, layout = askLayout, stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = BOSS[theme] } } })
		end
		local layout = DB.build({ theme = theme, rank = rank, seed = 7, origin = V3.new(0, 0, 0), parent = world, stages = stages })
		-- who's in it, for scale: a Hunter at the entry, a few of its monsters in the first room, the
		-- boss at its spot (the game's own models, as they are built, standing still)
		local actors = I.new("Model")
		actors.Name = "Actors"
		actors.Parent = world
		local function bounds(model): (number, number)
			local lo, hi = math.huge, -math.huge
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 0.95 then
					local h = d.Size / 2
					for sx = -1, 1, 2 do
						for sy = -1, 1, 2 do
							for sz = -1, 1, 2 do
								local y = (d.CFrame * V3.new(sx * h.X, sy * h.Y, sz * h.Z)).Y
								lo, hi = math.min(lo, y), math.max(hi, y)
							end
						end
					end
				end
			end
			return hi - lo, lo
		end
		-- stand a built model's feet on a point, turned about Y, `k` times its own size
		local function stand(model, root, pos, yaw, k, lift)
			local rootCf = root.CFrame
			local rel = {}
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(rel, { d, rootCf:ToObjectSpace(d.CFrame) })
				end
			end
			local _, lo = bounds(model)
			local feet = (rootCf.Position.Y - lo) * k
			local to = CF.new(pos + V3.new(0, feet + (lift or 0), 0)) * CF.Angles(0, yaw, 0)
			for _, e in rel do
				local d, r = e[1], e[2]
				d.Size = d.Size * k
				d.CFrame = to * (CF.new(r.Position * k) * (r - r.Position))
			end
			model.Parent = actors
		end
		local function hunter(class, pos, yaw)
			local n = 0
			local function rnd(a, b)
				n += 1
				return a + (n * 7 + #class) % math.max(1, b - a + 1)
			end
			local look = Looks.random(rnd, { class = class })
			local preset = Looks.classPreset(class, rank)
			look = Looks.clean(if preset then Looks.applyPreset(look, preset) else look)
			local weapon = nil
			for _, w in Weapons.list do
				if w.class == class and w.grade == rank then
					weapon = { base = w.id, stars = 1, shiny = false }
					break
				end
			end
			local model = R6Rig.build(look, { name = "Hunter", npc = true, weapon = weapon or false, rank = rank })
			stand(model, model:FindFirstChild("HumanoidRootPart"), pos, yaw, 1)
		end
		local function monster(kind, pos, tall, hover)
			if not Monsters.DEFS[kind] then
				print("  (no monster " .. tostring(kind) .. ")")
				return
			end
			local model = Monsters.build(kind)
			local k = if tall then tall / math.max(0.5, (bounds(model))) else 1
			stand(model, model.PrimaryPart, pos, math.pi, k, hover)
		end
		local e = layout.entry.Position
		hunter("fighter", V3.new(e.X - 3, e.Y - 3, e.Z - 14), 0)
		local first = layout.rooms[1]
		for k = 1, math.min(5, #first.spawns) do
			monster(PACK[theme] or "goblin", first.spawns[k * 2])
		end
		local last = layout.rooms[#layout.rooms]
		local scene = BossScenes.bosses[BOSS[theme] or ""]
		if last.bossSpot and scene then
			monster(scene.kind, last.bossSpot, scene.tall, scene.hover)
			hunter("mage", last.bossSpot + V3.new(9, 0, 34), 0)
		end
		local function cam(from, to)
			-- (built from its axes: lune's own CFrame.lookAt turns some directions the wrong way)
			local back = (from - to).Unit
			local right = V3.new(0, 1, 0):Cross(back).Unit
			return { cf = { CF.fromMatrix(from, right, back:Cross(right), back):GetComponents() }, fov = 70 }
		end
		local function entryView(room, x)
			local z = room.center.Z + room.size.Y / 2
			return cam(V3.new(x, room.floorY + 6, z - 9), V3.new(0, room.floorY + 7, z - room.size.Y * 0.75))
		end
		-- from above: the whole chain, the way on to the right
		-- (every room a layout has: a fork's other side, a maze's dead ends, a grid's columns)
		local x0, x1, zNear, zFar, topY = math.huge, -math.huge, -math.huge, math.huge, 0
		local function cover(r)
			x0, x1 = math.min(x0, r.center.X - r.size.X / 2), math.max(x1, r.center.X + r.size.X / 2)
			zNear, zFar = math.max(zNear, r.center.Z + r.size.Y / 2), math.min(zFar, r.center.Z - r.size.Y / 2)
			topY = math.max(topY, r.floorY or 0)
		end
		for _, room in layout.rooms do
			cover(room)
			if room.alt then
				cover(room.alt)
			end
			for _, a in room.annexes or {} do
				cover(a)
			end
		end
		local mid = V3.new((x0 + x1) / 2, topY, (zNear + zFar) / 2)
		local length = zNear - zFar + 30
		-- (high enough that the tops of the end walls, nearer the camera than the floor, are in the picture)
		local high = length / 2 / math.tan(math.rad(25)) / (1500 / 560) * 1.06 + 46
		high = math.max(high, (x1 - x0 + 30) / 2 / math.tan(math.rad(25)))
		local topCf = CF.fromMatrix(mid + V3.new(0, high, 0), V3.new(0, 0, -1), V3.new(-1, 0, 0), V3.new(0, 1, 0))
		local topCam = { cf = { topCf:GetComponents() }, fov = 50 }
		local cutX = nil
		if layout.kind == "climb" then
			-- (a tower is seen from the side, the near wall off, every floor over the last)
			local tall = topY + (last.height or 60) + 20
			local dist = math.max((zNear - zFar + 40) / 2 / (math.tan(math.rad(25)) * 1500 / 560), tall / 2 / math.tan(math.rad(25))) + 20
			cutX = x1 - 3
			topCam = cam(V3.new(x1 + dist, tall / 2 - 6, mid.Z), V3.new(mid.X, tall / 2 - 6, mid.Z))
			topCam.fov = 50
		end
		local views = {
			{ id = "top", cam = topCam, size = { 1500, 560 }, top = true },
			{ id = "entry", cam = entryView(first, 5), size = { 960, 540 } },
		}
		if #layout.rooms >= 3 then
			-- (a walked raid: the first hall with something standing in it, a mid-boss's room next)
			local pick = layout.rooms[2]
			if walk then
				for _, room in layout.rooms do
					if room.shape == "pillars" or room.shape == "ledge" or room.shape == "alcoves" then
						pick = room
						break
					end
				end
				for _, room in layout.rooms do
					if room.mid then
						table.insert(views, { id = "mid", cam = entryView(room, -6), size = { 960, 540 } })
						break
					end
				end
			end
			table.insert(views, { id = "hall", cam = entryView(pick, -6), size = { 960, 540 } })
		end
		if last.bossSpot then
			local z = last.center.Z + last.size.Y / 2
			table.insert(views, { id = "boss", cam = cam(V3.new(7, last.floorY + 6, z - 8), last.bossSpot + V3.new(0, (scene and scene.tall or 14) * 0.55, 0)), size = { 960, 540 } })
		elseif street then
			table.insert(views, { id = "boss", cam = cam(V3.new(-8, 6, last.center.Z + 10), V3.new(0, 12, last.center.Z - last.size.Y / 2)), size = { 960, 540 } })
		end
		-- (each room's own floor: a descent's rooms are lower than the first, a tower's higher)
		local floorOf = {}
		for i, room in layout.rooms do
			floorOf["Room" .. i] = room.floorY
			if room.alt then
				floorOf["Room" .. i .. "b"] = room.alt.floorY
			end
			for k, a in room.annexes or {} do
				floorOf["Room" .. i .. "x" .. k] = a.floorY
			end
		end
		local function floorUnder(p): number
			local at = p.Parent
			while at and at ~= world do
				if floorOf[at.Name] then
					return floorOf[at.Name]
				end
				at = at.Parent
			end
			return 0
		end
		for _, v in views do
			local parts, lights = dumpParts(world, if v.top then function(p)
				local sky = p:FindFirstAncestor("Sky") ~= nil
				if cutX then
					local _, _, _, r00, r01, r02 = p.CFrame:GetComponents()
					local minX = p.CFrame.Position.X - (math.abs(r00) * p.Size.X + math.abs(r01) * p.Size.Y + math.abs(r02) * p.Size.Z) / 2
					return sky or (minX > cutX - 12 and p.Name ~= "Ramp" and p.Name ~= "Landing")
				end
				local low = p.CFrame.Position.Y - p.Size.Y / 2 - floorUnder(p)
				return sky or p:GetAttribute("Roof") == true or (low > 19 and p.Name ~= "Wall" and p.Size.Y < 30)
			end else nil)
			table.insert(scenes, { id = theme .. "_" .. v.id, theme = theme, view = v.id, title = string.format("%s: %s (%d parts, %d lights)", theme, v.id, layout.parts, layout.lights), cam = v.cam, size = v.size, parts = parts, lights = lights, count = layout.parts })
		end
		print(string.format("  %-10s %3d parts %2d lights  %s rooms: %s", theme, layout.parts, layout.lights, layout.kind or "linear", (function()
			local names = {}
			for _, room in layout.rooms do
				table.insert(names, string.format("%s %dx%d%s", room.name, room.size.X, room.size.Y, (if room.event then " (" .. room.event .. ")" elseif room.mid then " (mid-boss)" else "") .. (if room.alt then " or " .. room.alt.name else "")))
			end
			return table.concat(names, " | ")
		end)()))
		world:Destroy()
	end
	if not fs.isDir("tools/blender/out") then
		fs.writeDir("tools/blender/out")
	end
	fs.writeFile("tools/blender/out/dungeon.json", serde.encode("json", { scenes = scenes }, false))
	print(string.format("wrote tools/blender/out/dungeon.json: %d views", #scenes))
	return
end

-- `-- census`: every option of every look field and every accessory, on a rig, part by part
-- (name, sizes, shapes, the limb it rides, its role) -> out/census.json: what the kit must cover
local process = require("@lune/process")
if table.find(process.args, "census") then
	local Accessories = Loader.require(shared.Hunter.Accessories)
	local census = {}
	local builds = 0
	local function scan(model, label)
		builds += 1
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and string.sub(p.Name, 1, 6) ~= "Weapon" then
				local n = string.gsub(p.Name, "[%-%d]+$", "")
				local e = census[n]
				if not e then
					e = { n = 0, sizes = {}, shapes = {}, limbs = {}, roles = {}, materials = {}, labels = {}, hidden = 0, kitOnly = 0 }
					census[n] = e
				end
				e.n += 1
				local key = string.format("%.2f,%.2f,%.2f", p.Size.X, p.Size.Y, p.Size.Z)
				e.sizes[key] = (e.sizes[key] or 0) + 1
				local shape = if p:IsA("Part") then p.Shape.Name else p.ClassName
				e.shapes[shape] = (e.shapes[shape] or 0) + 1
				local w = p:FindFirstChildOfClass("WeldConstraint")
				local limb = if w and w.Part0 then w.Part0.Name else "-"
				e.limbs[limb] = (e.limbs[limb] or 0) + 1
				local role = MeshLibrary.roleOf(p, nil) or "-"
				e.roles[role] = (e.roles[role] or 0) + 1
				e.materials[p.Material.Name] = (e.materials[p.Material.Name] or 0) + 1
				if p.Transparency >= 0.95 then
					e.hidden += 1
				end
				if p:GetAttribute("KitOnly") then
					e.kitOnly += 1
				end
				if #e.labels < 4 and not table.find(e.labels, label) then
					table.insert(e.labels, label)
				end
			end
		end
	end
	local combos = { {}, { top = "archmage", bottom = "long_robe", armor = "full_plate", gloves = "gauntlets" }, { top = "tee", bottom = "shorts", armor = "none" } }
	for field, listName in Looks.FIELDS do
		if field ~= "weapon" then
			for _, o in Looks[listName] do
				for _, combo in combos do
					local look = table.clone(Looks.DEFAULT)
					for k, v in combo do
						look[k] = v
					end
					look[field] = o.id
					scan(R6Rig.build(look, { rank = 4, weapon = false }), field .. "=" .. tostring(o.id))
				end
				scan(R6Rig.build({ [field] = o.id }, { civilian = true, npc = true }), "civ " .. field .. "=" .. tostring(o.id))
			end
		end
	end
	for _, h in Looks.HAIR do
		local look = table.clone(Looks.DEFAULT)
		look.hair = h.id
		scan(R6Rig.build(look, { weapon = false }), "hair=" .. tostring(h.fallback or h.id))
	end
	for _, a in Accessories.list do
		scan(R6Rig.build({ accessories = { a.id } }, { weapon = false }), a.id)
	end
	for _, p in Looks.PRESETS do
		scan(R6Rig.build(Looks.applyPreset(Looks.DEFAULT, p.id), { rank = 4, weapon = false }), p.id)
	end
	if not fs.isDir("tools/blender/out") then
		fs.writeDir("tools/blender/out")
	end
	fs.writeFile("tools/blender/out/census.json", serde.encode("json", census, true))
	local names, roled = 0, 0
	for _, e in census do
		names += 1
		if e.roles["-"] == nil then
			roled += 1
		end
	end
	print(string.format("wrote tools/blender/out/census.json: %d rigs, %d part names, %d of them always dressed", builds, names, roled))
	return
end

-- the face, drawn on the FacePlates' SurfaceGuis (R6Rig: three plates on the round head's curve):
-- for each plate, every Frame as a rectangle in the canvas (0..1 from the top left), its turn,
-- colour, opacity and corner radius, so the Blender previews can paint it where the game draws it
local function plateOf(plate, origin)
	local rects = {}
	local canvas = { 200, 180 }
	local function walk(parent, px, py, pw, ph, glow, clip)
		for _, f in parent:GetChildren() do
			if f:IsA("Frame") then
				local w, h = f.Size.X.Scale * pw, f.Size.Y.Scale * ph
				local x = px + f.Position.X.Scale * pw - f.AnchorPoint.X * w
				local y = py + f.Position.Y.Scale * ph - f.AnchorPoint.Y * h
				local corner = f:FindFirstChildOfClass("UICorner")
				-- (a UICorner's scale is of the shorter side, at most half of it: a pill)
				local short = math.min(w * canvas[1], h * canvas[2])
				local radius = if corner then math.min(corner.CornerRadius.Scale * short, short / 2) else 0
				table.insert(rects, {
					x = x, y = y, w = w, h = h, rot = f.Rotation, glow = glow,
					color = { math.floor(f.BackgroundColor3.R * 255 + 0.5), math.floor(f.BackgroundColor3.G * 255 + 0.5), math.floor(f.BackgroundColor3.B * 255 + 0.5) },
					alpha = 1 - f.BackgroundTransparency, radius = radius, clip = clip,
				})
				walk(f, x, y, w, h, glow, if f.ClipsDescendants then { x, y, x + w, y + h } else clip)
			end
		end
	end
	for _, g in plate:GetChildren() do
		if g:IsA("SurfaceGui") then
			canvas = { g.CanvasSize.X, g.CanvasSize.Y }
			walk(g, 0, 0, 1, 1, g.Name == "Glow")
		end
	end
	local rel = origin:Inverse() * plate.CFrame
	return { cf = { rel:GetComponents() }, size = { plate.Size.X, plate.Size.Y, plate.Size.Z }, canvas = canvas, rects = rects, zone = plate:GetAttribute("FaceZone") }
end
local function faceOf(model, origin)
	local plates = {}
	for _, p in model:GetChildren() do
		if p.Name == "FacePlate" and p:IsA("BasePart") then
			table.insert(plates, plateOf(p, origin))
		end
	end
	if #plates == 0 then
		return nil
	end
	table.sort(plates, function(a, b)
		return tostring(a.zone) < tostring(b.zone)
	end)
	return { plates = plates }
end

-- a rig's parts as the game shows them: the visible ones, and the kit-only ones (R6Rig's
-- KitOnly parts: invisible as parts, drawn only by the kit's mesh: the hips, the gloves' caps)
local function rigParts(rig)
	return partsOf(rig, rig.PrimaryPart.CFrame, nil, function(part)
		return part.Transparency < 0.99 or part:GetAttribute("KitOnly") == true
	end)
end

-- the glow a rig gives off (its aura's particles and lights: R6Rig auraOn, the rank's own presence),
-- for the previews to scatter motes and light where the game would
local function glowOf(model, origin)
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("PointLight") then
			local host = d.Parent
			local pos = if host:IsA("Attachment") and host.Parent and host.Parent:IsA("BasePart") then (host.Parent.CFrame * roblox.CFrame.new(host.Position)).Position elseif host:IsA("BasePart") then host.CFrame.Position else nil
			if pos then
				local rel = origin:Inverse() * roblox.CFrame.new(pos)
				local c = if d:IsA("ParticleEmitter") then d.Color.Keypoints[1].Value else d.Color
				table.insert(out, {
					kind = d.ClassName, name = d.Name, at = { rel.X, rel.Y, rel.Z },
					color = { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) },
					rate = if d:IsA("ParticleEmitter") then d.Rate else 0,
					size = if d:IsA("ParticleEmitter") then d.Size.Keypoints[1].Value else 0,
					range = if d:IsA("PointLight") then d.Range else 0,
					brightness = if d:IsA("PointLight") then d.Brightness else 0,
				})
			end
		end
	end
	return out
end

-- `-- accessories`: pieces worn one at a time (close crops of where each is worn) and each class in
-- six at once -> out/accessories.json (tools/blender/preview.py accessories; NOKIT=1 as parts;
-- ACC_IDS=a,b,c picks the pieces)
if table.find(process.args, "accessories") then
	local Accessories = Loader.require(shared.Hunter.Accessories)
	local NOKIT = process.env.NOKIT == "1"
	local function rig(look: any, rank: number?, cls: string?)
		local m = R6Rig.build(look, { rank = rank or 3, class = cls, weapon = false, smooth = NOKIT, face = if NOKIT then "parts" else "gui" })
		return { parts = rigParts(m), face = faceOf(m, m.PrimaryPart.CFrame), glow = glowOf(m, m.PrimaryPart.CFrame) }
	end
	local out = { shots = {}, sets = {} }
	local ids = {}
	for id in string.gmatch(process.env.ACC_IDS or "", "[%w_]+") do
		table.insert(ids, id)
	end
	if #ids == 0 then
		for _, a in Accessories.list do
			table.insert(ids, a.id)
		end
	end
	local base = { skin = "light", hair = "k_wolf", hairDye = "black", top = "tee", topColor = "slate", bottom = "jeans", face = "calm" }
	if not Looks.find("HAIR", base.hair) then
		base.hair = Looks.DEFAULT.hair
	end
	for _, id in ids do
		local a = Accessories.find(id)
		if a then
			local look = table.clone(base)
			look.accessories = { a.id }
			local r = rig(look)
			r.id, r.name, r.grade, r.slot, r.spot, r.kind = a.id, a.name, a.grade, a.slot, a.spot or a.slot, a.kind
			table.insert(out.shots, r)
		end
	end
	-- each class in six at once: the most it can wear, its own pieces first, at A-rank
	local SETS = {
		fighter = { "acc_victor_laurel", "acc_steel_torc", "acc_war_vambraces", "acc_breach_gauntlets", "acc_champion_belt", "acc_warlord_cape" },
		mage = { "acc_star_hairpin", "acc_moonstone_locket", "acc_quartz_earring", "acc_archmage_seal", "acc_pocket_grimoire", "acc_starcloak" },
		assassin = { "acc_shade_domino", "acc_nightfall_eye", "acc_onyx_cuff", "acc_grip_gloves", "acc_hip_dagger", "acc_long_shadow_wings" },
		tanker = { "acc_gate_respirator", "acc_bastion_torc", "acc_bulwark_vambraces", "acc_plate_gauntlets", "acc_iron_will_girdle", "acc_commander_cape" },
		ranger = { "acc_tracker_visor", "acc_falcon_hairpin", "acc_starfall_pendant", "acc_sylvan_bracers", "acc_storm_quiver", "acc_feather_cloak" },
		healer = { "acc_dawn_diadem", "acc_pearl_drops", "acc_heart_of_dawn", "acc_mender_gloves", "acc_wisp_lantern", "acc_mana_wings" },
	}
	local row = { name = "Six at once", rigs = {} }
	for _, cls in Looks.CLASSES do
		local list = SETS[cls.id]
		if list then
			local look = Looks.applyPreset(Looks.DEFAULT, Looks.classPreset(cls.id, 3))
			look.skin = ({ fighter = "light", mage = "fair", assassin = "olive", tanker = "bronze", ranger = "warm", healer = "porcelain" })[cls.id]
			look.accessories = list
			local r = rig(look, 3, cls.id)
			r.name, r.class = cls.name, cls.id
			table.insert(row.rigs, r)
		end
	end
	table.insert(out.sets, row)
	local path = process.env.ACC_OUT or "tools/blender/out/accessories.json"
	fs.writeFile(path, serde.encode("json", out, false))
	print(string.format("wrote %s: %d pieces, %d sets", path, #out.shots, #row.rigs))
	return
end

-- `-- people`: every named person as they look in the game (Hunter/Looks.forPerson, the way
-- Engine/Party.lookOf names them) -> out/people.json (tools/blender/preview.py people): the
-- roster's 128, and the guilds' masters (NOKIT=1 as parts; PEOPLE_OUT another path)
if table.find(process.args, "people") then
	local NOKIT = process.env.NOKIT == "1"
	local Roster = Loader.require(shared.Games.BitLeveling.Roster)
	local GuildList = Loader.require(shared.Games.BitLeveling.GuildList)
	local RANK_OF = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 }
	local out = { sheets = {} }
	local function rig(id: string, name: string, base: any, opts: any): any
		local look = Looks.forPerson(id, base, opts)
		local rank = if (opts.rank or 0) > 0 then opts.rank else nil
		local m = R6Rig.build(look, { name = "NPC", npc = true, civilian = opts.civilian, rank = rank, class = opts.class, weapon = false, smooth = NOKIT, face = if NOKIT then "parts" else "gui" })
		return { name = name, rank = rank or 0, parts = rigParts(m), face = faceOf(m, m.PrimaryPart.CFrame), glow = glowOf(m, m.PrimaryPart.CFrame) }
	end
	local roster = { name = "roster", title = "THE ROSTER: ALL 128, EACH THEIR OWN (Looks.forPerson)", rigs = {} }
	for _, d in Roster do
		local rank = RANK_OF[d.rank or ""] or 0
		local civ = rank == 0
		local opts = { rank = rank, class = if civ then nil else (d.class or "fighter"), civilian = civ, home = d.home, traits = d.personality, overrides = d.look and d.look.overrides }
		table.insert(roster.rigs, rig(d.id, d.first .. " " .. d.last, d.look and d.look.preset, opts))
	end
	table.insert(out.sheets, roster)
	local masters = { name = "guilds", title = "THE GUILDS' MASTERS (GuildList), EACH THEIR OWN", rigs = {} }
	for _, g in GuildList do
		local m = g.master
		local id = if m.roster then m.roster else "guild:" .. g.id .. ":" .. m.name
		local base, opts = nil, { rank = m.rank or 0, class = m.class or "fighter", civilian = (m.rank or 0) == 0 }
		if m.roster then
			for _, d in Roster do
				if d.id == m.roster then
					base = d.look and d.look.preset
					opts.home, opts.traits = d.home, d.personality
				end
			end
		end
		table.insert(masters.rigs, rig(id, m.name .. " · " .. g.short, base, opts))
	end
	table.insert(out.sheets, masters)
	if not fs.isDir("tools/blender/out") then
		fs.writeDir("tools/blender/out")
	end
	local path = process.env.PEOPLE_OUT or "tools/blender/out/people.json"
	fs.writeFile(path, serde.encode("json", out, false))
	print(string.format("wrote %s: %d on the roster, %d guild masters", path, #roster.rigs, #masters.rigs))
	return
end

-- `-- sheets`: the character sheets -> out/sheets.json (tools/blender/preview.py sheets): twelve of
-- the roster; a weapon of six families in hand (sword, greatsword, bow, staff, shield, a pair); five
-- haircuts and headwear on the round head; every expression in three eye colours and glowing; and
-- forty side characters dressed by Hunter/Wardrobe (the named people's clothes, mixed)
if table.find(process.args, "sheets") then
	local NOKIT = process.env.NOKIT == "1"
	local Wardrobe = Loader.require(shared.Hunter.Wardrobe)
	local Roster = Loader.require(shared.Games.BitLeveling.Roster)
	local RANK_OF = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 }
	local out = { roster = {}, weapons = {}, heads = {}, faces = {}, crowd = {} }
	local function entry(look: any, name: string, opts: any): any
		local o = table.clone(opts or {})
		o.smooth = NOKIT
		o.face = if NOKIT then "parts" else "gui"
		local m = R6Rig.build(look, o)
		return { name = name, rank = o.rank or 0, parts = rigParts(m), face = faceOf(m, m.PrimaryPart.CFrame), glow = glowOf(m, m.PrimaryPart.CFrame) }
	end
	-- twelve of the roster: every class and some without a rank, spread over the list
	local picked, byClass = {}, {}
	for _, d in Roster do
		local cls = if (RANK_OF[d.rank or ""] or 0) == 0 then "civilian" else (d.class or "fighter")
		byClass[cls] = (byClass[cls] or 0) + 1
		if byClass[cls] <= (if cls == "civilian" then 2 else 2) and #picked < 12 then
			table.insert(picked, d)
		end
	end
	for _, d in picked do
		local rank = RANK_OF[d.rank or ""] or 0
		local civ = rank == 0
		local opts = { rank = rank, class = if civ then nil else (d.class or "fighter"), civilian = civ, home = d.home, traits = d.personality, overrides = d.look and d.look.overrides }
		local look = Looks.forPerson(d.id, d.look and d.look.preset, opts)
		table.insert(out.roster, entry(look, d.first .. " " .. d.last .. (if civ then "" else " · " .. tostring(d.rank)), { npc = true, civilian = civ, rank = if rank > 0 then rank else nil, class = opts.class, weapon = false }))
	end
	-- the weapons: one of each family asked, in the hand of a plain Hunter
	local wanted = { "sword", "greatsword", "bow", "staff", "shield", "twinswords" }
	for _, fam in wanted do
		for _, w in Weapons.list do
			if w.family == fam then
				table.insert(out.weapons, entry({ top = "jacket", topColor = "navy", trim = "gold", bottom = "cargo", bottomColor = "charcoal", shoes = "boots", gloves = "leather", hair = "k_wolf", skin = "light" }, w.name .. " (" .. fam .. ")", { weapon = { base = w.id, stars = 2 }, rank = 3 }))
				break
			end
		end
	end
	-- the round head: five haircuts, then headwear over them
	local cuts = {}
	for _, id in { "k_wolf", "k_pompadour", "k_long_wavy", "k_bob", "k_spiky" } do
		local h = Looks.find("HAIR", id)
		if h then
			table.insert(cuts, h)
		end
	end
	local dyes = { "jet", "chestnut", "blonde", "silver", "red" }
	for i, h in cuts do
		table.insert(out.heads, entry({ hair = h.id, hairDye = dyes[i], face = "calm", eyes = "brown", skin = ({ "light", "warm", "fair", "tan", "honey" })[i], top = "tee" }, h.name, { weapon = false }))
	end
	local hats = {}
	for _, hw in Looks.HEADWEAR do
		if hw.id ~= "none" and #hats < 6 and (hw.hidesHair or hw.combat or #hats % 2 == 0) then
			table.insert(hats, hw)
		end
	end
	for i, hw in hats do
		local h = cuts[(i - 1) % #cuts + 1]
		table.insert(out.heads, entry({ hair = h.id, hairDye = dyes[(i - 1) % #dyes + 1], headwear = hw.id, face = "focused", eyes = "hazel", skin = "light", top = "tee" }, hw.name, { weapon = false }))
	end
	-- the faces: each expression in three eye colours, and glowing
	for _, f in Looks.FACE do
		for _, e in { "brown", "blue", "green" } do
			table.insert(out.faces, entry({ face = f.id, eyes = e, hair = "k_wolf", hairDye = "dark_brown", skin = "light", top = "tee" }, f.name .. " · " .. e, { weapon = false }))
		end
		table.insert(out.faces, entry({ face = f.id, eyes = "brown", eyeGlow = "blue", hair = "k_wolf", hairDye = "dark_brown", skin = "light", top = "tee" }, f.name .. " · glowing", { weapon = false }))
	end
	-- forty side characters: the street's mix
	local taken = {}
	local classes = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
	local STAFF = { top = "suit", topColor = "white", trim = "royal", bottom = "slacks", bottomColor = "charcoal", shoes = "dress", extra = "earpiece", armor = "none", weapon = "none" }
	for i = 1, 40 do
		local kind, base, opts
		if i % 10 == 0 then
			kind, opts = "Student", { civilian = true, crowd = true, mixed = true, student = true, taken = taken }
		elseif i % 10 == 5 then
			kind, base, opts = "Association staff", STAFF, { civilian = true, uniform = true, mixed = true, staff = true, taken = taken }
		elseif i % 3 == 0 then
			kind, opts = "Hunter", { class = classes[(i % 6) + 1], crowd = true, mixed = true, taken = taken }
		else
			kind, opts = "Citizen", { civilian = true, crowd = true, mixed = true, taken = taken }
		end
		local look = Looks.forPerson("sheet:" .. i, base, opts)
		table.insert(out.crowd, entry(look, kind .. (if opts.class then " · " .. opts.class else ""), { npc = true, civilian = opts.civilian, class = opts.class, weapon = false }))
	end
	if not fs.isDir("tools/blender/out") then
		fs.writeDir("tools/blender/out")
	end
	local path = process.env.SHEETS_OUT or "tools/blender/out/sheets.json"
	fs.writeFile(path, serde.encode("json", out, false))
	print(string.format("wrote %s: %d roster, %d weapons, %d heads, %d faces, %d side characters", path, #out.roster, #out.weapons, #out.heads, #out.faces, #out.crowd))
	return
end

-- `-- hatfit`: the fit of what's worn on the head over the haircuts, on the round head ->
-- out/hatfit.json (tools/blender/preview.py hatfit): every headwear (Looks.HEADWEAR), the pieces of
-- Looks.EXTRAS worn on the head or the face, and the head, face and hair-jewel accessories, each over
-- the haircuts asked. HATFIT_CUTS=a,b picks the haircuts (default: the kit's sculpted ones; with
-- NOKIT=1, one of each block style), HATFIT_HATS=a,b some pieces (an extra's id, or an accessory's),
-- HATFIT_OUT another path. Only the parts round the head and shoulders are written.
if table.find(process.args, "hatfit") then
	local Accessories = Loader.require(shared.Hunter.Accessories)
	local NOKIT = process.env.NOKIT == "1"
	local cuts = {}
	for id in string.gmatch(process.env.HATFIT_CUTS or "", "[%w_]+") do
		local h = Looks.find("HAIR", id) or Looks.find("HAIR", tonumber(id))
		if h then
			table.insert(cuts, h)
		end
	end
	if #cuts == 0 then
		local seen = {}
		for _, h in Looks.HAIR do
			if (if NOKIT then not seen[h.fallback or ""] and h.fallback ~= "none" else h.kit ~= nil) then
				seen[h.fallback or ""] = true
				table.insert(cuts, h)
			end
		end
	end
	-- what's worn on the head: the headwear, the extras on the head or face, the accessories
	local HEAD_EXTRAS = { glasses = true, round_glasses = true, shades = true, monocle = true, visor = true, eyepatch = true, mask = true, medical = true, half_mask = true, demon_mask = true, face_veil = true, respirator = true, headband = true, cap = true, beanie = true, earpiece = true, headset = true, earrings = true, crystal_earring = true, ear_cuffs = true, bandage = true, nose_band = true }
	local hats = { { kind = "bare", id = "none", name = "Bare head" } }
	for _, hw in Looks.HEADWEAR do
		if hw.id ~= "none" then
			table.insert(hats, { kind = "headwear", id = hw.id, name = hw.name })
		end
	end
	for _, e in Looks.EXTRAS do
		if HEAD_EXTRAS[e.id] then
			table.insert(hats, { kind = "extra", id = e.id, name = e.name })
		end
	end
	for _, a in Accessories.list do
		if a.spot == "head" or a.spot == "face" or a.spot == "ear" then
			table.insert(hats, { kind = "accessory", id = a.id, name = a.name })
		end
	end
	local want = {}
	for id in string.gmatch(process.env.HATFIT_HATS or "", "[%w_]+") do
		want[id] = true
	end
	if next(want) then
		local some = {}
		for _, h in hats do
			if want[h.id] then
				table.insert(some, h)
			end
		end
		hats = some
	end
	local out = { kit = not NOKIT, cuts = {}, hats = hats, rigs = {} }
	local dyes = { "jet", "chestnut", "blonde", "silver", "red", "dark_brown", "auburn", "platinum" }
	for i, h in cuts do
		table.insert(out.cuts, { id = h.id, name = h.name, kit = h.kit, fallback = h.fallback, dye = dyes[(i - 1) % #dyes + 1] })
	end
	for _, hat in hats do
		for i, h in cuts do
			local look = { hair = h.id, hairDye = out.cuts[i].dye, face = "calm", eyes = "brown", skin = "light", top = "tee", topColor = "slate", trim = "royal", armor = "none" }
			if hat.kind == "headwear" then
				look.headwear = hat.id
			elseif hat.kind == "extra" then
				look.extra = hat.id
			elseif hat.kind == "accessory" then
				look.accessories = { hat.id }
			end
			local m = R6Rig.build(look, { weapon = false, smooth = NOKIT, kit = not NOKIT, face = if NOKIT then "parts" else "gui" })
			local origin = m.PrimaryPart.CFrame
			local parts = {}
			for _, p in rigParts(m) do
				if p.cf[2] > 0.2 then
					table.insert(parts, p)
				end
			end
			table.insert(out.rigs, { hat = hat.id, cut = h.id, name = hat.name .. " · " .. h.name, parts = parts, face = faceOf(m, origin) })
		end
	end
	if not fs.isDir("tools/blender/out") then
		fs.writeDir("tools/blender/out")
	end
	local path = process.env.HATFIT_OUT or "tools/blender/out/hatfit.json"
	fs.writeFile(path, serde.encode("json", out, false))
	print(string.format("wrote %s: %d pieces over %d haircuts (%d heads, %s)", path, #hats, #cuts, #out.rigs, if NOKIT then "as parts" else "with the kit"))
	return
end

-- `-- catfit`: catalog hair on the round head -> out/catfit.json (tools/blender/preview.py hatfit:
-- BL_HATFIT=out/catfit.json). A catalog haircut can't be loaded here, so stand-ins are made the way
-- catalog hair is (a Handle with its HairAttachment or HatAttachment, a SpecialMesh or a MeshPart),
-- each made for the classic head (1.25 across, its attachments 0.6 up): it holds the box one of the
-- kit's cuts fills on a head that size, and the preview draws that cut's mesh in it. Each is worn
-- through R6Rig.wearHair (as the game does, R6Rig.build with opts.hair), undyed and dyed; the rest of
-- the rig is drawn as parts. CATFIT_OUT another path.
if table.find(process.args, "catfit") then
	local standins = {
		{ id = "short", name = "Short, SpecialMesh + texture", mesh = "hair_messy", class = "Part", att = "HairAttachment", texture = true },
		{ id = "long", name = "Long, MeshPart + SurfaceAppearance", mesh = "hair_long_straight", class = "MeshPart", att = "HairAttachment", surface = true },
		{ id = "tail", name = "Ponytail, MeshPart + TextureID", mesh = "hair_ponytail_high", class = "MeshPart", att = "HairAttachment", texture = true },
		{ id = "bob", name = "Bob, SpecialMesh, on the hat point", mesh = "hair_bob", class = "Part", att = "HatAttachment" },
		{ id = "spiky", name = "Spikes, SpecialMesh + texture", mesh = "hair_spiky", class = "Part", att = "HairAttachment", texture = true },
	}
	local function standin(def): any
		local box = R6Rig.HAIR[def.mesh] or R6Rig.HAIR.shell
		local acc = I.new("Accessory")
		acc.Name = def.id
		local h = I.new(def.class)
		h.Name = "Handle"
		h.Size = box.size
		h.Color = roblox.Color3.fromRGB(120, 84, 52)
		if def.class == "Part" then
			local sm = I.new("SpecialMesh")
			sm.MeshType = roblox.Enum.MeshType.FileMesh
			sm.MeshId = "rbxassetid://1"
			sm.TextureId = if def.texture then "rbxassetid://2" else ""
			sm.Parent = h
		elseif def.texture then
			h.TextureID = "rbxassetid://2"
		end
		if def.surface then
			I.new("SurfaceAppearance").Parent = h
		end
		-- (made for the classic head: its attachment 0.6 up from the head's middle, the box where
		-- the cut's box is on a head that size)
		local a = I.new("Attachment")
		a.Name = def.att
		a.Position = roblox.Vector3.new(0, 0.6, 0) - box.centre
		a.CFrame = roblox.CFrame.new(a.Position) -- (Lune keeps the two apart)
		a.Parent = h
		h.Parent = acc
		return acc
	end
	local dyes = { { id = "natural", name = "Undyed (natural)" }, { id = "jet", name = "Dyed jet" }, { id = "blonde", name = "Dyed blonde" } }
	local out = { kit = true, cuts = {}, hats = {}, rigs = {} }
	for _, d in standins do
		table.insert(out.cuts, { id = d.id, name = d.name })
	end
	for _, dye in dyes do
		table.insert(out.hats, { kind = "dye", id = dye.id, name = dye.name })
		for _, d in standins do
			local look = { hair = 9243992729, hairDye = dye.id, face = "calm", eyes = "brown", skin = "light", top = "tee", topColor = "slate", trim = "royal", armor = "none" }
			local m = R6Rig.build(look, { weapon = false, smooth = true, kit = false, face = "parts", hair = standin(d) })
			local origin = m.PrimaryPart.CFrame
			local parts = {}
			for _, p in rigParts(m) do
				if p.cf[2] > 0.2 then
					-- (only the stand-in is drawn by a kit mesh: the cut whose box it holds)
					p.role = if p.name == "Handle" then d.mesh else nil
					table.insert(parts, p)
				end
			end
			table.insert(out.rigs, { hat = dye.id, cut = d.id, name = dye.name .. " · " .. d.name, parts = parts, face = faceOf(m, origin) })
		end
	end
	local path = process.env.CATFIT_OUT or "tools/blender/out/catfit.json"
	fs.writeFile(path, serde.encode("json", out, false))
	print(string.format("wrote %s: %d stand-ins, %d dyes", path, #standins, #dyes))
	return
end

-- `-- looks`: the characters as the class lineups and the face close-ups show them -> out/looks.json
-- (tools/blender/preview.py lineups | faces): every class from E-rank to S-rank in the outfit
-- "wear my class" gives at that rank, weapon in hand; and heads with every expression and haircut
if table.find(process.args, "looks") then
	-- (NOKIT=1: the characters as a place with no kit draws them: rounded parts, a face of parts)
	local NOKIT = process.env.NOKIT == "1"
	local looks = { lineups = {}, faces = {} }
	for _, cls in Looks.CLASSES do
		local row = { class = cls.id, name = cls.name, rigs = {} }
		for r = 1, 6 do
			local id = Looks.classPreset(cls.id, r)
			local look = Looks.applyPreset(Looks.DEFAULT, id)
			-- (a haircut each class wears in the pictures: one of the kit's own if the game has it)
			local cut = ({ fighter = "k_wolf", mage = "k_long_straight", assassin = "k_curtain", tanker = "k_undercut", ranger = "k_ponytail_low", healer = "k_hime" })[cls.id]
			look.hair = if cut and Looks.find("HAIR", cut) then cut else Looks.DEFAULT.hair
			look.skin = ({ fighter = "light", mage = "fair", assassin = "olive", tanker = "bronze", ranger = "warm", healer = "porcelain" })[cls.id]
			local rig = R6Rig.build(look, { rank = r, class = cls.id, smooth = NOKIT, face = if NOKIT then "parts" else "gui" })
			local p = Looks.find("PRESETS", id)
			table.insert(row.rigs, { preset = id, name = (p and p.name or id), rank = r, parts = rigParts(rig), face = faceOf(rig, rig.PrimaryPart.CFrame), glow = glowOf(rig, rig.PrimaryPart.CFrame) })
		end
		table.insert(looks.lineups, row)
	end
	-- (and a row of the draped garments, the kit's ninth set: preview.py lineups:garments)
	do
		local row = { class = "garments", name = "Draped garments", rigs = {} }
		local GARB = {
			{ "Mage's Robe", { top = "robe", topColor = "navy", trim = "gold", hair = "k_long_straight", skin = "fair" } },
			{ "Archmage Robe", { top = "archmage", topColor = "violet", trim = "gold", hair = "k_wolf", skin = "light" } },
			{ "Priest's Vestments", { top = "priest", topColor = "white", trim = "gold", hair = "k_hime", skin = "porcelain" } },
			{ "Travelling Robe and Cloak", { top = "travel_robe", topColor = "brown", trim = "khaki", hair = "k_curtain", skin = "warm" } },
			{ "Arming Coat to the Knee", { top = "arming_coat", topColor = "crimson", trim = "gold", hair = "k_undercut", skin = "bronze" } },
			{ "Hood-Up Cloak", { top = "wayfarer_coat", topColor = "brown", back = "hood_cloak", backColor = "forest", hair = "k_ponytail_low", skin = "olive" } },
		}
		for i, g in GARB do
			local look = table.clone(Looks.DEFAULT)
			for k, v in g[2] do
				look[k] = v
			end
			if not Looks.find("HAIR", look.hair) then
				look.hair = Looks.DEFAULT.hair
			end
			local rig = R6Rig.build(look, { rank = 3, smooth = NOKIT, face = if NOKIT then "parts" else "gui", weapon = false })
			table.insert(row.rigs, { preset = "garb" .. i, name = g[1], rank = 3, parts = rigParts(rig), face = faceOf(rig, rig.PrimaryPart.CFrame), glow = glowOf(rig, rig.PrimaryPart.CFrame) })
		end
		table.insert(looks.lineups, row)
	end
	-- heads: every expression, eye colour, brow and skin across a few looks; every haircut
	local faceLooks = {}
	local skins = { "porcelain", "light", "honey", "tan", "umber", "ebony" }
	for i, f in Looks.FACE do
		table.insert(faceLooks, { label = f.name, look = { face = f.id, skin = skins[(i - 1) % #skins + 1], eyes = Looks.EYES[(i - 1) % #Looks.EYES + 1].id, brows = Looks.BROWS[(i - 1) % #Looks.BROWS + 1].id, hairDye = Looks.HAIR_DYES[(i % 12) + 2].id, hair = 0, top = "tee", marks = if i % 3 == 0 then Looks.MARKS[i + 1].id else "none" } })
	end
	for i, h in Looks.HAIR do
		if h.kit or (i > 1 and i <= 12) then
			table.insert(faceLooks, { label = h.name, look = { face = Looks.FACE[(i - 1) % #Looks.FACE + 1].id, skin = skins[(i - 1) % #skins + 1], hair = h.id, hairDye = Looks.HAIR_DYES[(i % 12) + 2].id, top = "tee" } })
		end
	end
	for _, fl in faceLooks do
		local rig = R6Rig.build(fl.look, { weapon = false, smooth = NOKIT, face = if NOKIT then "parts" else "gui" })
		table.insert(looks.faces, { name = fl.label, parts = rigParts(rig), face = faceOf(rig, rig.PrimaryPart.CFrame) })
	end
	if not fs.isDir("tools/blender/out") then
		fs.writeDir("tools/blender/out")
	end
	local path = process.env.LOOKS_OUT or "tools/blender/out/looks.json"
	fs.writeFile(path, serde.encode("json", looks, false))
	print(string.format("wrote %s: %d lineups, %d heads", path, #looks.lineups, #looks.faces))
	return
end

local layout = { monsters = {}, weapons = {}, rigs = {}, roles = MeshLibrary.ROLES }
for r = 1, 6 do
	for _, kind in Monsters.KINDS[r] do
		local model = Monsters.build(kind)
		local d = Monsters.DEFS[kind]
		table.insert(layout.monsters, { kind = kind, name = d.name, rank = r, gait = d.gait, family = d.family, parts = partsOf(model, model.PrimaryPart.CFrame, d.gait) })
	end
end
-- the bosses (BossScenes: a monster kind stood up 10 to 30 studs tall in its own room), each with
-- the extra detail a boss wears (Monsters.bossDetail), and how tall it stands
layout.bosses = {}
do
	local BossScenes = Loader.require(shared.Games.BitLeveling.BossScenes)
	local ids = {}
	for id in BossScenes.bosses do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		local sa, sb = BossScenes.bosses[a], BossScenes.bosses[b]
		if sa.rank ~= sb.rank then
			return sa.rank < sb.rank
		end
		return a < b
	end)
	for _, id in ids do
		local scene = BossScenes.bosses[id]
		local model = Monsters.build(scene.kind)
		Monsters.bossDetail(model, true)
		local d = Monsters.DEFS[scene.kind]
		table.insert(layout.bosses, { id = id, kind = scene.kind, name = d.name, rank = scene.rank, tall = scene.tall, gait = d.gait, parts = partsOf(model, model.PrimaryPart.CFrame, d.gait) })
	end
end
for _, w in Weapons.list do
	local rig = R6Rig.build({}, { weapon = { base = w.id, stars = 1 } })
	local arm = rig:FindFirstChild("Right Arm")
	table.insert(layout.weapons, { base = w.id, name = w.name, family = w.family, grade = w.grade, parts = partsOf(rig, arm.CFrame, nil, function(p)
		return string.sub(p.Name, 1, 6) == "Weapon"
	end) })
end
for _, p in Looks.PRESETS do
	local rig = R6Rig.build(Looks.applyPreset(Looks.DEFAULT, p.id), { rank = 4, weapon = false })
	table.insert(layout.rigs, { preset = p.id, name = p.name, parts = rigParts(rig), face = faceOf(rig, rig.PrimaryPart.CFrame) })
end
-- close-ups: a few presets with the weapon in hand (front and back, tools/blender/preview.py closeup)
layout.closeups = {}
for _, id in { "fighter_a", "mage_a", "tank_a", "ranger_a", "assassin_a", "healer_a", "streetwear", "office" } do
	for _, p in Looks.PRESETS do
		if p.id == id then
			local rig = R6Rig.build(Looks.applyPreset(Looks.DEFAULT, p.id), { rank = 4 })
			table.insert(layout.closeups, { preset = p.id, name = p.name, parts = rigParts(rig), face = faceOf(rig, rig.PrimaryPart.CFrame) })
		end
	end
end
-- the weapon fit: one weapon of every family in the hand of a plain rig (bare hands), whole
layout.fit = {}
local seenFamily = {}
for _, w in Weapons.list do
	if not seenFamily[w.family] then
		seenFamily[w.family] = true
		local rig = R6Rig.build({ top = "tee", topColor = "slate", bottom = "jeans", gloves = "none", armor = "none", hair = 0 }, { weapon = { base = w.id, stars = 1 } })
		table.insert(layout.fit, { base = w.id, name = w.name, family = w.family, parts = rigParts(rig), face = faceOf(rig, rig.PrimaryPart.CFrame) })
	end
end

if not fs.isDir("tools/blender/out") then
	fs.writeDir("tools/blender/out")
end
fs.writeFile("tools/blender/out/layout.json", serde.encode("json", layout, false))
local roled, total = 0, 0
for _, group in { layout.monsters, layout.weapons, layout.rigs } do
	for _, m in group do
		for _, p in m.parts do
			total += 1
			if p.role then
				roled += 1
			end
		end
	end
end
print(string.format("wrote tools/blender/out/layout.json: %d monsters, %d weapons, %d outfits (%d close-ups, %d weapon fits); %d of %d parts have a mesh role", #layout.monsters, #layout.weapons, #layout.rigs, #layout.closeups, #layout.fit, roled, total))
