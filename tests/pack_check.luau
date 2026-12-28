--!nocheck
--[[
	A HALL'S PACK HAS A MIND (server/HunterLive/PackMind), IN REAL HALLS ON THE LIVE SERVER, E TO S:
		lune run tests/pack_check [ranks, 1,2,3,4,5,6]
	They sleep, eat and keep watch until one of them notices you, and nobody strikes before that; one of them
	wears the crown, signs to the others, and its fall takes their heart; the first blow on one that sleeps
	counts double; both are told once in a life; a fault in the mind leaves the hall fighting; and nothing of
	it is left on the dead. How hard and how long a hall is: tests/pack_lab halls.
]]
local process = require("@lune/process")
local Rig = require("./npc_rig")
local R = Rig.new({})
local D, Npcs, env, S, flat = R.D, R.Npcs, R.env, R.S, R.flat
local AI = Npcs.MonsterAI
local Pack = AI.Pack
local V3 = R.V3
local CLASSES = { "fighter", "mage", "assassin", "ranger", "tanker", "healer" }
local LETTER = { "E", "D", "C", "B", "A", "S" }
local fails, n = 0, 0
local function check(ok: any, what: string, more: any?)
	n += 1
	fails += if ok then 0 else 1
	if not ok or process.env.ALL then
		print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil then "  (" .. tostring(more) .. ")" else ""))
	end
end
check(Pack ~= nil, "the monsters have their pack's mind")

-- (what the client can draw, by its own word: client/PackMoves. A walk is the body's own)
local ACTS = { walk = 1 }
for name in string.gmatch("\n" .. require("@lune/fs").readFile("src/client/PackMoves.luau"), "\nACT%.(%w+) = {") do
	ACTS[name] = 1
end
local BEFORE = { sleep = true, heap = true, sit = true, eat = true, scrap = true, guard = true, still = true, walk = true }
local LEFT = { "PackAct", "PackAt", "Eyes", "Feint", "Guarding" }
local function leftOn(m: any, k: string): boolean
	return m.model:GetAttribute(k) ~= nil and not (k == "Guarding" and (m.elite or m.boss or m.mid)) -- (theirs is another shield: HunterLive's strings)
end

-- how often a line was said to somebody, and what went to everybody
local function said(word: string): number
	local k = 0
	for _, e in env.serverLog.one do
		local d = e.data
		if type(d) == "table" and d.fx == "story" and type(d.line) == "string" and string.find(d.line, word, 1, true) then
			k += 1
		end
	end
	return k
end
local function shown(test: (any) -> boolean): number
	local k = 0
	for _, list in { env.serverLog.all, env.serverLog.one } do
		for _, e in list do
			local d = if e.data ~= nil and e.player then e.data else e
			if type(d) == "table" and test(d) then
				k += 1
			end
		end
	end
	return k
end
-- the crystals that lie about, each by itself
local function crystals(into: any?): any
	local out = into or {}
	for _, p in env.workspace:GetDescendants() do
		if p.Name == "ManaCrystal" then
			out[p] = true
		end
	end
	return out
end
local function ordinary(m: any): boolean
	return not (m.boss or m.mid or m.watcher or m.only or m.npcHunter or m.summoned or m.rival or m.elite)
end

-- ══ 1 · EVERY RANK: two halls played through, and what was seen in them written down ══
local all = { signs = 0, feints = 0, caught = 0, shouts = 0, waited = 0 }
local ranks = string.split(process.args[1] or "1,2,3,4,5,6", ",")
for _, word in ranks do
	local rank = tonumber(word) or 1
	math.randomseed(rank * 41 + 7)
	D.salt = rank * 53
	local inst = R.enter({ rank = rank, class = CLASSES[(rank - 1) % 6 + 1], kind = "gate" })
	local F = { acts = {}, unaware = 0, crowns = 0, halls = 0, big = 0, most = 0, early = 0, wrong = 0, left = 0, dead = 0, wings = {}, shout = 0, inWall = 0 }
	local seen, buried, known = {}, {}, {}
	local hitsAt = #R.hits
	local before = table.clone(Pack.count)
	R.walk(inst, {
		seconds = 120, dt = 0.125, keep = 0.35, keepTo = 0.95,
		onStep = function(now: number, _: number, room: any)
			if room.kind == "boss" or F.halls > 3 then
				return "stop"
			end
			if room.state == "active" and not known[room] then
				known[room] = true
				F.halls += 1
				if F.halls > 3 then
					return "stop"
				end
			end
			local crowned = 0
			for _, m in room.monsters or {} do
				local a = m.model:GetAttribute("PackAct")
				if a then
					F.acts[a] = true
					F.wrong += if ACTS[a] then 0 else 1
					F.shout += if a == "shout" and not m._shouted then 1 else 0
					m._shouted = m._shouted or a == "shout"
				end
				if m.unaware == true then
					F.unaware += if seen[m] then 0 else 1
					seen[m] = true
				end
				if m.wing then
					F.wings[m.wing] = true
				end
				crowned += if m.model:GetAttribute("PackLead") and m.hum.Health > 0 then 1 else 0
				-- (a step after it fell, while its body is still there)
				if m.hum.Health <= 0 then
					if buried[m] == nil then
						buried[m] = now
					elseif buried[m] and now - buried[m] >= 0.5 and m.model.Parent then
						buried[m] = false
						F.dead += 1
						for _, k in LEFT do
							if leftOn(m, k) then
								F.left += 1
								F.leftWhat = k .. " on " .. tostring(m.kind)
							end
						end
					end
				end
			end
			F.crowns = math.max(F.crowns, crowned)
			if room.state == "active" and room.formation and room.formation.crowned then
				F.big += if F[room] then 0 else 1
				F[room] = true
			end
			for i = hitsAt + 1, #R.hits do
				local h = R.hits[i]
				F.early += if h.m.unaware == true then 1 else 0
			end
			hitsAt = #R.hits
			return nil
		end,
	})
	local L = LETTER[rank]
	check(F.unaware >= 3, L .. ": they sleep, eat or keep watch when you come in", F.unaware)
	local kinds = 0
	for a in BEFORE do
		kinds += if F.acts[a] then 1 else 0
	end
	check(kinds >= 2, L .. ": not all at the same thing", kinds)
	check(F.wrong == 0, L .. ": nothing but what the client can draw", F.wrong)
	check(F.early == 0, L .. ": nobody strikes before it has noticed you", F.early)
	check(F.shout >= 1, L .. ": one of them calls the others", F.shout)
	check(F.big >= 1, L .. ": there is a leader", F.big .. " in " .. F.halls .. " halls")
	check(F.crowns <= 1, L .. ": never two crowns in one hall", F.crowns)
	check(F.wings[1] and F.wings[-1], L .. ": they come round both sides")
	check(F.dead >= 3 and F.left == 0, L .. ": nothing of it is left on the dead", F.left .. " of " .. F.dead .. " " .. tostring(F.leftWhat or ""))
	for k in all do
		all[k] += (Pack.count[k] or 0) - (before[k] or 0)
	end
	all.shouts += F.shout
	D.leave(R.player)
	R.tick(0.2)
end
check(all.signs >= 1, "a leader has given its sign", all.signs)
check(all.feints >= 3, "they come half a step and go back", all.feints)
check(AI.dulled == nil, "its mind never failed", AI.dulled)

-- ══ 2 · THE LEADER FALLS FIRST ══
local function hallOf(rank: number, salt: number, seconds: number): (any, any)
	D.salt = salt
	math.randomseed(salt)
	local inst = R.enter({ rank = rank, class = "fighter", kind = "gate" })
	local found = nil
	R.walk(inst, {
		seconds = seconds, dt = 0.125, keep = 0.35, keepTo = 0.95,
		onStep = function(_: number, _: number, room: any)
			local g = room.formation
			if room.state == "active" and g and g.crowned and g.leader and g.leader.hum.Health > 0 then
				found = room
				return "stop"
			end
			return if room.kind == "boss" then "stop" else nil
		end,
	})
	return inst, found
end
for round = 1, 2 do
	local told0, heard0 = said("leader is down"), shown(function(d)
		return d.what == "packfell"
	end)
	-- (once in a life, whenever it happens: on the way to this hall the walker may have struck one asleep already)
	local caught0 = said("counts double")
	local inst, room = hallOf(2, 300 + round * 17, 60)
	check(room ~= nil, "a hall with a leader " .. round)
	if room then
		local g = room.formation
		local L = g.leader
		local grown = L.def and L.lead == true
		check(grown and L.model:GetAttribute("PackLead") == true, "the leader is marked for every client " .. round)
		check(Npcs.aiCtx.grow ~= nil, "and grows")
		-- (they have noticed: nobody is asleep any more)
		R.walk(inst, { seconds = 1.6, dt = 0.125, keep = 0.5, keepTo = 1, hold = function()
			return "still"
		end })
		for _, m in room.monsters do
			if m.unaware == true then
				Pack.rouse(m, env.now(), Npcs.aiCtx)
			end
		end
		local up = 0
		for _, m in room.monsters do
			up += if m ~= L and ordinary(m) and m.hum.Health > 0 then 1 else 0
			-- (full again: whoever was struck on the way in counts as standing)
			if m ~= L and m.hum.Health > 0 then
				m.hum.Health = m.hum.MaxHealth
			end
		end
		-- (counted as it falls: one that lies near enough to you is picked up by itself, a moment later)
		local lay, stones = crystals(), 0
		L.hum.Health = 0
		local shaken, heavy, blows, ran = 0, 0, 0, 0
		local swings = {}
		for _, m in room.monsters do
			swings[m] = m.blows or 0
		end
		local t0 = env.now()
		R.walk(inst, { seconds = 1, dt = 0.125, keep = 0.5, keepTo = 1, hold = function()
			return "still"
		end, onStep = function()
			for p in crystals() do
				if not lay[p] then
					lay[p] = true
					stones += 1
				end
			end
			for _, m in room.monsters do
				if m.shakenUntil and not m._shook then
					m._shook = true
					shaken += 1
					ran += if m.bolts then 1 else 0
					heavy += if AI.open(m, env.now(), true) >= Pack.OPEN.shaken then 1 else 0
				end
			end
			return nil
		end })
		for _, m in room.monsters do
			blows += if m._shook then (m.blows or 0) - (swings[m] or 0) else 0
		end
		check(shaken >= 2, "its fall takes the others' heart " .. round, shaken .. " of " .. up)
		check(heavy == shaken, "and they take more while they shake", heavy)
		check(blows == 0, "nobody who has lost heart strikes " .. round, blows)
		check(g.fell and g.first == true, "it fell first " .. round, tostring(g.first))
		check(stones >= 1, "and left its crystal " .. round, stones)
		check(shown(function(d)
			return d.what == "packfell"
		end) == heard0 + 1, "everybody hears it, once " .. round)
		check(env.now() - t0 < 3, "(the clock)")
		check(said("leader is down") == told0 + 1, "what the crown means is told " .. round, said("leader is down") - told0)
		D.once(inst, R.player, "leader", D.PACK.leader)
		check(said("leader is down") == told0 + 1, "once in a life " .. round)
		-- (and they come back: nobody shakes for ever)
		R.walk(inst, { seconds = 3.6, dt = 0.125, keep = 0.5, keepTo = 1 })
		local still = 0
		for _, m in room.monsters do
			still += if m.hum.Health > 0 and m.shakenUntil and m.shakenUntil <= env.now() - 0.3 then 1 else 0
		end
		check(still == 0, "they pull themselves together again " .. round, still)
		-- (a real blow of the Hunter's on one that lies asleep)
		local one = nil
		for _, m in room.monsters do
			one = if m.hum.Health > 0 and ordinary(m) then m else one
		end
		if one then
			-- (at any moment of the monsters' own beat, four a second: a blow drawn back at one that sleeps counts
			-- double, also when it stirs just before it lands)
			local hrp = R.player.Character.HumanoidRootPart
			local double, landed = 0, 0
			one.hum.MaxHealth, one.hum.Health = 1e6, 1e6
			for k, late in { 0, 0.07, 0.14, 0.21 } do
				env.advance(1.1 + late) -- (the last blow is over)
				for _, m in room.monsters do
					if m ~= one then
						m.busyUntil, m.stunUntil = env.now() + 3, env.now() + 3 -- (nobody else comes into this)
					end
				end
				local mp = one.model.PrimaryPart.CFrame.Position
				one.unaware, one.act, one.caught, one.alarm = true, "sleep", nil, if k % 2 == 0 then 0.8 else 0
				one.bornHp, one.rouseAt, one.disturbed, one.stunUntil, one.busyUntil, one.wokeAt = one.hum.Health, nil, nil, nil, 0, nil
				one.formation.born = env.now() -- (a hall that has only just been walked into)
				hrp.CFrame = R.CF.lookAt(V3.new(mp.X + 3.5, hrp.CFrame.Position.Y, mp.Z), V3.new(mp.X, hrp.CFrame.Position.Y, mp.Z))
				local was = shown(function(d)
					return d.fx == "dmg" and d.caught == true
				end)
				local hp = one.hum.Health
				env.serverLog.onServer(R.player, "attack", { aim = { mp.X, mp.Y, mp.Z } })
				env.advance(0.6)
				landed += if one.hum.Health < hp then 1 else 0
				double += if one.caught ~= nil and shown(function(d)
					return d.fx == "dmg" and d.caught == true
				end) == was + 1 then 1 else 0
			end
			check(landed == 4, "(the blows land) " .. round, landed)
			check(double == landed and double > 0, "a blow on one that sleeps says that it counted double " .. round, double .. " of " .. landed)
			check(said("counts double") == caught0 + 1, "and that is told, once in this life " .. round, said("counts double") - caught0)
		end
	end
	D.leave(R.player)
	R.tick(0.2)
end

-- ══ 3 · ONE THAT SLEEPS: twice, once ══
do
	local m = { unaware = true, act = "sleep", formation = {}, hum = { Health = 10, MaxHealth = 10 }, model = nil }
	check(AI.open(m, 0, false) == 1, "a friend's blow on one that sleeps is a blow")
	check(AI.open(m, 0, true) == 2, "yours counts double")
	check(AI.open(m, 0, true) == 1, "once")
	check(AI.open({ unaware = true, act = "guard", formation = {}, hum = m.hum }, 0, true) == 1, "one on guard isn't surprised")
	check(AI.open({ unaware = true, act = "sleep", boss = true, formation = {}, hum = m.hum }, 0, true) == 1, "nor a boss")
	check(AI.open({ hum = m.hum }, 0, true) == 1, "nor anything without a pack")
end

-- (struck before its first beat, a quarter of a second after it came: it isn't one of them yet. It was given the
-- start of one, kept it when the hall's mind went, and lay down to sleep with your blow in its side)
do
	D.salt = 915
	local inst = R.enter({ rank = 2, class = "fighter", kind = "gate" })
	local room = nil
	R.walk(inst, { seconds = 40, dt = 0.125, keep = 0.5, keepTo = 1, onStep = function(_: number, _: number, r: any)
		if r.state == "active" and r.formation and r.formation.list then
			room = r
			return "stop"
		end
		return nil
	end })
	check(room ~= nil, "(a hall to strike one in)")
	if room then
		local L, g = room.layout, room.formation
		for _, m in room.monsters do
			m.hum.Health = 0
		end
		local m = D.spawnInto(inst, room, V3.new(L.center.X, L.floorY, L.center.Z), "goblin", { wave = 1 })
		g.awake, g.born = nil, env.now()
		m.hum.Health -= 1
		local cf = m.model.PrimaryPart.CFrame
		AI.round(m, cf.Position - cf.LookVector * 4, env.now())
		check(m.model:GetAttribute("PackAct") == nil, "one struck the moment it comes isn't one of the pack yet", m.model:GetAttribute("PackAct"))
		R.player.Character.HumanoidRootPart.CFrame = R.CF.new(L.center.X + 60, L.floorY + 3, L.center.Z)
		R.tick(0.3)
		R.tick(0.3)
		check(m.unaware == false, "and it doesn't go to sleep on it", tostring(m.unaware))
	end
	D.leave(R.player)
	R.tick(0.2)
end

-- ══ 4 · A FAULT IN ITS MIND: the hall fights on as it did before there was one ══
for _, fault in { "waits", "tick", "before", "sign" } do
	local real = Pack[fault]
	Pack[fault] = function()
		error("a fault, on purpose")
	end
	AI.dulled = nil
	local first = #R.hits
	D.salt = 911
	local inst = R.enter({ rank = 2, class = "fighter", kind = "gate" })
	local cleared, left, begun, what = false, 0, 0, ""
	local stood = 0
	R.walk(inst, {
		seconds = 75, dt = 0.125, keep = 0.35, keepTo = 0.95,
		-- (the Hunter lets them come and stands there till one of them strikes: put down on the way, a hall of weak
		-- ones struck nobody one time in six, and that says nothing about them)
		hold = function(inst_: any, room: any)
			return if room.state == "active" and D.insideRoom(room.layout, R.player.Character.HumanoidRootPart.CFrame.Position) and #R.hits == first and begun == 0 and stood < 30 then "still" else nil
		end,
		onStep = function(_: number, dt: number, room: any)
			stood += if room.state == "active" then dt else 0
			for _, m in room.monsters or {} do
				begun = math.max(begun, m.blows or 0)
				if room.formation and room.formation.plain and m.hum.Health > 0 then
					for _, k in LEFT do
						if leftOn(m, k) then
							left += 1
							what = string.format("%s: %s = %s", m.kind, k, tostring(m.model:GetAttribute(k)))
						end
					end
				end
			end
			cleared = cleared or inst.at > 1 or (inst.rooms[1].state ~= "active" and inst.rooms[1].state ~= "wait")
			return if cleared then "stop" else nil
		end,
	})
	Pack[fault] = real
	check((AI.dulled or 0) >= 1 or fault == "sign", "a fault in `" .. fault .. "` is noticed", AI.dulled)
	check(cleared, "a fault in `" .. fault .. "`: the hall is fought, and cleared")
	check(#R.hits > first or begun > 0, "a fault in `" .. fault .. "`: they still strike", #R.hits - first)
	check(left == 0, "a fault in `" .. fault .. "`: nothing of the pack is left on them", if left == 0 then left else left .. " " .. what)
	D.leave(R.player)
	R.tick(0.2)
end
AI.dulled = nil

-- ══ 5 · A BOSS HAS RULES OF ITS OWN ══
do
	D.salt = 77
	local inst = R.enter({ rank = 3, class = "fighter", kind = "gate" })
	local B = { asleep = 0, crown = 0, t = 0, helpers = {}, n = 0, own = 0, turn = 0, over = 0, called = false }
	R.walk(inst, {
		seconds = 170, dt = 0.125, keep = 0.5, keepTo = 1, boss = true,
		onStep = function(_: number, dt: number, room: any)
			if room.kind == "boss" and room.state == "active" and inst.boss then
				B.t += dt
				local g = room.formation
				for _, m in room.monsters do
					B.asleep += if m.unaware == true then 1 else 0
					B.crown += if m.model:GetAttribute("PackLead") then 1 else 0
					if not m.boss and D.hpOf(m) > 0 and not B.helpers[m] then
						B.helpers[m] = true
						B.n += 1
						B.own += if m.formation == g then 1 else 0
					end
				end
				-- (a new phase: its helpers come)
				if B.t > 4 and not B.called then
					B.called = true
					inst.boss.m.hum.Health = inst.boss.m.hum.MaxHealth * 0.6
				end
				local T = g and g[R.player] and g[R.player].turns
				if T then
					local k = 0
					for o in T.on do
						k += 1
						B.turn += if B.helpers[o] then 1 else 0
					end
					B.over = math.max(B.over, k - math.max(table.unpack(AI.Pack.ON)))
				end
				return if B.t > 6 and B.turn > 0 or B.t > 24 then "stop" else nil
			end
			return nil
		end,
	})
	check(B.t > 3, "a boss's hall", B.t)
	check(B.asleep == 0, "nobody sleeps beside a boss", B.asleep)
	check(B.crown == 0, "and nobody there needs a crown", B.crown)
	check(B.n > 0 and B.own == B.n, "those who come to its side are one pack", B.own .. " of " .. B.n)
	check(B.turn > 0 and B.over <= 0, "and strike in turns, so that you can read the boss", B.turn)
	D.leave(R.player)
end
local _ = V3, S, flat
print(string.format("pack_check: %d checks, %s", n, if fails == 0 then "all right" else fails .. " FAILED"))
process.exit(if fails == 0 then 0 else 1)
