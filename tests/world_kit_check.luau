--[[
	THE WORLD KIT (Hunter/WorldKit, tools/blender/world.py): the meshes laid over the city, the
	dungeons and the sparring hall, on @lune/roblox instances.
		lune run tests/world_kit_check
	  1. every WorldRole a builder sets (server/HunterLive Map, DungeonBuilder for every place,
	     Arena.build) is a role WorldKit lists, and every listed role is one the kit makes
	     (Hunter/WorldKitMeshes, written by world.py: the same as tools/blender/out/world.json);
	     every piece's look is one WorldKit knows; MeshAssets has a world id (0 until uploaded)
	  2. with no kit nothing changes: no instance added, no part's look or collision touched
	  3. with a stand-in kit (a MeshPart per mesh name), dress lays every piece on every tagged
	     part, as the part's child, sized by its box; the part goes unseen (unless its role keeps
	     it) and keeps its collision; the meshes collide with nothing; the parts a mesh draws
	     (WorldCover: a car's cabin, a lamp's arm, a brazier's bowl, an arch's jambs) are hidden;
	     a dungeon door's meshes go with it; dressing again adds nothing
	  4. a kit that arrives later (and in pieces) dresses every watched place when it comes
	Exit code 1 on any failure.
]]

local roblox = require("@lune/roblox")
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Loader = require("./loader")
local I = roblox.Instance
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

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

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local workspace = I.new("Folder")
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		elseif name == "Workspace" then
			return workspace
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local WorldKit = Loader.require(shared.Hunter.WorldKit)
local MeshAssets = Loader.require(shared.Hunter.MeshAssets)
local Map = Loader.require(server.HunterLive.Map)
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Arena = Loader.require(server.HunterLive.Arena)

local failures = 0
local function check(ok: any, msg: string, detail: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail and detail ~= "" then ": " .. detail else ""))
	if not ok then
		failures += 1
	end
end
local function list(t: { string }, n: number?): string
	local out = {}
	for i, v in t do
		if i > (n or 8) then
			table.insert(out, string.format("(+%d more)", #t - (n or 8)))
			break
		end
		table.insert(out, tostring(v))
	end
	return table.concat(out, ", ")
end

-- (in Roblox, setting Position moves the CFrame; @lune/roblox keeps them apart: put the parts
-- the city placed by Position where Roblox would)
local function settle(root: Instance)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			local cf = d.CFrame
			local ok, pos = pcall(function()
				return d.Position
			end)
			if ok and pos.Magnitude > 1e-6 and cf.Position.Magnitude < 1e-6 then
				d.CFrame = CFrame.new(pos) * (cf - cf.Position)
			end
		end
	end
end

-- ── the places ──────────────────────────────────────────────────────────────
local BOSS = { cavern = "goblin_chief", mine = "kobold_tunnel_boss", nest = "brood_mother", fort = "orc_warlord", crypt = "bone_captain", ruin = "naga_matriarch", grove = "elf_huntmaster", ice = "frost_bear", forge = "forge_lord", hive = "hive_matron", throne = "demon_noble", snowfield = "frost_jarl", ridge = "wyvern_queen", lair = "dragonkin_tyrant" }
local places: { { name: string, model: Instance, layout: any? } } = {}
local root = I.new("Folder")
local city = Map.build(root)
settle(city)
table.insert(places, { name = "the city", model = city })
for _, theme in DB.themes do
	local stages = if theme == "street" then { { kind = "break" } } else { { kind = "halls" }, { kind = "halls" }, { kind = "boss", boss = BOSS[theme] } }
	local layout = DB.build({ theme = theme, rank = 3, seed = 11, origin = Vector3.new(0, -900, 0), parent = I.new("Folder"), stages = stages })
	table.insert(places, { name = theme, model = layout.model, layout = layout })
	-- (and the same place as a break's one room)
	local brk = DB.build({ theme = theme, rank = 2, seed = 4, origin = Vector3.new(0, -900, 0), parent = I.new("Folder"), stages = { { kind = "break" } } })
	table.insert(places, { name = theme .. " (break)", model = brk.model, layout = brk })
end
local hall = Arena.build(Vector3.new(0, -1600, 0), false)
table.insert(places, { name = "the sparring hall", model = hall })
local bloodHall = Arena.build(Vector3.new(400, -1600, 0), true)
table.insert(places, { name = "the blood duel's hall", model = bloodHall })

-- ── 1. roles ────────────────────────────────────────────────────────────────
print("roles")
local listed = {}
for _, r in WorldKit.ROLES do
	listed[r] = true
end
local data = WorldKit.DATA and WorldKit.DATA.roles or {}
local set, unknown, count = {}, {}, 0
for _, place in places do
	for _, d in place.model:GetDescendants() do
		local r = d:GetAttribute("WorldRole")
		if type(r) == "string" then
			count += 1
			if not set[r] then
				set[r] = true
				if not listed[r] then
					table.insert(unknown, r .. " (" .. place.name .. ")")
				end
			end
		end
	end
end
local used = 0
for _ in set do
	used += 1
end
check(#unknown == 0, string.format("every WorldRole the builders set is one WorldKit lists (%d roles on %d parts)", used, count), list(unknown))
local unmade, badEntry = {}, {}
local function entryOk(name: string): boolean
	local e = data[name]
	if type(e) ~= "table" then
		return false
	end
	if e.list then
		for _, item in e.list do
			local target = if type(item) == "table" then item[2] else item
			local t = data[target]
			if type(t) ~= "table" or type(t.p) ~= "table" or #t.p == 0 then
				return false
			end
		end
		return #e.list > 0 and (e.by == "hash" or e.by == "x" or e.by == "y" or e.by == "z")
	end
	return type(e.p) == "table" and #e.p > 0
end
for _, r in WorldKit.ROLES do
	if not data[r] then
		table.insert(unmade, r)
	elseif not entryOk(r) then
		table.insert(badEntry, r)
	end
end
check(#unmade == 0, string.format("every role WorldKit lists is one the world kit makes (%d listed)", #WorldKit.ROLES), list(unmade))
check(#badEntry == 0, "every role's entry is whole (pieces, or variants that lead to pieces)", list(badEntry))
local badPiece, meshNames, nMeshes = {}, {}, 0
for name, e in data do
	for _, piece in e.p or {} do
		local ok = type(piece[1]) == "string" and WorldKit.LOOKS[piece[2]] ~= nil
		for k = 3, 8 do
			ok = ok and type(piece[k]) == "number"
		end
		ok = ok and piece[6] > 0 and piece[7] > 0 and piece[8] > 0
		if not ok then
			table.insert(badPiece, name .. ":" .. tostring(piece[1]) .. "/" .. tostring(piece[2]))
		end
		if not meshNames[piece[1]] then
			meshNames[piece[1]] = true
			nMeshes += 1
		end
	end
end
check(#badPiece == 0, string.format("every piece names a mesh, a look WorldKit knows and a box (%d meshes)", nMeshes), list(badPiece))
check(MeshAssets.world == 0 or (type(MeshAssets.world) == "number" and MeshAssets.world > 0), "MeshAssets has the world kit's id (0 until it's uploaded)")
-- (the generated table and tools/blender/out/world.json come from the same run of world.py)
local jsonPath = "tools/blender/out/world.json"
if fs.isFile(jsonPath) then
	local stats = serde.decode("json", fs.readFile(jsonPath))
	local differ, maxTris, total = {}, 0, 0
	for name, e in data do
		local s = stats.roles[name]
		if not s then
			table.insert(differ, name .. " (not in world.json)")
		elseif e.p then
			local same = s.pieces and #s.pieces == #e.p
			for i, piece in e.p do
				local sp = same and s.pieces[i]
				same = same and sp and sp[1] == piece[1] and sp[2] == piece[2] and math.abs(sp[3][1] - piece[3]) < 1e-3 and math.abs(sp[4][2] - piece[7]) < 1e-3
			end
			if not same then
				table.insert(differ, name)
			end
		end
	end
	for _, m in stats.meshes do
		maxTris = math.max(maxTris, m.tris)
		total += m.tris
	end
	check(#differ == 0, "Hunter/WorldKitMeshes matches tools/blender/out/world.json", list(differ))
	check(maxTris <= 20000, string.format("every mesh is under Roblox's 20,000 triangles (largest %d, %d in all)", maxTris, total))
else
	print("  (no tools/blender/out/world.json: run tools/blender/world.py to compare)")
end

-- ── 2. no kit: nothing changes ───────────────────────────────────────────────
print("without a kit")
local function fingerprint(model: Instance): (string, number)
	local out, n = {}, 0
	for _, d in model:GetDescendants() do
		n += 1
		if d:IsA("BasePart") then
			table.insert(out, string.format("%s %.3f %s %s %s %s", d.Name, d.Transparency, tostring(d.CanCollide), tostring(d.CanQuery), tostring(d.CanTouch), tostring(d.CastShadow)))
		end
	end
	return table.concat(out, "|"), n
end
check(not WorldKit.ready(), "no kit in the place: WorldKit isn't ready")
do
	local changed = {}
	for _, place in places do
		local before, n0 = fingerprint(place.model)
		local laid = WorldKit.dress(place.model)
		WorldKit.watch(place.model)
		local after, n1 = fingerprint(place.model)
		if laid ~= 0 or before ~= after or n0 ~= n1 then
			table.insert(changed, place.name)
		end
	end
	check(#changed == 0, "with no kit, dressing (and watching) changes nothing in any place", list(changed))
end

-- ── 3. a stand-in kit ────────────────────────────────────────────────────────
print("with a stand-in kit")
local function standIn(only: ((string) -> boolean)?): Instance
	local kit = I.new("Folder")
	kit.Name = WorldKit.KIT_NAME
	for name in meshNames do
		if not only or only(name) then
			local m = I.new("MeshPart")
			m.Name = name
			m.Size = Vector3.new(1, 1, 1)
			m.Anchored = true
			m.Parent = kit
		end
	end
	return kit
end
-- the places as they stood before (each part's collision), to compare (by an id on the part:
-- @lune/roblox hands back a fresh reference to an Instance each time)
local collisions = {}
local nextId = 0
for _, place in places do
	for _, d in place.model:GetDescendants() do
		if d:IsA("BasePart") then
			nextId += 1
			d:SetAttribute("TestId", nextId)
			collisions[nextId] = { d.CanCollide, d.CanQuery, d.CanTouch, d.Transparency }
		end
	end
end
-- (the first half of the places: dressed straight away; the rest wait to see the kit arrive)
local now, later = {}, {}
for i, place in places do
	table.insert(if i % 2 == 1 then now else later, place)
end
WorldKit.setKit(standIn())
check(WorldKit.ready(), "a stand-in kit: WorldKit is ready")
local missing, notHidden, collided, meshBad, coverMissed, keptWrong = {}, {}, {}, {}, {}, {}
local laidTotal = 0
local function inspect(place: any)
	local model = place.model
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not d:IsA("MeshPart") then
			local role = d:GetAttribute("WorldRole")
			local pieces = if type(role) == "string" then WorldKit.pieces(d) else nil
			local was = collisions[d:GetAttribute("TestId") or 0]
			if was and (d.CanCollide ~= was[1] or d.CanQuery ~= was[2] or d.CanTouch ~= was[3]) then
				table.insert(collided, place.name .. ": " .. d.Name)
			end
			if pieces then
				local _, size = WorldKit.frameOf(d)
				for i, piece in pieces do
					local m = d:FindFirstChild(piece.mesh)
					-- (a window behind a shop's name has no balcony or sill)
					if d:GetAttribute("WorldBare") == true and string.sub(piece.mesh, -6) == "__trim" then
						if m then
							table.insert(missing, place.name .. ": " .. d.Name .. " " .. piece.mesh .. " over a shop's name")
						end
					elseif not (m and m:IsA("MeshPart")) then
						table.insert(missing, place.name .. ": " .. d.Name .. " " .. piece.mesh)
					else
						-- (each piece is a hair larger than the one before it, so that no two faces lie in one plane)
						local function grown(s: number): number
							return s + math.min(0.05 * (i - 1), s * 0.05)
						end
						local want = Vector3.new(grown(size.X * piece.s.X), grown(size.Y * piece.s.Y), grown(size.Z * piece.s.Z))
						if m.CanCollide or m.CanQuery or m.CanTouch or not m.Anchored or (m.Size - Vector3.new(math.max(0.01, want.X), math.max(0.01, want.Y), math.max(0.01, want.Z))).Magnitude > 1e-3 then
							table.insert(meshBad, place.name .. ": " .. piece.mesh)
						end
					end
				end
				local entry = WorldKit.DATA.roles[role]
				local keep = entry and entry.keep
				if keep then
					if was and math.abs(d.Transparency - was[4]) > 1e-6 then
						table.insert(keptWrong, place.name .. ": " .. d.Name)
					end
				elseif d.Transparency < 1 then
					table.insert(notHidden, place.name .. ": " .. d.Name)
				end
			end
		end
	end
end
for _, place in now do
	laidTotal += WorldKit.dress(place.model)
	inspect(place)
end
check(laidTotal > 0 and #missing == 0, string.format("dress lays every piece on every tagged part (%d meshes on %d places)", laidTotal, #now), list(missing))
check(#meshBad == 0, "each mesh is anchored, collides with nothing, and is sized by its box in the part's size", list(meshBad))
check(#notHidden == 0, "each dressed part goes unseen (its meshes draw it)", list(notHidden))
check(#keptWrong == 0, "a role that keeps its part (a sign's plate) leaves it as it was", list(keptWrong))
check(#collided == 0, "every part keeps its collision (CanCollide, CanQuery, CanTouch)", list(collided))
-- the parts the meshes draw are hidden: the city's cars and lamps, a brazier's bowl, an arch's jambs
do
	local function covered(model: Instance)
		local seen, hidden = 0, 0
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("WorldCover") == true then
				seen += 1
				if d.Transparency >= 1 then
					hidden += 1
				else
					table.insert(coverMissed, d.Name .. " in " .. (d.Parent and d.Parent.Name or "?"))
				end
			end
		end
		return seen, hidden
	end
	local seen, hidden = 0, 0
	for _, place in now do
		local s, h = covered(place.model)
		seen, hidden = seen + s, hidden + h
	end
	check(seen > 0 and hidden == seen, string.format("every WorldCover part is hidden by the mesh around it (%d of %d)", hidden, seen), list(coverMissed))
end
-- dressing again adds nothing
do
	local again = 0
	for _, place in now do
		again += WorldKit.dress(place.model)
	end
	check(again == 0, "dressing a place again adds nothing", tostring(again))
end
-- a dungeon's door takes its meshes with it
do
	local ok, why = true, ""
	for _, place in now do
		local layout = place.layout
		if layout then
			for _, room in layout.rooms do
				local door = room.door
				if door then
					local meshes = {}
					for _, d in door:GetDescendants() do
						if d:IsA("MeshPart") then
							table.insert(meshes, d)
						end
					end
					door:Destroy()
					for _, m in meshes do
						if m.Parent ~= nil and m:IsDescendantOf(place.model) then
							ok, why = false, place.name
						end
					end
				end
			end
		end
	end
	check(ok, "a dungeon's door, destroyed, takes its meshes with it", why)
end

-- ── 4. a kit that comes later, and in pieces ─────────────────────────────────
print("a kit that arrives later")
WorldKit.setKit(nil)
do
	-- (the rest of the places were watched with no kit: still untouched)
	local untouched = true
	for _, place in later do
		for _, d in place.model:GetDescendants() do
			if d:IsA("MeshPart") and d:GetAttribute("WorldPiece") then
				untouched = false
			end
		end
	end
	check(untouched, "places built before the kit came are still parts")
	-- the main meshes first, the rest later (Studio may put them in one by one)
	local kit = standIn(function(name)
		return string.find(name, "__", 1, true) == nil
	end)
	WorldKit.setKit(kit)
	WorldKit.refresh()
	local mains, extras = 0, 0
	for _, place in later do
		for _, d in place.model:GetDescendants() do
			if d:IsA("MeshPart") and d:GetAttribute("WorldPiece") then
				if string.find(d.Name, "__", 1, true) then
					extras += 1
				else
					mains += 1
				end
			end
		end
	end
	check(mains > 0 and extras == 0, string.format("when the kit arrives, every watched place is dressed with what it has (%d meshes)", mains))
	local full = standIn(function(name)
		return string.find(name, "__", 1, true) ~= nil
	end)
	for _, m in full:GetChildren() do
		m.Parent = kit
	end
	WorldKit.refresh()
	missing = {}
	for _, place in later do
		inspect(place)
	end
	check(#missing == 0, "when the rest of it comes, the rest of the pieces are laid", list(missing))
	local dupes = 0
	for _, place in later do
		for _, d in place.model:GetDescendants() do
			if d:IsA("BasePart") and not d:IsA("MeshPart") then
				local names = {}
				for _, c in d:GetChildren() do
					if c:IsA("MeshPart") then
						if names[c.Name] then
							dupes += 1
						end
						names[c.Name] = true
					end
				end
			end
		end
	end
	check(dupes == 0, "and no piece is laid twice", tostring(dupes))
end
WorldKit.setKit(nil)

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nThe world kit dresses the city, every dungeon and the sparring hall, and nothing without it.")
