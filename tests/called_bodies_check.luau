--[[
	WHAT A HUNTER CALLS UP HAS A BODY (client/CalledBodies). On the effect rig's clock:
	  1. every move that calls a creature has a body for it, and the great ones the right one (a bear is a
	     bear, a stag is a stag)
	  2. every body stands up whole, on the floor (a flier over it), as tall as it should be, made of shapes
	  3. it walks where the server says, on its own legs; it strikes; it goes, and nothing is left of it
	  4. a pack is several of one kind, never the same body in the same step
	  5. it is seen on snow and in a cave: some of it is dark, some of it light
	  6. on a weak device a whole pack costs what one monster near does, and is still whole
	  7. the moves themselves (their old way and the packs') draw bodies, never the old figures of boxes
	Run: lune run tests/called_bodies_check [--table]
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local H = require("../tools/vfx/fx_harness")
local V = roblox.Vector3.new
local TABLE = table.find(process.args, "--table") ~= nil

local failed = 0
local function check(ok: any, name: string, list: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name)
	if not ok then
		failed += 1
		if type(list) == "table" then
			for i, x in list do
				if i > 14 then
					print("          ... and " .. #list - 14 .. " more")
					break
				end
				print("          " .. tostring(x))
			end
		end
	end
end

local h = H.new({ tier = "high", step = 1 / 60, random = true, noImages = true })
local said = {}
h.onError = function(e)
	table.insert(said, tostring(e))
end
h.onWarn = function(t)
	table.insert(said, tostring(t))
end
local Called = h.optional("CalledBodies")
check(Called ~= nil, "client/CalledBodies loads")
if not Called then
	process.exit(1)
end
local Solids = Loader.require(h.shared.Hunter.MonsterSolids)
local Kit = Loader.require(h.shared.Hunter.MonsterKit)
local SkillFx, A = h.SkillFx, h.Abilities

-- ── 1. every move that calls ──
-- (moves: those of a pack, played one by one below. A host or somebody at your side calls too, by a play of
-- its own: they count, and need a body as much)
local without, moves, callers = {}, {}, 0
for id, ab in A.byId do
	local old = ab.kind == "construct" and not ab.play and (ab.shape == "construct" or ab.shape == "legion")
	local pack = old or ab.play == "pack"
	if pack or ab.play == "squire" or ab.play == "march" then
		callers += 1
		if pack then
			table.insert(moves, id)
		end
		local kind = Called.kindOf(id, ab.construct and ab.construct.style, ab.form)
		if not kind or not (Called.KINDS[kind] or Called.MIXED[kind]) then
			table.insert(without, id)
		end
	end
end
table.sort(moves)
check(callers > 25 and #without == 0, string.format("each of %d moves that call something has a body for it", callers), without)
local wrong = {}
for id, kind in { sc_beastcaller_call_bear = "bear", sc_beastcaller_great_stag = "stag", sc_beastcaller_knight_call = "knight", sc_beastcaller_call_hound = "hound", sc_beastcaller_call_wolf = "wolf",
	mo_bloom_spring_guardian = "treant", mon_legia_stone_titan = "titan", mon_querehsha_stinging_cloud = "wasp", hawk_storm = "hawk", sc_beastcaller_hawk_flight = "hawk", grove_guardian = "treant" } do
	if Called.kindOf(id, "knight", "guard") ~= kind then
		table.insert(wrong, id .. " calls " .. tostring(Called.kindOf(id, "knight", "guard")))
	end
end
check(#wrong == 0, "a bear is a bear, a stag a stag, a hawk a hawk", wrong)
local lost = {}
local function each(f: (string, any, number) -> ())
	local names = {}
	for name in Called.KINDS do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		for n = 1, #Called.KINDS[name].like do
			f(name, Called.KINDS[name], n)
		end
	end
end
each(function(name, K, n)
	if not (Kit.has(K.like[n]) and Solids.has(K.like[n])) then
		table.insert(lost, name .. ": " .. K.like[n])
	end
end)
check(#lost == 0, "every design they wear is in the packs", lost)

-- ── the bodies one by one ──
local TRI = { Block = 12, Wedge = 8, Corner = 6, CornerWedge = 6, Cylinder = 96, Ball = 320 }
local function shapeOf(p: any): string
	if p.ClassName == "WedgePart" then
		return "Wedge"
	elseif p.ClassName == "CornerWedgePart" then
		return "Corner"
	elseif p:FindFirstChildOfClass("SpecialMesh") then
		return "Ball"
	end
	return string.match(tostring(p.Shape), "%w+$") :: string
end
local function price(b: any): number
	local t = 0
	for _, p in b.parts do
		t += TRI[shapeOf(p)]
	end
	return t
end
local function new(name: string, n: number, o: any?): any
	local x: any = { at = V(0, 0, 0), dir = V(0, 0, -1), pal = SkillFx.palette((o and o.element) or "mana"), parent = SkillFx.kit.root(), life = 60, n = n, pack = 1, mine = true, from = V(0, 0, 6) }
	for k, v in o or {} do
		x[k] = v
	end
	return Called.new(name, x)
end
local function wait_(t: number)
	h.advance(h.now() + t)
end
-- its shapes where its joints carry them now (offline nothing does it for us)
local function posed(b: any): { any }
	local parts, motor, weld, where = {}, {}, {}, {}
	for _, d in b.model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			d:SetAttribute("Nth", #parts)
		end
	end
	for _, d in b.model:GetDescendants() do
		if d:IsA("Motor6D") and d.Part1 then
			motor[d.Part1:GetAttribute("Nth")] = d
		elseif d:IsA("Weld") and d.Part1 then
			weld[d.Part1:GetAttribute("Nth")] = d
		end
	end
	where[b.root:GetAttribute("Nth")] = b.root.CFrame
	local function at(k: number): any
		if not where[k] then
			local m, w = motor[k], weld[k]
			if m then
				local from = b.rig.joints[(string.gsub(m.Name, "Joint$", ""))] or m
				where[k] = at(m.Part0:GetAttribute("Nth")) * m.C0 * from.Transform * m.C1:Inverse()
			elseif w then
				where[k] = at(w.Part0:GetAttribute("Nth")) * w.C0 * w.C1:Inverse()
			else
				where[k] = parts[k].CFrame
			end
		end
		return where[k]
	end
	local out = {}
	for k, p in parts do
		if p.Transparency < 0.95 then
			table.insert(out, { part = p, cf = at(k), size = p.Size })
		end
	end
	return out
end
local function span(rows: { any }): (any, any)
	local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, r in rows do
		local s = r.size / 2
		local x, y, z = r.cf.XVector * s.X, r.cf.YVector * s.Y, r.cf.ZVector * s.Z
		-- (what is round or cut off fills less of its box)
		local k = if shapeOf(r.part) == "Block" then 1 else 0.75
		local e = V(math.abs(x.X) + math.abs(y.X) + math.abs(z.X), math.abs(x.Y) + math.abs(y.Y) + math.abs(z.Y), math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z)) * k
		lo, hi = lo:Min(r.cf.Position - e), hi:Max(r.cf.Position + e)
	end
	return lo, hi
end
-- how far apart two poses of the same body are (each shape against the root)
local function apart(a: { any }, b: { any }, rootA: any, rootB: any): number
	local most = 0
	for i, r in a do
		local q = b[i]
		if q then
			most = math.max(most, (rootA:PointToObjectSpace(r.cf.Position) - rootB:PointToObjectSpace(q.cf.Position)).Magnitude)
		end
	end
	return most
end
-- do two boxes touch, or nearly?
local function touch(a: any, b: any, room: number): boolean
	local A, B = { a.cf.XVector, a.cf.YVector, a.cf.ZVector }, { b.cf.XVector, b.cf.YVector, b.cf.ZVector }
	local d = b.cf.Position - a.cf.Position
	local ha, hb = a.size / 2 + V(room, room, room), b.size / 2 + V(room, room, room)
	if d.Magnitude > ha.Magnitude + hb.Magnitude then
		return false
	end
	local function parted(x: any): boolean
		local n = x.Magnitude
		if n < 1e-4 then
			return false
		end
		x /= n
		local far = ha.X * math.abs(A[1]:Dot(x)) + ha.Y * math.abs(A[2]:Dot(x)) + ha.Z * math.abs(A[3]:Dot(x)) + hb.X * math.abs(B[1]:Dot(x)) + hb.Y * math.abs(B[2]:Dot(x)) + hb.Z * math.abs(B[3]:Dot(x))
		return math.abs(d:Dot(x)) > far
	end
	for i = 1, 3 do
		if parted(A[i]) or parted(B[i]) then
			return false
		end
		for j = 1, 3 do
			if parted(A[i]:Cross(B[j])) then
				return false
			end
		end
	end
	return true
end
-- the limbs that hang on its body, by name, and how low each of them gets
local function limbs(b: any): { [string]: number }
	local rows = posed(b)
	local up = {}
	for i = 1, #rows do
		up[i] = i
	end
	local function top(i: number): number
		while up[i] ~= i do
			i = up[i]
		end
		return i
	end
	-- (a gap of a finger's breadth is none; the thin legs a flier trails under it, a hand's)
	local room = math.max(0.03, if b.fly > 0 then 0.035 * b.long else 0.012 * b.high)
	for i = 1, #rows do
		for j = i + 1, #rows do
			if top(i) ~= top(j) and touch(rows[i], rows[j], room) then
				up[top(i)] = top(j)
			end
		end
	end
	local big, main = 0, 1
	local bulk: { [number]: number } = {}
	for i, r in rows do
		local k = top(i)
		bulk[k] = (bulk[k] or 0) + r.size.X * r.size.Y * r.size.Z
		if bulk[k] > big then
			big, main = bulk[k], k
		end
	end
	local out = {}
	for i, r in rows do
		local w = r.part:FindFirstChildOfClass("Weld")
		local host = w and w.Part0
		if host and top(i) == main then
			local s = r.size / 2
			local low = r.cf.Position.Y - (math.abs(r.cf.XVector.Y) * s.X + math.abs(r.cf.YVector.Y) * s.Y + math.abs(r.cf.ZVector.Y) * s.Z)
			out[host.Name] = math.min(out[host.Name] or 1e9, low)
		end
	end
	return out
end
local function lin(x: number): number
	return if x <= 0.03928 then x / 12.92 else ((x + 0.055) / 1.055) ^ 2.4
end
local function lum(c: any): number
	return 0.2126 * lin(c.R) + 0.7152 * lin(c.G) + 0.0722 * lin(c.B)
end
local function contrast(a: number, b: number): number
	return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
end
local SNOW, CAVE = lum(roblox.Color3.fromRGB(232, 236, 242)), lum(roblox.Color3.fromRGB(34, 32, 42))

local bare, floor, tall, stiff, still, dull, stays, pale = {}, {}, {}, {}, {}, {}, {}, {}
each(function(name, K, n)
	h.reset()
	local b = new(name, n)
	if not b then
		table.insert(bare, name .. " " .. n .. ": none")
		return
	end
	local label = name .. " (" .. b.id .. ")"
	wait_(1.2)
	local rest = posed(b)
	if b.laid < b.count or #rest < 20 then
		table.insert(bare, string.format("%s: %d of %d shapes after a second, %d to see", label, b.laid, b.count, #rest))
	end
	local lo, hi = span(rest)
	local up = K.fly or 0
	if up == 0 and math.abs(lo.Y) > 0.35 + 0.03 * b.high or up > 0 and lo.Y < 0.5 then
		table.insert(floor, string.format("%s: its lowest is %.2f over the floor", label, lo.Y))
	end
	local size = if K.wide then hi.X - lo.X else hi.Y - lo.Y
	local want = K.wide or K.tall
	if size < want * 0.72 or size > want * 1.3 then
		table.insert(tall, string.format("%s: %.1f studs, should be about %.1f", label, size, want))
	end
	-- (seen on both floors)
	local area, onSnow, inCave = 0, 0, 0
	for _, r in rest do
		local s = r.size
		local a = s.X * s.Y + s.Y * s.Z + s.X * s.Z
		local y = if r.part.Material == roblox.Enum.Material.Neon then 0.9 else lum(r.part.Color)
		area += a
		onSnow += if contrast(y, SNOW) >= 2.2 then a else 0
		inCave += if contrast(y, CAVE) >= 2.2 then a else 0
	end
	if onSnow / area < 0.3 or inCave / area < 0.3 then
		table.insert(pale, string.format("%s: %.0f%% of it is seen on snow, %.0f%% in a cave", label, onSnow / area * 100, inCave / area * 100))
	end
	-- (it walks, on its legs)
	local root0 = b.root.CFrame
	b:go(V(0, 0, -7))
	local most = 0
	for _ = 1, 4 do
		wait_(0.1)
		most = math.max(most, apart(rest, posed(b), root0, b.root.CFrame))
	end
	wait_(0.4)
	if (b.at - V(0, 0, -7)).Magnitude > 0.2 then
		table.insert(stiff, label .. ": it isn't where it was sent")
	elseif most < 0.12 * math.sqrt(b.s) then
		table.insert(stiff, string.format("%s: walking moves its body by %.2f studs only", label, most))
	end
	wait_(0.9)
	local calm = posed(b)
	local rootC = b.root.CFrame
	local lowest = b.root.CFrame.Position.Y
	b:strike(V(0, 0, -11))
	local hit, off = 0, 0
	for i = 1, 12 do
		wait_(1 / 20)
		lowest = math.min(lowest, b.root.CFrame.Position.Y)
		local now = posed(b)
		hit = math.max(hit, apart(calm, now, rootC, rootC)) -- (where it stood: its whole body may spring)
		if K.hit == "rear" and i > 4 and i < 9 then
			off = math.max(off, (span(now)).Y)
		end
	end
	if off > 0.35 + 0.03 * b.high then
		table.insert(still, string.format("%s: it rears %.2f studs over the floor, not on its hind legs", label, off))
	end
	if hit < 0.16 * b.high then
		table.insert(still, string.format("%s: a strike moves its body by %.2f studs only", label, hit))
	elseif up > 0 and rootC.Position.Y - lowest < up * 0.5 then
		table.insert(still, label .. ": a flier that doesn't come down to what it strikes")
	end
	b:drop(0.6)
	wait_(0.3)
	local gone = 0
	for _, p in b.parts do
		gone += if p.Transparency > 0.02 then 1 else 0
	end
	wait_(0.5)
	if not b.gone or b.model.Parent then
		table.insert(stays, label .. ": still there after it left")
	elseif gone == 0 then
		table.insert(stays, label .. ": it vanished at once")
	end
	if TABLE then
		print(string.format("  %-13s %-22s %2d shapes %5d tri  %4.1f studs  walk %.2f strike %.2f  snow %3.0f%% cave %3.0f%%", name, b.id, #rest, 0, size, most, hit, onSnow / area * 100, inCave / area * 100))
	end
end)
check(#bare == 0, "each stands up whole within a second", bare)
check(#floor == 0, "on the floor (a flier over it)", floor)
check(#tall == 0, "as big as it should be", tall)
check(#pale == 0, "seen on snow and in a cave", pale)
check(#stiff == 0, "it walks where it is sent, on its own legs", stiff)
check(#still == 0, "it strikes with its body; a flier comes down on it", still)
check(#stays == 0, "it goes its own way, and nothing of it is left", stays)
check(#Called.live == 0, "no body is kept in the books", { #Called.live })

-- ── 4 and 6. packs ──
local same, dear, hollow = {}, {}, {}
for tier, sizes in { high = { 3 }, base = { 2, 4 }, low = { 3, 4 } } do
	h.CombatFx.forceTier = tier
	for name in Called.KINDS do
		for _, pack in sizes do
			h.reset()
			wait_(0.6) -- (what the device is, is looked at twice a second)
			local all, cost, shapes = {}, 0, 0
			for i = 1, pack do
				local b = new(name, i, { pack = pack, at = V(i * 4, 0, 0) })
				if b then
					table.insert(all, b)
				end
			end
			wait_(1)
			for _, b in all do
				cost += price(b)
				shapes += #b.parts
			end
			-- (what one monster near costs on this device, and a fifth: docs/DEVICES.md)
			local most = if tier == "low" then 4080 elseif tier == "base" then 7500 else 26000
			if cost > most then
				table.insert(dear, string.format("%s: %d %s, %d triangles in %d shapes (at most %d)", tier, pack, name, cost, shapes, most))
			end
			if tier == "high" and pack == 3 and #all == 3 then
				-- (they walk on together, told so twice a second as the server does)
				for _ = 1, 3 do
					for _, b in all do
						b:go(b.at + V(0, 0, -4))
					end
					wait_(0.4)
				end
				for i = 1, 3 do
					local a, b = all[i], all[i % 3 + 1]
					if a.id == b.id and math.abs(a.s - b.s) < 1e-3 then
						table.insert(same, name .. ": two of the same body and size")
					end
					-- (of the same model: two that differ stride at their own pace, and pass each other's step
					-- now and then)
					local off = (a.rig.phase - b.rig.phase) % (2 * math.pi)
					if a.id == b.id and math.min(off, 2 * math.pi - off) < 0.3 then
						table.insert(same, name .. ": two in step")
					end
				end
			end
			Called.clear()
		end
	end
end
h.CombatFx.forceTier = nil
-- (on its plainest nothing of it hangs in the air: what is held to its body near by still is, and whatever
-- stood on the floor stands there)
each(function(name, K, n)
	local near = nil
	for _, way in { "near", "few", "least" } do
		h.reset()
		local b = new(name, n, { way = way })
		if b then
			wait_(1)
			local now = limbs(b)
			if way == "near" then
				near = now
			else
				local has = {}
				for _, p in b.parts do
					local w = p:FindFirstChildOfClass("Weld")
					if w and w.Part0 then
						has[w.Part0.Name] = true
					end
				end
				for joint, low in near do
					-- (an orb or a stone that circles it is held by nothing)
					if string.find(joint, "^Orb") or string.find(joint, "^Whirl") or string.find(joint, "^Tumble") then
						continue
					elseif has[joint] and not now[joint] then
						table.insert(hollow, string.format("%s, %s: its %s hangs loose in the air", b.id, way, joint))
					elseif not has[joint] and (K.fly or 0) == 0 and low < 0.05 * b.high then
						table.insert(hollow, string.format("%s, %s: no %s, which it stands on", b.id, way, joint))
					end
				end
			end
			b:destroy()
		end
		Called.clear()
	end
end)
check(#same == 0, "a pack is several of one kind, never two alike or in step", same)
check(#dear == 0, "a whole pack costs what one monster near does", dear)
check(#hollow == 0, "on a weak device it still stands on all its legs, and nothing of it hangs in the air", hollow)

-- ── 7. the moves themselves ──
local function count(): (number, number)
	local bodies, boxes = 0, 0
	for _, x in SkillFx.kit.root():GetDescendants() do
		if x:IsA("Model") and x.Name == "Called" then
			bodies += 1
		elseif x:IsA("BasePart") and x.Name == "Figure" and not x:FindFirstAncestor("Called") then
			boxes += 1 -- (the old figures were of six boxes)
		end
	end
	return bodies, boxes
end
local PlayFx = h.optional("PlayFx")
local empty = {}
-- (those named after a beast whose play is another one's: a grab, a double, a banner, from both sides)
for _, x in { { "sc_beastcaller_call_bear", "lift", 1, "bear" }, { "sc_beastcaller_war_pack", "double", 2, "wolf" }, { "sc_beastcaller_beast_banner", "plant", 1, "wolf" },
	{ "mon_rakan_mana_wolf", "run", 2, "wolf" }, { "sc_wildheart_great_herd", "run", 2, "herd" }, { "sc_beastcaller_hawk_flight", "stand", 1, "hawk" }, { "sc_beastcaller_whistle_hawk", "stand", 1, "hawk" },
	{ "grove_guardian", "stand", 1, "treant" }, { "mon_querehsha_living_hive", "stand", 1, "hive" },
	-- (and those who do as they are told: Hunter/PlaysHosts. The fifth: when one of them strikes)
	{ "sc_beastcaller_knight_call", "come", 1, "knight", "strike" }, { "mo_bloom_spring_guardian", "come", 1, "treant", "swat" }, { "sc_beastcaller_great_stag", "come", 1, "stag", "rear" },
	{ "sc_beastcaller_wild_court", "come", 4, "wolf", "bear" }, { "mo_host_vanguard_riders", "ride", 5, "rider", "" }, { "sc_beastcaller_the_host_marches", "form", 8, "knight", "push" },
	{ "mo_host_marching_host", "rank", 4, "knight", "" }, { "sc_beastcaller_host_horn", "rank", 4, "knight", "" }, { "sc_beastcaller_pack_circle", "run", 2, "cub" }, { "mo_mountain_stone_host", "ride", 5, "golem", "" }, { "shield_wall", "form", 8, "iron", "push" },
	{ "mon_tarnak_iron_legion", "rank", 4, "iron", "" }, { "tq_assault_captains_charge", "ride", 5, "rider", "" }, { "sc_phantom_walker_shade", "come", 1, "knight", "strike" } } do
	local ab = A.byId[x[1]]
	h.reset()
	Called.clear()
	h.casterModel = h.rig("crystal_longsword", V(0, 3, 0), 2)
	PlayFx.on({ fx = "play", n = 9, play = ab.play, form = ab.form, ev = x[2], ability = ab.id, element = ab.element, tier = ab.tier, player = 1, at = { 0, 3, 0 }, to = { 0, 3, -9 }, dir = { 0, 0, -1 }, floor = 0, radius = 8, left = if x[5] == "" then 0.25 else 3, time = 0.6 })
	wait_(0.35)
	local bodies, boxes = count()
	local right = Called.live[1] and Called.live[1].kind == x[4]
	if bodies < x[3] or boxes > 0 or not right then
		table.insert(empty, string.format("%s: %d bodies of %d%s, %d boxes", ab.id, bodies, x[3], if right then "" else ", not a " .. x[4], boxes))
	end
	if x[2] ~= "plant" then
		if x[2] == "stand" or (x[5] or "") ~= "" then
			PlayFx.on({ fx = "play", n = 9, play = ab.play, form = ab.form, ev = if x[5] then x[5] elseif ab.form == "spray" then "beat" else "shoot", targets = if x[5] then { { 0, 3, -9 } } else nil, ability = ab.id, element = ab.element, tier = ab.tier, player = 1, at = { 0, 3, 0 }, to = { 0, 3, -9 }, dir = { 0, 0, -1 }, floor = 0, radius = 8 })
		end
		wait_(if x[5] == "" then 0.95 else 0.5)
		local hits = 0
		for _, b in Called.live do
			hits += b.hits
		end
		if #Called.live > 0 and hits == 0 then
			table.insert(empty, ab.id .. ": its beast never strikes")
		end
	end
	wait_(4.5)
	if x[2] ~= "stand" and #Called.live > 0 then
		table.insert(empty, ab.id .. ": its beast never leaves")
	end
end
for _, id in moves do
	local ab = A.byId[id]
	h.reset()
	Called.clear()
	h.casterModel = h.rig("crystal_longsword", V(0, 3, 0), 2)
	local army = math.max(1, tonumber(ab.army) or 1)
	local msg = { fx = "ability", ability = id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, player = 1, rank = 6, at = { 0, 3, 0 }, dir = { 0, 0, -1 }, floor = 0,
		radius = ab.radius, range = ab.range, duration = ab.duration or 10, to = { 0, 3, -8 }, from = { 0, 3, 0 }, target = { 0, 3, -8 }, targets = {}, style = ab.construct and ab.construct.style, army = if army > 1 then army else nil }
	local want = army
	if ab.play == "pack" then
		want = ab.count or 2
		local units = {}
		for i = 1, want do
			table.insert(units, { i * 4 - 6, 3, -6 })
		end
		PlayFx.on({ fx = "play", n = 7, play = "pack", form = ab.form, ev = "call", ability = id, element = ab.element, tier = ab.tier, player = 1, at = { 0, 3, 0 }, dir = { 0, 0, -1 }, floor = 0, left = 6, units = units })
	else
		SkillFx.play(msg)
	end
	wait_(0.5)
	local bodies, boxes = count()
	local drawn = if ab.play == "pack" then want else math.min(want, 10)
	if boxes > 0 or bodies < math.min(drawn, 4) then
		table.insert(empty, string.format("%s: %d bodies of %d, %d parts of the old figures", id, bodies, drawn, boxes))
	end
	-- (it walks, strikes and goes)
	if ab.play == "pack" then
		local units = {}
		for i = 1, want do
			table.insert(units, { i * 4 - 6, 3, -14 })
		end
		PlayFx.on({ fx = "play", n = 7, play = "pack", form = ab.form, ev = "walk", ability = id, element = ab.element, tier = ab.tier, player = 1, at = { 0, 3, 0 }, dir = { 0, 0, -1 }, floor = 0, units = units, targets = { { 0, 3, -16 } } })
		wait_(0.6)
		local moved = 0
		for _, b in Called.live do
			moved += if math.abs(b.at.Z + 14) < 0.5 then 1 else 0
		end
		if moved < want then
			table.insert(empty, id .. ": " .. moved .. " of " .. want .. " walked with it")
		end
	else
		for i = 1, army do
			SkillFx.tick({ fx = "abilityTick", ability = id, player = 1, at = { i, 3, -14 }, to = { 0, 3, -16 }, hit = true, floor = 0, style = msg.style, unit = if army > 1 then i else nil })
		end
		wait_(0.6)
		if Called.live[1] and Called.live[1].hits == 0 then
			table.insert(empty, id .. ": it never struck")
		end
		for i = 1, army do
			SkillFx.tick({ fx = "abilityTick", ability = id, player = 1, done = true, unit = if army > 1 then i else nil })
		end
	end
	wait_(9)
	if #Called.live > 0 then
		table.insert(empty, id .. ": " .. #Called.live .. " bodies never left")
	end
end
check(#empty == 0, "every calling move draws bodies that walk, strike and leave", empty)
check(#said == 0, "nothing failed on the way", said)
print(if failed == 0 then "called bodies: all good" else "called bodies: " .. failed .. " failed")
process.exit(if failed == 0 then 0 else 1)
