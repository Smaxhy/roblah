--[[
	NO TWO GATES THE SAME (Games/BitLeveling/DungeonTypes and DungeonPlaces, server/HunterLive/Lineups,
	DungeonShift, DungeonFriends, Engine/HunterWorld's memory):
	  1. how many kinds each rank opens onto, and no way of laying them out first for more than a third
	  2. a Hunter's last five Gates are five kinds of place, at every rank, over and over
	  3. past S: only for a Hunter who holds the upgrade, only its own places, never two the same in five
	  4. at least three line-ups out of every kind's monsters, at every rank it opens at
	  5. B-rank: two places in one Gate, the first half built of and lived in by the other place
	  6. S-rank: what rises and sinks leaves a way round, and nothing rises under anybody
	  7. E-rank: one friendly face a Gate, once
		lune run tests/dungeon_variety_check [1-7]
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local R = require("@lune/roblox")
local loader = require("./loader")
local shared = loader.preload(loader.node("src/shared", "LifeSim", nil))
local services = { ReplicatedStorage = { WaitForChild = function() return shared end } }
loader.globals = table.clone(R)
loader.globals.game = { GetService = function(_, name) return services[name] or {} end }
local delayed: { any } = {}
loader.globals.warn = function() end
loader.globals.task = { delay = function(_t, f) table.insert(delayed, f) end, defer = function(f) f() end, spawn = function(f) f() end, wait = function() end }
local server = loader.preload(loader.node("src/server", "Server", nil))
local T = loader.require(shared.Games.BitLeveling.DungeonTypes)
local HW = loader.require(shared.Engine.HunterWorld)
local V3 = R.Vector3.new
local only = tonumber(process.args[1])
local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. string.sub(tostring(detail), 1, 420) else ""))
	if not ok then
		failures += 1
	end
end
local LETTER = { "E", "D", "C", "B", "A", "S" }
local LEAST = { 16, 18, 24, 26, 24, 24 }
local cfg = { dungeons = T }

if not only or only == 1 then
	print("1. how many kinds, and how they are laid out")
	for r = 1, 6 do
		local n = #(T.candidates({ rank = r, kind = "gate" }))
		check(n >= LEAST[r], string.format("%s-rank Gates open onto %d kinds (%d or more)", LETTER[r], n, LEAST[r]))
	end
	for p = 1, 3 do
		local list = T.candidates({ rank = 6, kind = "gate", plus = p })
		check(#list >= 2, string.format("%s: %d places of its own", T.PLUS[p].mark, #list))
	end
	local first, n = {}, 0
	for _, t in T.list do
		if not t.breakOnly then
			n += 1
			first[t.layouts[1]] = (first[t.layouts[1]] or 0) + 1
		end
	end
	local most, which = 0, ""
	for l, c in first do
		if c > most then
			most, which = c, l
		end
	end
	check(most * 3 <= n, string.format("the commonest way to lay a kind out is %s, for %d of %d (a third at most); a plain chain comes first for %d", which, most, n, first.linear or 0))
end

if not only or only == 2 then
	print("2. no kind twice in five Gates")
	for r = 1, 6 do
		local life: any = { flags = {}, gw = nil }
		local last, again, seen = {}, 0, {}
		local distinct = 0
		for k = 1, 400 do
			local inc = { rank = r, kind = "gate", place = "street", year = 2020, day = k, urban = true, env = "x", monster = "y", placeName = "p" .. k }
			HW.pickDungeon(cfg, inc, HW.kindsOf(life))
			if table.find(last, inc.dungeon) then
				again += 1
			end
			if not seen[inc.dungeon] then
				seen[inc.dungeon] = true
				distinct += 1
			end
			table.insert(last, inc.dungeon)
			if #last > 4 then
				table.remove(last, 1)
			end
			HW.noteKind(life, inc.dungeon)
			HW.noteKind(life, inc.dungeon) -- (the card and the way in both write it down)
		end
		check(again == 0, string.format("%s: 400 Gates, none a kind from the four before it (%d kinds met)", LETTER[r], distinct), again)
	end
end

if not only or only == 3 then
	print("3. past S")
	local rng = 5
	local function roll(): number
		rng = rng * 48271 % 2147483647
		return rng / 2147483647
	end
	local none = 0
	for _ = 1, 200 do
		none += if HW.plusFor(cfg, 0, {}, roll(), roll()) then 1 else 0
	end
	check(none == 0, "without a class upgrade no Gate reads past S")
	for cap = 1, 3 do
		local life: any = { flags = {}, gw = nil }
		local count, over, wrong, again, last = { 0, 0, 0 }, 0, 0, 0, {}
		for k = 1, 600 do
			local plus = HW.plusFor(cfg, cap, HW.kindsOf(life), roll(), roll())
			local inc = { rank = 6, kind = "gate", place = "street", year = 2020, day = k, env = "x", monster = "y", placeName = "q" .. k, plus = plus }
			HW.pickDungeon(cfg, inc, HW.kindsOf(life))
			local t = T.byId[inc.dungeon]
			if plus then
				count[plus] += 1
				over += if plus > cap then 1 else 0
			end
			wrong += if (t.plus or 0) ~= (plus or 0) then 1 else 0
			again += if table.find(last, inc.dungeon) then 1 else 0
			table.insert(last, inc.dungeon)
			if #last > 4 then
				table.remove(last, 1)
			end
			HW.noteKind(life, inc.dungeon)
		end
		check(over == 0 and wrong == 0 and again == 0 and count[cap] > 60, string.format("holding %s: of 600 S-rank Gates %d read S+, %d SS+, %d SSS+, each in its own places, none twice in five", T.PLUS[cap].mark, count[1], count[2], count[3]), string.format("over %d, wrong place %d, again %d", over, wrong, again))
	end
end

if not only or only == 4 then
	print("4. who comes out together")
	local Line = loader.require(server.HunterLive.Lineups)
	local M = loader.require(shared.Hunter.Monsters)
	local B = loader.require(server.HunterLive.DungeonBuilder)
	local bad, least, pairs, support = {}, 99, 0, {}
	for _, t in T.list do
		for _, r in t.ranks do
			local kinds = B.monstersFor(t.id, r)
			local seen, n = {}, 0
			for turn = 1, 5 do
				local out = Line.pick(kinds, M.DEFS, 8, turn, 7, r > 1)
				table.sort(out)
				local key = table.concat(out, " ")
				if not seen[key] then
					seen[key] = true
					n += 1
				end
				if r == 1 then
					for _, k in out do
						local d = M.DEFS[k]
						if d and (d.beh == "caster" or d.beh == "ranged" or d.beh == "healer") and #kinds > 0 then
							local melee = false
							for _, q in kinds do
								local b = M.DEFS[q].beh
								melee = melee or not (b == "caster" or b == "ranged" or b == "healer" or b == "summoner" or b == "leader")
							end
							if melee then
								table.insert(support, t.id .. " " .. k)
							end
						end
					end
				end
			end
			least = math.min(least, n)
			if n < 3 then
				table.insert(bad, string.format("%s %s: %d (%s)", t.id, LETTER[r], n, table.concat(kinds, " ")))
			end
			if #Line.of(kinds, M.DEFS, r > 1) >= 1 and string.sub(Line.of(kinds, M.DEFS, r > 1)[1].id, 1, 4) == "pair" then
				pairs += 1
			end
		end
	end
	check(#bad == 0, string.format("every kind at every rank stands in three different line-ups or more (least %d; %d rosters only pair up)", least, pairs), table.concat(bad, "; "))
	check(#support == 0, "nobody shoots or casts in an E-rank line-up while there is anybody else to send", table.concat(support, "; "))
end

local function plan(id: string, r: number, layout: string, seed: number, first: string?): any
	local B = loader.require(server.HunterLive.DungeonBuilder)
	local stages = B.plan({ rank = r, kind = "raid", seed = seed, stages = { { kind = "halls" }, { kind = "halls" }, { kind = "boss", boss = T.bossFor(id, r) } }, theme = id, layout = layout })
	return B.build({ theme = id, rank = r, seed = seed, origin = V3(0, 0, 0), stages = stages, kind = "raid", first = first }), stages
end

if not only or only == 5 then
	print("5. two places in one Gate")
	local miss = {}
	for id, list in T.BEFORE do
		if not T.byId[id] or not T.byId[id].rankSet[4] then
			table.insert(miss, id)
		end
		for _, f in list do
			if not T.byId[f] or not T.byId[f].rankSet[4] or f == id then
				table.insert(miss, id .. " < " .. f)
			end
		end
	end
	check(#miss == 0, "what can stand before a place is a place B-rank Gates open onto", table.concat(miss, ", "))
	local two = 0
	for s = 1, 1000 do
		two += if T.firstOf("crypt", 4, s) then 1 else 0
	end
	check(two > 600 and two < 800, string.format("about seven in ten (%d of 1,000)", two))
	for _, c in { { "crypt", "descent", "manor" }, { "quarry", "linear", "forge" }, { "library", "maze", "manor" }, { "lichtower", "shaft", "crypt" } } do
		local ok, L, stages = pcall(plan, c[1], 4, c[2], 11, c[3])
		if not ok then
			check(false, c[1] .. " after " .. c[3], L)
			continue
		end
		local a, z, mixed = 0, 0, false
		for _, room in L.rooms do
			if room.place then
				a += 1
				mixed = mixed or z > 0
			else
				z += 1
			end
		end
		local B = loader.require(server.HunterLive.DungeonBuilder)
		check(a >= 2 and z >= 3 and not mixed and not L.rooms[#L.rooms].place and L.parts <= B.budget(stages, 4), string.format("%s, %s: %d halls of %s, then %d of its own; %d parts", c[1], c[2], a, c[3], z, L.parts), string.format("%d %d mixed %s", a, z, tostring(mixed)))
	end
end

if not only or only == 6 then
	print("6. halls that change shape")
	local Shift = loader.require(server.HunterLive.DungeonShift)
	local B = loader.require(server.HunterLive.DungeonBuilder)
	for _, c in { { "leviathan", "descent" }, { "upturned", "field" }, { "glasswood", "field" }, { "throne", "linear" }, { "kingsroad", "linear" }, { "rift", "rush" } } do
		local ok, L = pcall(plan, c[1], 6, c[2], 23)
		if not ok then
			check(false, c[1], L)
			continue
		end
		local halls, pieces, tight, moved, under, spawnIn = 0, 0, {}, 0, 0, 0
		for i, room in L.rooms do
			local list = room.shift
			if not list then
				continue
			end
			halls += 1
			pieces += #list
			for k, o in list do
				for j = k + 1, #list do
					if (V3(o.x, 0, o.z) - V3(list[j].x, 0, list[j].z)).Magnitude < o.r + list[j].r + 8 then
						table.insert(tight, i)
					end
				end
				for _, p in room.spawns do
					if (V3(p.X, 0, p.Z) - V3(o.x, 0, o.z)).Magnitude < 7 then
						spawnIn += 1
					end
				end
			end
			-- a wave: with somebody standing on the first one that is down
			local held = nil
			for _, o in list do
				held = held or (not o.isUp and o or nil)
			end
			local before = {}
			for _, o in list do
				before[o] = o.isUp
			end
			local r = { layout = room, state = "fight" }
			table.clear(delayed)
			Shift.wave({}, r, { say = function() end, moved = function() end, busy = function(_, _, x, z) return held ~= nil and x == held.x and z == held.z end })
			for _, f in delayed do
				f()
			end
			for _, o in list do
				if o == held then
					under += if o.isUp then 1 else 0
				elseif o.isUp ~= before[o] and (o.part.CFrame.Position - (if o.isUp then o.up else o.down).Position).Magnitude < 0.1 then
					moved += 1
				end
				local has = table.find(room.obstacles, o.box) ~= nil
				if has ~= o.isUp then
					table.insert(tight, "steer " .. i)
				end
			end
		end
		check(halls >= 2 and #tight == 0 and under == 0 and spawnIn == 0 and moved == pieces - halls, string.format("%s, %s: %d pieces in %d halls, all of them move but the ones somebody stands on, a way round every one", c[1], c[2], pieces, halls), string.format("tight %s, under %d, on a spawn %d, moved %d", table.concat(tight, " "), under, spawnIn, moved))
	end
	local _ = B
end

if not only or only == 7 then
	print("7. a friendly face")
	local Friends = loader.require(server.HunterLive.DungeonFriends)
	local M = loader.require(shared.Hunter.Monsters)
	local met, wrong = {}, {}
	for id = 1, 36 do
		local said, gave = 0, 0
		local H = Friends.install({ folder = R.Instance.new("Folder"), say = function() said += 1 end, heal = function() end, crystals = function(_, _, n) gave += n end, creature = function(kind) return (M.build(kind)) end })
		local inst: any = { id = id, raid = true, rank = 1, rooms = { 1, 2, 3, 4, 5 } }
		local holder = R.Instance.new("Model")
		for k = 1, 3 do
			H.cleared(inst, { index = k, kind = "halls", layout = { center = V3(0, 0, -60 * k), floorY = 0, near = V3(0, 0, -60 * k + 40), far = V3(0, 0, -60 * k - 40), spawns = { V3(12, 0, -60 * k) }, holder = holder } })
		end
		local n = 0
		for _, c in holder:GetChildren() do
			if c.Name == "GateFriend" then
				n += 1
				local low = math.huge
				for _, p in c:GetDescendants() do
					if p:IsA("BasePart") then
						if p.CanCollide then
							table.insert(wrong, "solid " .. inst.friend)
						end
						low = math.min(low, p.CFrame.Position.Y - p.Size.Y / 2)
					end
				end
				-- (a person is a person like any other: six limbs, real clothes, the look as written)
				local want = Friends.LOOKS[inst.friend]
				if want then
					local who = c:FindFirstChild("Person")
					local cloth = 0
					for _, p in who and who:GetChildren() or {} do
						if p:GetAttribute("GarbMesh") then cloth += 1 end
					end
					if not who or not who:FindFirstChild("Right Leg") or cloth < 6 or not who.HumanoidRootPart.Anchored then
						table.insert(wrong, inst.friend .. " isn't a real person")
					else
						-- (sitting: the legs out in front, the feet not under the floor)
						local leg = who["Right Leg"]
						if who.Torso.CFrame:PointToObjectSpace(leg.CFrame.Position).Z > -0.6 or leg.CFrame.Position.Y < 0.3 then
							table.insert(wrong, inst.friend .. " doesn't sit")
						end
					end
					local clean = loader.require(shared.Hunter.Looks).clean(want)
					for k, v in want do
						if clean[k] ~= v then table.insert(wrong, string.format("%s: no %s %s", inst.friend, k, tostring(v))) end
					end
				end
				if low < -0.6 or low > 4 then
					table.insert(wrong, string.format("%s stands at %.1f", inst.friend, low))
				end
			end
		end
		inst.greet(1 :: any)
		inst.greet(1 :: any)
		inst.greet(2 :: any)
		if gave > 3 or said ~= 3 then
			table.insert(wrong, string.format("%s: %d lines, %d crystals", inst.friend, said, gave))
		end
		said = 1
		if n ~= 1 or said ~= 1 then
			table.insert(wrong, string.format("Gate %d: %d", id, n))
		end
		met[inst.friend] = true
	end
	local kinds = 0
	for _ in met do
		kinds += 1
	end
	check(#wrong == 0 and kinds == #Friends.LIST, string.format("36 E-rank Gates, one each, all %d of them met", kinds), table.concat(wrong, ", "))
	local H = Friends.install({ folder = R.Instance.new("Folder"), say = function() end })
	local inst: any = { id = 2, raid = true, rank = 2, rooms = { 1, 2 } }
	H.cleared(inst, { index = 1, kind = "halls", layout = {} })
	check(inst.friend == nil, "nobody in a D-rank Gate")
end

print(if failures == 0 then "dungeon variety: all ok" else string.format("dungeon variety: %d failed", failures))
process.exit(if failures == 0 then 0 else 1)
