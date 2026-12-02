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
	local client = Loader.preload(Loader.node("src/client", "Client", nil))
	local Actors = Loader.require(client.UI.RaidActors)
	local DB = Loader.require(server.HunterLive.DungeonBuilder)
	local BossScenes = Loader.require(shared.Games.BitLeveling.BossScenes)
	Actors.offline = true
	local V3, CF = roblox.Vector3, roblox.CFrame
	local BOSS = { cavern = "goblin_chief", mine = "kobold_tunnel_boss", nest = "brood_mother", fort = "orc_warlord", crypt = "bone_captain", ruin = "naga_matriarch", grove = "elf_huntmaster", ice = "frost_bear", forge = "forge_lord", hive = "hive_matron", throne = "demon_noble", snowfield = "frost_jarl", ridge = "wyvern_queen", lair = "dragonkin_tyrant" }
	local PACK = { cavern = "goblin", mine = "kobold", nest = "spider", fort = "orc", crypt = "skeleton", ruin = "lizardman", grove = "dire_wolf", ice = "frost_wolf", forge = "dwarf_axeguard", hive = "ant_soldier", throne = "demon_soldier", snowfield = "ice_elf_hunter", ridge = "harpy", lair = "dragonkin_drakeling", street = "dire_wolf" }
	local wanted = {}
	for _, a in argv do
		if a ~= "dungeon" and a ~= "--" then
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
				if host and host:IsA("BasePart") and p.Enabled and p.Brightness > 0.01 and not (skip and skip(host)) then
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
		local rank = if BOSS[theme] and BossScenes.bosses[BOSS[theme]] then BossScenes.bosses[BOSS[theme]].rank else 4
		local layout = DB.build({ theme = theme, rank = rank, seed = 7, origin = V3.new(0, 0, 0), parent = world, stages = stages })
		-- who's in it: a Hunter at the entry, a few of its monsters in the first room, the boss
		local actors = I.new("Model")
		actors.Name = "Actors"
		actors.Parent = world
		local function stand(a, pos, yaw)
			a.model.Parent = actors
			a:put(pos, yaw)
			for step = 1, 20 do
				a:update(1 / 30, step / 30)
			end
		end
		local e = layout.entry.Position
		stand(Actors.hunter({ key = "me", name = "You", class = "fighter", rank = rank }), V3.new(e.X - 3, e.Y - 3, e.Z - 14), 0)
		local first = layout.rooms[1]
		for k = 1, math.min(5, #first.spawns) do
			local ok, m = pcall(Actors.monster, PACK[theme] or "goblin", {})
			if ok and m then
				stand(m, first.spawns[k * 2], math.pi)
			end
		end
		local last = layout.rooms[#layout.rooms]
		local scene = BossScenes.bosses[BOSS[theme] or ""]
		if last.bossSpot and scene then
			local ok, m = pcall(Actors.monster, scene.kind, { tall = scene.tall, hover = scene.hover })
			if ok and m then
				stand(m, last.bossSpot, math.pi)
			end
			stand(Actors.hunter({ key = "ally", name = "Ally", class = "mage", rank = rank }), last.bossSpot + V3.new(9, 0, 34), 0)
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
		local zNear = first.center.Z + first.size.Y / 2
		local zFar = last.center.Z - last.size.Y / 2
		local mid = V3.new(0, 0, (zNear + zFar) / 2)
		local length = zNear - zFar + 30
		local high = length / 2 / math.tan(math.rad(25)) / (1500 / 560) * 1.02
		local widest = 0
		for _, room in layout.rooms do
			widest = math.max(widest, room.size.X)
		end
		high = math.max(high, (widest + 30) / 2 / math.tan(math.rad(25)))
		local topCf = CF.fromMatrix(mid + V3.new(0, high, 0), V3.new(0, 0, -1), V3.new(-1, 0, 0), V3.new(0, 1, 0))
		local views = {
			{ id = "top", cam = { cf = { topCf:GetComponents() }, fov = 50 }, size = { 1500, 560 }, top = true },
			{ id = "entry", cam = entryView(first, 5), size = { 960, 540 } },
		}
		if #layout.rooms >= 3 then
			table.insert(views, { id = "hall", cam = entryView(layout.rooms[2], -6), size = { 960, 540 } })
		end
		if last.bossSpot then
			local z = last.center.Z + last.size.Y / 2
			table.insert(views, { id = "boss", cam = cam(V3.new(7, last.floorY + 6, z - 8), last.bossSpot + V3.new(0, (scene and scene.tall or 14) * 0.55, 0)), size = { 960, 540 } })
		elseif street then
			table.insert(views, { id = "boss", cam = cam(V3.new(-8, 6, last.center.Z + 10), V3.new(0, 12, last.center.Z - last.size.Y / 2)), size = { 960, 540 } })
		end
		for _, v in views do
			local parts, lights = dumpParts(world, if v.top then function(p)
				local sky = p:FindFirstAncestor("Sky") ~= nil
				local low = p.CFrame.Position.Y - p.Size.Y / 2
				return sky or p:GetAttribute("Roof") == true or (low > 19 and p.Name ~= "Wall" and p.Size.Y < 30)
			end else nil)
			table.insert(scenes, { id = theme .. "_" .. v.id, theme = theme, view = v.id, title = string.format("%s: %s (%d parts, %d lights)", theme, v.id, layout.parts, layout.lights), cam = v.cam, size = v.size, parts = parts, lights = lights, count = layout.parts })
		end
		print(string.format("  %-10s %3d parts %2d lights  rooms: %s", theme, layout.parts, layout.lights, (function()
			local names = {}
			for _, room in layout.rooms do
				table.insert(names, string.format("%s %dx%d", room.name, room.size.X, room.size.Y))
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

-- `-- raid [ids]`: BitLeveling's raid scenes as the game stages them (UI/RaidChambers builds the
-- place, UI/RaidActors the party and the monsters, UI/RaidStage solves the camera), every part in
-- stage space with the lights and the two cameras (PC, phone) -> out/raid.json. preview.py's
-- `raid` mode renders them. ids: boss ids, "halls:<theme>", "break", "small:<theme>", "duel".
if table.find(require("@lune/process").args, "raid") then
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
	local client = Loader.preload(Loader.node("src/client", "Client", nil))
	local Chambers = Loader.require(client.UI.RaidChambers)
	local Actors = Loader.require(client.UI.RaidActors)
	local Stage = Loader.require(client.UI.RaidStage)
	local BossScenes = Loader.require(shared.Games.BitLeveling.BossScenes)
	local Bosses = Loader.require(shared.Games.BitLeveling.Bosses)
	Actors.offline = true
	local V3, CF, C3 = roblox.Vector3, roblox.CFrame, roblox.Color3

	local wanted = {}
	for i, a in argv do
		if a ~= "raid" and a ~= "--" then
			for id in string.gmatch(a, "[^,%s]+") do
				table.insert(wanted, id)
			end
		end
		local _ = i
	end
	if #wanted == 0 then
		for id in BossScenes.bosses do
			table.insert(wanted, id)
		end
		table.sort(wanted, function(a, b)
			local x, y = BossScenes.bosses[a], BossScenes.bosses[b]
			if x.rank ~= y.rank then
				return x.rank < y.rank
			end
			return a < b
		end)
		for _, id in { "halls:cavern", "halls:crypt", "halls:fort", "halls:hive", "halls:ice", "halls:forge", "break", "small:alley", "small:grove", "duel" } do
			table.insert(wanted, id)
		end
	end

	local PARTY = {
		{ key = "me", name = "You", class = "fighter", rank = 3, me = true },
		{ key = "ally:1", name = "Han", class = "tanker", rank = 4 },
		{ key = "ally:2", name = "Seo", class = "healer", rank = 3 },
		{ key = "ally:3", name = "Bae", class = "mage", rank = 3 },
	}
	local function dumpParts(out, lights, root)
		for _, p in root:GetDescendants() do
			local sm = if p:IsA("BasePart") then p:FindFirstChildOfClass("SpecialMesh") else nil
			if p:IsA("BasePart") and p.Transparency < 0.97 and p.Name ~= "HumanoidRootPart" and not (sm and sm.Scale.Magnitude < 0.02) then
				local c = { p.CFrame:GetComponents() }
				table.insert(out, {
					name = p.Name,
					mesh = if sm then sm.MeshType.Name else nil,
					size = { p.Size.X, p.Size.Y, p.Size.Z },
					cf = c,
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
	end
	local function camOf(L, shot, o)
		local cf, fov = Stage.camera(L, shot, o)
		return { cf = { cf:GetComponents() }, fov = fov }
	end

	local scenes = {}
	for _, id in wanted do
		local head, tail = string.match(id, "^(%a+):(.+)$")
		local boss = Bosses[id]
		local scene = BossScenes.bosses[id]
		local world = I.new("Model")
		local parts, lights = {}, {}
		local entry: any = { id = (string.gsub(id, ":", "_")), parts = parts, lights = lights }
		local chamber, enemies, partyN = nil, {}, 4
		local shot = "behind"
		if scene then
			local a = Actors.monster(scene.kind, { scale = scene.scale, tall = scene.tall, hover = scene.hover })
			local rgbv = BossScenes.lightOf(scene)
			chamber = Chambers.build(world, CF.new(), scene.theme, { kind = "boss", height = a.height + (scene.hover or 0), deep = a.deep, dais = scene.dais, light = C3.fromRGB(rgbv[1], rgbv[2], rgbv[3]), red = scene.red, seed = id, variant = scene.variant })
			local L = chamber.layout
			a.model.Parent = world
			a:put(V3.new(0, L.daisY, L.bossZ), math.pi)
			a.spos = V3.new(0, L.daisY, L.bossZ)
			table.insert(enemies, a)
			entry.title = string.format("%s  (%s, %.1f studs, %s%s, %s-rank%s)", (boss and boss.name) or id, scene.kind, a.height, scene.theme, if scene.variant then "/" .. scene.variant else "", BossScenes.RANK_LETTERS[scene.rank] or "?", if scene.red then ", Red Gate" else "")
		elseif head == "halls" or id == "break" then
			local theme = if id == "break" then "street" else tail
			local rank = if id == "break" then 4 else 3
			local kindsBy = { cavern = "goblin", crypt = "skeleton", fort = "hobgoblin", hive = "ant_soldier", ice = "ice_bear", forge = "dwarf_axeguard", street = "dire_wolf" }
			local kind = kindsBy[theme] or "goblin"
			local rgbv = BossScenes.RANK_LIGHT[rank]
			chamber = Chambers.build(world, CF.new(), theme, { kind = "halls", light = C3.fromRGB(rgbv[1], rgbv[2], rgbv[3]), seed = id })
			local L = chamber.layout
			local made = {}
			for i = 1, 5 do
				local ok, a = pcall(Actors.monster, kind, { scale = if i == 1 then 1.12 else 1 })
				if ok and a then
					table.insert(made, a)
				else
					print("  (no monster " .. kind .. ": " .. tostring(a) .. ")")
				end
			end
			local radius, height = 0, 0
			for _, a in made do
				radius, height = math.max(radius, a.wide or a.radius), math.max(height, a.height)
			end
			local marks = Stage.packMarks(L, #made, radius, height, false)
			for i, a in made do
				a.model.Parent = world
				a:put(marks[i], math.pi)
				a.spos = marks[i]
				table.insert(enemies, a)
			end
			if id == "break" then
				shot = "gate"
			end
			entry.title = string.format("%s: a pack of %s", id, kind)
		elseif head == "small" or id == "duel" then
			local theme = if id == "duel" then "dojo" else tail
			chamber = Chambers.build(world, CF.new(), theme, { kind = "small", light = C3.fromRGB(92, 164, 255), seed = id })
			local L = chamber.layout
			partyN = 1
			local a
			if id == "duel" then
				a = Actors.hunter({ key = "foe", name = "Rival", class = "assassin", rank = 4, seed = "rival" })
				shot = "duel"
			else
				a = Actors.monster(if theme == "grove" then "dire_wolf" else "goblin", { scale = 1 })
				shot = "skirmish"
			end
			a.model.Parent = world
			a:put(V3.new(0, 0, L.bossZ), math.pi)
			a.spos = V3.new(0, 0, L.bossZ)
			table.insert(enemies, a)
			entry.title = id
		else
			print("  (unknown scene " .. id .. ")")
			continue
		end
		local L = chamber.layout
		local party = {}
		for _, narrow in { false, true } do
			-- (the party's marks differ on a phone: the PC staging is the one that's built; the phone
			-- camera is solved against its own marks, which are within a stud or two)
			local marks = Stage.marks(L, partyN, narrow)
			if not narrow then
				for i = 1, partyN do
					local a = Actors.hunter(PARTY[i])
					a.model.Parent = world
					a:put(marks[i], 0)
					a.spos = marks[i]
					table.insert(party, a)
				end
			end
			local sum, top = V3.new(0, 0, 0), 0
			for _, a in enemies do
				sum += a.spos
				top = math.max(top, a.height + (a.hover or 0))
			end
			local box = { pos = sum / #enemies, height = top, lift = 0 }
			local o = { aspect = if narrow then 390 / 844 else 1.6, narrow = narrow, feet = marks[1], enemy = box, actor = { pos = marks[1], height = 5.4 }, pack = head == "halls" }
			entry[if narrow then "phone" else "pc"] = camOf(L, shot, o)
		end
		for step = 1, 40 do
			for _, a in party do
				a:update(1 / 30, step / 30)
			end
			for _, a in enemies do
				a:update(1 / 30, step / 30)
			end
		end
		chamber:step(1 / 30, 1.3)
		dumpParts(parts, lights, world)
		entry.mood = chamber.mood
		entry.theme, entry.kind = chamber.theme, chamber.kind
		entry.count = #parts
		table.insert(scenes, entry)
		print(string.format("  %-22s %4d parts %3d lights  %s", entry.id, #parts, #lights, entry.title or ""))
		world:Destroy()
	end
	if not fs.isDir("tools/blender/out") then
		fs.writeDir("tools/blender/out")
	end
	fs.writeFile("tools/blender/out/raid.json", serde.encode("json", { scenes = scenes }, false))
	print(string.format("wrote tools/blender/out/raid.json: %d scenes", #scenes))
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

local layout = { monsters = {}, weapons = {}, rigs = {}, roles = MeshLibrary.ROLES }
for r = 1, 6 do
	for _, kind in Monsters.KINDS[r] do
		local model = Monsters.build(kind)
		local d = Monsters.DEFS[kind]
		table.insert(layout.monsters, { kind = kind, name = d.name, rank = r, gait = d.gait, parts = partsOf(model, model.PrimaryPart.CFrame, d.gait) })
	end
end
for _, w in Weapons.list do
	local rig = R6Rig.build({}, { weapon = { base = w.id, stars = 1 } })
	local arm = rig:FindFirstChild("Right Arm")
	table.insert(layout.weapons, { base = w.id, name = w.name, family = w.family, grade = w.grade, parts = partsOf(rig, arm.CFrame, nil, function(p)
		return string.sub(p.Name, 1, 6) == "Weapon"
	end) })
end
-- the face, drawn on the FacePlate's SurfaceGuis (R6Rig): every Frame as a rectangle in the
-- canvas (0..1 from the top left), its turn, colour, opacity and corner radius, so the Blender
-- previews can paint it where the game draws it
local function faceOf(model, origin)
	local plate = model:FindFirstChild("FacePlate")
	if not plate then
		return nil
	end
	local rects = {}
	local canvas = { 200, 180 }
	local function walk(parent, px, py, pw, ph, glow)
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
					alpha = 1 - f.BackgroundTransparency, radius = radius,
				})
				walk(f, x, y, w, h, glow)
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
	return { cf = { rel:GetComponents() }, size = { plate.Size.X, plate.Size.Y, plate.Size.Z }, canvas = canvas, rects = rects }
end

-- a rig's parts as the game shows them: the visible ones, and the kit-only ones (R6Rig's
-- KitOnly parts: invisible as parts, drawn only by the kit's mesh: the fists, the hips)
local function rigParts(rig)
	return partsOf(rig, rig.PrimaryPart.CFrame, nil, function(part)
		return part.Transparency < 0.99 or part:GetAttribute("KitOnly") == true
	end)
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
