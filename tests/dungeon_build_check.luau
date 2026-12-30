--[[
	THE DUNGEONS THE SERVER BUILDS (server/HunterLive/DungeonBuilder.luau), on @lune/roblox
	instances: every class and property is checked against Roblox's real API, without Studio.
		lune run tests/dungeon_build_check [theme]
		lune run tests/dungeon_build_check 2/6      a sixth of the themes (all of them take more than 25 minutes);
		                                            what is about all of them at once is looked at in part 1
	For every theme, at ranks 1, 3 and 6, with one, two and three stages (and a break's street):
	  1. the interface the dungeon's rules are written against holds exactly: the model under the
	     parent, entry (CFrame), exit (Vector3), one room per stage in order with index, kind,
	     center, size (Vector2), floorY, 10+ spawns, a bossSpot in boss rooms only, a door (a
	     BasePart) on every room but the last, a name; parts counted right; children named by room
	  2. rooms are the sizes asked for, in a chain, never overlapping; the entry and the exit are
	     inside the first
	  3. every room is one flat floor, open but for its terrain: nothing solid stands in it but along
	     its walls or as terrain (pillars, cover, a ledge and its ramps, piers: marked Terrain,
	     listed for monsters to steer round, never across the way through), nothing hangs low
	     over it but what a pillar carries; spawns and the boss's spot are on the floor, inside
	     their room, 6 studs or more from anything solid, and spread out
	  4. the way between two rooms is 16 wide and 14 high or more, clear but for its door, and the
	     door spans it
	  5. the walls enclose: rays out from each room's middle at three heights hit something solid
	     every way; the roof is 34 studs up or more
	  6. it is lit by its own lights: every room has lamps, and no spawn is far from one; the
	     Lighting service is never touched
	  7. the part budget (DungeonBuilder.budget: a room's by its kind and rank), everything
	     anchored, decoration untouchable
	  8. the same spec builds the same dungeon; another seed, another; halls in a row differ
	And the walked raids (DungeonBuilder.plan) at ranks 2, 4 and 6 in every theme, every shape
	and event among them. And: the themes are a dozen or more, no two with the same floor and
	walls; themeFor answers for every boss, every monster family and every kind of Gate with a
	theme that exists.
	Exit code 1 on any failure.
]]

local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local Vector3, Vector2, CFrame = roblox.Vector3, roblox.Vector2, roblox.CFrame

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local lightingTouched = false
local lighting = setmetatable({}, { __newindex = function()
	lightingTouched = true
end, __index = function(_, k)
	if k ~= "IsA" and k ~= "FindFirstChild" then
		lightingTouched = true
	end
	return nil
end })
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = Vector2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		elseif name == "Lighting" then
			return lighting
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
-- (this check walks the straight chain of rooms; the owner's game picks branching, descending,
-- climbing and maze layouts most of the time, and dungeon_types_check walks those)
DB.layoutFor = function(info: any, rank: number): string
	return if type(info.layout) == "string" and not (info.layout == "rush" and rank < 5) then info.layout else "linear"
end
local BossScenes = Loader.require(shared.Games.BitLeveling.BossScenes)
local Bosses = Loader.require(shared.Games.BitLeveling.Bosses)
local Monsters = Loader.require(shared.Hunter.Monsters)
local NeonRule = Loader.require(shared.Hunter.NeonRule)

local PART, OF = string.match(process.args[1] or "", "^(%d+)/(%d+)$")
local part, of = tonumber(PART) or 1, tonumber(OF) or 1
local ONLY = if PART then nil else process.args[1]
local failures = 0
local function check(ok: any, msg: string, detail: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail and detail ~= "" then ": " .. detail else ""))
	if not ok then
		failures += 1
	end
end
-- many small checks under one line: each kind of failure once, the first of it, and how many there were
local function tally(title: string)
	local bad, kinds, n = {}, {}, 0
	return function(ok: any, what: string)
		n += 1
		if not ok then
			local kind = string.gsub(string.gsub(what, "^room %d+: ", ""), "%-?%d+%.?%d*", "#")
			if kinds[kind] then
				kinds[kind].n += 1
			else
				kinds[kind] = { what = what, n = 1 }
				table.insert(bad, kinds[kind])
			end
		end
	end, function()
		local words = {}
		for k, b in bad do
			if k <= 9 then
				table.insert(words, b.what .. (if b.n > 1 then string.format(" (x%d)", b.n) else ""))
			end
		end
		check(#bad == 0, string.format("%s (%d checks)", title, n), table.concat(words, "; ") .. (if #bad > 9 then string.format(" (+%d more)", #bad - 9) else ""))
	end
end

-- ── boxes ───────────────────────────────────────────────────────────────────
local function solids(model: Instance): { any }
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide then
			table.insert(out, { part = d, cf = d.CFrame, half = d.Size / 2, floor = d:GetAttribute("Floor") == true, roof = d:GetAttribute("Roof") == true, door = d:GetAttribute("Door") == true })
		end
	end
	return out
end
local function distToBox(box: any, p: Vector3): number
	local l = box.cf:PointToObjectSpace(p)
	local dx = math.max(math.abs(l.X) - box.half.X, 0)
	local dy = math.max(math.abs(l.Y) - box.half.Y, 0)
	local dz = math.max(math.abs(l.Z) - box.half.Z, 0)
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end
-- how far along a ray a box is (nil: it misses)
local function rayBox(box: any, origin: Vector3, dir: Vector3): number?
	local o = box.cf:PointToObjectSpace(origin)
	local d = box.cf:VectorToObjectSpace(dir)
	local tMin, tMax = 0, math.huge
	for _, axis in { "X", "Y", "Z" } do
		local oa, da, ha = (o :: any)[axis], (d :: any)[axis], (box.half :: any)[axis]
		if math.abs(da) < 1e-9 then
			if math.abs(oa) > ha then
				return nil
			end
		else
			local t1, t2 = (-ha - oa) / da, (ha - oa) / da
			if t1 > t2 then
				t1, t2 = t2, t1
			end
			tMin, tMax = math.max(tMin, t1), math.min(tMax, t2)
			if tMin > tMax then
				return nil
			end
		end
	end
	return tMin
end
local function cast(boxes: { any }, origin: Vector3, dir: Vector3): (number?, any)
	local best, hit = nil, nil
	for _, b in boxes do
		local t = rayBox(b, origin, dir)
		if t and (not best or t < best) then
			best, hit = t, b
		end
	end
	return best, hit
end
-- the corners, edge middles and middle of a box, in the world
local function samples(box: any): { Vector3 }
	local out = {}
	for x = -1, 1 do
		for y = -1, 1 do
			for z = -1, 1 do
				table.insert(out, box.cf * Vector3.new(x * box.half.X, y * box.half.Y, z * box.half.Z))
			end
		end
	end
	return out
end

local BOSS = { cavern = "goblin_chief", mine = "kobold_tunnel_boss", nest = "brood_mother", fort = "orc_warlord", crypt = "bone_captain", ruin = "naga_matriarch", grove = "elf_huntmaster", ice = "frost_bear", forge = "forge_lord", hive = "hive_matron", throne = "demon_noble", snowfield = "frost_jarl", ridge = "wyvern_queen", lair = "dragonkin_tyrant" }
local function stagesFor(theme: string, n: number): { any }
	local boss = BOSS[theme] or "orc_warlord"
	if n == 1 then
		return if theme == "street" then { { kind = "break" } } else { { kind = "boss", boss = boss } }
	elseif n == 2 then
		return { { kind = "halls" }, { kind = "boss", boss = boss } }
	end
	return { { kind = "halls" }, { kind = "halls" }, { kind = "boss", boss = boss } }
end

local OW, OH, BAND = DB.OPENING_WIDTH, DB.OPENING_HEIGHT, DB.BAND
local ORIGIN = Vector3.new(120, -900, 340)

-- everything about one built dungeon
local function examine(theme: string, rank: number, stages: { any }, label: string, seed: number?)
	local parent = I.new("Folder")
	local spec = { theme = theme, rank = rank, seed = seed or (100 + rank * 7 + #stages), origin = ORIGIN, parent = parent, stages = stages }
	local ok, layout = pcall(DB.build, spec)
	if not ok then
		check(false, label .. " builds", tostring(layout))
		return nil
	end
	local t, done = tally(label)
	local model = layout.model
	-- 1. the interface
	t(typeof(model) == "Instance" and model:IsA("Model") and model.Parent == parent, "model: a Model under spec.parent")
	t(typeof(layout.entry) == "CFrame", "entry: a CFrame")
	t(typeof(layout.exit) == "Vector3", "exit: a Vector3")
	t(type(layout.rooms) == "table" and #layout.rooms == #stages, "one room per stage")
	local count = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			count += 1
			t(d.Anchored, d.Name .. " is anchored")
			-- (Neon for small accents only: no big bright surface, Hunter/NeonRule)
			if d.Material == roblox.Enum.Material.Neon and not d:GetAttribute("NeonOK") and not NeonRule.ACCENT[d.Name] then
				local okShape, shape = pcall(function()
					return (d :: any).Shape
				end)
				t(not NeonRule.big(d.Size, d.Color, d.Transparency, if okShape then shape else nil), d.Name .. ": a big Neon surface")
			end
			if not d.CanCollide then
				t(not d.CanQuery and not d.CanTouch, d.Name .. ": decoration that can still be queried or touched")
			end
		end
	end
	t(layout.parts == count, string.format("parts says %s, there are %d", tostring(layout.parts), count))
	t(count <= DB.budget(stages, rank), string.format("%d parts for %d room(s) (budget %d)", count, #stages, DB.budget(stages, rank)))
	for _, c in model:GetChildren() do
		t(string.match(c.Name, "^Room%d+$") ~= nil or c.Name == "Sky", "a child named " .. c.Name)
	end
	local boxes = solids(model)
	-- (what stands in a room's open floor on purpose: its terrain)
	local terrain = {}
	for _, b in boxes do
		if b.part:GetAttribute("Terrain") == true then
			table.insert(terrain, b)
		end
	end
	local lights = {}
	for _, d in model:GetDescendants() do
		if d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
			table.insert(lights, { at = (d.Parent :: any).CFrame.Position, range = d.Range, brightness = d.Brightness })
			t(d.Range <= 60, "a light's range is 60 or less")
		end
	end
	-- (every part once: its box, its corners and edge middles, how low and high it reaches; each
	-- room's checks then keep to what stands near it, so a long Gate checks as fast as a short one)
	local everyPart = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Floor") ~= true and d:GetAttribute("Door") ~= true and not (d.Parent and d.Parent:IsA("BasePart")) then
			local box = { cf = d.CFrame, half = d.Size / 2 }
			local pts = samples(box)
			local lo, hi = math.huge, -math.huge
			for _, p in pts do
				lo, hi = math.min(lo, p.Y), math.max(hi, p.Y)
			end
			table.insert(everyPart, { d = d, box = box, pts = pts, lo = lo, hi = hi, at = d.CFrame.Position, reach = (d.Size / 2).Magnitude })
		end
	end
	local prev = nil
	for i, room in layout.rooms do
		local st = stages[i]
		local tag = string.format("room %d", i)
		t(room.index == i and room.kind == st.kind, tag .. ": index and kind")
		t(typeof(room.center) == "Vector3" and typeof(room.size) == "Vector2" and type(room.floorY) == "number", tag .. ": center, size, floorY")
		t(type(room.name) == "string" and #room.name > 2, tag .. ": a name")
		t(type(room.spawns) == "table" and #room.spawns >= 10, tag .. ": 10 or more spawns (" .. tostring(room.spawns and #room.spawns) .. ")")
		t((room.bossSpot ~= nil) == (st.kind == "boss") and (room.bossSpot == nil or typeof(room.bossSpot) == "Vector3"), tag .. ": a bossSpot in a boss room only")
		t((room.door ~= nil) == (i < #stages) and (room.door == nil or (typeof(room.door) == "Instance" and room.door:IsA("BasePart"))), tag .. ": a door on every room but the last")
		t(model:FindFirstChild("Room" .. i) ~= nil, tag .. ": its Model")
		if typeof(room.center) ~= "Vector3" or typeof(room.size) ~= "Vector2" then
			continue
		end
		local W, D, c, y0 = room.size.X, room.size.Y, room.center, room.floorY
		-- (what stands near this room: its own boxes, lights and parts)
		local function nearRoom(p: Vector3, reach: number, margin: number): boolean
			return math.abs(p.X - c.X) - reach <= W / 2 + margin and math.abs(p.Z - c.Z) - reach <= D / 2 + margin
		end
		local roomBoxes, roomLights, roomParts = {}, {}, {}
		for _, b in boxes do
			if nearRoom(b.cf.Position, b.half.Magnitude, 20) then
				table.insert(roomBoxes, b)
			end
		end
		for _, l in lights do
			if nearRoom(l.at, 0, 64) then
				table.insert(roomLights, l)
			end
		end
		for _, e in everyPart do
			if nearRoom(e.at, e.reach, 2) then
				table.insert(roomParts, e)
			end
		end
		-- 2. sizes and the chain
		local k = DB.SCALE[rank]
		if st.kind == "boss" then
			t(W >= 130 * DB.BOSS_SCALE[rank] - 1 and D >= 132 * DB.BOSS_SCALE[rank] - 1 and W <= 360 and D <= 360, string.format("%s: a boss room %dx%d", tag, W, D))
		elseif st.kind == "break" then
			t(W >= 76 and W <= 90 and D >= 150, string.format("%s: a street %dx%d", tag, W, D))
		elseif st.shape == nil then
			-- (no shape asked for: one hall wide, the next long, the rank's scale)
			t(W >= 86 * k - 1 and W <= (96 + 7) * k + 1 and D >= 104 * k - 1 and D <= (118 + 9) * k + 1, string.format("%s: halls %dx%d", tag, W, D))
		else
			t(W >= 44 and W <= 380 and D >= 100 and D <= 470, string.format("%s: halls (%s) %dx%d", tag, st.shape, W, D))
			t(room.shape == st.shape, string.format("%s: the shape asked for (%s, built %s)", tag, st.shape, tostring(room.shape)))
		end
		t(type(room.height) == "number" and room.height >= 34, tag .. ": walls 34 or more")
		t(math.abs(c.Y - y0) < 1e-3, tag .. ": its center is on its floor")
		if prev then
			t(c.Z + D / 2 < prev.center.Z - prev.size.Y / 2 - 3, tag .. ": comes after the room before it, clear of it")
			t(math.abs(c.X - prev.center.X) < 1e-3, tag .. ": in line with the room before it")
		end
		local function inside(p: Vector3, margin: number): boolean
			return math.abs(p.X - c.X) <= W / 2 - margin and math.abs(p.Z - c.Z) <= D / 2 - margin
		end
		if i == 1 then
			t(inside(layout.entry.Position, 6) and layout.entry.Position.Y > y0 and layout.entry.Position.Y < y0 + 6, "the entry is inside room 1, just over its floor")
			t(layout.entry.LookVector.Z < -0.9, "the entry looks into the room")
			t(inside(layout.exit, 2) and (layout.exit - layout.entry.Position).Magnitude < 40, "the exit is in room 1, by the entry")
			for _, s in room.spawns do
				t((s - layout.entry.Position).Magnitude >= 20, "no monster starts on top of the entry")
			end
		end
		-- 3. a flat open floor
		local floorTop = nil
		for _, b in boxes do
			if b.floor and math.abs(b.cf.Position.X - c.X) < 1 and math.abs(b.cf.Position.Z - c.Z) < 6 then
				floorTop = b.cf.Position.Y + b.half.Y
				t(room.pits ~= nil or b.half.X >= W / 2 and b.half.Z >= D / 2, tag .. ": the floor covers the room")
			end
		end
		-- (holes left in it on purpose, server/HunterLive/DungeonDrops: floor everywhere but in them, none near the way through)
		local function overPit(x: number, z: number, by: number): boolean
			for _, q in room.pits or {} do
				if x > q.x0 - by and x < q.x1 + by and z > q.z0 - by and z < q.z1 + by then
					return true
				end
			end
			return false
		end
		if room.pits then
			local bare = 0
			for x = -W / 2 + 3, W / 2 - 3, 6 do
				for z = -D / 2 + 3, D / 2 - 3, 6 do
					local at = Vector3.new(c.X + x, y0 - 0.2, c.Z + z)
					local held = overPit(at.X, at.Z, 0)
					for _, b in roomBoxes do
						if not held and b.floor and math.abs(b.cf.Position.Y + b.half.Y - y0) < 1e-3 and distToBox(b, at) < 0.05 then
							held, floorTop = true, y0
						end
					end
					bare += if held then 0 else 1
				end
			end
			t(bare == 0, string.format("%s: %d spots with no floor that aren't in a hole", tag, bare))
			-- (a hall of scales: its hole does lie across the way, with two bridges over it: measure_act1_check walks them)
			if (stages[i] or {}).drop ~= "scales" then
				t(not overPit(c.X, c.Z, 12) and not overPit(c.X, c.Z + D / 2 - 6, 12) and not overPit(c.X, c.Z - D / 2 + 6, 12), tag .. ": no hole near the way through")
			end
		end
		t(floorTop ~= nil and math.abs(floorTop - y0) < 1e-3, tag .. ": one floor, its top at floorY")
		local spots = table.clone(room.spawns)
		if room.bossSpot then
			table.insert(spots, room.bossSpot)
		end
		for k, s in spots do
			t(math.abs(s.Y - y0) < 1e-3 and inside(s, 18 - 1e-3), string.format("%s: spot %d on the floor, 18 studs or more from the walls", tag, k))
			t(not overPit(s.X, s.Z, 6), string.format("%s: spot %d is 6 studs or more from a hole", tag, k))
			for _, b in roomBoxes do
				if not b.floor and distToBox(b, s) < 6 then
					t(false, string.format("%s: spot %d is %.1f studs from %s", tag, k, distToBox(b, s), b.part.Name))
				end
			end
			for k2 = k + 1, #room.spawns do
				t((s - room.spawns[k2]).Magnitude >= 8, tag .. ": spawns spread out")
			end
		end
		-- (nothing solid in the open floor below 14 studs but its terrain; nothing at all hanging low
		-- over it but what its terrain carries)
		local inner = BAND + 1.5
		local function byTerrain(d: BasePart): boolean
			if d:GetAttribute("Terrain") == true then
				return true
			end
			-- (an S-rank hall's own moving stone: server/HunterLive/DungeonShift, held by dungeon_variety_check)
			if d.Name == "ShiftBlock" then
				return true
			end
			-- (the kerb, the lamps and the light round a hole: tests/dungeon_drop_check)
			if string.sub(d.Name, 1, 3) == "Pit" and overPit(d.CFrame.Position.X, d.CFrame.Position.Z, 4) then
				return true
			end
			if d.CanCollide then
				return false
			end
			-- (a mark lying on it reaches as far as it is wide)
			local reach = 7 + (if d.Name == "FloorMark" then math.max(d.Size.X, d.Size.Y, d.Size.Z) / 2 else 0)
			for _, b in terrain do
				if distToBox(b, d.CFrame.Position) <= reach then
					return true
				end
			end
			return false
		end
		for _, e in roomParts do
			local d = e.d
			if not byTerrain(d) then
				local lo, hi, pts = e.lo, e.hi, e.pts
				local flat = hi <= y0 + 0.4
				local overhead = lo >= y0 + 14
				local faint = (not d.CanCollide) and d.Transparency >= 0.6
				-- (a boss's sleeping marks: low, and walked over)
				flat = flat or (d.Name == "Ground" and not d.CanCollide and hi <= y0 + 1.4)
				flat = flat or (d.Name == "Sleeping" and not d.CanCollide and hi <= y0 + 3.6)
				if not flat and not overhead and not faint then
					for _, p in pts do
						if inside(p, inner) and p.Y < y0 + 14 then
							t(false, string.format("%s: %s stands in the open floor (%.0f, %.0f from the middle; %.1f from the wall)", tag, d.Name, p.X - c.X, p.Z - c.Z, math.min(W / 2 - math.abs(p.X - c.X), D / 2 - math.abs(p.Z - c.Z))))
							break
						end
					end
				end
			end
		end
		-- (its terrain: inside the room, never across the way through, every piece of it listed for
		-- the monsters to steer round, or the ledge they climb by its ramps)
		local mine = {}
		for _, b in terrain do
			local p = b.cf.Position
			if math.abs(p.X - c.X) <= W / 2 + 1 and math.abs(p.Z - c.Z) <= D / 2 + 1 then
				table.insert(mine, b)
			end
		end
		for _, b in mine do
			local name = b.part.Name
			for z = 4, D - 4, 4 do
				local q = Vector3.new(c.X, y0 + 3, c.Z + D / 2 - z)
				-- (what the boss guards stands at the end of its room: the way through is the way to it)
				if b.part:GetAttribute("SetPiece") and z > D - 40 then
					break
				end
				if distToBox(b, q) < 4 then
					t(false, string.format("%s: %s stands across the way through (%.0f in)", tag, name, z))
					break
				end
			end
			if name == "Ledge" or name == "Ramp" then
				t(room.ledge ~= nil, tag .. ": a ledge is listed as one")
			else
				local listed = false
				for _, o in room.obstacles or {} do
					if math.abs(o.x - b.cf.Position.X) < 1 and math.abs(o.z - b.cf.Position.Z) < 1 and o.r >= math.min(b.half.X, b.half.Z) then
						listed = true
					elseif (name == "Stand" or b.part:GetAttribute("SetPiece")) and (Vector3.new(o.x, 0, o.z) - Vector3.new(b.cf.Position.X, 0, b.cf.Position.Z)).Magnitude <= o.r * (if name == "Stand" then 1 else 1.2) then
						listed = true -- (a step of a stand: the whole stand is listed as one)
					end
				end
				t(listed, string.format("%s: %s is listed for monsters to steer round", tag, name))
			end
		end
		if room.ledge then
			local L = room.ledge
			t(L.y > y0 + 4 and #L.ramps >= 1, tag .. ": a ledge stands above the floor, with ramps")
			for _, r in L.ramps do
				t(math.abs(r.foot.Y - y0) < 1e-3 and math.abs(r.top.Y - L.y) < 1e-3 and inside(r.foot, 2), tag .. ": a ramp runs from the floor to the ledge")
			end
		end
		-- 4. the way on
		if room.door and typeof(room.door) == "Instance" then
			local door = room.door
			local dz = c.Z - D / 2
			t(door.CanCollide and door.Anchored, tag .. ": its door is solid")
			t(door.Size.X >= OW and door.Size.Y >= OH and OW >= 16 and OH >= 14, tag .. ": its door spans the opening")
			t(math.abs(door.CFrame.Position.X - c.X) < 0.01 and door.CFrame.Position.Z < dz and door.CFrame.Position.Z > dz - 12, tag .. ": its door stands in the wall beyond the room")
			t(door.CFrame.Position.Y - door.Size.Y / 2 <= y0 + 0.3, tag .. ": its door reaches the floor")
			-- (with the door gone, the way through is clear: 16 wide, 14 high)
			for _, x in { -7.9, -4, 0, 4, 7.9 } do
				for _, h in { 0.6, 7, 13.9 } do
					local from = Vector3.new(c.X + x, y0 + h, dz + 14)
					local open = {}
					for _, b in roomBoxes do
						if not b.door and not b.floor then
							table.insert(open, b)
						end
					end
					local hit = cast(open, from, Vector3.new(0, 0, -1))
					t(hit == nil or hit > 30, string.format("%s: the way on is blocked at x %.0f, height %.0f (%.1f studs in)", tag, x, h, hit or 0))
				end
			end
		end
		-- 5. the walls enclose
		local leaks = 0
		for _, h in { 3, 12, 31 } do
			local from = Vector3.new(c.X, y0 + h, c.Z)
			for k = 0, 63 do
				local a = k / 64 * math.pi * 2
				local way = Vector3.new(math.cos(a), 0, math.sin(a))
				local hit = cast(roomBoxes, from, way)
				-- (through the opening and up or down the stair to the hall before or after it: it ends in there)
				if (not hit or hit > math.max(W, D)) and math.abs(way.X / way.Z) * (D / 2 + 4) < OW / 2 + 1 then
					hit = cast(boxes, from, way)
					hit = hit and math.min(hit, 1)
				end
				if not hit or hit > math.max(W, D) then
					leaks += 1
				end
			end
		end
		t(leaks == 0, string.format("%s: %d rays from its middle get out", tag, leaks))
		for _, s in room.spawns do
			local up, under = cast(roomBoxes, s + Vector3.new(0, 3, 0), Vector3.new(0, 1, 0))
			t(up ~= nil and up >= 31, string.format("%s: a roof over every spawn, 34 up or more (%s, %.0f up)", tag, if under then under.part.Name else "nothing", up or 0))
			if not up then
				break
			end
		end
		-- 6. its own light
		local lamps = 0
		for _, l in roomLights do
			if inside(l.at, -8) then
				lamps += 1
			end
		end
		t(lamps >= 6, string.format("%s: %d lamps", tag, lamps))
		for k, s in spots do
			local lit = 0
			for _, l in roomLights do
				local dist = (l.at - (s + Vector3.new(0, 3, 0))).Magnitude
				if dist < l.range then
					lit += l.brightness * (1 - dist / l.range) ^ 2
				end
			end
			t(lit >= 0.45, string.format("%s: spot %d is in the dark (%.2f)", tag, k, lit))
		end
		prev = room
	end
	done()
	return layout, parent
end

-- a dungeon as numbers, to compare two builds
local function fingerprint(model: Instance): string
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local p = d.CFrame.Position
			table.insert(out, string.format("%s %.2f %.2f %.2f %.2f %.2f %.2f %d %d %d", d.Name, d.Size.X, d.Size.Y, d.Size.Z, p.X, p.Y, p.Z, math.floor(d.Color.R * 255), math.floor(d.Color.G * 255), math.floor(d.Color.B * 255)))
		end
	end
	return table.concat(out, "|")
end

print("the themes")
check(type(DB.themes) == "table" and #DB.themes >= 10, string.format("%d themes", #DB.themes))
do
	local have = {}
	for _, id in DB.themes do
		have[id] = true
	end
	local missing = {}
	for _, id in { "cavern", "nest", "fort", "ruin", "ice", "crypt", "forge", "hive", "grove", "throne", "snowfield", "street" } do
		if not have[id] then
			table.insert(missing, id)
		end
	end
	check(#missing == 0, "the twelve asked for are all there", table.concat(missing, ", "))
end

print("every theme, at ranks 1, 3 and 6, with one, two and three rooms; and walked at 2, 4 and 6")
local looks = {}
local planned = {}
-- (and the places only a story opens onto: DungeonBuilder.storyThemes)
local PLACES = table.clone(DB.themes)
for id in DB.storyThemes or {} do
	table.insert(PLACES, id)
end
-- what it is made of, to tell it from the others
local function lookOf(theme: string, layout: any)
	local floor, wall = nil, nil
	for _, d in layout.model:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Floor" and not floor then
			floor = d
		elseif d:IsA("BasePart") and d.Name == "Wall" and not wall then
			wall = d
		end
	end
	looks[theme] = string.format("%s %d,%d,%d / %s %d,%d,%d", floor and floor.Material.Name or "?", floor and floor.Color.R * 255 or 0, floor and floor.Color.G * 255 or 0, floor and floor.Color.B * 255 or 0, wall and wall.Material.Name or "?", wall and wall.Color.R * 255 or 0, wall and wall.Color.G * 255 or 0, wall and wall.Color.B * 255 or 0)
end
-- a walked raid of it: every shape and event among them, the high ground, a mid-boss
local function planOf(theme: string, rank: number): any
	local plan = DB.plan({ rank = rank, kind = if rank == 6 and #theme % 2 == 0 then "red" else "raid", seed = #theme * 37 + rank, stages = stagesFor(theme, 2) })
	for _, st in plan do
		planned["shape:" .. tostring(st.shape or st.kind)] = true
		if st.event then
			planned["event:" .. st.event] = true
		end
		planned.mid = planned.mid or st.mid ~= nil and st.mid ~= false
	end
	return plan
end
for i, theme in PLACES do
	if ONLY and ONLY ~= theme then
		continue
	elseif i % of ~= part - 1 then
		if part == 1 and not (DB.storyThemes or {})[theme] then
			lookOf(theme, DB.build({ theme = theme, rank = 3, seed = 124, origin = ORIGIN, parent = I.new("Folder"), stages = stagesFor(theme, 3) }))
			for _, rank in if theme ~= "street" then { 2, 4, 6 } else {} do
				planOf(theme, rank)
			end
		end
		continue
	end
	-- (a story's place: built as its story opens it, and in no other way: at its rank, its own rooms)
	if (DB.storyThemes or {})[theme] then
		for id, def in Loader.require(shared.Games.BitLeveling.MeasureArc).gates do
			if type(def) == "table" and (def.theme == theme or (def.act == 3 and string.sub(theme, 1, 3) == "kw_")) and type(def.rooms) == "table" then -- (act 3 opens onto one of four worlds)
				for _, seed in { 0, 1, 2, 3, 4, 20261, 99999 } do
					local stages = {}
					for i, r in def.rooms do
						local st = table.clone(r)
						st.kind = if i == #def.rooms then "boss" else "halls"
						st.boss = if i == #def.rooms then def.bossKind else nil
						table.insert(stages, st)
					end
					examine(theme, 6, stages, string.format("%-9s %s, seed %d", theme, id, seed), seed)
				end
			end
		end
		continue
	end
	for _, rank in { 1, 3, 6 } do
		for n = 1, 3 do
			local layout = examine(theme, rank, stagesFor(theme, n), string.format("%-9s rank %d, %d room(s)", theme, rank, n))
			if layout and rank == 3 and n == 3 then
				lookOf(theme, layout)
				local a, b2 = layout.rooms[1], layout.rooms[2]
				check(a.name ~= b2.name and (math.abs(a.size.X - b2.size.X) >= 4 or math.abs(a.size.Y - b2.size.Y) >= 4), theme .. ": two halls in a row are not the same room", string.format("%s %dx%d, %s %dx%d", a.name, a.size.X, a.size.Y, b2.name, b2.size.X, b2.size.Y))
			end
		end
	end
	-- other seeds (what is random in a room must keep the rules whatever it rolls)
	for _, seed in { 1, 2, 3, 20261, 99999 } do
		examine(theme, 1 + seed % 6, stagesFor(theme, 3), string.format("%-9s seed %d", theme, seed), seed)
	end
	-- a break's street, and a boss that is very tall, in any theme
	examine(theme, 4, { { kind = "break" } }, string.format("%-9s as a break", theme))
	local tall = examine(theme, 6, { { kind = "halls" }, { kind = "boss", boss = "frost_jarl" } }, string.format("%-9s with the tallest boss", theme))
	if tall then
		local room = tall.rooms[2]
		check(room.height >= (BossScenes.bosses.frost_jarl.tall or 30) + 8, theme .. ": its boss room is tall enough for the boss", tostring(room.height))
	end
	-- the raids as they're walked: every shape and event among them, the high ground, a mid-boss
	if theme ~= "street" then
		for _, rank in { 2, 4, 6 } do
			local plan = planOf(theme, rank)
			local walked = examine(theme, rank, plan, string.format("%-9s rank %d, walked (%d rooms)", theme, rank, #plan), #theme * 11 + rank)
			if walked then
				for i, st in plan do
					if st.mid then
						check(walked.rooms[i].midSpot ~= nil, theme .. ": a mid-boss's room has its spot")
					end
				end
			end
		end
	end
	-- the same spec, the same dungeon
	local function build(seed: number): any
		return DB.build({ theme = theme, rank = 3, seed = seed, origin = ORIGIN, parent = I.new("Folder"), stages = stagesFor(theme, 3) })
	end
	local ok, same = pcall(function()
		local one, two, other = fingerprint(build(5).model), fingerprint(build(5).model), fingerprint(build(6).model)
		return { one == two, one ~= other }
	end)
	check(ok and same[1], theme .. ": the same seed builds the same dungeon", if ok then "" else tostring(same))
	check(ok and same[2], theme .. ": another seed builds another")
end
if not ONLY and part == 1 then
	local missing = {}
	for _, shape in DB.SHAPES do
		if not planned["shape:" .. shape] then
			table.insert(missing, shape)
		end
	end
	for _, ev in DB.EVENTS do
		if not planned["event:" .. ev] then
			table.insert(missing, ev)
		end
	end
	if not planned.mid then
		table.insert(missing, "a mid-boss")
	end
	check(#missing == 0, "the walked raids built here have every shape and every event among them", table.concat(missing, ", "))
	local seen, twins = {}, {}
	for theme, look in looks do
		if seen[look] then
			table.insert(twins, theme .. " = " .. seen[look])
		end
		seen[look] = theme
	end
	check(#twins == 0, "no two themes have the same floor and walls", table.concat(twins, ", "))
end
check(not lightingTouched, "the Lighting service is never touched")

print("which theme")
do
	local have = {}
	for _, id in PLACES do -- (a story's boss may live in the story's own place)
		have[id] = true
	end
	local bad, n = {}, 0
	for id, def in Bosses do
		if type(def) == "table" and def.kind ~= "halls" and def.kind ~= "break" and def.kind ~= "midboss" then
			n += 1
			local scene = BossScenes[id]
			local theme = DB.themeFor({ boss = id, kind = "raid", rank = scene and scene.rank or 3 })
			if not (scene and type(scene.kind) == "string" and Monsters.DEFS[scene.kind] and type(scene.scale) == "number" and scene.scale > 0.3 and have[theme]) then
				table.insert(bad, id)
			end
		end
	end
	check(#bad == 0, string.format("all %d bosses have a monster, a scale and a theme (BossScenes[bossId])", n), table.concat(bad, ", "))
	local famBad = {}
	for fam in Monsters.FAMILIES do
		if not have[DB.themeFor({ family = fam, kind = "raid", rank = 3 })] then
			table.insert(famBad, tostring(fam))
		end
	end
	check(#famBad == 0, "every monster family has a place", table.concat(famBad, ", "))
	check(DB.themeFor({ kind = "break", rank = 2 }) == "street", "a break is in the street")
	check(DB.themeFor({ kind = "red", rank = 3 }) == "snowfield", "a Red Gate with no boss named is the snowfield")
	local kinds = {}
	for r = 1, 6 do
		kinds[DB.themeFor({ kind = "raid", rank = r })] = true
	end
	local distinct = 0
	for id in kinds do
		distinct += 1
		check(have[id], "rank alone gives a theme that exists (" .. id .. ")")
	end
	check(distinct >= 4, "ranks alone give different places")
	check(have[DB.themeFor(nil)] and have[DB.themeFor({ boss = "nobody", family = "nothing", kind = "double" })], "nonsense still gets a place")
	-- the monsters that belong in each place
	local empty, unknown = {}, {}
	for _, id in DB.themes do
		for r = 1, 6 do
			local kinds = DB.monstersFor(id, r)
			if id ~= "street" and #kinds == 0 then
				table.insert(empty, id .. " " .. r)
			end
			for _, kind in kinds do
				if not Monsters.DEFS[kind] then
					table.insert(unknown, tostring(kind))
				end
			end
		end
	end
	check(#empty == 0 and #unknown == 0, "every place but the street names the monsters that live in it, at every rank", table.concat(empty, ", ") .. " " .. table.concat(unknown, ", "))
	check(#DB.monstersFor("street", 3) == 0, "the street holds whatever came out of the Gate")
	-- every boss fits its own room at its own size
	local tight = {}
	for id, scene in BossScenes.bosses do
		local layout = DB.build({ theme = DB.themeFor({ boss = id }), rank = scene.rank, seed = 3, origin = ORIGIN, parent = I.new("Folder"), stages = { { kind = "halls" }, { kind = "boss", boss = id } } })
		local room = layout.rooms[2]
		local model = Monsters.build(scene.kind)
		local lo, hi, wide = math.huge, -math.huge, 0
		local root = model.PrimaryPart.CFrame
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.95 then
				local rel = root:ToObjectSpace(d.CFrame)
				local reach = d.Size.Magnitude / 2
				-- (as it is turned: the way BossScenes.HEIGHT is measured in dungeon_types_check)
				local up = (math.abs(d.CFrame.RightVector.Y) * d.Size.X + math.abs(d.CFrame.UpVector.Y) * d.Size.Y + math.abs(d.CFrame.LookVector.Y) * d.Size.Z) / 2
				lo, hi = math.min(lo, rel.Position.Y - up), math.max(hi, rel.Position.Y + up)
				wide = math.max(wide, math.sqrt(rel.Position.X ^ 2 + rel.Position.Z ^ 2) + reach)
			end
		end
		local tall = (hi - lo) * scene.scale + (scene.hover or 0)
		local clear = math.min(room.size.X / 2, room.size.Y * 0.3) - 12
		if not (math.abs((hi - lo) * scene.scale - scene.tall) < scene.tall * 0.12 and room.height >= tall + 6 and wide * scene.scale <= clear) then
			table.insert(tight, string.format("%s (%.0f tall, %.0f round, in a room %d high with %.0f clear)", id, tall, wide * scene.scale, room.height, clear))
		end
	end
	check(#tight == 0, "every boss, at its scale, stands as tall as it says and fits its room", table.concat(tight, "; "))
end

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nEvery dungeon builds: flat open rooms in a chain, walled, roofed, lit, within budget.")
