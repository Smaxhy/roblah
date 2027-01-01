--[[
	EVERY MONSTER'S OWN MODEL, MEASURED (Hunter/MonsterKit, Hunter/MonsterPack).
		lune run tests/monster_models_check            the check
		lune run tests/monster_models_check -- --time  how long each kind takes to unpack here
	  1. every kind has a design of its own, and all of its meshes unpack to what the index says
	  2. it stands on the ground (or hangs over it, if it floats), inside its own size
	  3. its triangles and meshes stay in the budget
	  4. IN PLAIN BLOCKS (no meshes allowed, safe mode, a crowd, Low) it is still whole: most of the
	     shape is covered, every limb that has a mesh has a block, and nothing stands out of it
	  5. NO TWO SHARE AN OUTLINE: front and side, as filled shapes, each pair differs
	  6. what changes in a boss's second half is big enough to see from far off
	  7. EVERY BOSS AS IT STANDS IN A FIGHT (tests/boss_stand: grown, in its look, standing, walking,
	     striking, enraged): its feet are on the floor, no joint comes off, the box it is hit in is the
	     body you see, and what it wears over its kind's model stays on it
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local CF, V3 = roblox.CFrame, roblox.Vector3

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
local warnings = {}
local CLIENT = false
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
	task = { spawn = function() end, delay = function() end, wait = function() return 0 end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		elseif name == "Players" then
			return { GetPlayers = function()
				return {}
			end }
		elseif name == "RunService" then
			return { RenderStepped = { Connect = function() end }, Heartbeat = { Connect = function() end }, IsClient = function()
				return CLIENT
			end }
		elseif name == "Workspace" then
			return { GetServerTimeNow = function()
				return 0
			end }
		end
		return {}
	end },
}
local MonsterKit = Loader.require(shared.Hunter.MonsterKit)
local Monsters = Loader.require(shared.Hunter.Monsters)
local sharedGear = Loader.require(shared.Games.BitLeveling.Gear)
local TIME = false
local ONLY: { [string]: boolean }? = nil
for _, a in process.args do
	TIME = TIME or a == "--time"
	if string.sub(a, 1, 5) == "only=" then -- (only=a,b: these bosses as they stand in a fight, and nothing else)
		ONLY = ONLY or {}
		for x in string.gmatch(string.sub(a, 6), "[^,]+") do
			ONLY[x] = true
		end
	end
end
local failures = 0
local function check(ok, msg, list: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and list and list[1] then ": " .. table.concat(list, "; ", 1, math.min(#list, 14)) .. (if #list > 14 then " (+" .. #list - 14 .. ")" else "") else ""))
	if not ok then
		failures += 1
	end
end
local FLOAT = { float = true, swim = true, fly = true, orbit = true, flyer = true, tentacled = true }
local BUDGET, MESHES = 7500, 44
-- (the last two of the endgame: one of each in the world, alone in its hall)
-- (kk_bellows is the last boss of the lava arc, one in its crater: a boss's own 10500, though it is built as a kind. So is
-- loadbearer, the last one of the Shattered Sky, alone on its court)
local LAST = { measure_end = 12500, measure_long = 8000, kk_bellows = 10500, loadbearer = 10500, the_system = 14000, sys_sentinel = 10500, sys_judicator = 10500, sys_hollow = 10500, sys_architect = 10500 }
local MANY = { the_system = 110, sys_architect = 60, sys_judicator = 50 } -- (meshes: a body of many loose pieces, and one of it at a time)
-- (a Z mode's suit, client/FormSuit: worn by a Hunter, not a monster; tests/form_suit_check has its other rules)
local SUIT = 16000
local function suit(id: string): boolean
	return string.sub(id, 1, 5) == "form_"
end
-- (as wide as they are for a reason: riders on their mounts, a train)
local none, broken, off, heavy, bare, loose, twins, quiet = {}, {}, {}, {}, {}, {}, {}, {}
local shapes = {}
local tris, pieces, n = 0, 0, 0
local slow = {}
local kinds, bosses = {}, {}
for id in Monsters.DEFS do
	table.insert(kinds, id)
	if not MonsterKit.has(id) then
		table.insert(none, id)
	end
end
table.sort(kinds)
for _, id in MonsterKit.ids() do
	if not Monsters.DEFS[id] then
		table.insert(bosses, id)
	end
end
-- (what a Hunter rides is in the same pack: Hunter/Rides, client/RideModels)
local rides, walking = {}, {}
do
	local Rides = Loader.require(shared.Hunter.Rides)
	for _, list in { Rides.MODELS, Rides.BEASTS } do
		for from, id in list do
			rides[id] = true
			if not (MonsterKit.has(id) and Rides.SEAT[id]) then
				table.insert(walking, from)
			end
		end
	end
	for _, g in sharedGear do
		if g.slot == "ride" and not Rides.MODELS[g.id] then
			table.insert(walking, g.id)
		end
	end
	table.sort(walking)
end
local G = 26 -- (the outline's grid)
local function points(m: any): any
	local s = MonsterKit.shapeOf(m.mesh)
	local lo, by = m.at - m.size / 2, m.size / 4095
	local P = table.create(s.nv)
	for i = 1, s.nv do
		local x = if m.mirror then 4095 - s.X[i] else s.X[i]
		P[i] = lo + V3.new(x * by.X, s.Y[i] * by.Y, s.Z[i] * by.Z)
	end
	return P, s
end
for _, list in if ONLY then {} else { kinds, bosses } do
	for _, id in list do
		if not MonsterKit.has(id) then
			continue
		end
		local t0 = os.clock()
		local ok, d = pcall(MonsterKit.design, id)
		if not ok or not d then
			table.insert(broken, id .. " " .. tostring(d))
			continue
		end
		local nt, count = 0, 0
		local okM, why = pcall(function()
			for _, g in MonsterKit.groups(id) do
				local m = MonsterKit.mesh(d, g)
				assert(m.nt == g.nt and m.nv == g.nv, g.name .. " has other counts than the index")
				if g.phase == 0 or g.phase == 10 then
					nt += g.nt
					count += 1
				end
			end
		end)
		table.insert(slow, { id = id, t = os.clock() - t0, nt = nt })
		if not okM then
			table.insert(broken, id .. " " .. tostring(why))
			continue
		end
		n += 1
		tris += nt
		pieces += count
		local boss = list == bosses
		if nt > (if suit(id) then SUIT elseif boss then 10500 else LAST[id] or BUDGET) or count > (MANY[id] or MESHES) or nt < 100 then
			table.insert(heavy, string.format("%s %d triangles in %d meshes", id, nt, count))
		end
		-- its points: every corner, and the middles of its triangles
		local P, late = {}, 0
		local lo, hi = V3.new(1e9, 1e9, 1e9), V3.new(-1e9, -1e9, -1e9)
		for _, m in d.meshes do
			local Q, s = points(m)
			if m.phase == 2 then
				late += m.size.Magnitude
				continue
			end
			for k = 1, s.nt * 3, 3 do
				local a, b, c = Q[s.tri[k]], Q[s.tri[k + 1]], Q[s.tri[k + 2]]
				table.insert(P, (a + b + c) / 3)
				-- (a big face: more of it)
				if (a - b).Magnitude + (c - b).Magnitude > 1.2 then
					table.insert(P, a:Lerp(b, 0.5))
					table.insert(P, b:Lerp(c, 0.5))
					table.insert(P, c:Lerp(a, 0.5))
				end
			end
			for _, p in Q do
				table.insert(P, p)
				lo, hi = lo:Min(p), hi:Max(p)
			end
		end
		local gait = Monsters.DEFS[id] and Monsters.DEFS[id].gait or "float"
		if lo.Y < -0.45 or (not FLOAT[gait] and lo.Y > 0.35) or lo.Y > 2.5 then
			table.insert(off, string.format("%s (%s) from %.2f", id, gait, lo.Y))
		end
		-- the blocks over it
		local B = {}
		local has = {}
		for _, x in d.blocks do
			if x.phase ~= 2 and d.colours[x.slot] then
				table.insert(B, { x.cf:Inverse(), x.size / 2 + V3.new(0.22, 0.22, 0.22) * math.max(1, (hi.Y - lo.Y) / 5) })
				has[x.joint] = true
			end
		end
		local inside, seen = 0, 0
		for i = 1, #P, math.max(1, #P // 700) do
			seen += 1
			for _, b in B do
				local q = b[1] * P[i]
				if math.abs(q.X) <= b[2].X and math.abs(q.Y) <= b[2].Y and math.abs(q.Z) <= b[2].Z then
					inside += 1
					break
				end
			end
		end
		if inside / math.max(1, seen) < 0.62 then
			table.insert(bare, string.format("%s %d%%", id, 100 * inside / math.max(1, seen)))
		end
		for _, x in d.blocks do
			if x.phase ~= 2 and d.colours[x.slot] then
				local c = x.cf.Position
				local r = x.size.Magnitude / 2
				if c.Y - r * 0.4 > hi.Y + 0.3 or c.Y < lo.Y - 0.3 then
					table.insert(loose, id)
					break
				end
			end
		end
		if boss and late < 2 and not rides[id] and not suit(id) then
			table.insert(quiet, id)
		end
		-- its outline, front and side, in its own box
		local size = math.max(hi.Y - lo.Y, hi.X - lo.X, hi.Z - lo.Z)
		local cells = buffer.create(G * G * 2)
		local filled = 0
		for _, p in P do
			local x = math.clamp(math.floor((p.X - (lo.X + hi.X) / 2) / size * G + G / 2), 0, G - 1)
			local z = math.clamp(math.floor((p.Z - (lo.Z + hi.Z) / 2) / size * G + G / 2), 0, G - 1)
			local y = math.clamp(math.floor((p.Y - lo.Y) / size * G), 0, G - 1)
			for v, h in { x, z } do
				local at = (v - 1) * G * G + y * G + h
				if buffer.readu8(cells, at) == 0 then
					buffer.writeu8(cells, at, 1)
					filled += 1
				end
			end
		end
		table.insert(shapes, { id = id, cells = cells, n = filled, tall = hi.Y - lo.Y })
	end
end
local close = {}
for i = 1, #shapes do
	for j = i + 1, #shapes do
		local a, b = shapes[i], shapes[j]
		if math.min(a.n, b.n) / math.max(a.n, b.n) > 0.9 then
			local both = 0
			for q = 0, G * G * 2 - 1 do
				if buffer.readu8(a.cells, q) == 1 and buffer.readu8(b.cells, q) == 1 then
					both += 1
				end
			end
			local same = both / (a.n + b.n - both)
			table.insert(close, { same = same, what = string.format("%s = %s %.0f%%", a.id, b.id, same * 100) })
		end
	end
end
table.sort(close, function(a, b)
	return a.same > b.same
end)
for _, c in close do
	if c.same > 0.93 then
		table.insert(twins, c.what)
	end
end
print(string.format("== %d kinds and %d bosses and rides with a model of their own: %.0f triangles and %.1f meshes each on average", #kinds - #none, #bosses, tris / math.max(1, n), pieces / math.max(1, n)))
check(#none == 0, "every kind has a design", none)
check(#walking == 0, "every ride has a model and a seat", walking)
check(#broken == 0, "every mesh unpacks", broken)
check(#off == 0, "each stands on the ground", off)
check(#heavy == 0, string.format("at most %d triangles and %d meshes (a boss: 10500, a Hunter's suit: 16000)", BUDGET, MESHES), heavy)
check(#bare == 0, "in plain blocks the shape is still covered", bare)
check(#loose == 0, "no block stands out of its model", loose)
check(#twins == 0, "no two share an outline", twins)
print("        nearest pairs: " .. (function()
	local out = {}
	for i = 1, math.min(6, #close) do
		table.insert(out, close[i].what)
	end
	return table.concat(out, "; ")
end)())
check(#quiet == 0, "a boss's second half shows", quiet)
table.sort(slow, function(a, b)
	return a.t > b.t
end)
local all = 0
for _, s in slow do
	all += s.t
end
print(string.format("        unpacking here: %.0f ms a kind on average, the slowest %s", 1000 * all / math.max(1, #slow), table.concat((function()
	local out = {}
	for i = 1, if TIME then #slow else 5 do
		if slow[i] then
			table.insert(out, string.format("%s %.0f ms (%d triangles)", slow[i].id, slow[i].t * 1000, slow[i].nt))
		end
	end
	return out
end)(), ", ")))
-- ── 7. every boss, as it stands in a fight ──
do
	local client = Loader.preload(Loader.node("src/client", "Client", nil))
	local MonsterAnim = Loader.require(client.MonsterAnim)
	local Stand = require("./boss_stand").new({ Loader = Loader, shared = shared, roblox = roblox })
	-- (the engine's mesh maker, stood in for: the real unpacking and dressing round it)
	Loader.globals.task.spawn = function(f, ...)
		f(...)
	end
	Loader.require(shared.Hunter.KitFromData).extra = function(entries)
		local m = I.new("Model")
		for _, e in entries do
			local p = I.new("MeshPart")
			p.Name = e[1]
			p.Parent = m
		end
		return m, {}
	end
	roblox.implementMethod("Instance", "GetAttributeChangedSignal", function()
		return { Connect = function()
			return { Disconnect = function() end }
		end }
	end)
	local OWED: { [string]: boolean } = {} -- (whose own model is on the way: said, not failed)
	local HANGS = { float = true, swim = true, fly = true, orbit = true, flyer = true, tentacled = true, hop = true }
	local function height(model: any): number
		local a, b = math.huge, -math.huge
		for _, m in Stand.look(model, false) do
			for _, p in m.P do
				a, b = math.min(a, p.Y), math.max(b, p.Y)
			end
		end
		return b - a
	end
	-- each of the four, for one boss standing there: what is wrong with it, or nil
	local function feetOff(model: any, tall: number): string?
		local f = Stand.feet(model)
		local most = 0.04 * tall + 0.15
		return if f < -most or (f > most and not HANGS[model:GetAttribute("Gait")]) then string.format("%.1f of %.0f", f, tall) else nil
	end
	local function jointOff(model: any): string?
		local g, name = Stand.gaps(model)
		return if g > 0.75 then string.format("%s %.2f", name, g) else nil
	end
	local function boxOff(model: any): string?
		local h = Stand.hit(model)
		local out = {}
		for side, v in h.out do
			table.insert(out, string.format("%s %+.0f%%", side, v * 100))
		end
		if h.holds < 0.8 then
			table.insert(out, string.format("holds %.0f%%", h.holds * 100))
		end
		table.sort(out)
		return if #out > 0 then table.concat(out, " ") else nil
	end
	local function wornOff(model: any): string?
		local w = Stand.worn(model)
		local shown = 0
		CLIENT = true
		local n = MonsterKit.dress(model)
		if n == 0 then
			n = MonsterKit.dress(model) -- (made now: the first time only asks for it)
		end
		CLIENT = false
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("BossPiece") and p.Transparency < 0.95 then
				shown += 1
			end
		end
		return if w.n == 0 then "wears nothing" elseif not model:GetAttribute("MonsterDressed") then "no meshes" elseif shown < w.n then (w.n - shown) .. " pieces gone under the meshes"
			elseif #w.float > 0 then "floats: " .. table.concat(w.float, ", ") elseif w.sunk > w.n * 0.6 then w.sunk .. " of " .. w.n .. " pieces inside it" else nil
	end
	local list = Stand.list()
	-- (the keeper of a break: any kind, with a look made up from its name. One of each family)
	local fams = {}
	for _, id in Monsters.ORDER do
		local d = Monsters.DEFS[id]
		if not fams[d.family] then
			fams[d.family] = true
			table.insert(list, { id = "keeper_" .. id, kind = id, scale = 1.35, rank = d.rank, group = "keeper" })
		end
	end
	local feet, joints, boxes, worn, broke = {}, {}, {}, {}, {}
	-- (a body that came finished, BossLooks `asMade`: exactly as it was made is the rule for it, so no piece and no paint)
	local touched, finished = {}, 0
	local function asMade(row: any): boolean
		return row.group ~= "keeper" and Stand.BossLooks.recipe(row.id, row.rank).recipe.asMade == true
	end
	local posed, bosses2, plain = {}, 0, 0
	for _, row in list do
		if ONLY and not ONLY[row.id] then
			continue
		end
		local okB, err = pcall(function()
			local model = Stand.up(row)
			local tall = height(model)
			local function add(t: any, why: string?, when: string?)
				if why then
					table.insert(t, row.id .. (if when then " " .. when else "") .. " " .. why)
				end
			end
			bosses2 += if row.group == "keeper" then 0 else 1
			add(boxes, boxOff(model))
			add(feet, feetOff(model, tall))
			local key = row.own or row.kind
			if not posed[key] and row.group ~= "world" then
				posed[key] = true
				local bad = jointOff(model)
				local r = MonsterAnim.rig(model)
				r.phase, r.seed = 1, 7
				local root, t = model.PrimaryPart, 0
				local speed = model:FindFirstChildOfClass("Humanoid").WalkSpeed
				local low, high = math.huge, -math.huge
				for _, x in { { "standing", 12, 12 }, { "walking", 40, 10 }, { "striking", 18, 6 }, { "enraged", 10, 10 } } do
					if x[1] == "striking" then
						model:SetAttribute("Attacking", (model:GetAttribute("Attacking") or 0) + 1)
					elseif x[1] == "enraged" then
						model:SetAttribute("Enraged", true)
					end
					for i = 1, x[2] do
						t += 1 / 30
						if x[1] == "walking" then
							root.CFrame = root.CFrame * CF.new(0, 0, -speed / 30)
						end
						MonsterAnim.animate(r, 1 / 30, t)
						if i % x[3] == 0 then
							Stand.settle(model, true)
							if not bad then
								bad = jointOff(model)
								bad = bad and x[1] .. " " .. bad
							end
							if x[1] == "walking" then
								local f = Stand.feet(model)
								low, high = math.min(low, f), math.max(high, f)
							end
						end
					end
				end
				if ONLY then
					print(string.format("        %s: %s %.1f tall, feet %.2f standing, %.2f to %.2f walking, joint %s, box %s", row.id, tostring(model:GetAttribute("Gait")), tall, Stand.feet(Stand.up(row)), low, high, tostring(bad), tostring(boxOff(Stand.up(row)))))
				end
				add(joints, bad)
				local g = model:GetAttribute("Gait")
				if not HANGS[g] and (low < -0.08 * tall - 0.2 or low > 0.07 * tall + 0.2) then
					table.insert(feet, string.format("%s walking %.1f..%.1f of %.0f", row.id, low, high, tall))
				end
			end
			if not row.own then
				plain += 1
				local fresh = Stand.up(row)
				local why = wornOff(fresh)
				if asMade(row) then
					finished += 1
					if why ~= "wears nothing" or fresh:GetAttribute("MonsterTint") then
						table.insert(touched, row.id .. " " .. tostring(why))
					end
				elseif why and OWED[row.id] then
					print("        owed a model of its own: " .. row.id .. " " .. why)
				else
					add(worn, why)
				end
			end
		end)
		if not okB then
			table.insert(broke, row.id .. " " .. tostring(err))
		end
	end
	print(string.format("== %d bosses as they stand in a fight, %d without a model of their own (a keeper of each family among them)", bosses2, plain))
	check(#broke == 0, "each is stood up", broke)
	check(#feet == 0, "its feet are on the floor at the size it fights at, standing and walking", feet)
	check(#joints == 0, "no joint comes off its plain blocks, standing, walking, striking or enraged", joints)
	check(#boxes == 0, "the box it is hit in is the body you see (no side off by more than a quarter)", boxes)
	check(#worn == 0, "what it wears over its kind's model shows, and touches it", worn)
	check(#touched == 0, string.format("a body that came finished stands exactly as it was made: nothing on it, no other color (%d)", finished), touched)
	-- (its colours: the boss's own over its blocks are over its painted meshes too)
	local pale, toned = {}, 0
	for _, r in list do
		if not r.own and not asMade(r) and (r.group == "keeper" or r.group == "place" or r.group == "mid") and not (ONLY and not ONLY[r.id]) then
			local model = Stand.up(r)
			local key = MonsterKit.keyOf(model)
			local was, now = MonsterKit.design(r.kind), MonsterKit.design(key or r.kind)
			local most = 0
			-- (how far its palette is from its kind's, where it was given one: a pale crane made cream is hard to tell)
			local asked = 0
			for from, to in string.gmatch(model:GetAttribute("MonsterTint") or "", "(%x+)>(%x+)") do
				local a, b = roblox.Color3.fromHex(from), roblox.Color3.fromHex(to)
				asked = math.max(asked, (math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B)) * 255)
			end
			for s, c in now.colours do
				local o = was.colours[s]
				most = math.max(most, math.abs(c[1] - o[1]) + math.abs(c[2] - o[2]) + math.abs(c[3] - o[3]))
			end
			toned += 1
			if model:GetAttribute("MonsterTint") and most < math.min(24, asked * 0.5) or r.group ~= "keeper" and not model:GetAttribute("MonsterTint") then
				table.insert(pale, r.id .. " " .. tostring(key))
			end
		end
	end
	check(#pale == 0, string.format("its colors are on its meshes as on its blocks (%d looked at)", toned), pale)
	-- (each of these measured on one that is broken on purpose)
	local missed = {}
	local row, over
	for _, x in list do
		row = row or (x.id == "bone_captain" and x or nil)
		over = over or (x.group == "keeper" and x or nil)
	end
	local a = Stand.up(row)
	a:FindFirstChildOfClass("Humanoid").HipHeight *= 0.4
	if not feetOff(a, height(a)) then
		table.insert(missed, "sunk feet")
	end
	a = Stand.up(row)
	local j = a:FindFirstChild("ArmR"):FindFirstChild("ArmRJoint")
	j.C0 = j.C0 * CF.new(2 * Stand.size(a), 0, 0)
	Stand.settle(a, false)
	if not jointOff(a) then
		table.insert(missed, "an arm off its shoulder")
	end
	a = Stand.up(row)
	a.PrimaryPart.Size = a.PrimaryPart.Size * V3.new(0.5, 1, 0.5)
	if not boxOff(a) then
		table.insert(missed, "a hit box half as wide")
	end
	a = Stand.up(over)
	for _, p in a:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("BossPiece") then
			p.CFrame = p.CFrame + V3.new(0, 6 * Stand.size(a), 0)
		end
	end
	if not wornOff(a) then
		table.insert(missed, "a crown in the air")
	end
	check(#missed == 0, "one broken on purpose is caught (feet, joint, hit box, what it wears)", missed)
end
print(if failures == 0 then "monster_models_check: all ok" else "monster_models_check: " .. failures .. " FAILED")
process.exit(if failures == 0 then 0 else 1)
