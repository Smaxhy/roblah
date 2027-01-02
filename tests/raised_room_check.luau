--!nocheck
--[[
	NOBODY STANDS IN ANYBODY (Hunter/GraveRanks, server/HunterLive/Risen), on the live server:
	  1. the places: small ones near, big ones outside, the camera's way free, a column in a narrow hall
	  2. standing, walking and fighting: how near two of them ever come, in the open and in a narrow hall
	  3. getting up, called and fetched: each on a spot of its own, sinking first, and seldom
	Run: lune run tests/raised_room_check
]]
local process = require("@lune/process")
local R = require("./sub_rig").new()
local env, V3, player, session, PW, Npcs = R.env, R.V3, R.player, R.session, R.PW, R.Npcs
local Loader, shared = env.Loader, env.shared
local Graves, Ranks = Loader.require(shared.Hunter.Graves), Loader.require(shared.Hunter.GraveRanks)
local U, H = PW.risen, PW.playHelpers
U.roll = function()
	return 0
end
local tick, foe, kill = R.tick, R.foe, R.kill
local DEBUG = process.args[1] == "debug"
local failed = 0
local function check(ok, name, extra)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
	return ok
end
-- (their bodies are solid to each other, as in the engine: what stands in another is pushed out, by the size of its root)
local plain = tick
local function tick(n) -- luacheck: ignore
	for _ = 1, math.max(1, math.floor(n * 10 + 0.5)) do
		plain(0.1)
		local st = U.of(player)
		local list = st and st.list or {}
		for i, a in list do
			for j = 1, i - 1 do
				local b = list[j]
				local p, q = U.posOf(a), U.posOf(b)
				if p and q then
					local pa, pb = a.model.PrimaryPart, b.model.PrimaryPart
					local d = (p - q) * V3.new(1, 0, 1)
					local need = (pa.Size.X + pb.Size.X) / 2 * 0.9
					if d.Magnitude < need then
						local way = if d.Magnitude > 0.01 then d.Unit else V3.new(1, 0, 0)
						local by = way * math.min(1.2, (need - d.Magnitude) / 2)
						pa.CFrame = pa.CFrame + by
						pb.CFrame = pb.CFrame - by
					end
				end
			end
		end
	end
end
local function army()
	return U.of(player).list
end

print("1. the places")
do
	local function look(wides, room)
		local p = Ranks.field(wides, room)
		local worst, out, lane = math.huge, 0, 0
		for i = 1, #p do
			for j = 1, i - 1 do
				worst = math.min(worst, math.sqrt((p[i][1] - p[j][1]) ^ 2 + (p[i][2] - p[j][2]) ^ 2) - wides[i] - wides[j])
			end
			worst = math.min(worst, math.sqrt(p[i][1] ^ 2 + p[i][2] ^ 2) - wides[i] - 2)
			out = math.max(out, math.sqrt(p[i][1] ^ 2 + p[i][2] ^ 2))
			if p[i][2] > 0 and math.abs(p[i][1]) < wides[i] + 1 then
				lane += 1
			end
		end
		return p, worst, out, lane
	end
	local rows = { { 2, 2 }, { 1.5, 2, 2.2, 3, 6 }, { 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 6 }, { 4, 4, 4, 4, 4, 4, 6 }, { 1.1, 6, 1.1, 6, 2 } }
	local ok, far, lanes = true, 0, 0
	for _, w in rows do
		local _, worst, out, lane = look(w)
		ok = ok and worst > 0.5
		far = math.max(far, out)
		lanes += lane
	end
	check(ok, "in the open nobody touches anybody, nor their Hunter")
	check(far < 32, "and a whole army stays near", string.format("%.0f studs", far))
	check(lanes == 0, "nobody stands between you and the camera", lanes)
	local p = look({ 2, 6, 1.5 })
	local function d(i)
		return math.sqrt(p[i][1] ^ 2 + p[i][2] ^ 2)
	end
	check(d(3) <= d(1) + 0.01 and d(1) < d(2), "the small ones near, the big one further out")
	local tight, wall = true, true
	for _, half in { 5, 7, 10 } do
		for _, w in rows do
			local q, worst = look(w, { left = half, right = half })
			tight = tight and worst > 0.3
			for i, a in q do
				wall = wall and (math.abs(a[1]) + w[i] <= half + 0.01 or w[i] >= half or math.abs(a[1]) < 0.01)
			end
		end
	end
	check(tight, "in a hall ten to twenty studs wide they don't touch either")
	check(wall, "and nobody stands in its wall")
	local q = look(rows[3])
	local q2 = look(rows[3])
	local same = true
	for i in q do
		same = same and q[i][1] == q2[i][1]
	end
	check(same, "asked twice, the same places")
end

-- how near the two nearest are: 1 = they just touch, 0 = one inside the other; and nearest to their Hunter
local function nearest()
	local worst, own, a, b = math.huge, math.huge, nil, nil
	local list = army()
	for i, r in list do
		local p = U.posOf(r)
		if p then
			local o = (p - R.root.Position) * V3.new(1, 0, 1)
			own = math.min(own, o.Magnitude - r.wide)
			for j = 1, i - 1 do
				local q = U.posOf(list[j])
				if q then
					local d = ((p - q) * V3.new(1, 0, 1)).Magnitude / (r.wide + list[j].wide)
					if d < worst then
						worst, a, b = d, r, list[j]
					end
				end
			end
		end
	end
	return worst, own, a, b
end
-- how many of them stand in another by more than a third
local function inside()
	local list, n = army(), 0
	for i, r in list do
		local p = U.posOf(r)
		for j, o in list do
			local q = j ~= i and U.posOf(o)
			if p and q and ((p - q) * V3.new(1, 0, 1)).Magnitude < (r.wide + o.wide) * 0.65 then
				n += 1
				break
			end
		end
	end
	return n / math.max(1, #list)
end
-- over some seconds: the part of them, on average, that stood in another by more than a third, and the worst of it
local function watch(seconds, each)
	local bad, n, low, own = 0, 0, math.huge, math.huge
	for _ = 1, math.floor(seconds / 0.2) do
		if each then
			each()
		end
		tick(0.2)
		local w, o = nearest()
		n += 1
		low, own = math.min(low, w), math.min(own, o)
		bad += inside()
		if w < 0.65 then
			if DEBUG then
				local _, _, a, b = nearest()
				for _, r in { a, b } do
					local p, q = U.posOf(r), r.target and H.monsterPos(r.target)
					print(string.format("     %.1f %s#%d wide %.1f at %.0f,%.0f place %s foe %.1f reach %.1f busy %.1f beh %s", env.now(), r.kind, r.id, r.wide, p.X, p.Z, r.place and string.format("%.0f,%.0f", r.place.X, r.place.Z) or "-", q and (q - p).Magnitude or -1, r.def.reach, (r.busyUntil or 0) - env.now(), r.def.beh))
				end
			end
		end
	end
	return bad / n, low, own
end
local function fall(n, kind, o)
	local ms = {}
	for i = 1, n do
		local a = i / n * math.pi * 2
		-- (half of them on one and the same spot: that is how they fall in a real fight)
		local r = if i % 2 == 0 then 2 else 9
		local m = foe(V3.new(math.cos(a) * r, 0, math.sin(a) * r), { kind = kind or "orc", hp = 1000, boss = o and o.boss })
		if o and o.name then
			m.model:SetAttribute("BossName", o.name)
		end
		table.insert(ms, m)
	end
	for _, m in ms do
		kill(m)
	end
	tick(0.3)
	R.clear()
end
local function scene(name)
	R.be("gravecaller", 3, 6)
	fall(6, "orc")
	fall(3, "grave_knight")
	fall(2, "wyvern_hatchling")
	fall(1, "stone_giant", { boss = true, name = "Old Cairn" })
	R.S.handlers.hwRaise(player, session, {})
	tick(0.3)
	local w0 = nearest()
	check(#army() == 12 and w0 >= 0.95, name .. ": twelve get up, half of them from one spot, none in another", string.format("%d, %.2f", #army(), w0))
	-- standing, in a Gate (they are up all the time there)
	PW.playHelpers.walking[player].dungeon = 4242
	tick(4)
	local bad, low, own = watch(4)
	check(bad == 0 and low > 0.85, name .. ": standing", string.format("worst %.2f", low))
	check(own > 1.5, name .. ": and none stands in you", string.format("%.1f studs free", own))
	-- walking: straight on, and round a corner
	local at, way = R.root.Position, V3.new(0, 0, -1)
	local steps = 0
	bad, low, own = watch(12, function()
		steps += 1
		if steps == 30 then
			way = V3.new(1, 0, 0)
		end
		at += way * 3.6
		player.Character:PivotTo(R.CF.new(at))
	end)
	check(bad < 0.08, name .. ": walking behind you, and round a corner", string.format("%.0f%% of them well inside another, worst %.2f", bad * 100, low))
	tick(3)
	local w1 = nearest()
	check(w1 > 0.9, name .. ": and when you stop", string.format("%.2f", w1))
	-- a fight: three foes, then all of them on one
	local moved = U.count.moved
	local home = R.root.Position - R.HOME
	local fs = {}
	for i = -1, 1 do
		local m = foe(home + V3.new(i * 14, 0, -26))
		m.dungeon = 4242
		fs[i + 2] = m
	end
	tick(2.5)
	bad, low = watch(8)
	check(bad < 0.08, name .. ": in a fight with three", string.format("%.0f%%, worst %.2f", bad * 100, low))
	U.order(player, fs[2], 14)
	tick(2.5)
	local hits = {}
	for i, r in army() do
		hits[i] = r.model and r.model:GetAttribute("Attacking") or 0
	end
	bad, low = watch(9)
	local on = 0
	for i, r in army() do
		on += if r.model and (r.model:GetAttribute("Attacking") or 0) > (hits[i] or 0) then 1 else 0
	end
	check(bad < 0.08, name .. ": all of them on one", string.format("%.0f%%, worst %.2f", bad * 100, low))
	check(on >= 11, name .. ": and every one of them gets its blows in", on .. "/" .. #army())
	check(U.count.moved - moved == 0, name .. ": nobody was fetched through the ground for it", U.count.moved - moved)
	R.clear()
	PW.playHelpers.walking[player].dungeon = nil
end

print("2. standing, walking, fighting")
scene("in the open")
do
	-- a hall fourteen studs wide that runs the way you go: nothing to the sides further than seven
	local real = H.clearDistance
	H.clearDistance = function(from, dir, dist, t)
		local d = real(from, dir, dist, t)
		if math.abs(dir.X) > 0.5 then
			d = math.min(d, 7)
		end
		return d
	end
	R.be("gravecaller", 1, 6)
	fall(6, "orc")
	fall(1, "stone_giant", { boss = true, name = "Old Cairn" })
	PW.playHelpers.walking[player].dungeon = nil
	R.S.handlers.hwRaise(player, session, {})
	PW.playHelpers.walking[player].dungeon = 4243
	local at = R.root.Position
	tick(4)
	local bad, low = watch(10, function()
		at += V3.new(0, 0, -3.2)
		player.Character:PivotTo(R.CF.new(at))
	end)
	check(bad < 0.1, "a narrow hall: in a column behind you", string.format("%.0f%%, worst %.2f", bad * 100, low))
	tick(4)
	local w, own = nearest()
	check(w > 0.85 and own > 1, "a narrow hall: and when you stop", string.format("%.2f", w))
	local off = 0
	for _, r in army() do
		local p = U.posOf(r)
		off = math.max(off, if p then math.abs(p.X - R.root.Position.X) + r.wide else 0)
	end
	check(off <= 7.6, "a narrow hall: nobody in the wall", string.format("%.1f", off))
	H.clearDistance = real
	PW.playHelpers.walking[player].dungeon = nil
end

-- SIX OF THE LINEUP, three of them great ones, called with the key: each in a place of its own, and all of them fight
do
	R.be("gravecaller", 0, 6)
	local list = {}
	for i, w in { { "orc" }, { "grave_knight" }, { "lizardman" }, { "stone_giant", 2 }, { "hollow_king", 2 }, { "lich", 1 } } do
		table.insert(list, { id = i, k = w[1], r = 6, g = w[2], n = "Six " .. i, s = if w[2] then 1.5 else 1, kills = 0 })
	end
	session.profile.Data.hlProg.graves = Graves.clean({ list = list, line = { 1, 2, 3, 4, 5, 6 }, away = true })
	PW.playHelpers.walking[player].dungeon = 4242
	tick(1)
	check(#U.list(player) == 0, "six in the lineup, sent back: nobody is up")
	U.toggle(player, "call")
	tick(4)
	check(#U.list(player) == 6, "six in the lineup: one call, and all six come", #U.list(player))
	local bad, low, own = watch(4)
	check(bad == 0 and low > 0.85 and own > 1.5, "six in the lineup: standing, none in another and none in you", string.format("worst %.2f, %.1f studs free", low, own))
	local at, steps, way = R.root.Position, 0, V3.new(0, 0, -1)
	bad, low = watch(10, function()
		steps += 1
		way = if steps == 25 then V3.new(1, 0, 0) else way
		at += way * 3.6
		player.Character:PivotTo(R.CF.new(at))
	end)
	check(bad < 0.08, "six in the lineup: walking, and round a corner", string.format("%.0f%%, worst %.2f", bad * 100, low))
	tick(2)
	local m = foe(R.root.Position - R.HOME + V3.new(0, 0, -26))
	m.dungeon = 4242
	tick(2.5)
	local hits = {}
	for _, r in army() do
		hits[r] = r.model:GetAttribute("Attacking") or 0
	end
	bad, low = watch(12)
	local on = 0
	for r, was in hits do
		on += if r.model and (r.model:GetAttribute("Attacking") or 0) > was then 1 else 0
	end
	check(bad < 0.08 and on == 6, "six in the lineup: all on one foe, each gets its blows in", string.format("%d of 6, %.0f%%, worst %.2f", on, bad * 100, low))
	R.clear()
	PW.playHelpers.walking[player].dungeon = nil
end

print("3. called, and fetched")
do
	R.be("gravecaller", 3, 6)
	fall(8, "orc")
	R.S.handlers.hwRaise(player, session, {})
	PW.playHelpers.walking[player].dungeon = 4244
	tick(4)
	local moved = U.count.moved
	local at = R.root.Position
	watch(14, function()
		at += V3.new(0, 0, -5.6) -- (28 studs a second: a Hunter at a run)
		player.Character:PivotTo(R.CF.new(at))
	end)
	check(U.count.moved == moved, "you run for fourteen seconds: they run along, nobody is fetched", U.count.moved - moved)
	-- a jump across the map: each sinks, is under the ground a moment, and comes up on a spot of its own
	local from = #env.serverLog.all + 1
	local r1 = army()[1]
	local was = U.posOf(r1)
	player.Character:PivotTo(R.CF.new(at + V3.new(0, 0, -400)))
	tick(0.3)
	check(r1.moving ~= nil and r1.model:GetAttribute("Burrowed") == true and (r1.model.PrimaryPart.Position - was).Magnitude < 12, "you are far away all at once: first it sinks where it stands")
	tick(1.2)
	local up = 0
	for _, r in army() do
		local p = U.posOf(r)
		up += if p and (p - R.root.Position).Magnitude < 40 and not r.model:GetAttribute("Burrowed") and r.model:GetAttribute("RisenAt") then 1 else 0
	end
	check(up == #army() and nearest() > 0.95, "then it comes up beside you, each in its own place", up .. "/" .. #army())
	local loud, soft = 0, 0
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "risen" then
			if e.what == "dust" then
				soft += 1
			else
				loud += 1
			end
		end
	end
	check(loud == 0 and soft > 0, "a little dust, and nothing else is shown", loud .. " loud")
end

print(if failed == 0 then "raised_room_check: all held" else "raised_room_check: " .. failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
