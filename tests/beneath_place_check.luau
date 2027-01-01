--[[
	THE PLACE UNDER THE WORLD (server/HunterLive/Beneath/Tiles and Place, client/Beneath/Gravity; docs/DUNGEON_BENEATH.md).
	  1. plate: its slabs crack, give way, hang, come home; what holds, where; nobody is ever inside one, and there is
	     always something to stand on; all of it gone after stop()
	  2. place: what Dungeon.create asks for, a place for every foe, nothing near the plate, who falls is put back
	  3. pull: the same at 20, 60 and 144 pictures a second; and a body walks from the way in to the doors, with a C-rank's
	     legs and with an S-rank's, and is never put back
	  4. stone: every shape is whole and small enough; a slab looks exactly as wide as what holds you
	  5. look: the client lays it all over the server's blocks, moves only what is on its way, follows the plate's states,
	     and takes all of it away; and you can see where you walk in every light of it
		lune run tests/beneath_place_check [plate|place|pull|stone|look [low|medium|high]|sky]
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local fs = require("@lune/fs")
local Loader = require("./loader")
local only = process.args[1]
local I, V3, CF = roblox.Instance, roblox.Vector3, roblox.CFrame
local bad, good = 0, 0
local function check(name: string, ok: any, note: any?)
	if ok then
		good += 1
		print("  ok    " .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
	else
		bad += 1
		print("  FAIL  " .. name .. (if note ~= nil then "  (" .. tostring(note) .. ")" else ""))
	end
end

-- ── a clock of our own ──
local clock = 1000
local jobs: { any } = {}
local function delay_(secs: number, f: any)
	table.insert(jobs, { at = clock + (secs or 0), f = f })
end
local function pass(secs: number, each: any?)
	local stop = clock + secs
	while true do
		local k, at = nil, stop
		for i, j in jobs do
			if j.at <= at then
				k, at = i, j.at
			end
		end
		if not k then
			break
		end
		clock = math.max(clock, at)
		local j = table.remove(jobs, k)
		j.f()
		if each then
			each()
		end
	end
	clock = stop
end

local World = I.new("Folder")
local Collection = {
	AddTag = function(_, d, tag)
		d:AddTag(tag)
	end,
	RemoveTag = function(_, d, tag)
		d:RemoveTag(tag)
	end,
	HasTag = function(_, d, tag)
		return d:HasTag(tag)
	end,
}
local players: { any } = {}
local forces: { any } = {}
Loader.globals = {
	Instance = { new = function(cls: string): any
		if cls ~= "VectorForce" and cls ~= "Attachment" then
			return I.new(cls)
		end
		-- (forces are the walk's own, below)
		local f: any = { cls = cls, Force = V3.zero }
		f.Destroy = function()
			f.gone = true
		end
		if cls == "VectorForce" then
			table.insert(forces, f)
		end
		return f
	end }, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	Vector3 = V3, Vector2 = roblox.Vector2, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, warn = print,
	workspace = { GetServerTimeNow = function()
		return clock
	end },
	task = { spawn = function(f, ...)
		f(...)
	end, wait = function()
		return 0
	end, delay = delay_, defer = function(f, ...)
		f(...)
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals.game = { GetService = function(_, name)
	return if name == "ReplicatedStorage" then { WaitForChild = function()
		return shared
	end, FindFirstChild = function()
		return shared
	end } elseif name == "CollectionService" then Collection elseif name == "Players" then { GetPlayers = function()
		return players
	end } else World
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Lay = Loader.require(shared.Beneath.Lay)
local Tiles = Loader.require(server.HunterLive.Beneath.Tiles)

-- ═════ THE PLATE ═════
if not only or only == "plate" then
	print("THE PLATE")
	local C = V3.new(300, 40, -900)
	local root = I.new("Model")
	root.Parent = World
	local there: { any } = {} -- (who is about: { at, lift })
	local T = Tiles.new(root, C, { bodies = function()
		return there
	end })
	local function blocks(i: number): { any }
		local out = {}
		for _, p in root["Slab" .. i]:GetChildren() do
			table.insert(out, p)
		end
		return out
	end
	local function solidNow(i: number): boolean
		local b = blocks(i)
		return b[1].CanCollide and b[2].CanCollide and b[3].CanCollide
	end
	check("37 slabs of three blocks, tagged, with their state on them", #root:GetChildren() == 37 and #T.solid() == 37 and #blocks(5) == 3 and root.Slab5:HasTag(Tiles.TAG) and root.Slab5:GetAttribute("S") == "on")
	-- no hole anywhere on a whole plate, and none of its blocks past its edge
	local holes, past, wrong = 0, 0, 0
	for x = -150, 150, 2.5 do
		for z = -150, 150, 2.5 do
			local t = Lay.tileAt(x, z)
			local y = T.ground(C + V3.new(x, 3, z))
			if t and (not y or math.abs(y - C.Y) > 0.01) then
				holes += 1
			elseif not t and y then
				past += 1
			end
			if t and T.at(C + V3.new(x, 3, z)) ~= t then
				wrong += 1
			end
		end
	end
	check("no hole in it, nothing past its edge, each place its own slab", holes == 0 and past <= 4 and wrong <= 12, holes .. "/" .. past .. "/" .. wrong)

	-- a crack that nothing comes of
	T.warn(3, 1)
	check("a cracking slab still holds", T.state(3) == "warn" and solidNow(3))
	pass(2)
	check("and is whole again when nothing comes of it", T.state(3) == "on")
	-- a crack, the fall, back again
	T.warn(3, 1, { drop = { back = 4 } })
	pass(1.05)
	local p3 = T.top(3) + V3.new(2, 3, 2)
	check("it gives way: no ground there", T.state(3) == "off" and not solidNow(3) and T.ground(p3) == nil and T.at(p3) == nil)
	local s3 = T.safe(p3)
	check("the way back is the middle of a slab beside it that holds", T.at(s3 + V3.new(0, 3, 0)) ~= nil and (s3 - T.top(3)).Magnitude < 41)
	pass(4.1)
	check("it heals, and doesn't hold before it is whole", T.state(3) == "mend" and not solidNow(3))
	pass(1.3)
	check("and is there again", T.state(3) == "on" and solidNow(3) and math.abs((T.ground(p3) or 0) - C.Y) < 0.01)

	-- hanging
	local n0 = root.Slab9:GetAttribute("N")
	T.hang(9, 34, { tilt = 6, secs = 1 })
	check("it gives way at once", T.state(9) == "hang" and not solidNow(9) and root.Slab9:GetAttribute("N") == n0 + 1 and root.Slab9:GetAttribute("Y") == 34)
	pass(1.05)
	local top = T.top(9)
	check("and hangs up there, to be stood on", solidNow(9) and math.abs(top.Y - C.Y - 34) < 0.01 and T.at(top + V3.new(0, 3, 0)) == 9)
	-- (its blocks are where T.ground says, leaning or not)
	local off = 0
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		local p = top + V3.new(math.cos(a) * 17, 20, math.sin(a) * 17)
		local y = T.ground(p)
		local near = math.huge
		for _, b in blocks(9) do
			local q = b.CFrame:PointToObjectSpace(V3.new(p.X, y or 0, p.Z))
			if math.abs(q.X) <= b.Size.X / 2 + 0.01 and math.abs(q.Z) <= b.Size.Z / 2 + 0.01 then
				near = math.min(near, math.abs(q.Y - b.Size.Y / 2))
			end
		end
		off = math.max(off, near)
	end
	check("the height it says is the height of its blocks", off < 0.06, off)
	check("under it there is a hole", T.ground(C + V3.new(Lay.TILES[9].x, 3, Lay.TILES[9].z)) == nil)
	check("nobody is put back on one that hangs while others lie still", T.firm(top + V3.new(0, 3, 0)) == false and math.abs(T.safe(top).Y - C.Y) < 0.01)
	T.mend(9)
	check("home again it holds from the first moment (they fall onto it)", T.state(9) == "on" and solidNow(9) and math.abs(T.top(9).Y - C.Y) < 0.01)

	-- somebody in the way
	T.drop(12)
	local at12 = T.top(12)
	local who = { at = at12 + V3.new(1, -2, 1) }
	local lifted = 0
	who.lift = function(to)
		lifted += 1
		who.at = to
	end
	there = { who }
	T.mend(12, 0.5)
	pass(0.9)
	check("it waits while somebody is where it has to be", not solidNow(12) and lifted == 0)
	pass(1.6)
	check("and then sets them on top, never inside", solidNow(12) and lifted == 1 and who.at.Y > at12.Y + 3, who.at.Y - at12.Y)
	T.drop(12)
	who.at = at12 + V3.new(0, -2, 0)
	T.mend(12, 0.5)
	pass(0.8)
	who.at = at12 - V3.new(0, 30, 0)
	pass(0.2)
	check("who falls through is let through first", solidNow(12) and lifted == 1)
	there = {}

	-- however much is broken, something holds
	local no = 0
	for i = 1, 37 do
		no += if T.drop(i) then 0 else 1
	end
	check("the last three never give way", #T.solid() == Tiles.LEAST and no == Tiles.LEAST, no)
	check("and the way back is one of them", T.at(T.safe(C) + V3.new(0, 3, 0)) ~= nil)
	check("nor do they climb away", T.hang(T.solid()[1], 30) == false)
	T.mend()
	pass(2)
	check("all of it put back", #T.solid() == 37)

	-- a storm of orders in any order: it ends well, and no slab is ever inside anybody
	local rng = Random and Random.new(4) or nil
	local seed = 7
	local function r(n: number): number
		seed = (seed * 16807) % 2147483647
		return seed % n + 1
	end
	local walkers = {}
	for k = 1, 4 do
		local w: any = { at = C + V3.new(k * 17 - 40, 3, k * 9 - 20) }
		w.lift = function(to)
			w.at = to
		end
		walkers[k] = w
	end
	there = walkers
	local stuck, least = 0, 99
	for step = 1, 900 do
		local i = r(37)
		local what = r(6)
		if what == 1 then
			T.warn(i, r(20) / 10, if r(2) == 1 then { drop = { back = r(4) } } else { hang = 12 + r(40), tilt = r(20) - 10, stay = r(4) })
		elseif what == 2 then
			T.drop(i, { back = r(5) })
		elseif what == 3 then
			T.hang(i, 12 + r(50), { -- (lower, and it is a wall to walk against)
				 tilt = r(30) - 15, secs = r(12) / 10 })
		elseif what == 4 then
			T.mend(i)
		end
		pass(0.1)
		least = math.min(least, #T.solid())
		for _, w in walkers do
			local y = T.ground(w.at)
			if y and w.at.Y - y < 3.6 then
				w.at = V3.new(w.at.X + r(5) - 3, y + 3, w.at.Z + r(5) - 3)
			else
				w.at = V3.new(w.at.X, math.max(w.at.Y - 6, if y then y + 3 else -1e9), w.at.Z)
			end
			if w.at.Y < C.Y - 12 and not T.ground(w.at) then
				w.at = T.safe(w.at) + V3.new(0, 3.5, 0)
			end
			for _, s in T.slabs do
				if s.holds then
					local q = s.cf:PointToObjectSpace(w.at)
					if Tiles.over(q.X, q.Z, -0.5) and q.Y - 3 < -1.4 and q.Y + 2 > -Lay.THICK then
						stuck += 1
					end
				end
			end
		end
	end
	check("a storm of orders: always something to stand on, nobody ever in the stone", least >= Tiles.LEAST and stuck == 0, least .. "/" .. stuck)
	T.mend()
	pass(5)
	check("and it is whole again after it", #T.solid() == 37 and T.state(20) == "on")
	T.drop(4, { back = 1 })
	T.stop()
	pass(5)
	check("stop: nothing of it is left, and nothing comes back", #root:GetChildren() == 0 and #T.solid() == 0)
	do
		-- (everybody has left, and the Gate is taken away while its slabs are still on their way)
		local room = I.new("Model")
		room.Parent = World
		local D = Tiles.new(room, C, { bodies = function()
			return {}
		end })
		D.drop(3, { back = 0.5 })
		D.hang(5, 20, { secs = 1, stay = 1 })
		D.warn(8, 0.4, { drop = { back = 1 } })
		D.mend(3, 1)
		pass(0.2)
		room:Destroy()
		local ok, err = pcall(function()
			pass(6)
			D.drop(9, { back = 1 })
			D.hang(10, 5, {})
			D.warn(11, 1)
			D.mend()
			pass(6)
			D.stop()
		end)
		check("the Gate goes while its slabs are on their way: nothing is moved any more, no error", ok, err)
	end
end


-- ═════ THE STONE ═════
if not only or only == "stone" then
	print("THE STONE")
	local Stone = Loader.require(Loader.preload(Loader.node("src/client", "Client", nil)).Beneath.Stone)
	local ask: { any } = {}
	for v = 1, Stone.SLABS do
		table.insert(ask, { "slab", v, nil, 900 })
	end
	for v = 1, 4 do
		for _, q in { { "land", { w = 92, l = 60, deep = 24, lines = 1 }, 2400 }, { "stone", { r = 13 }, 700 }, { "pillar", { high = 190, r = 6 }, 1100 }, { "pillar", { high = 60, r = 4, broken = true }, 1100 }, { "arch", { span = 72 }, 500 }, { "wall", { w = 44, high = 64, niche = 15 }, 900 }, { "plinth", nil, 400 }, { "stair", nil, 500 }, { "link", nil, 400 }, { "link", { broken = true }, 400 }, { "ring", { R = 20, arc = 2.4 }, 900 }, { "gear", { R = 9, wide = 3, thick = 3, teeth = true, core = true }, 1000 }, { "bolt", nil, 300 }, { "rubble", nil, 80 }, { "shard", nil, 80 }, { "statue", nil, 1200 }, { "ruin", nil, 4200 }, { "sign", nil, 500 }, { "mark", nil, 40 }, { "rift", nil, 120 } } do
			table.insert(ask, { q[1], v, q[2], q[3] })
		end
	end
	for s = -1, 1, 2 do
		table.insert(ask, { "leaf", s, nil, 3500 })
	end
	local bad, most = {}, {}
	local function look(name: string, v: number, m: any, cap: number)
		local function good(x: any): boolean
			if #x.t % 3 ~= 0 or #x.v ~= #x.c then
				return false
			end
			for _, i in x.t do
				if not x.v[i] then
					return false
				end
			end
			for _, p in x.v do
				if p ~= p or p.Magnitude > 1000 then
					return false
				end
			end
			return true
		end
		most[name] = math.max(most[name] or 0, #m.t / 3 + (if m.light then #m.light.t / 3 else 0))
		if not good(m) or (m.light and not good(m.light)) or most[name] > cap or most[name] < 4 then
			table.insert(bad, name .. " " .. v .. ": " .. most[name])
		end
	end
	for _, q in ask do
		look(q[1], q[2], Stone[q[1]](q[2], q[3]), q[4])
	end
	check("every shape is whole, and small enough", #bad == 0, table.concat(bad, ", "))
	-- a slab is the slab you stand on: nothing of it stands over its floor, it covers it, and it goes down 15 to 35
	local flat, deep, out = true, true, 0
	for v = 1, Stone.SLABS do
		local low, pieces = 0, Stone.slabPieces(v)
		for _, p in Stone.slab(v).v do
			flat = flat and p.Y < 0.12
			low = math.min(low, p.Y)
			if p.Y > -0.5 then
				out = math.max(out, math.abs(p.X) - Lay.ACROSS / 2)
			end
		end
		deep = deep and low < -15 and low > -37
		check("slab " .. v .. " breaks into pieces", #pieces >= 6 and #pieces <= 10, #pieces)
	end
	check("their tops are flat, and no wider than what holds you", flat and out < 0.01, out)
	check("broken rock under them, 15 to 35 studs", deep)
	local a, b = Stone.slab(3), Stone.slab(3)
	check("the same number is the same stone", #a.v == #b.v and a.v[50] == b.v[50])
end

-- ═════ THE WAY DOWN ═════
local Ways = Loader.require(shared.Beneath.Ways)
local Place = Loader.require(server.HunterLive.Beneath.Place)
local Gate = Loader.require(shared.Games.BitLeveling.BeneathGate)
local stages = Gate.gates.beneath_1.stages
local function build(seed: number): (any, any)
	local folder = I.new("Folder")
	folder.Parent = World
	return Place.layout({ origin = V3.new(6000, -1600, 6000), parent = folder, seed = seed, rank = 6, stages = stages }), folder
end
local function inside(r: any, p: any): boolean
	local off = p - r.center
	return math.abs(off.X) < r.size.X / 2 - 2 and math.abs(off.Z) < r.size.Y / 2 - 6 and off.Y > -6 and off.Y < r.height
end
if not only or only == "place" then
	print("THE PLACE")
	for seed = 1, 3 do
		local L, folder = build(seed * 37)
		local n = #L.model:GetDescendants()
		check("seed " .. seed .. ": four rooms, all a Gate asks for", #L.rooms == 4 and L.kind == "beneath" and L.entry and L.exit and L.tiles and L.doorsBox and L.plate and L.groundAt and L.firmAt and L.backAt, n .. " things")
		check("  few blocks", n < 420, n)
		local fine = true
		for i = 1, 3 do
			fine = fine and inside(L.rooms[i], L.rooms[i].near + V3.new(0, 2, -8 * (if i == 1 then 1 else 0)))
		end
		check("  each way in lies well inside its own room", fine)
		-- the foes' places: enough for a whole party, each on a plinth, or in the air of the Well
		local ok, far = true, 999
		for i = 1, 3 do
			local s = L.rooms[i].spawns
			ok = ok and #s >= stages[i].foes + 3
			for a, p in s do
				ok = ok and inside(L.rooms[i], p + V3.new(0, 3, 0))
				if i ~= 2 then
					local y = L.groundAt(p + V3.new(0, 3, 0))
					ok = ok and y ~= nil and math.abs(y - p.Y) < 0.1
				end
				for b = 1, a - 1 do
					far = math.min(far, (p - s[b]).Magnitude)
				end
			end
		end
		check("  a place for every foe a full party meets", ok and far > 20, far)
		local still = 0
		for _, q in L.plinths do
			still += if q.wakes then 0 else 1
		end
		check("  and statues that never move, among them", still >= 4, still)
		-- nothing near the plate
		local near = math.huge
		for _, p in L.model:GetDescendants() do
			if p:IsA("BasePart") and not string.find(p.Parent.Name, "Slab") then
				local c = p.CFrame.Position
				local s = p.Size
				near = math.min(near, math.sqrt((c.X - L.plate.X) ^ 2 + (c.Z - L.plate.Z) ^ 2) - math.sqrt(s.X ^ 2 + s.Y ^ 2 + s.Z ^ 2) / 2)
			end
		end
		check("  nothing within 900 studs of the plate's edge", near - Lay.REACH > 900, near - Lay.REACH)
		-- the net: over the edge of the plate, under a stone, before anybody ever stood
		local out = L.plate + V3.new(0, -12, -170)
		check("  over the plate's edge: back on a slab", L.groundAt(out) == nil and L.tiles.at(L.backAt(out, nil) + V3.new(0, 3, 0)) ~= nil)
		local last = L.tiles.top(21)
		L.tiles.drop(21)
		local b = L.backAt(last - V3.new(0, 14, 0), last)
		check("  the slab they stood on is gone: another one", (b - last).Magnitude > 20 and L.tiles.at(b + V3.new(0, 3, 0)) ~= nil)
		check("  and one that is there is where they go back to", (L.backAt(out, L.tiles.top(5)) - L.tiles.top(5)).Magnitude < 0.1)
		local well = L.at + V3.new(0, -300, -540)
		check("  deep in the Well: it is over", L.groundAt(well) == nil and L.groundAt(L.backAt(well, nil) + V3.new(0, 3, 0)) ~= nil)
		L.tiles.stop()
		L.model:Destroy()
		check("  and all of it goes", #folder:GetChildren() == 0)
	end
end

-- ═════ THE PULL, AND WALKING ALL OF THE WAY WITH IT ═════
if not only or only == "pull" then
	print("THE PULL")
	local cframes = CF
	local L = build(5)
	local P, O = L.ways, L.at
	-- what a body can stand on and bump into, from the server's own blocks
	local blocks: { any } = {}
	for _, p in L.model:GetChildren() do
		if p:IsA("BasePart") and p.CanCollide then
			local s = p.Size
			local round = tostring(p.Shape) == "Enum.PartType.Cylinder"
			local c = p.CFrame.Position
			table.insert(blocks, { c = c, round = round, x = (if round then s.Y else s.X) / 2, y = (if round then s.X else s.Y) / 2, z = s.Z / 2, name = p.Name })
		end
	end
	local function over(b: any, p: any, more: number): boolean
		if b.round then
			return (p.X - b.c.X) ^ 2 + (p.Z - b.c.Z) ^ 2 < (b.x + more) ^ 2
		end
		return math.abs(p.X - b.c.X) < b.x + more and math.abs(p.Z - b.c.Z) < b.z + more
	end
	-- (only what is near: asked 240 times a second)
	local near: { any }, nearAt = {}, nil :: any
	local function about(p: any): { any }
		if not nearAt or (nearAt - p).Magnitude > 20 then
			nearAt, near = p, {}
			for _, b in blocks do
				if math.abs(b.c.X - p.X) < b.x + 30 and math.abs(b.c.Z - p.Z) < b.z + 30 and b.c.Y - b.y < p.Y + 40 and b.c.Y + b.y > p.Y - 60 then
					table.insert(near, b)
				end
			end
		end
		return near
	end
	local function floorUnder(p: any, far: number): number?
		local best = nil
		for _, b in about(p) do
			local top = b.c.Y + b.y
			if over(b, p, 0.6) and top <= p.Y - 1.4 and p.Y - 3 - top < far and (not best or top > best) then
				best = top
			end
		end
		return best
	end
	local Air, Plastic = roblox.Enum.Material.Air, roblox.Enum.Material.Plastic
	local Gravity = Loader.require(Loader.preload(Loader.node("src/client", "Client", nil)).Beneath.Gravity)
	local gateModel: any = nil
	local pulls: { any } = {}
	for _, p in L.model:GetChildren() do
		if p.Name == "Pull" then
			table.insert(pulls, { Parent = true, IsDescendantOf = function()
				return true
			end, CFrame = p.CFrame, Size = p.Size, GetAttribute = function(_, k)
				return p:GetAttribute(k)
			end })
		end
	end
	Gravity.tagged = function(tag: string): { any }
		return if tag == "BeneathPull" then pulls elseif tag == "Beneath" and gateModel then { gateModel } else {}
	end
	-- a body: 14 heavy, moved 240 times a second, its client's code only once a frame
	local function body(at: any, speed: number, jump: number): any
		local root: any = { Name = "HumanoidRootPart", CFrame = CF.new(at), AssemblyLinearVelocity = V3.zero, AssemblyMass = 14, Anchored = false }
		local hum: any = { Health = 100, MoveDirection = V3.zero, FloorMaterial = Air, ChangeState = function() end }
		local ch: any = { FindFirstChild = function(_, n)
			return if n == "HumanoidRootPart" then root else nil
		end, FindFirstChildOfClass = function()
			return hum
		end, GetAttribute = function()
			return nil
		end }
		local b: any = { root = root, hum = hum, who = { Character = ch }, speed = speed, jump = jump }
		Gravity.under = function(_ch, p, far)
			local y = floorUnder(p, far)
			return if y then p.Y - 3 - y else nil
		end
		function b.physics(dt: number)
			local n = math.max(1, math.floor(dt * 240 + 0.5))
			local h = dt / n
			for _ = 1, n do
				local p, v = root.CFrame.Position, root.AssemblyLinearVelocity
				local up = -196.2
				for _, f in forces do
					if not f.gone and f.Parent == root then
						up += f.Force.Y / 14
					end
				end
				local y = floorUnder(p, 0.3)
				local stands = y ~= nil and p.Y - 3 - y < 0.25 and v.Y < 6
				local goal = hum.MoveDirection * speed
				local side = V3.new(v.X, 0, v.Z)
				side = side + (goal - side) * (1 - math.exp(-h * (if stands then 14 elseif goal.Magnitude > 0 then 5 else 2)))
				local vy = v.Y + up * h
				if b.leap and stands then
					vy, b.leap = jump, nil
				end
				local q = p + V3.new(side.X * h, 0, side.Z * h)
				for _, w in about(q) do
					local top, low = w.c.Y + w.y, w.c.Y - w.y
					if over(w, q, 1) and p.Y - 3 < top - 1.6 and p.Y + 2 > low then
						q = p
						side = V3.zero
						break
					end
				end
				local ny = q.Y + (v.Y + vy) / 2 * h
				local f = floorUnder(V3.new(q.X, p.Y, q.Z), 4)
				if f and ny - 3 < f and vy <= 0 then
					ny, vy = f + 3, 0
					stands = true
				end
				hum.FloorMaterial = if stands and vy <= 0 then Plastic else Air
				root.CFrame = CF.new(q.X, ny, q.Z)
				root.AssemblyLinearVelocity = V3.new(side.X, vy, side.Z)
			end
		end
		return b
	end
	local function clean()
		Gravity.stop()
		table.clear(forces)
	end

	-- the same jump, the same lift, the same fall at 20, 60 and 144 pictures a second
	local seen: { [string]: { number } } = {}
	local function note(what: string, n: number)
		seen[what] = seen[what] or {}
		table.insert(seen[what], n)
	end
	local well = O + V3.new(Ways.STONES[7][1], Ways.STONES[7][2] + 3, Ways.STONES[7][3])
	for _, fps in { 20, 60, 144 } do
		local dt = 1 / fps
		clean()
		local b = body(well, 20, 68)
		for _ = 1, fps do
			clock += dt
			Gravity.step(dt, b.who, clock)
			b.physics(dt)
		end
		b.leap = true
		local high, t = 0, 0
		repeat
			clock += dt
			t += dt
			Gravity.step(dt, b.who, clock)
			b.physics(dt)
			high = math.max(high, b.root.CFrame.Position.Y - well.Y)
		until b.hum.FloorMaterial ~= Air or t > 9
		note("a jump in the Well: how high", high)
		note("a jump in the Well: how long", t)
		-- the Gate's own: up for 2 seconds and a half, and down again
		clean()
		b = body(L.plate + V3.new(3, 3, 3), 20, 68)
		local plate = { x = 999, y = 3, z = 999, c = L.plate - V3.new(0, 3, 0), name = "Plate" }
		table.insert(blocks, plate)
		nearAt = nil
		local from = clock + 0.5
		gateModel = { GetAttribute = function(_, k)
			return ({ PullG = 40, PullFrom = from, PullUntil = from + 2.5, Origin = O } :: any)[k]
		end }
		local top, last, hit = 0, 0, 0
		t = 0
		repeat
			clock += dt
			t += dt
			Gravity.step(dt, b.who, clock)
			last = b.root.AssemblyLinearVelocity.Y
			b.physics(dt)
			top = math.max(top, b.root.CFrame.Position.Y - L.plate.Y - 3)
		until t > 2 and b.hum.FloorMaterial ~= Air or t > 12
		hit = -last
		note("falling up: how high", top)
		note("falling up: how long until you stand", t)
		note("and how hard you come down", hit)
		gateModel = nil
		for _ = 1, 20 do
			clock += dt
			Gravity.step(dt, b.who, clock)
			b.physics(dt)
		end
		local left = 0
		for _, f in forces do
			left += if f.gone then 0 else 1
		end
		check("at " .. fps .. " a second: it has let go of you, nothing of it is left on you", left == 0 and math.abs(Gravity.g() + 196.2) < 0.01)
		table.remove(blocks, #blocks)
		nearAt = nil
	end
	for what, l in seen do
		local lo, hi = math.min(table.unpack(l)), math.max(table.unpack(l))
		check(what .. ": the same at 20, 60 and 144", (hi - lo) / math.max(hi, 1) < 0.06, string.format("%.1f %.1f %.1f", l[1], l[2], l[3]))
	end
	check("you come down softly", math.max(table.unpack(seen["and how hard you come down"])) < 52)

	-- from the way in to the doors, on foot, with the weakest legs that may come and with the best
	local Fall = { deep = 9 }
	for _, who in { { "a C-rank's legs", 20, 68 }, { "an S-rank's, running", 42, 86 } } do
		for _, fps in { 20, 60, 144 } do
			clean()
			local dt = 1 / fps
			local b = body((CF.new(O) * P.entry).Position, who[2], who[3])
			local safe, falls, t0, zoneAt = b.root.CFrame.Position - V3.new(0, 3, 0), 0, clock, { 0, 0, 0 }
			local lost, fellAt = nil, ""
			for k, s in P.steps do
				local goal = O + s.at
				local since = clock
				local hop = 0
				while true do
					clock += dt
					local p = b.root.CFrame.Position
					local to = V3.new(goal.X - p.X, 0, goal.Z - p.Z)
					local d = to.Magnitude
					local stands = b.hum.FloorMaterial ~= Air
					if if s.lift then d < 9 else stands and d < 9 and math.abs(p.Y - 3 - goal.Y) < 3 then
						break
					end
					-- (they steer for the place, let go of the keys over it, and jump at an edge)
					local dir = if d > 1.5 then to.Unit else V3.zero
					local v = b.root.AssemblyLinearVelocity
					if not stands then
						local drift = V3.new(v.X, 0, v.Z).Magnitude
						if d < drift * 0.22 + 2 then
							dir = V3.zero
						end
					elseif d > 9 then
						local ahead = floorUnder(p + dir * 2.4, 3)
						if (not ahead or ahead < p.Y - 5) and Gravity.g() < 0 and not (s.zone == 3 and goal.Y > p.Y + 20) and not (s.zone == 3 and goal.Y < p.Y - 30) then
							b.leap = true
							hop += 1
						elseif ahead and ahead > p.Y - 2.6 then
							b.leap = true
						end
					end
					b.hum.MoveDirection = dir
					Gravity.step(dt, b.who, clock)
					b.physics(dt)
					-- the fall net, as it runs in the Gate
					p = b.root.CFrame.Position
					local y = L.groundAt(p)
					if y and y <= p.Y + 1 then
						if p.Y - y < 4 and b.hum.FloorMaterial ~= Air then
							safe = V3.new(p.X, y, p.Z)
						end
					elseif p.Y < L.backAt(p, safe).Y - Fall.deep then
						falls += 1
						fellAt = string.format("fell on the way to step %d, %s, at %s", k, tostring(s.at), tostring(p - O))
						b.root.CFrame = CF.new(L.backAt(p, safe) + V3.new(0, 3.5, 0))
						b.root.AssemblyLinearVelocity = V3.zero
					end
					if clock - since > 25 then
						lost = string.format("step %d (stretch %d) at %s, wanted %s", k, s.zone, tostring(p - O), tostring(s.at))
						break
					end
				end
				if lost then
					break
				end
				zoneAt[s.zone] += clock - since
			end
			check(string.format("%s, %d a second: all the way to the doors, never put back", who[1], fps), not lost and falls == 0, lost or string.format("%.0f s: %.0f, %.0f, %.0f; %d falls %s", clock - t0, zoneAt[1], zoneAt[2], zoneAt[3], falls, fellAt))
			if not lost then
				local q = L.doorsBox.cf:PointToObjectSpace(b.root.CFrame.Position)
				check("  and it stands before them", math.abs(q.X) < L.doorsBox.size.X / 2 and math.abs(q.Y) < L.doorsBox.size.Y / 2 and math.abs(q.Z) < L.doorsBox.size.Z / 2)
			end
		end
	end
	clean()
	local _ = cframes
end

-- ═════ WHAT THE CLIENT LAYS OVER IT ═════
if not only or only == "look" then
	print("THE LOOK")
	local client = Loader.preload(Loader.node("src/client", "Client", nil))
	local Mood = Loader.require(shared.Beneath.Mood)
	local Moods = Loader.require(shared.Hunter.WorldMoods)
	local Stone = Loader.require(client.Beneath.Stone)
	local k = Stone.LOOK.black
	check("the floor's color in the light's sums is the stone's", math.abs(Mood.FLOOR.R - k.R * Stone.FLOOR) < 0.02 and math.abs(Mood.FLOOR.B - k.B * Stone.FLOOR) < 0.02)
	for name, m in Mood.STAGES do
		local f = Mood.FLOOR
		if name == "white" then -- (its stone is darker there)
			local w, b = Loader.require(client.Beneath.Place).WHITEFLOOR, Stone.LOOK.black
			f = roblox.Color3.new(f.R * w.R / b.R, f.G * w.G / b.G, f.B * w.B / b.B)
		end
		local y = Moods.floorLight(m, f)
		check("you can see where you walk: " .. name, y >= Moods.FLOOR, string.format("%.3f", y))
	end

	local View = Loader.require(client.Beneath.Place)
	local veil: { [string]: boolean } = {}
	View.still = true
	View.clock = function()
		return clock
	end
	View.make = function(m: any, mat: any): any
		local lo, hi = m.v[1], m.v[1]
		for _, p in m.v do
			lo = V3.new(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
			hi = V3.new(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
		end
		local p = I.new("MeshPart")
		p.Size, p.Material = hi - lo, mat
		p:SetAttribute("Mid", (lo + hi) / 2)
		p:SetAttribute("Tris", #m.t / 3)
		return p
	end
	View.veil = function(p: any, n: number)
		p:SetAttribute("Veil", n)
	end
	local _ = veil
	local most = { low = { 620, 52000 }, medium = { 950, 100000 }, high = { 1300, 160000 } }
	-- (and the statues in their meshes: as many as client/KitDresser dresses at once, within so many studs)
	local worn = { low = { 5, 55 }, medium = { 12, 90 }, high = { 64, 170 } }
	local Kit = Loader.require(shared.Hunter.MonsterKit)
	local heavy = 0
	for _, g in Kit.groups("sys_vigil") do
		heavy += g.nt
	end
	for _, lv in { "low", "medium", "high" } do
		if process.args[2] and process.args[2] ~= lv then
			continue
		end
		View.level = lv
		local L = build(7)
		local began = #World:GetDescendants()
		local G
		check(lv .. ": it is laid over the Gate", View.dress(L.model))
		G = View.parts()
		local O = L.at
		local parts, tris, body, worst = 0, 0, 0, ""
		local bare: { string } = {}
		local unseen, walls = 0, 0 -- (blocks under our stone; those of them the camera still takes for a wall or a floor)
		for _, s in L.ways.steps do
			local me = O + s.at + V3.new(0, 3, 0)
			View.step(0.3, clock, me + V3.new(0, 6, 12), me)
			local n, t = 0, 0
			for _, p in G.folder:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					n += 1
					t += p:GetAttribute("Tris") or 12
				end
			end
			local dressed = 0
			for _, q in G.statues do
				if q.thing and dressed < worn[lv][1] and (q.at - me).Magnitude < worn[lv][2] then
					dressed += 1
				end
			end
			body = math.max(body, dressed)
			t += dressed * heavy
			if t > tris then
				worst = string.format("stretch %d, %d studs along", s.zone, -s.at.Z)
			end
			parts, tris = math.max(parts, n), math.max(tris, t)
			for _, p in L.model:GetChildren() do
				local b = p:IsA("BasePart") and L.ways.blocks[p:GetAttribute("N") or 0]
				if b and b.zone == s.zone and p:GetAttribute("Veil") ~= 1 and #bare < 4 then
					table.insert(bare, p.Name)
				end
				if b and p:GetAttribute("Veil") == 1 then
					unseen += 1
					walls += if p:GetAttribute("KitHidden") then 1 else 0
				end
			end
		end
		-- the statues (one on every plinth; the first few go once the server has said how many it woke)
		do
			View.undress()
			View.dress(L.model)
			G = View.parts()
			local spot = O + L.ways.steps[1].at + V3.new(0, 5, 0)
			local function standing(): number
				local n = 0
				for _, q in G.statues do
					n += if q.zone == 1 and q.thing then 1 else 0
				end
				return n
			end
			View.step(0.3, clock, spot, spot, V3.new(0, 0, -1))
			local all = standing()
			local mine
			for _, q in G.statues do
				mine = if q.wakes == 1 and q.zone == 1 then q else mine
			end
			check("  a statue on every plinth of the Hall", all == 12 and mine ~= nil, all)
			L.model:SetAttribute("Stand1", 4)
			local near = mine.at + V3.new(0, 2, 24)
			View.step(0.3, clock, near, near, V3.new(0, 0, -1))
			check("  four of them are foes: one you look at from near doesn't change", mine.thing ~= nil, standing())
			do
				local real = View.twin
				View.twin = function(p: any)
					return if (p - mine.at).Magnitude < 1 then 0.05 else nil
				end
				View.step(0.3, clock, near, near, V3.new(0, 0, -1))
				check("  nor while the living one stands in the very same place", mine.thing ~= nil)
				View.twin = real
			end
			View.step(0.3, clock, near, near, V3.new(0, 0, 1))
			check("  and behind your back it does, just those four", mine.thing == nil and standing() == 8, standing())
			L.model:SetAttribute("Stand1", 6)
			for _, q in G.statues do
				mine = if q.wakes == 6 and q.zone == 1 then q else mine
			end
			near = mine.at + V3.new(0, 2, 24)
			View.step(0.3, clock, near, near, V3.new(0, 0, -1))
			local held = mine.thing ~= nil
			for _, q in G.statues do
				if q.wakes == 5 and q.zone == 1 then
					local real = View.twin
					View.twin = function(p: any)
						return if (p - q.at).Magnitude < 1 then 2.4 else nil
					end
					local by = q.at + V3.new(0, 2, 24)
					View.step(0.3, clock, by, by, V3.new(0, 0, -1))
					View.twin = real
					check("  but never two side by side on one plinth", q.thing == nil)
				end
			end
			View.on({ cue = "wake", body = { GetPivot = function()
				return CF.new(mine.at + V3.new(1, 4, 0))
			end } })
			check("  more players, more of them; one that steps down leaves an empty plinth", held and mine.thing == nil)
			L.model:SetAttribute("Stand1", nil)
			View.undress()
			View.dress(L.model)
			G = View.parts()
		end
		check("  the whole way down, no plain block is left to be seen", #bare == 0, table.concat(bare, ", "))
		check("  and never more than this device can bear", parts < most[lv][1] and tris < most[lv][2], parts .. " parts, " .. tris .. " triangles, with up to " .. body .. " statues of " .. heavy .. ", most at " .. worst)
		-- the plate
		local me = L.plate + V3.new(0, 3, 60)
		local eye = me + V3.new(0, 8, 16)
		local function frames(secs: number)
			for _ = 1, math.floor(secs / 0.05 + 0.5) do
				pass(0.05)
				View.step(0.05, clock, eye, me)
			end
		end
		check("  what isn't seen under our stone still stops the camera", unseen > 0 and walls == unseen, walls .. " of " .. unseen)
		frames(1)
		do
			local lying = 0
			for _, d in L.model:GetDescendants() do
				lying += if d.Name == "Block" and d:GetAttribute("KitHidden") then 1 else 0
			end
			check("  and so does the plate", lying > 30, lying)
		end
		check("  behind you it has gone: only the plate is there", G.zones[1] == nil and G.zones[2] == nil and G.zones[3] == nil and G.zones[4] ~= nil)
		check("  a slab that lies still is never moved", next(G.busy) == nil)
		local function at(i: number): any
			local s = G.slabs[i]
			return s.part.CFrame.Position - (s.turn * CF.new(s.mid)).Position
		end
		local function out(i: number): number
			local s = G.slabs[i]
			local p = L.tiles.top(i)
			return (V3.new(p.X, p.Y, p.Z) - (s.part.CFrame * CF.new(-s.mid)).Position).Magnitude
		end
		local far = 0
		for i in Lay.TILES do
			far = math.max(far, out(i))
		end
		check("  every slab is drawn where it holds you", far < 0.01, far)
		L.tiles.warn(3, 1)
		G.busy[3] = true -- (attributes say so by themselves in the game)
		frames(0.5)
		check("  one that is about to go shows it: its cracks burn, it trembles", G.slabs[3].web ~= nil and out(3) < 0.4 and out(3) > 0.001, out(3))
		L.tiles.drop(3)
		G.busy[3] = true
		frames(0.4)
		local set = G.slabs[3].pieces
		check("  it breaks along its cracks and falls", set ~= nil and #set >= 6 and set[1].part.CFrame.Position.Y < L.plate.Y - 8 and G.slabs[3].part:GetAttribute("Veil") == 1)
		frames(2.5)
		check("  and is gone", G.slabs[3].pieces == nil and next(G.busy) == nil and set[1].part:GetAttribute("Veil") == 1)
		L.tiles.mend(3, 1)
		G.busy[3] = true
		frames(0.6)
		check("  its pieces fly back", G.slabs[3].pieces ~= nil)
		frames(2)
		check("  and it is whole", G.slabs[3].pieces == nil and G.slabs[3].part:GetAttribute("Veil") == 0 and out(3) < 0.01, out(3))
		L.tiles.hang(5, 16, { tilt = 9, turn = 40, secs = 0.8 })
		G.busy[5] = true
		frames(3)
		check("  one that hangs is drawn where it can be stood on", out(5) < 0.01 and L.tiles.top(5).Y > L.plate.Y + 15, out(5))
		-- all of them at once
		for i = 1, 34 do
			L.tiles.drop(i, { back = 3 })
			G.busy[i] = true
		end
		frames(0.5)
		local pieces = 0
		for _, s in G.slabs do
			pieces += if s.pieces then #s.pieces else 0
		end
		check("  nearly all of them at once: no more pieces than this device can bear", pieces <= ({ low = 50, medium = 120, high = 340 })[lv], pieces)
		pass(3)
		for i = 1, 34 do
			G.busy[i] = true
		end
		frames(4)
		far = 0
		for i in Lay.TILES do
			far = math.max(far, out(i))
		end
		check("  and all of them lie where they belong again", far < 0.01 and G.broken == 0, far)
		-- what it sounds like: never as loud as a blow of THE SYSTEM's, and not once for every slab
		do
			local said, loud = 0, {}
			View.heard = function(name: string, volume: number?)
				said += 1
				loud[name] = math.max(loud[name] or 0, volume or 1)
			end
			clock += 1
			for i = 1, 30 do
				L.tiles.drop(i, { back = 1 })
				G.busy[i] = true
			end
			frames(0.1)
			local first = said
			pass(1)
			for i = 1, 30 do
				G.busy[i] = true
			end
			frames(0.3)
			pass(3)
			for i = 1, 30 do
				G.busy[i] = true
			end
			frames(1)
			View.heard = nil
			local sfx = fs.readFile("src/client/WorldSfx.luau")
			local function base(name: string): number
				return tonumber(string.match(sfx, 'S%("' .. string.gsub(name, "%.", "%%.") .. '", { vol = ([%d%.]+)')) or 1
			end
			-- (its own blows: what its looks say they hit with, from THE SYSTEM on)
			local looks = fs.readFile("src/client/Beneath/FightLooks.luau")
			local quiet, its, which = math.huge, 0, ""
			for name, vol in string.gmatch(string.sub(looks, (string.find(looks, "══ THE SYSTEM ══", 1, true))), 'hit = { "([%a%.]+)", ([%d%.]+)') do
				if string.sub(name, 1, 6) ~= "blade." and string.sub(name, 1, 4) ~= "bow." then -- (its copies' are not its own)
					its += 1
					if base(name) * tonumber(vol) < quiet then
						quiet, which = base(name) * tonumber(vol), name
					end
				end
			end
			local mine, kinds = 0, 0
			for name, vol in loud do
				kinds += 1
				mine = math.max(mine, base(name) * vol)
			end
			local src = fs.readFile("src/client/Beneath/Place.luau")
			for name, vol in string.gmatch(src, 'sound%("([%a%.]+)".-{ volume = ([%d%.]+)') do
				mine = math.max(mine, base(name) * tonumber(vol))
			end
			check("  thirty slabs at once are two sounds, not thirty", first >= 1 and first <= 2, first)
			check("  none as loud as the quietest blow of THE SYSTEM's", kinds >= 2 and its > 8 and mine < quiet * 0.9 and not string.find(src, "{ vol = ", 1, true), string.format("%.3f against %.3f, %s; %d of its blows, %d kinds of mine", mine, quiet, which, its, kinds))
		end
		-- its states
		L.model:SetAttribute("SysPlace", "white")
		frames(4)
		local seen = 0
		for _, q in G.things do
			seen += if q.part.Transparency < 0.5 then 1 else 0
		end
		check("  the white: signs, tears, and parts of the place are gone", G.white ~= nil and G.w == 1 and #G.white.signs >= 5 and #G.white.rifts >= 3 and G.white.shell.Transparency < 0.05 and G.far.Transparency > 0.95 and seen < #G.things * 0.7, seen .. " of " .. #G.things)
		L.model:SetAttribute("SysPlace", "over")
		frames(9)
		seen = 0
		for _, q in G.things do
			seen += if q.part.Transparency < 0.98 then 1 else 0
		end
		for _, q in G.hung do
			seen += if q.part.Transparency < 0.98 then 1 else 0
		end
		local most = 0
		for _, q in G.rise do
			most += if q.e.Enabled then q.e.Rate * 5.5 else 0
		end
		check("  over: it goes up in bits, as many as this device can bear", most > ({ low = 500, medium = 1000, high = 1500 })[lv] and most < 2400, math.floor(most))
		check("  over: it has all come apart, but for the floor under you", seen == 0 and G.white.shell.Transparency > 0.95 and G.slabs[1].part.Transparency == 0, seen)
		L.model:SetAttribute("SysPlace", "dark")
		frames(9)
		check("  and the dark again, for the next try", G.w == 0 and G.v == 0 and G.things[1].part.Transparency < 0.05 and G.hung[1].part.Transparency < 0.05 and not G.rise[1].e.Enabled and G.settled)
		View.undress()
		check("  all of it goes, and the server's blocks are as they were", #World:GetDescendants() == began, #World:GetDescendants() - began)
		L.tiles.stop()
		L.model:Destroy()
	end
end

-- ═════ THE SKY COMES BACK ═════ however the place is left
if not only or only == "sky" then
	print("THE SKY")
	Loader.clear() -- (WorldLight takes its sky when it is loaded: not the one of the parts before)
	local client = Loader.preload(Loader.node("src/client", "Client", nil))
	-- a city's sky, as a player has it up there
	local Lighting, Terrain = I.new("Folder"), I.new("Folder")
	local sky, clouds, air = I.new("Sky"), I.new("Clouds"), I.new("Atmosphere")
	sky.CelestialBodiesShown, sky.StarCount, sky.SunAngularSize = true, 2400, 11
	clouds.Enabled, clouds.Cover = true, 0.44
	sky.Parent, air.Parent, clouds.Parent = Lighting, Lighting, Terrain
	local me: any = { at = nil }
	local real = Loader.globals.game.GetService
	local space = setmetatable({ Terrain = Terrain, GetServerTimeNow = function()
		return clock
	end, FindFirstChild = function()
		return nil
	end }, { __index = World })
	local light = setmetatable({}, { __index = function(_, k)
		local v = (rawget(me, "light") or {})[k]
		if v ~= nil then
			return v
		end
		local f = (Lighting :: any)[k]
		return if type(f) == "function" then function(_, ...)
			return f(Lighting, ...)
		end else f
	end, __newindex = function(_, k, v)
		me.light = me.light or {}
		me.light[k] = v
	end }) :: any
	for k, v in { ClockTime = 14, Brightness = 2, ExposureCompensation = 0, EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1, FogStart = 0, FogEnd = 9000, Ambient = roblox.Color3.new(0.5, 0.5, 0.5), OutdoorAmbient = roblox.Color3.new(0.5, 0.5, 0.5), FogColor = roblox.Color3.new(1, 1, 1) } do
		light[k] = v
	end
	Loader.globals.game = { GetService = function(a, name)
		if name == "Lighting" then
			return light
		elseif name == "Workspace" and not me.built then
			return space
		end
		return real(a, name)
	end }
	local WL = Loader.require(client.WorldLight)
	WL.begin()
	local function looks(): string
		return string.format("clouds %s, sun and stars %s, hour %.1f", tostring(clouds.Enabled), tostring(sky.CelestialBodiesShown), light.ClockTime)
	end
	local function bare(): boolean
		return clouds.Enabled == false and sky.CelestialBodiesShown == false
	end
	local function up(): boolean
		return clouds.Enabled == true and sky.CelestialBodiesShown == true and sky.StarCount == 2400 and sky.SunAngularSize == 11
	end
	WL.step(0.1)
	check("in the city there is a sky", up(), looks())
	local city = light.ClockTime
	local function down(stage: string?)
		WL.enter("beneath", nil, nil, 6)
		WL.stretch(stage)
		WL.step(0.1)
	end
	for _, name in { "hall", "well", "gallery", "doors", "dark", "white", "over" } do
		down(name)
		for _ = 1, 40 do
			WL.step(0.1)
		end
		check("no sky in any light down there: " .. name, bare(), looks())
	end
	do
		-- (the plate turns white in the middle of a fight, and back: a screen that goes dark then is a death)
		local Own = Loader.require(shared.Beneath.Mood)
		down("dark")
		local least, hour = math.huge, 0
		for _, name in { "white", "over", "dark", "white" } do
			WL.stretch(name)
			for _ = 1, 60 do
				WL.step(1 / 30)
				least = math.min(least, light.ExposureCompensation)
			end
			hour = math.max(hour, math.abs(light.ClockTime - Own.get(name).clock))
		end
		check("the plate turns white and dark again: never a dark moment in between", least > 0.3, string.format("least %.2f", least))
		check("  its hour is there at once, and the places' own lists are as they were", hour < 0.01 and Own.get("dark").clock == 0 and Own.get("white").clock == 14, hour)
	end
	WL.leave()
	WL.step(0.1)
	check("the way out: it is back at the first look", up() and math.abs(light.ClockTime - city) < 0.01, looks())
	down("white")
	WL.enter("redforest", nil, nil, 6)
	WL.step(0.1)
	check("another Gate right after: it has its own again", up(), looks())
	WL.leave()
	down("dark")
	WL.finish()
	check("the whole light switched off down there: it is back", up() and light.ClockTime == 14, looks())
	WL.begin()
	-- (clouds somebody had turned off before stay off)
	clouds.Enabled = false
	down("dark")
	WL.leave()
	WL.step(0.1)
	check("clouds that were off before are still off after", clouds.Enabled == false and sky.CelestialBodiesShown == true)
	clouds.Enabled = true

	-- who takes it down, and when: client/Beneath/Place.ask, with the dungeon's light as client/DungeonMood would set it
	me.built = true -- (what is built down there needs a real one to stand in)
	local View = Loader.require(client.Beneath.Place)
	local forced: any = nil
	local Mood = Loader.require(client.DungeonMood)
	Mood.force = function(m: any)
		forced = m
		if m then
			WL.enter(m:GetAttribute("Theme"), m:GetAttribute("RoomTint"), nil, tonumber(m:GetAttribute("Rank"))) -- (as DungeonMood's enter does)
		else
			WL.leave()
		end
	end
	View.still, View.level = true, "low"
	View.make = function(m: any)
		local p = I.new("MeshPart")
		p.Size = V3.new(4, 4, 4)
		p:SetAttribute("Mid", V3.zero)
		p:SetAttribute("Tris", #m.t / 3)
		return p
	end
	View.veil = function() end
	local function visit(): any
		local L = build(9)
		L.model:AddTag("Beneath")
		View.find = function(p: any)
			return if L.model.Parent and (p - L.at).Magnitude < 4000 then L.model else nil
		end
		local at = L.at + L.ways.steps[2].at + V3.new(0, 3, 0)
		View.ask(0.5, at)
		View.step(0.3, clock, at, at)
		WL.step(0.1)
		return L
	end
	local function over(L: any)
		if L.model.Parent then
			L.tiles.stop()
			L.model:Destroy()
		end
	end
	local HOME = V3.new(90000, 10, 0)
	local function gone(): boolean
		WL.step(0.1)
		return View.parts() == nil and forced == nil and up()
	end
	local L = visit()
	check("you are in: it is dressed, and there is no sky", View.parts() ~= nil and bare(), looks())
	View.ask(0.5, HOME)
	check("dead, and back in the city: the sky is there in half a second", gone(), looks())
	over(L)
	L = visit()
	for _ = 1, 10 do
		View.ask(0.5, nil)
	end
	check("dead for five seconds, not yet back: it waits for you", View.parts() ~= nil and bare())
	View.ask(0.5, L.at + V3.new(0, 3, -20))
	check("  and you come back into it", View.parts() ~= nil and bare())
	for _ = 1, 26 do
		View.ask(0.5, nil)
	end
	check("nobody for thirteen seconds: it is taken down", gone(), looks())
	over(L)
	L = visit()
	L.tiles.stop()
	L.model:Destroy()
	View.ask(0.5, nil)
	check("the Gate is closed while you lie there: at once", gone(), looks())
	over(L)
	-- something in it breaks
	L = visit()
	local G = View.parts()
	G.lamps = nil
	local fine = pcall(View.step, 0.3, clock, L.at, L.at)
	check("(a part of it is broken on purpose, and it does fail)", not fine)
	View.ask(0.5, HOME)
	check("something in it has broken: you leave, and the sky is back", gone(), looks())
	over(L)
	L = visit()
	G = View.parts()
	G.cells, G.kit = nil, nil
	pcall(View.ask, 0.5, HOME)
	check("even what takes it down has broken: the sky is back", gone(), looks())
	over(L)
	WL.finish()
	Loader.globals.game = { GetService = real }
end

print(string.format("beneath_place_check: %d ok, %d failed", good, bad))
if bad > 0 then
	process.exit(1)
end
