--[[
	THE WIDE ONES GET ABOUT (HunterLive/Footing). Every boss and mid-boss, by its measured body, in the room of the
	Gate it holds:
	  1. it is born clear of walls, pillars and ledges, with its whole body
	  2. its post (what it bumps into things with) finds a way to somewhere its blow reaches you from, wherever you stand
	  3. its body doesn't stand in a wall while it turns after you
	  4. nobody is shut in: whoever its post holds up for a moment gets past it (the nooks where that could happen are listed)
	  5. its own blow reaches from the edge of its body (it was measured from its middle: a big one never swung)
		lune run tests/wide_boss_check [part 1 4] [only <place>] [boss a,b] [say]   (only story: a story's, a trial's and the first Gate's)
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local V3, CF = roblox.Vector3, roblox.CFrame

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

local workspace = I.new("Folder")
workspace.Name = "Workspace"
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2,
	Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = require("./cframe"), Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	Random = RandomStub, workspace = workspace,
	PhysicalProperties = roblox.PhysicalProperties,
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, defer = function() end, wait = function()
		return 0
	end },
	warn = print,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals.game = { GetService = function(_, name)
	if name == "ReplicatedStorage" then
		return { WaitForChild = function()
			return shared
		end, FindFirstChild = function()
			return nil
		end }
	elseif name == "Workspace" then
		return workspace
	end
	return {}
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local Footing = Loader.require(server.HunterLive.Footing)
local Types = DB.Types
local Stand = require("./boss_stand").new({ Loader = Loader, shared = shared, roblox = roblox })
local Monsters = Stand.Monsters
local BossScenes = Loader.require(shared.Games.BitLeveling.BossScenes)
local LETTER = { "E", "D", "C", "B", "A", "S" }
local failures = 0
local function check(ok: any, msg: string, list: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and list and list[1] then ": " .. table.concat(list, "; ", 1, math.min(#list, 16)) .. (if #list > 16 then string.format(" (+%d more)", #list - 16) else "") else ""))
	failures += if ok then 0 else 1
end
local part, of, ONLY, SAY = 1, 1, nil, false
local NAMED: string? = nil
do
	local a = process.args
	for i = 1, #a do
		if a[i] == "part" then
			part, of = tonumber(a[i + 1]) or 1, tonumber(a[i + 2]) or 1
		elseif a[i] == "only" then
			ONLY = a[i + 1]
		elseif a[i] == "boss" then
			ONLY, NAMED = "story", "," .. a[i + 1] .. ","
		elseif a[i] == "say" then
			SAY = true
		end
	end
end

-- ── the bodies ──
local body: { [string]: any } = {}
local short = {}
for _, row in Stand.list() do
	if row.group == "world" then
		continue
	end
	local model = Stand.up(row)
	local def = table.clone(Monsters.DEFS[row.kind])
	def.reach = (def.reach or 6) * (if row.group == "mid" then 1.3 else 1.5)
	local m: any = { model = model, def = def, hum = model:FindFirstChildOfClass("Humanoid") }
	model.Parent = workspace
	Footing.arm(m)
	local s = model.PrimaryPart.Size
	local F = m.footing
	body[row.id] = { s = s, r = if F then F.r else math.sqrt(s.X ^ 2 + s.Z ^ 2) / 2, high = if F then F.high else s.Y, hip = m.hum.HipHeight, reach = def.reach, post = F ~= nil }
	-- (standing against the front of it)
	if s.Z / 2 + 1 >= def.reach or (F and (F.r > 5.6 or model.PrimaryPart.CanCollide)) then
		table.insert(short, row.id)
	end
	if F then
		F.part:Destroy()
	end
	model:Destroy()
end
check(#short == 0, "every boss's own blow reaches past the front of its body, and a wide one stands on a narrow post", short)

-- ── the rooms ──
local STEP = 3
local function look(room: any, model: any, B: any, spot: any): any
	local floor, W, D = room.floorY, room.size.X, room.size.Y
	local c = room.center
	local solids = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and p.Name ~= "Ramp" and not p:GetAttribute("Floor") then
			local cf, h = p.CFrame, p.Size / 2
			local up = math.abs(cf.RightVector.Y) * h.X + math.abs(cf.UpVector.Y) * h.Y + math.abs(cf.LookVector.Y) * h.Z
			local y0, y1 = cf.Position.Y - up - floor, cf.Position.Y + up - floor
			if y1 > 1.6 and y0 < 26 and not (p:IsA("WedgePart") and p.Name == "Ramp") then
				table.insert(solids, { cf = cf, h = h, y0 = y0, y1 = y1, far = math.sqrt(h.X ^ 2 + h.Z ^ 2 + h.Y ^ 2), name = p.Name })
			end
		end
	end
	-- (by the sixteen studs they stand in, so that a spot is only held against what is near it)
	local grid: { [number]: { any } } = {}
	for _, q in solids do
		local rx, ry, rz = q.cf.RightVector, q.cf.UpVector, q.cf.LookVector
		local ex = math.abs(rx.X) * q.h.X + math.abs(ry.X) * q.h.Y + math.abs(rz.X) * q.h.Z + 7
		local ez = math.abs(rx.Z) * q.h.X + math.abs(ry.Z) * q.h.Y + math.abs(rz.Z) * q.h.Z + 7
		for i = math.floor((q.cf.X - ex) / 16), math.floor((q.cf.X + ex) / 16) do
			for k = math.floor((q.cf.Z - ez) / 16), math.floor((q.cf.Z + ez) / 16) do
				local id = i * 4096 + k
				grid[id] = grid[id] or {}
				table.insert(grid[id], q)
			end
		end
	end
	-- (how far a spot is from a solid that stands between two heights)
	local hit = nil
	local function near(x: number, z: number, lo: number, hi: number, r: number): boolean
		for _, q in grid[math.floor(x / 16) * 4096 + math.floor(z / 16)] or {} do
			if q.y1 > lo and q.y0 < hi then
				local dx, dz = x - q.cf.X, z - q.cf.Z
				if dx * dx + dz * dz < (q.far + r) ^ 2 then
					local l = q.cf:PointToObjectSpace(V3.new(x, floor + math.clamp((lo + hi) / 2, q.y0, q.y1), z))
					local ax, ay, az = math.max(0, math.abs(l.X) - q.h.X), math.max(0, math.abs(l.Y) - q.h.Y), math.max(0, math.abs(l.Z) - q.h.Z)
					if ax * ax + ay * ay + az * az < r * r then
						hit = q
						return true
					end
				end
			end
		end
		return false
	end
	-- 1. born with all of it clear
	local born = true
	for i = -1, 1 do
		for k = -1, 1 do
			if near(spot.X + i * B.s.X * 0.42, spot.Z + k * B.s.Z * 0.42, B.hip + 0.5, B.hip + math.min(B.s.Y, 24), math.min(B.s.X, B.s.Z) * 0.16) then
				born = false
			end
		end
	end
	local nx, nz = math.floor(W / STEP), math.floor(D / STEP)
	local function at(i: number, k: number): (number, number)
		return c.X - W / 2 + (i - 0.5) * STEP, c.Z - D / 2 + (k - 0.5) * STEP
	end
	local mine, yours = {}, {}
	local L = { center = c, size = room.size }
	local fake = { footing = if B.post then { r = B.r } else nil, leash = L, def = { reach = B.reach }, model = { PrimaryPart = { Size = B.s } } }
	for i = 1, nx do
		for k = 1, nz do
			local x, z = at(i, k)
			local id = i * 1000 + k
			if math.abs(x - c.X) < W / 2 - 1.5 and math.abs(z - c.Z) < D / 2 - 1.5 and not near(x, z, 1.6, 5, 1.2) then
				yours[id] = true
			end
			if not near(x, z, B.hip + 0.2, B.hip + B.high, B.r + 0.3) then
				mine[id] = true
			end
		end
	end
	local function flood(from: number, ok: (number) -> boolean, stop: ((number) -> boolean)?): (any, boolean)
		local seen, list, n = { [from] = true }, { from }, 1
		while n <= #list do
			local id = list[n]
			n += 1
			if stop and stop(id) then
				return seen, true
			end
			for _, d in { 1, -1, 1000, -1000, 1001, -1001, 999, -999 } do
				local to = id + d
				local k = to % 1000
				if not seen[to] and k >= 1 and k <= nz and to >= 1000 and to < (nx + 1) * 1000 and ok(to) then
					seen[to] = true
					table.insert(list, to)
				end
			end
		end
		return seen, false
	end
	local function cell(x: number, z: number): number
		return math.clamp(math.floor((x - c.X + W / 2) / STEP) + 1, 1, nx) * 1000 + math.clamp(math.floor((z - c.Z + D / 2) / STEP) + 1, 1, nz)
	end
	local start = cell(spot.X, spot.Z)
	-- (the way round it is walked: what it can stand on from where it starts)
	local reach = flood(start, function(id)
		return mine[id] == true
	end)
	local stands, standAt = {}, {}
	for id in reach do
		local x, z = at(id // 1000, id % 1000)
		local k = Footing.keep(fake, V3.new(x, 0, z))
		if math.abs(k.X - x) < STEP * 0.7 and math.abs(k.Z - z) < STEP * 0.7 then
			table.insert(stands, { x, z })
			standAt[id] = true
		end
	end
	-- (the places to stand round a spot, no further than its blow goes and a bit)
	local least = math.max(B.r + 1.3, B.reach * 0.6)
	local span = math.ceil((math.max(B.reach + 2.5, least) + STEP * 2) / STEP)
	local round = {}
	for i = -span, span do
		for k = -span, span do
			table.insert(round, { i * 1000 + k, math.sqrt(i * i + k * k) * STEP, i * STEP, k * STEP })
		end
	end
	table.sort(round, function(a, b)
		return a[2] < b[2]
	end)
	-- where a Hunter can get to at all
	local walk = flood(cell(c.X, c.Z + D / 2 - 14), function(id)
		return yours[id] == true
	end)
	local all, safe, pinned, tried = 0, {}, {}, 0
	local walls, into = 0, {}
	local wall, turned = {}, 0 -- (where its body hangs into a wall or a pillar as it faces you)
	for id in walk do
		all += 1
		local x, z = at(id // 1000, id % 1000)
		local best = math.huge
		local close, cx, cz = math.huge, 0, 0
		for _, q in round do
			if standAt[id + q[1]] then
				best = math.min(best, q[2])
				-- (it stops coming at six tenths of its reach: HunterLive/MonsterAI)
				if q[2] >= least then
					close, cx, cz = q[2], x + q[3], z + q[4]
					break
				end
			end
		end
		if B.post and close < math.huge and (id // 1000 + id % 1000) % 2 == 0 then
			turned += 1
			-- (it comes at you from where it was: of the places as near as that, the one nearest its own spot)
			local cx, cz, home = cx, cz, math.huge
			for _, q in round do
				if q[2] >= close + STEP * 1.5 then
					break
				elseif q[2] >= close and standAt[id + q[1]] then
					local far = (x + q[3] - spot.X) ^ 2 + (z + q[4] - spot.Z) ^ 2
					if far < home then
						home, cx, cz = far, x + q[3], z + q[4]
					end
				end
			end
			local d = V3.new(x - cx, 0, z - cz)
			d = if d.Magnitude > 0.1 then d.Unit else V3.new(0, 0, 1)
			local deep = false
			for _, side in { -1, 1 } do
				for _, f in { 0.55, 1 } do
					for _, b in { -1, 0 } do
						-- (its back corners are rounded off: a body is no box, and a slime is a ball)
						local o = if b ~= 0 and f == 1 then 0.75 else 1
						local hx, hz = math.max(0, B.s.X / 2 - 2.5) * side * f * o, math.max(0, B.s.Z / 2 - 2.5) * b * o
						deep = deep or near(cx - d.Z * hx + d.X * hz, cz + d.X * hx + d.Z * hz, B.hip + 2, B.hip + math.min(B.s.Y, 22), 0.05)
					end
				end
			end
			-- (lumps of goo in a slime's room: what it is made of itself)
			if deep and hit.name ~= "Goo" then
				table.insert(wall, { x, z, cx, cz })
				local n = string.format("%s %dx%dx%d", hit.name, hit.h.X * 2, hit.h.Y * 2, hit.h.Z * 2)
				into[n] = (into[n] or 0) + 1
				-- (which: a wall of the room, or something that stands in it)
				if string.find(hit.name, "Wall") and (math.abs(cx - c.X) > W / 2 - math.max(B.s.X, B.s.Z) / 2 or math.abs(cz - c.Z) > D / 2 - math.max(B.s.X, B.s.Z) / 2) then
					walls += 1
				end
			end
		end
		if best > B.reach + 2.5 then
			table.insert(safe, { x, z })
		elseif (id // 1000 + id % 1000) % 3 == 0 and (not yours[id + 1] or not yours[id - 1] or not yours[id + 1000] or not yours[id - 1000]) and close < math.huge then
			-- (against something: could it shut you in?)
			tried += 1
			local _, out = flood(id, function(to)
				local tx, tz = at(to // 1000, to % 1000)
				return yours[to] == true and (tx - cx) ^ 2 + (tz - cz) ^ 2 > (B.r + 1.1) ^ 2
			end, function(to)
				local tx, tz = at(to // 1000, to % 1000)
				return (tx - x) ^ 2 + (tz - z) ^ 2 > 32 ^ 2
			end)
			if not out then
				local by = {}
				for _, q in solids do
					if (q.cf.X - x) ^ 2 + (q.cf.Z - z) ^ 2 < (math.max(q.h.X, q.h.Z) + 7) ^ 2 and q.y0 < 5 then
						table.insert(by, string.format("%s %.0fx%.0f", q.name, q.h.X * 2, q.h.Z * 2))
					end
				end
				table.insert(pinned, { x, z, table.concat(by, ", "), cx, cz })
			end
		end
	end
	return { born = born, all = all, safe = safe, pinned = pinned, tried = tried, way = #stands > 0, wall = wall, turned = turned, walls = walls, into = into }
end

local inWall, noWay, far, shut, hang, n, worst, worstHang, worstWall = {}, {}, {}, {}, {}, 0, { 0, "" }, { 0, "" }, { 0, "" }
local job = 0
local stood: { [string]: boolean } = {}
local function visit(theme: string, rank: number, boss: string)
	job += 1
	if (job - 1) % of + 1 ~= part then
		return
	end
	local world = I.new("Model")
	local seed = 11 + job * 37
	local stages = DB.plan({ theme = theme, kind = "raid", rank = rank, seed = seed, stages = { { kind = "halls", boss = "halls_c" }, { kind = "boss", boss = boss } } })
	local layout = DB.build({ theme = theme, rank = rank, seed = seed, origin = V3.new(0, 0, 0), parent = world, stages = stages })
	for i, room in layout.rooms do
		local st = stages[i]
		local id = if room.bossSpot then boss elseif st.mid then "mid_" .. theme else nil
		local B = id and body[id]
		local spot = room.bossSpot or room.midSpot
		if not B or not spot then
			continue
		end
		n += 1
		local model = layout.model:FindFirstChild("Room" .. i) or layout.model -- (an arena: one room for every round)
		local o = look(room, model, B, spot)
		local tag = string.format("%s %s %s (%s, %dx%d, %.0fx%.0f)", theme, LETTER[rank], id, tostring(stages[1].layout or "linear"), room.size.X, room.size.Y, B.s.X, B.s.Z)
		if not o.born then
			table.insert(inWall, tag)
		end
		if not o.way then
			table.insert(noWay, tag)
		end
		local share = #o.safe / math.max(1, o.all)
		if share > worst[1] then
			worst = { share, tag }
		end
		if share > 0.03 then
			table.insert(far, string.format("%s %.0f%% e.g. %.0f,%.0f", tag, share * 100, o.safe[1][1] - room.center.X, o.safe[1][2] - room.center.Z))
		end
		local over = #o.wall / math.max(1, o.turned)
		if over > worstHang[1] then
			worstHang = { over, tag }
		end
		local into = o.walls / math.max(1, o.turned)
		if into > worstWall[1] then
			worstWall = { into, tag }
		end
		if over > 0.15 or into > 0.02 then
			table.insert(hang, string.format("%s %.0f%% e.g. it at %.0f,%.0f", tag, over * 100, o.wall[1][3] - room.center.X, o.wall[1][4] - room.center.Z))
		end
		if #o.pinned > 0 then
			table.insert(shut, string.format("%s %d of %d e.g. %.0f,%.0f", tag, #o.pinned, o.tried, o.pinned[1][1] - room.center.X, o.pinned[1][2] - room.center.Z))
		end
		if SAY then
			print(string.format("        %-70s out of reach %.1f%%, shut in %d of %d, leaning into something %.1f%% (a wall %.1f%%)", tag, share * 100, #o.pinned, o.tried, over * 100, o.walls / math.max(1, o.turned) * 100))
			for n, k in o.into do
				if k > 2 then
					print("            leans into: " .. n .. " (" .. k .. " times)")
				end
			end
			for k = 1, math.min(4, #o.pinned) do
				local q = o.pinned[k]
				print(string.format("            at %.0f,%.0f with it at %.0f,%.0f: %s", q[1] - room.center.X, q[2] - room.center.Z, q[4] - room.center.X, q[5] - room.center.Z, q[3]))
			end
		end
	end
	world:Destroy()
end
for _, t in Types.list do
	for rank = 1, 6 do
		local boss = if table.find(t.ranks or {}, rank) and not t.breakOnly then Types.bossFor(t.id, rank, false) else nil
		if boss then
			stood[boss] = true
			if not ONLY or t.id == ONLY then
				visit(t.id, rank, boss)
			end
		end
	end
end
-- (a story's, a class trial's, the first Gate's: each in the place it is written for)
if not ONLY or ONLY == "story" then
	local ids = {}
	for id in BossScenes.bosses do
		if not stood[id] and body[id] and (not NAMED or string.find(NAMED, "," .. id .. ",", 1, true)) then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	-- (one body for every rank, ws_break_e to _s: once, in its smallest room)
	local seen = {}
	for i = #ids, 1, -1 do
		local id = ids[i]
		local base = string.match(id, "^(ws_.+)_[abcdes]$")
		local rank = BossScenes.bosses[id].rank or 1
		if base then
			if seen[base] and seen[base][2] <= rank then
				table.remove(ids, i)
			else
				if seen[base] then
					table.remove(ids, table.find(ids, seen[base][1]) :: number)
				end
				seen[base] = { id, rank }
			end
		end
	end
	for _, id in ids do
		visit(DB.themeFor({ boss = id }), math.clamp(BossScenes.bosses[id].rank or 1, 1, 6), id)
	end
	print(string.format("%d bosses of a story, a trial or the first Gate", #ids))
end
print(string.format("%d rooms with a boss or a mid-boss of their own in them", n))
check(#inWall == 0, "it is born clear of walls and pillars, all of it", inWall)
check(#noWay == 0, "it can move from where it is born", noWay)
check(#far == 0, string.format("there is hardly a spot its blow can't get to (at worst %.1f%%: %s)", worst[1] * 100, worst[2]), far)
check(#hang == 0, string.format("it doesn't stand in a wall as it turns to you (at worst from %.1f%% of the floor: %s), and seldom leans over a pillar (%.1f%%: %s)", worstWall[1] * 100, worstWall[2], worstHang[1] * 100, worstHang[2]), hang)
-- (a nook with its post in the mouth of it: found, and what lets you out tried on one)
for _, line in shut do
	print("        a nook it can stand before: " .. line)
end
do
	local clock, post = 100, I.new("Part")
	local ch = I.new("Model")
	for _, name in { "HumanoidRootPart", "Solid" } do
		local q = I.new("Part")
		q.Name, q.Position = name, V3.new(6, 3, 0)
		q.Parent = ch
	end
	local root = I.new("Part")
	root.Position = V3.new(0, 10, 0)
	local m = { footing = { part = post, r = 5 }, model = { PrimaryPart = root } }
	Footing.test({ now = function()
		return clock
	end, players = function()
		return { { Character = ch } }
	end })
	Footing.slip({ m })
	local first = #post:GetChildren()
	clock += 1
	Footing.slip({ m })
	local free = post:FindFirstChildOfClass("NoCollisionConstraint")
	local through = free ~= nil and free.Part1 ~= nil and free.Part1.Name == "Solid"
	for _, q in ch:GetChildren() do
		q.Position = V3.new(12, 3, 0)
	end
	Footing.slip({ m })
	check(first == 0 and through and #post:GetChildren() == 0, "whoever it holds up for a moment gets past its post, and it is solid again after")
end
print(if failures == 0 then "wide_boss_check: PASS" else "wide_boss_check: FAIL")
if failures > 0 then
	process.exit(1)
end
