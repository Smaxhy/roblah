--[[
	THE PLACE UNDER THE WORLD (server/HunterLive/Beneath/Tiles and Place, client/Beneath/Gravity; docs/DUNGEON_BENEATH.md).
	  1. the plate: its slabs crack, give way, hang, come home; what holds, where; nobody is ever inside one, and there is
	     always something to stand on; all of it gone after stop()
		lune run tests/beneath_place_check [plate|place|pull]
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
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
Loader.globals = {
	Instance = I, Vector3 = V3, Vector2 = roblox.Vector2, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, warn = print,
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
end

print(string.format("beneath_place_check: %d ok, %d failed", good, bad))
if bad > 0 then
	process.exit(1)
end
