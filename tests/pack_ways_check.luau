--!nocheck
--[[
	EVERY FAMILY FIGHTS ITS OWN WAY (server/HunterLive/PackWays), staged in real halls on the live server:
		lune run tests/pack_ways_check [part, 1 to 5; all] (ALL=1: every line)
	Each way does what it says, shows it before it lands, and has its weak moment; a fault in one of them
	switches only the ways off; nothing of it is left on the dead; and from E to B there are at least eight.
	(part 3) The Hunters in your party know a pack: they take the one that hangs back, and leave you its leader.
	(part 4) What comes out into the street is a pack too, and so is what a boss or one of theirs calls up.
	(part 5) What several of them do together: a volley, a chain, a rank, a breath, a hop.
]]
local process = require("@lune/process")
local Rig = require("./npc_rig")
local R = Rig.new({ civilians = 0 })
local env, D, Npcs = R.env, R.D, R.Npcs
local V3, flat = R.V3, R.flat
local AI = Npcs.MonsterAI
local Pack = AI.Pack
local ctx = Npcs.aiCtx
local W = Pack.WAYS
local part = process.args[1]
local fails, n = 0, 0
local function check(ok: any, what: string, more: any?)
	n += 1
	fails += if ok then 0 else 1
	if not ok or process.env.ALL then
		print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil then "  (" .. tostring(more) .. ")" else ""))
	end
end
check(W ~= nil and W.FAMILY ~= nil, "the pack's mind has its ways")

-- everything the monsters draw, with the time
local drawn: { any } = {}
do
	local real = ctx.fx
	ctx.fx = function(d: any)
		table.insert(drawn, { t = env.now(), d = d })
		return real(d)
	end
end
local function lastDrawn(what: string, since: number?): any
	for i = #drawn, 1, -1 do
		if drawn[i].d.what == what and drawn[i].t >= (since or 0) then
			return drawn[i]
		end
	end
	return nil
end
local function at(p: any): any
	return V3.new(p[1], p[2], p[3])
end

-- ══ A HALL WITH WHOM I WANT IN IT ══ who = { { kind, how many }, ... }; the Hunter stands at `where` (off its middle)
local function stage(rank: number, who: { any }, o: any?): (any, any, { any })
	o = o or {}
	-- (a whole floor: a hole between them and you, or a hall that rides, is tests/dungeon_drop_check's and _ride_check's)
	D.forceDrop, D.forceRide = false, false
	D.salt = 500 + rank * 7 + (o.salt or 0)
	math.randomseed(D.salt)
	local inst = R.enter({ rank = rank, class = "fighter", kind = "gate", team = o.team })
	local room = nil
	R.walk(inst, { seconds = 40, dt = 0.125, keep = 0.5, keepTo = 1, onStep = function(_, _, r)
		if r.state == "active" then
			room = r
			return "stop"
		end
		return nil
	end })
	assert(room, "no hall opened")
	local L = room.layout
	local hrp = R.player.Character.HumanoidRootPart
	local c = L.center + (o.where or V3.zero)
	hrp.CFrame = R.CF.new(V3.new(c.X, L.floorY + 3, c.Z))
	local list = {}
	local total = 0
	for _, q in who do
		total += q[2]
	end
	local i = 0
	for _, q in who do
		for _ = 1, q[2] do
			i += 1
			local a = (o.from or 0) + (i - (total + 1) / 2) * (o.spread or (math.pi * 2 / total))
			local far = o.far or 20
			local p = V3.new(c.X + math.cos(a) * far, L.floorY, c.Z + math.sin(a) * far)
			local m = D.spawnInto(inst, room, p, q[1], { wave = 9 })
			assert(m, "could not make a " .. q[1])
			table.insert(list, m)
		end
	end
	for _, m in room.monsters do
		if not table.find(list, m) then
			m.hum.Health = 0
		end
	end
	local g = room.formation
	R.tick(0.05)
	g.awake, g.parts, g.fell = env.now() - 20, true, env.now()
	g.hornDone, g.hornMay = if o.horn then nil else "not here", true
	room.waves = {} -- (nobody else comes)
	for _, m in list do
		m.unaware = if m.unaware == nil then nil else false
		m.inertUntil = 0
	end
	return inst, room, list
end
local function leave()
	D.leave(R.player)
	R.tick(0.3)
end
-- (stands there; each beat f may move the Hunter somewhere else: a place, off the middle of the hall)
local function watch(inst: any, room: any, seconds: number, f: ((number) -> any)?)
	local c = room.layout.center
	local hrp = R.player.Character.HumanoidRootPart
	R.walk(inst, { seconds = seconds, dt = 0.125, keep = 0.6, keepTo = 1, hold = function()
		return "still"
	end, onStep = function(now: number)
		local to = f and f(now)
		if typeof(to) == "Vector3" or (type(to) == "userdata" and to ~= "stop") then
			hrp.CFrame = R.CF.new(V3.new(to.X, room.layout.floorY + 3, to.Z))
		end
		return if to == "stop" then "stop" else nil
	end })
	local _ = c
end
local function me(): any
	return R.player.Character.HumanoidRootPart.CFrame.Position
end
local function posOf(m: any): any
	return m.model.PrimaryPart.CFrame.Position
end
local function myHits(since: number, with: string?): number
	local k = 0
	for i = since + 1, #R.hits do
		local h = R.hits[i]
		k += if h.kind == "player" and (with == nil or h.with == with) then 1 else 0
	end
	return k
end
-- (at least so long shown before it landed: the mark on the floor for it)
local function shownFor(what: string, land: number): number
	local best = -1
	for i = #drawn, 1, -1 do
		local q = drawn[i]
		if q.d.what == what and q.t <= land and land - q.t < 3 then
			best = math.max(best, land - q.t)
			break
		end
	end
	return best
end

if part == nil or part == "1" then
	-- ══ RAM ══
	do
		local inst, room, list = stage(2, { { "razorback", 2 } }, { from = math.pi, spread = 0.5, far = 24, where = V3.new(0, 0, 0) })
		-- (with its back to the wall: the line ends there)
		local L = room.layout
		local wallX = L.center.X + L.size.X / 2
		local spot = V3.new(wallX - 13, 0, L.center.Z)
		R.player.Character.HumanoidRootPart.CFrame = R.CF.new(V3.new(spot.X, L.floorY + 3, spot.Z))
		for k, m in list do
			m.model:PivotTo(R.CF.new(V3.new(spot.X - 24, posOf(m).Y, spot.Z + (k - 1.5) * 10)))
			m.cds.charge = 0
		end
		local stuck0, runs0, opened, far, lineT = Pack.count.stuck, Pack.count.runs, 0, 0, 0
		local ran, dodged = {}, 0
		watch(inst, room, 14, function(now: number)
			for _, m in list do
				if m.model:GetAttribute("Charging") == "charge" and not ran[m] then
					ran[m] = now
				elseif ran[m] and ran[m] > 0 and now - ran[m] > 0.55 then
					ran[m] = -1
					dodged += 1
					lineT = math.max(lineT, shownFor("tele_line", now))
					return V3.new(spot.X, 0, spot.Z + (if dodged % 2 == 1 then 20 else -20))
				end
				if m.model:GetAttribute("PackAct") == "stuck" and m.busyUntil > now then
					opened = math.max(opened, AI.open(m, now, true))
					far = math.max(far, wallX - posOf(m).X)
				end
			end
			return if Pack.count.stuck > stuck0 and now % 1 < 0.13 and opened > 0 then "stop" else nil
		end)
		check(Pack.count.runs > runs0, "a boar runs", Pack.count.runs - runs0)
		check(lineT >= 0.5, "its line is on the floor before it does", lineT)
		check(Pack.count.stuck > stuck0, "stepped out of, it runs into the wall and sticks there")
		check(opened == W.OPEN, "and what hits it then counts more", opened)
		check(far < 14, "at the wall", string.format("%.1f studs", far))
		check(lastDrawn("packweak") ~= nil and lastDrawn("packstuck") ~= nil, "with stars about its head")
		local blows = 0
		watch(inst, room, 5, nil)
		for _, m in list do
			blows += m.blows or 0
			check(not (m.hum.Health > 0) or (m.busyUntil or 0) < env.now() + 3, "and it gets loose again")
		end
		leave()
		-- (stood in its way it hits you, once)
		inst, room, list = stage(2, { { "razorback", 1 } }, { from = 0, far = 22, salt = 1 })
		list[1].cds.charge = 0
		local first = #R.hits
		watch(inst, room, 4, function()
			return if myHits(first, "charge") > 0 then "stop" else nil
		end)
		check(myHits(first, "charge") == 1, "whoever stays in its way is hit, once", myHits(first, "charge"))
		check(list[1].openUntil == nil, "and it isn't stuck then")
		leave()
	end
	-- ══ NIP ══
	do
		local inst, room, list = stage(2, { { "dire_wolf", 2 } }, { far = 16 })
		local was, bit, out, round = {}, 0, 0, 0
		watch(inst, room, 16, function(now: number)
			for _, m in list do
				local w = was[m] or { n = m.blows or 0 }
				was[m] = w
				if (m.blows or 0) > w.n then
					w.n = m.blows
					w.t, w.way = now, flat(posOf(m) - me())
					bit += 1
				elseif w.t and now - w.t >= 1.15 then
					local off = flat(posOf(m) - me())
					out += if off.Magnitude > m.def.reach + 2.5 then 1 else 0
					round += if off.Magnitude > 1 and w.way.Magnitude > 0.5 and off.Unit:Dot(w.way.Unit) < 0.94 then 1 else 0
					w.t = nil
				end
			end
			return nil
		end)
		check(bit >= 3, "wolves bite", bit)
		check(out >= bit * 0.6, "and are out of reach again after every bite", out .. " of " .. bit)
		check(round >= bit * 0.5, "and round to another side", round)
		leave()
	end
	-- ══ THROW ══
	do
		local inst, room, list = stage(1, { { "goblin", 7 } }, { far = 15 })
		local t0 = Pack.count.throws
		local early, seen, from = 0, 0, #drawn
		watch(inst, room, 14, nil)
		for i = from + 1, #drawn do
			local q = drawn[i]
			if q.d.what == "shot" and q.d.lob and q.d.kind == "boulder" then
				seen += 1
				early += if (q.d.t or 0) < 0.45 then 1 else 0
			end
		end
		check(Pack.count.throws - t0 >= 2, "goblins who wait throw stones", Pack.count.throws - t0)
		check(seen >= 2 and early == 0, "and each of them is in the air long enough to see its ring", early .. " of " .. seen)
		leave()
	end
	-- ══ WALL ══
	do
		local inst, room, list = stage(3, { { "dwarf_axeguard", 1 }, { "dwarf_thunderer", 1 } }, { from = 0, spread = 0.3, far = 26 })
		local G, S = list[1], list[2]
		local between, up = 0, 0
		watch(inst, room, 5, function()
			if G.walling and G.model:GetAttribute("Guarding") == true then
				up += 1
			end
			local a, b = flat(posOf(G) - me()), flat(posOf(S) - me())
			between += if a.Magnitude > 1 and b.Magnitude > a.Magnitude and a.Unit:Dot(b.Unit) > 0.85 then 1 else 0
			return nil
		end)
		check(up >= 4, "a dwarf's shield is up", up)
		check(between >= 6, "between you and the one who shoots", between)
		local now = env.now()
		G.walling, G.wallDown = true, nil
		local p, look = posOf(G), G.model.PrimaryPart.CFrame.LookVector
		check(AI.wall(G, p + look * 6, false, now) == W.WALL.counts, "a light blow from the front counts half")
		check(AI.wall(G, p - look * 6, false, now) == nil, "from behind there is no shield")
		check(AI.wall(G, p + look * 6, true, now) == "down", "a heavy one knocks it aside")
		check(G.walling == nil and AI.wall(G, p + look * 6, false, now + 1) == nil, "for a while")
		check(AI.open(G, now + 0.3, true) == W.OPEN, "and it stands there open")
		check(AI.wall(S, p, false, now) == nil, "nobody else has one")
		leave()
	end
	-- ══ WHAT A BLOW DOES TO THEM ══ (struck from behind; a heavy blow drawn back in front of a shield)
	local send = env.serverLog.onServer
	local function facingMe(m: any): number
		local off = flat(me() - posOf(m))
		return if off.Magnitude > 0.1 then flat(m.model.PrimaryPart.CFrame.LookVector):Dot(off.Unit) else 0
	end
	local function before(m: any, back: boolean, gap: number)
		local p = me()
		R.player.Character.HumanoidRootPart.CFrame = R.CF.lookAt(p, p + V3.new(1, 0, 0))
		local at_ = V3.new(p.X + gap, posOf(m).Y, p.Z)
		m.model:PivotTo(R.CF.lookAt(at_, at_ + V3.new(if back then 1 else -1, 0, 0)))
	end
	do
		local inst, room, list = stage(2, { { "goblin", 3 } }, { far = 20, salt = 3 })
		watch(inst, room, 0.4, nil)
		local r0, turned, tries = Pack.count.rounds, 0, 0
		local real = AI.round
		AI.round = function(m: any, from: any, now: number)
			before(m, true, 4.5) -- (as the blow lands it is looking the other way)
			m.busyUntil = 0
			return real(m, from, now)
		end
		for _, m in list do
			if m.hum.Health > 0 then
				m.hum.MaxHealth, m.hum.Health = 1e6, 1e6
				m.stunUntil, m.roundT = 0, nil
				before(m, true, 4.5)
				tries += 1
				local hp, seen, best = m.hum.Health, false, -1
				send(R.player, "attack", { aim = { posOf(m).X, posOf(m).Y, posOf(m).Z } })
				for _ = 1, 20 do
					R.tick(0.05)
					seen = seen or m.model:GetAttribute("PackAct") == "start"
					best = if seen then math.max(best, facingMe(m)) else best
				end
				turned += if seen and best > 0.9 and m.hum.Health < hp then 1 else 0
				m.model:PivotTo(R.CF.new(m.model.PrimaryPart.CFrame.Position + V3.new(0, 0, 26)))
				R.tick(0.7)
			end
		end
		AI.round = real
		check(tries == 3 and turned == 3 and Pack.count.rounds == r0 + 3, "struck from behind, it starts and turns round to you", turned .. " of " .. tries)
		leave()
	end
	do
		local inst, room, list = stage(3, { { "dwarf_axeguard", 2 } }, { far = 34, salt = 4 })
		local G = list[1]
		G.hum.MaxHealth, G.hum.Health = 1e7, 1e7
		watch(inst, room, 0.3, nil)
		list[2].hum.Health = 0
		local b0, s0 = Pack.count.braced, Pack.count.smashed
		G.busyUntil, G.stunUntil, G.wallDown, G.walling, G.braceTill = 0, 0, nil, nil, nil
		G.model:SetAttribute("Guarding", nil)
		room.formation[R.player] = room.formation[R.player] or {}
		local real = Pack.way -- (as if it had its shield down just now, for a blow of its own)
		Pack.way = function() end
		before(G, false, 6)
		send(R.player, "heavy", { aim = { posOf(G).X, posOf(G).Y, posOf(G).Z } })
		local up_ = G.walling == true and G.model:GetAttribute("Guarding") == true
		for _ = 1, 10 do
			R.tick(0.1)
		end
		Pack.way = real
		check(Pack.count.braced == b0 + 1 and up_, "a heavy blow drawn back in front of a dwarf: up goes the shield", Pack.count.braced - b0)
		check(Pack.count.smashed == s0 + 1 and G.model:GetAttribute("Guarding") == nil, "and the blow knocks it aside", Pack.count.smashed - s0)
		leave()
	end
	-- ══ BURROW ══
	do
		local inst, room, list = stage(1, { { "kobold_tunneler", 3 } }, { far = 22 })
		for _, m in list do
			m.cds.burrow = 0
		end
		local d0, first, ring, up_, moved = Pack.count.dizzy, #R.hits, nil, nil, 0
		watch(inst, room, 9, function(now: number)
			for _, m in list do
				-- (they dig from afar only; how soon one may begin is chance, and some days all three were at my feet first)
				m.nextSpecial = if m.nextSpecial and not ring then 0 else m.nextSpecial
				if m.model:GetAttribute("Burrowed") then
					local q = lastDrawn("tele_ring", now - 0.2)
					if q and flat(at(q.d.at) - posOf(m)).Magnitude < 6 and not ring then
						ring = q.t
						moved += 1
						return me() + V3.new(17, 0, 0)
					end
				elseif ring and not up_ and lastDrawn("burst", ring) then
					up_ = lastDrawn("burst", ring).t
				end
			end
			return if Pack.count.dizzy > d0 then "stop" else nil
		end)
		check(ring ~= nil, "a ring shows where it comes up")
		check(ring and up_ and up_ - ring >= 0.4, "in time to step out of it", ring and up_ and up_ - ring)
		check(Pack.count.dizzy > d0, "and then it is dizzy")
		check(myHits(first, "burrow") == 0, "and has hit nobody", myHits(first, "burrow"))
		leave()
	end
end
if part == nil or part == "2" then
	-- ══ STEP ══
	do
		local inst, room, list = stage(4, { { "dark_elf_stalker", 2 } }, { far = 16 })
		for _, m in list do
			m.cds.blink, m.cds.leap = 0, math.huge
		end
		local first, warned, came, s0 = #R.hits, 99, 0, Pack.count.spent
		watch(inst, room, 8, function()
			while #R.hits > first do
				first += 1
				local h = R.hits[first]
				if h.with == "blink" then
					came += 1
					warned = math.min(warned, shownFor("tele_ring", h.t))
				end
			end
			return if came >= 1 then "stop" else nil
		end)
		check(came >= 1 and Pack.count.steps >= 1, "a dark elf steps through the dark", came)
		check(warned >= 0.4, "the ring is there first", warned)
		for _, m in list do
			m.cds.blink, m.busyUntil = 0, 0
		end
		watch(inst, room, 8, function(now: number)
			local q = lastDrawn("tele_ring", now - 0.15)
			return if Pack.count.spent > s0 then "stop" elseif q and q.d.r == 5.5 then me() + V3.new(13, 0, 0) else nil
		end)
		check(Pack.count.spent > s0, "stepped out of it, it has to catch its breath")
		leave()
	end
	-- ══ SWARM ══
	do
		local inst, room, list = stage(1, { { "giant_rat", 6 } }, { far = 14 })
		local function round(dodge: boolean): (number, number, number, number)
			local s0, h0, first = Pack.count.swarms, Pack.count.heaps, #R.hits
			room.formation.swarm = { at = env.now() + 0.5 }
			local hum, open, moved, land = 0, 0, false, nil
			watch(inst, room, 7, function(now: number)
				local k = 0
				for _, m in list do
					k += if m.model:GetAttribute("PackAct") == "hum" and m.hum.Health > 0 and m.busyUntil > now then 1 else 0
					if m.model:GetAttribute("PackAct") == "dizzy" and (m.openUntil or 0) > now then
						open = math.max(open, AI.open(m, now, true))
					end
				end
				hum = math.max(hum, k)
				if Pack.count.swarms > s0 and not land and room.formation.swarm.on then
					land = room.formation.swarm.on - 0.2
				end
				local q = lastDrawn("tele_ring", now - 0.15)
				if dodge and not moved and q and q.d.r == W.SWARM.radius then
					moved = true
					return me() + V3.new(16, 0, 0)
				end
				return if land and now > land + 0.8 then "stop" else nil
			end)
			return hum, myHits(first, "swarm"), Pack.count.heaps - h0, open
		end
		local hum, hits = round(false)
		check(hum >= 3, "rats hum together", hum)
		check(hits == 1, "and come down on you as one blow", hits)
		local _, hits2, heaps, open = round(true)
		check(hits2 == 0 and heaps == 1, "stepped out of, they lie in a heap", heaps)
		check(open == W.OPEN, "open to a wide blow", open)
		local ring = lastDrawn("tele_ring")
		check(ring and ring.d.t >= 0.7, "the ring at your feet is there long enough", ring and ring.d.t)
		local slow = 0
		watch(inst, room, 1.5, nil)
		for _, m in list do
			slow += if m.hum.Health > 0 and m.hum.WalkSpeed > (m.baseSpeed or 16) * 1.46 then 1 else 0
		end
		check(slow == 0, "and each has its own pace again", slow)
		leave()
	end
	-- ══ FEIGN ══
	do
		local inst, room, list = stage(1, { { "skeleton", 8 } }, { far = 16 })
		watch(inst, room, 1, nil)
		for _, m in list do
			m.hum.Health = m.hum.MaxHealth * 0.35
		end
		local f0, d0 = Pack.count.feigns, Pack.count.found
		watch(inst, room, 0.8, nil)
		local down = {}
		for _, m in list do
			if m.feignTill then
				table.insert(down, m)
			end
		end
		check(Pack.count.feigns - f0 == W.FEIGN.most and #down == W.FEIGN.most, "skeletons fall down dead, two of a hall at most", #down)
		check(#down == 0 or down[1].model:GetAttribute("PackAct") == "feign", "as every client sees")
		if #down >= 2 then
			local now = env.now()
			check(AI.open(down[1], now, false) == 1, "a friend's blow finds nothing out")
			check(AI.open(down[1], now, true) == Pack.OPEN.caught, "yours counts double")
			check(AI.open(down[1], now, true) < 2, "once")
			check(Pack.count.found == d0 + 1, "it is found out", Pack.count.found - d0)
			local b0 = down[2].blows or 0
			watch(inst, room, 7, nil)
			check(down[2].feignTill == nil and down[2].hum.Health > 0, "left alone it gets up again")
			check((down[2].blows or 0) > b0 or (down[2].whiffs or 0) > 0 or down[2].waitsNow ~= nil, "and fights on")
			check(down[2].feigned == true, "it does it once in its life")
		end
		leave()
	end
	-- ══ HORN ══
	for round = 1, 2 do
		local inst, room, list = stage(1, { { "goblin", 6 } }, { far = 26, salt = round, horn = true })
		watch(inst, room, 0.6, nil)
		local h0, b0, c0, m0 = Pack.count.horns, Pack.count.broken, Pack.count.helped, #Npcs.monsters
		for i = 1, 4 do
			list[i].hum.Health = 0
		end
		watch(inst, room, 1.1, nil)
		local g = room.formation
		local H = g.hornBy
		check(H ~= nil and Pack.count.horns == h0 + 1, "half of them down, one blows the horn " .. round, Pack.count.horns - h0)
		check(H and H.model:GetAttribute("PackAct") == "horn" and lastDrawn("packhorn") ~= nil, "and everybody sees and hears it " .. round)
		if H and round == 1 then
			watch(inst, room, 2.2, nil)
			check(Pack.count.helped == c0 + 2, "two come", Pack.count.helped - c0)
			local small, theirs = 0, 0
			for _, m in Npcs.monsters do
				if m.called then
					theirs += 1
					small += if m.hum.MaxHealth <= H.hum.MaxHealth * 0.5 and m.def.dmg < H.def.dmg and m.summoned then 1 else 0
				end
			end
			check(theirs == 2 and small == 2, "small ones, with nothing to collect", small)
			for _, m in list do
				m.hum.Health = 0
			end
			watch(inst, room, 2.5, nil)
			local left = 0
			for _, m in Npcs.monsters do
				left += if m.called and m.hum.Health > 0 then 1 else 0
			end
			check(left == 0, "gone when the hall's own have fallen", left)
		elseif H then
			H.hum.Health -= 1
			watch(inst, room, 2.6, nil)
			check(Pack.count.broken == b0 + 1 and Pack.count.helped == c0, "a blow in time stops it: nobody comes", Pack.count.helped - c0)
			check(lastDrawn("packhornbroke") ~= nil, "and you are told")
		end
		local _ = m0
		leave()
	end
	-- ══ HEAVY ══
	do
		local inst, room, list = stage(4, { { "ogre", 1 } }, { far = 9 })
		local m = list[1]
		m.cds.slam, m.cds.boulder = 0, math.huge
		local s0, first, open = Pack.count.spent, #R.hits, 0
		watch(inst, room, 9, function(now: number)
			if m.model:GetAttribute("PackAct") == "spent" then
				open = math.max(open, AI.open(m, now, true))
				return "stop"
			end
			return if m.model:GetAttribute("Charging") == "slam" and flat(me() - posOf(m)).Magnitude < 14 then me() + V3.new(18, 0, 0) else nil
		end)
		check(Pack.count.spent > s0, "an ogre's blow that finds nobody leaves it out of breath")
		check(open == W.OPEN and myHits(first, "slam") == 0, "that is your moment", open)
		leave()
	end
	-- ══ A FAULT IN A WAY: the hall goes on, without its ways, its mind still there ══
	do
		local inst, room, list = stage(1, { { "giant_rat", 5 } }, { far = 12 })
		local g = room.formation
		g.swarm = 7
		local w0, blows = Pack.count.wayless, 0
		watch(inst, room, 6, nil)
		for _, m in list do
			blows += m.blows or 0
		end
		check(g.wayless == true and Pack.count.wayless == w0 + 1, "a fault in a way is noticed, once", Pack.count.wayless - w0)
		check(g.plain == nil and AI.dulled == nil, "the pack keeps its mind", tostring(g.plain))
		check(blows >= 2, "and they fight on", blows)
		leave()
	end
	-- ══ NOTHING LEFT ON THE DEAD, AND ENOUGH WAYS FROM E TO B ══
	do
		local inst, room, list = stage(3, { { "dwarf_axeguard", 3 } }, { far = 30 })
		watch(inst, room, 3, function()
			return if list[1].walling then "stop" else nil -- (still on its way to you)
		end)
		local had = 0
		for _, m in list do
			had += if m.model:GetAttribute("Guarding") then 1 else 0
			m.hum.Health = 0
		end
		watch(inst, room, 0.6, nil)
		local left = 0
		for _, m in list do
			left += if m.model:GetAttribute("Guarding") or m.model:GetAttribute("PackAct") then 1 else 0
		end
		check(had >= 1 and left == 0, "no shield is left up on the dead", left .. " of " .. had)
		leave()
		local per, all, whose = {}, {}, {}
		local HORN = false
		for kind, def in Npcs.Monsters.DEFS do
			if def.rank and def.rank <= 4 and def.role ~= "boss" then
				local w = Pack.wayOf({ kind = kind, def = def })
				if not w and table.find(def.sp or {}, "burrow") then
					w = "burrow"
				end
				if w then
					per[def.rank] = per[def.rank] or {}
					per[def.rank][w] = (per[def.rank][w] or 0) + 1
					all[w] = true
				end
				if table.find(def.sp or {}, "burrow") then
					all.burrow = true
				end
				HORN = HORN or W.HELP[tostring(def.family)] ~= nil
				whose[def.family] = whose[def.family] or w ~= nil
			end
		end
		all.horn = HORN or nil
		local k, plain = 0, {}
		for _ in all do
			k += 1
		end
		for f, has in whose do
			if not has then
				table.insert(plain, f)
			end
		end
		table.sort(plain)
		check(k >= 8, "at least eight ways to fight from E to B", k)
		for rank = 1, 4 do
			local kinds = 0
			local words = {}
			for w, c in per[rank] or {} do
				kinds += 1
				table.insert(words, w .. " " .. c)
			end
			table.sort(words)
			check(kinds >= 5, "rank " .. rank .. ": five and more of them", table.concat(words, ", "))
		end
		check(#plain <= 12, "few families have none", table.concat(plain, ", "))
		-- (and they are heard: every voice that is asked for is one a monster has)
		local fs = require("@lune/fs")
		local has = string.match(fs.readFile("src/client/WorldSfx.luau"), "MONSTER_EVENTS = (%b{})") or ""
		local asked, mute = 0, {}
		for event in string.gmatch(fs.readFile("src/client/PackMoves.luau"), 'voice%(m, "(%w+)"') do
			asked += 1
			if not string.find(has, '"' .. event .. '"', 1, true) then
				table.insert(mute, event)
			end
		end
		check(asked >= 6 and #mute == 0, "every voice they are drawn with is there", if #mute > 0 then table.concat(mute, ", ") else asked)
		for _, kind in W.HELP do
			check(Npcs.Monsters.DEFS[kind] ~= nil, "whoever comes to the horn is there: " .. kind)
		end
	end
end
if part == nil or part == "3" then
	-- ══ YOUR PARTY ══
	local Allies = R.Allies or env.Loader.require(env.server.HunterLive.Allies)
	local mind, Talk = Allies.mind, Allies.Talk
	local TEAM = { { class = "tanker" }, { class = "ranger" }, { class = "assassin" } }
	do
		local inst, room, list = stage(1, { { "goblin", 7 } }, { far = 15, team = TEAM })
		local g = room.formation
		watch(inst, room, 1, nil)
		check(#(inst.allies or {}) == 3, "a party of three", #(inst.allies or {}))
		-- (what each of them is worth to whom)
		local st = { inst = inst, at = me() }
		local now = env.now()
		local m = list[1]
		m.waitsNow, m.lead, m.feignTill = true, nil, nil
		check(mind.pack(st, "assassin", m, now) < -10 and mind.pack(st, "ranger", m, now) < -10, "one that hangs back is for the quick one and the one who shoots")
		m.waitsNow, m.lead = nil, true
		check(mind.pack(st, "fighter", m, now) > 0, "the leader is yours")
		m.lead, m.feignTill = nil, now + 2
		check(mind.pack(st, "ranger", m, now) > 40, "and so is one that plays dead")
		m.feignTill, g.hornBy, g.hornAt = nil, m, now - 1
		check(mind.pack(st, "ranger", m, now) < -30, "whoever blows for help is anybody's")
		g.hornBy = nil
		check(mind.pack(nil, "ranger", m, now) == 0 and mind.pack(st, "ranger", { boss = true, formation = g }, now) == 0, "in the street and at a boss nothing of it counts")
		leave()
	end
	do
		-- (four halls: whom do they go for while some of the pack wait their turn?)
		local wait, near, any, leadHit, calls, pointed = 0, 0, 0, 0, 0, 0
		for round = 1, 4 do
			for k in Talk.last do
				Talk.last[k] = nil
			end
			local inst, room, list = stage(2, { { "goblin", 4 }, { "kobold", 3 } }, { far = 17, team = TEAM, salt = 20 + round })
			for _, m in list do
				m.hum.MaxHealth *= 6
				m.hum.Health = m.hum.MaxHealth
			end
			local L = list[1]
			local g = room.formation
			g.leader, g.crowned, g.mates, g.fell, L.lead = L, true, 6, nil, true
			local log0 = Talk.count
			local said = nil
			watch(inst, room, if round <= 2 then 16 else 8, function(now: number)
				local waiting = 0
				for _, m in list do
					waiting += if m.waitsNow and m.hum.Health > 0 then 1 else 0
				end
				for _, r in inst.allies or {} do
					if (r.class == "assassin" or r.class == "ranger") and r.focus and waiting > 0 then
						any += 1
						wait += if r.focus.waitsNow then 1 else 0
						leadHit += if r.focus == L then 1 else 0
						near += waiting / #list
					end
				end
				for i = #Talk.log, 1, -1 do
					local q = Talk.log[i]
					if q.t < now - 1 then
						break
					end
					if q.when == "lead" and not said then
						said = q
						calls += 1
						-- (struck, or out of a blow's way, in the very moment it pointed: that pose is on top then)
						pointed += if q.who.model:GetAttribute("ActionPose") == "point" or (q.who.showsTill or 0) > now then 1 else 0
					end
				end
				return nil
			end)
			local _ = log0
			leave()
		end
		check(any > 40, "they fight", any)
		check(wait / math.max(1, any) > near / math.max(1, any), "they go for those who hang back more than for the others", string.format("%.0f %% of their time; by chance %.0f %%", wait / math.max(1, any) * 100, near / math.max(1, any) * 100))
		check(leadHit / math.max(1, any) < 0.12, "and leave you the leader", string.format("%.0f %%", leadHit / math.max(1, any) * 100))
		check(calls >= 1 and pointed == calls, "one of them tells you which it is, and points", calls .. " of 2 and more")
	end
	do
		-- (a hall that sleeps, walked into with a party)
		local said, early, halls = 0, 0, 0
		for round = 1, 3 do
			for k in Talk.last do
				Talk.last[k] = nil
			end
			D.salt = 900 + round
			math.randomseed(D.salt)
			local inst = R.enter({ rank = 1, class = "fighter", kind = "gate", team = TEAM })
			local first = #Talk.log
			R.walk(inst, { seconds = 60, dt = 0.125, keep = 0.5, keepTo = 1, onStep = function(_, _, room)
				local g = room.formation
				if room.state == "active" and g and not g.awake then
					for _, r in inst.allies or {} do
						local f = r.focus
						early += if f and f.unaware and f.hum.Health > 0 and (r.used == true) and f.formation == g then 1 else 0
					end
				end
				return if inst.at > 2 then "stop" else nil
			end })
			halls += 1
			for i = first + 1, #Talk.log do
				said += if Talk.log[i].when == "asleep" then 1 else 0
			end
			leave()
		end
		check(early == 0, "nobody of yours wakes them before you", early)
		check(said <= halls, "a word about it at most once a Gate", said .. " in " .. halls)
	end
end
if part == nil or part == "4" then
	-- ══ IN THE STREET ══ (a break: no hall, no sleep, no horn; houses instead of walls)
	local player = R.rig.player
	R.player = player
	local serial = 0
	-- who = { { kind, how many }, ... } or how many of whatever comes out; o: { from, spread, far, rank, house, own }
	local function street(who: any, o: any?): (any, { any }, any)
		o = o or {}
		serial += 1
		local rank = o.rank or 2
		math.randomseed(4100 + serial * 13)
		R.rig.dress({ class = "fighter", rank = rank, kind = "typical" })
		local at_ = V3.new(3000, 0, 3000 + serial * 500)
		local hrp = player.Character.HumanoidRootPart
		local hum = player.Character:FindFirstChildOfClass("Humanoid")
		hrp.CFrame = R.CF.new(at_ + V3.new(0, 3, 0))
		hum.Health = hum.MaxHealth
		R.clearSolids()
		R.groundAt = function()
			return 0
		end
		if o.house then
			local make = env.Loader.globals.Instance.new
			local model = make("Model")
			local wall = make("Part")
			wall.Name, wall.Size, wall.Anchored, wall.CanCollide = "House", V3.new(o.house.size[1], 30, o.house.size[2]), true, true
			wall.CFrame = R.CF.new(at_ + V3.new(o.house.at[1], 15, o.house.at[2]))
			wall.Parent = model
			model.Parent = env.Loader.globals.workspace
			R.solid(model)
		end
		R.tick(0.05)
		local id = 990000 + serial
		local list = nil
		if type(who) == "number" then
			list = Npcs.spawnPack(rank, at_ + V3.new(0, 0, -30), id, who)
		else
			list = {}
			local pack = Npcs.streetPack()
			for _, q in who do
				for _ = 1, q[2] do
					local m = Npcs.spawnMonster(rank, at_ + V3.new(0, 0, -30), id, q[1], true)
					m.formation = pack
					table.insert(list, m)
				end
			end
		end
		for i, m in list do
			local a = (o.from or -math.pi / 2) + (i - (#list + 1) / 2) * (o.spread or 0.35)
			local y = m.model.PrimaryPart.CFrame.Position.Y
			m.model:PivotTo(R.CF.new(V3.new(at_.X + math.cos(a) * (o.far or 26), y, at_.Z + math.sin(a) * (o.far or 26))))
			Npcs.holdLine(m)
		end
		local layout = { floorY = 0, center = at_, near = at_, size = env.roblox.Vector2.new(400, 400) }
		return { done = false, at = 1, rooms = { { kind = "hall", state = "active", monsters = list, layout = layout } } }, list, at_
	end
	local function clear(list: { any })
		for _, m in list do
			Npcs.removeMonster(m)
		end
		R.tick(0.2)
	end
	local IDLE = { sleep = true, eat = true, scrap = true, guard = true, heap = true, sit = true, still = true }
	do
		-- (what the city puts out when a Gate breaks)
		local led, slept, over, horns = 0, 0, 0, Pack.count.horns
		for rank = 1, 4 do
			local fake, list = street(6, { rank = rank })
			local g = list[1].formation
			local one = g ~= nil and g.street == true and not g.plain
			for _, m in list do
				one = one and m.formation == g
			end
			check(one, "rank " .. rank .. ": those who come out together are one pack")
			local lead = nil
			watch(fake, fake.rooms[1], 14, function(now: number)
				for _, m in list do
					slept += if m.unaware or IDLE[m.model:GetAttribute("PackAct") or ""] then 1 else 0
					lead = lead or (m.model:GetAttribute("PackLead") and m)
					if m.hum.Health > 0 and now % 3 < 0.13 then
						m.hum.Health = math.max(1, m.hum.Health - m.hum.MaxHealth * 0.1)
					end
				end
				local T = g[player] and g[player].turns
				if T then
					local k = 0
					for _ in T.on do
						k += 1
					end
					-- (a pack has some a rank above or below: how many at once goes by whoever asks)
					local most = 0
					for _, m in list do
						most = math.max(most, Pack.ON[math.clamp(m.rank or rank, 1, 6)])
					end
					over = math.max(over, k - most)
				end
				return nil
			end)
			led += if lead then 1 else 0
			-- (half of them down: no horn)
			for i = 1, 3 do
				list[i].hum.Health = 0
			end
			watch(fake, fake.rooms[1], 4, nil)
			local left = 0
			for i = 1, 3 do
				for _, k in { "PackAct", "Eyes", "Feint", "Guarding" } do
					left += if list[i].model.Parent and list[i].model:GetAttribute(k) ~= nil then 1 else 0
				end
			end
			check(left == 0, "rank " .. rank .. ": nothing of it is left on the dead", left)
			clear(list)
		end
		check(led == 4, "each with one to follow", led .. " of 4")
		check(slept == 0, "nobody sleeps, eats or stands guard in the street", slept)
		check(over <= 0, "they take turns", over)
		check(Pack.count.horns == horns, "and nobody blows for help: a break has waves of its own")
	end
	do
		-- (two waves at once share their turns)
		local fake, list = street({ { "goblin", 4 } }, { rank = 1 })
		watch(fake, fake.rooms[1], 4, nil)
		local old = list[1].formation
		local new = Npcs.streetPack(old)
		check(old[player] ~= nil and new[player] == old[player], "the next wave takes its turns with those who are still there")
		check(new ~= old and new.leader == nil and new.list == nil, "and is a pack of its own")
		check(next(Npcs.streetPack({ plain = true, [player] = { nextSwing = 0 } })[player] or {}) == nil, "(nothing is taken over from one without a mind)")
		clear(list)
	end
	do
		-- (a boar and a house: the house stands ten studs behind the Hunter)
		local fake, list, at_ = street({ { "razorback", 2 } }, { house = { at = { 0, 18 }, size = { 60, 8 } }, far = 24, spread = 0.4 })
		local faceZ = at_.Z + 14
		for _, m in list do
			m.cds.charge = 0
		end
		local ran, stuck, dodged, inside = {}, 0, 0, -math.huge
		watch(fake, fake.rooms[1], 16, function(now: number)
			for _, m in list do
				inside = math.max(inside, posOf(m).Z - faceZ)
				if m.model:GetAttribute("Charging") == "charge" and not ran[m] then
					ran[m] = now
				elseif ran[m] and ran[m] > 0 and now - ran[m] > 0.55 then
					ran[m] = -1
					dodged += 1
					return at_ + V3.new(if dodged % 2 == 1 then 20 else -20, 0, 0)
				end
				stuck += if m.model:GetAttribute("PackAct") == "stuck" then 1 else 0
			end
			return if stuck > 3 then "stop" else nil
		end)
		check(dodged > 0 and stuck > 0, "a boar that misses you runs into the house behind you and sticks there", dodged .. " runs")
		check(inside < 0, "and never through its wall", string.format("%.1f studs", inside))
		clear(list)
	end
	do
		-- (behind a house: nobody pushes at the wall, and nobody stands there like a post)
		local fake, list, at_ = street({ { "goblin", 4 } }, { rank = 1, house = { at = { 0, -30 }, size = { 160, 6 } }, far = 60, spread = 0.12 })
		local stood, worst, wall = {}, 0, 0
		watch(fake, fake.rooms[1], 12, function(now: number)
			for _, m in list do
				local moving = (m._moved or 0) > 0.02 or m.model:GetAttribute("PackAct") ~= nil or (m.busyUntil or 0) > now
				stood[m] = if moving then 0 else (stood[m] or 0) + 0.125
				worst = math.max(worst, stood[m])
				wall += if m._wall then 1 else 0
			end
			return nil
		end)
		check(worst < 4, "out of your sight they look about, and don't stand there", string.format("%.1f s", worst))
		local _ = at_
		clear(list)
	end
	do
		-- (its mind fails: they fight on without it. Goblins: whom the city sends is chance, and archers never ask for a turn)
		local real = Pack.waits
		Pack.waits = function()
			error("a fault, on purpose")
		end
		local fake, list = street({ { "goblin", 5 } }, { rank = 2 })
		local first = #R.hits
		watch(fake, fake.rooms[1], 12, nil)
		check(list[1].formation.plain == true, "a fault in its mind switches it off for that wave")
		check(#R.hits > first, "and they fight on without it", #R.hits - first)
		Pack.waits, AI.dulled = real, nil
		clear(list)
	end
	do
		-- (called up: one of those who called it)
		local inst, room, list = stage(3, { { "orc", 3 } }, { far = 24 })
		local s = Npcs.spawnSummon("goblin", posOf(list[1]) + V3.new(4, 0, 0), list[1])
		check(s ~= nil and s.formation == room.formation and s.leash == list[1].leash and s.obstacles == list[1].obstacles, "what one of them calls up fights as one of them, in their hall")
		watch(inst, room, 4, nil)
		check(s.lead == nil and not s.unaware and table.find(room.formation.list, s) ~= nil, "it takes its turn, and leads nobody")
		room.formation.plain = true
		local t = Npcs.spawnSummon("goblin", posOf(list[1]) + V3.new(4, 0, 0), list[1])
		check(t ~= nil and t.formation == nil, "(where they fight without a mind it does too)")
		leave()
		-- (by a boss in the street: guards, who follow nobody else)
		local fake, guards = street({ { "goblin", 5 } }, { rank = 1 })
		local pack = Npcs.streetPack(nil, true)
		for _, m in guards do
			m.formation = pack
		end
		local crowns = 0
		watch(fake, fake.rooms[1], 5, function()
			for _, m in guards do
				crowns += if m.model:GetAttribute("PackLead") then 1 else 0
			end
			return nil
		end)
		check(crowns == 0 and pack[player] ~= nil and pack[player].turns ~= nil, "a boss's guards take turns, and none of them wears the mark of a leader")
		clear(guards)
	end
end
check(AI.dulled == nil, "its mind never failed", AI.dulled)
-- ══ 5 · WHAT SEVERAL OF THEM DO TOGETHER (server/HunterLive/PackWays2) ══
if part == nil or part == "5" then
	local W2 = Pack.WAYS2
	check(W2 ~= nil, "the pack has the five that it does together")
	local LOOKS: { [string]: boolean } = {} -- (every pose that was asked for)
	local OPENS = { reload = true, dizzy = true, spent = true, tumble = true, flat = true }
	-- one of them, staged: what = its clock; mark = what is drawn first; f(now, q, list) once a beat, q.t0 = since when
	-- (what they run into in one hall, a pillar in their lane, isn't there in the next: o.till says when it is one to judge)
	local once: any = nil
	local function play(rank: number, who: { any }, what: string, count: string, mark: string, o: any, f: any?): any
		local q: any = nil
		for try = 0, 2 do
			o.salt = try * 40
			q = once(rank, who, what, count, mark, o, f)
			if not o.till or o.till(q) then
				break
			end
		end
		return q
	end
	function once(rank: number, who: { any }, what: string, count: string, mark: string, o: any, f: any?): any
		local inst, room, list = stage(rank, who, o)
		local g = room.formation
		g.clocks = { volley = 1e9, chain = 1e9, rank = 1e9, breath = 1e9, hop = 1e9 }
		g.clocks[what] = env.now() + 0.6
		g.swarm = { at = 1e9 }
		local c0 = Pack.count[count]
		local tellIt = g.tell
		local told: { [string]: boolean } = {}
		g.tell = function(id: string)
			told[id] = true
			return tellIt(id)
		end
		local q = { what = what, told = told, hits = 0, others = 0, open = 0, inst = inst, room = room, list = list, g = g, first = #R.hits, looks = {} }
		local hrp = R.player.Character.HumanoidRootPart
		local hum = R.player.Character:FindFirstChildOfClass("Humanoid")
		local floor = room.layout.floorY + 3
		q.home = flat(hrp.CFrame.Position)
		watch(inst, room, o.seconds or 9, function(now: number)
			hum.Health = hum.MaxHealth
			for _, m in list do
				m.throwT, m.nextSpecial = 1e9, 1e9
			end
			if not q.t0 and Pack.count[count] > c0 then
				q.t0 = now
				q.till = math.max(g.bigTill or 0, now + 3.2)
				g.clocks[what] = 1e9
				q.began = #R.hits
			end
			if q.t0 then
				local seen = lastDrawn(mark, q.t0 - 0.3)
				q.seen = q.seen or seen and seen.t
				for _, m in list do
					local a = m.model.Parent and m.model:GetAttribute("PackAct")
					if a then
						q.looks[a] = true
						LOOKS[a] = true
					end
					if (m.openUntil or 0) > now and OPENS[a or ""] and not m._opened then
						m._opened = true
						q.open += 1
					end
				end
				if now > (q.till or 0) + 0.3 then
					return "stop"
				end
			end
			local to = f and q.t0 and f(now, q, list)
			if to then
				hrp.CFrame = R.CF.new(to.X, floor + (to.Y or 0), to.Z)
			end
			return nil
		end)
		for i = (q.began or q.first) + 1, #R.hits do
			local h = R.hits[i]
			if h.kind == "player" then
				if h.with == what then
					q.hits += 1
					q.hitAt = q.hitAt or h.t
				elseif h.t > q.t0 + 1 and h.t < (q.till or 0) - 1.6 then -- (what was in the air already may still come down)
					q.others += 1
				end
			end
		end
		leave()
		return q
	end
	local function said(q: any, name: string, looks: { string })
		check(q.t0 ~= nil, name .. ": they do it")
		if not q.t0 then
			return false
		end
		for _, l in looks do
			check(q.looks[l], name .. ": they look it, " .. l)
		end
		check(q.seen and q.seen <= q.t0 + 1.3, name .. ": it is shown", q.seen and q.seen - q.t0)
		check(type(D.PACK[q.what]) == "string" and q.told[q.what], name .. ": and whoever it catches is told what to do")
		return true
	end

	-- (every archer at once)
	local ARCH = { { "orc_archer", 4 } }
	local q = play(3, ARCH, "volley", "volleys", "tele_ring", { far = 28, spread = 0.25 })
	if said(q, "a volley", { "draw", "reload" }) then
		check(q.hits == 1, "a volley: who stands there gets one arrow of it, not four", q.hits)
		check(q.hitAt and q.hitAt - q.seen >= 1.2, "a volley: a second and more to step aside", q.hitAt and q.hitAt - q.seen)
		check(q.others == 0, "a volley: nothing else of them lands meanwhile", q.others)
		check(q.open >= 3, "a volley: and then all of them reload", q.open)
	end
	q = play(3, ARCH, "volley", "volleys", "tele_ring", { far = 28, spread = 0.25 }, function(_, z)
		return z.home + V3.new(8, 0, 0)
	end)
	check(q.t0 and q.hits == 0, "a volley: a few steps, and none of it finds you", q.hits)
	local e0 = Pack.count.emptied
	q = play(3, ARCH, "volley", "volleys", "tele_ring", { far = 28, spread = 0.25 }, function(now, z, list)
		if now - z.t0 > 0.4 and not z.done then
			z.done = true
			for _, m in list do
				m.interruptAt = now
			end
		end
		return nil
	end)
	check(q.t0 and q.hits == 0 and Pack.count.emptied - e0 >= 3, "a volley: struck while they draw, their rings are empty", Pack.count.emptied - e0)

	-- (the line between two)
	local PAIR = { { "spider", 2 }, { "goblin", 1 } }
	q = play(2, PAIR, "chain", "chains", "packline", { far = 18, spread = 0.6, till = function(z) return z.hits > 0 end })
	if said(q, "a chain", { "hold" }) then
		check(q.hits == 1, "a chain: who stands there is caught by it once", q.hits)
		check(q.hitAt and q.hitAt - q.seen >= 1.5, "a chain: seen long before it is there", q.hitAt and q.hitAt - q.seen)
		check(q.others == 0, "a chain: nothing else of them lands meanwhile", q.others)
	end
	local j0 = Pack.count.jumped
	q = play(2, PAIR, "chain", "chains", "packline", { far = 18, spread = 0.6 }, function(_, z, list)
		-- (up as it comes)
		local mid = (posOf(list[1]) + posOf(list[2])) / 2
		local near = flat(mid - z.home).Magnitude < 4.5 and (list[1].busyUntil or 0) > z.t0 + 1.4
		return z.home + V3.new(0, if near then 3.5 else 0, 0)
	end)
	check(q.t0 and q.hits == 0 and Pack.count.jumped > j0, "a chain: jumped over, it does nothing", q.hits .. " hits, jumped " .. Pack.count.jumped - j0)
	check(q.open >= 2, "a chain: and the two of them are dizzy", q.open)
	local s0 = Pack.count.snapped
	q = play(2, PAIR, "chain", "chains", "packline", { far = 18, spread = 0.6 }, function(now, z, list)
		if now - z.t0 > 0.8 and not z.done then
			z.done = true
			list[1].interruptAt = now
		end
		return nil
	end)
	check(q.t0 and q.hits == 0 and Pack.count.snapped == s0 + 1, "a chain: one of the two struck, and it snaps", Pack.count.snapped - s0)
	check(q.open >= 2 and lastDrawn("packlineoff", q.t0) ~= nil, "a chain: both of them sit down, and the line is gone", q.open)

	-- (shoulder to shoulder)
	local RANKS = { { "orc", 3 } }
	q = play(3, RANKS, "rank", "ranks", "tele_line", { far = 16, spread = 0.5, till = function(z) return z.hits > 0 end })
	if said(q, "a rank", { "beat" }) then
		check(q.hits == 1, "a rank: one blow, whoever of them it is", q.hits)
		check(q.hitAt and q.hitAt - q.seen >= 0.9, "a rank: their lanes are lit a second before", q.hitAt and q.hitAt - q.seen)
		check(q.others == 0, "a rank: nothing else of them lands meanwhile", q.others)
	end
	local k0 = Pack.count.skids
	q = play(3, RANKS, "rank", "ranks", "tele_line", { far = 16, spread = 0.5, till = function(z)
		local all = z.open == 3
		k0 = if all then k0 else Pack.count.skids
		return all
	end }, function(now, z, list)
		if not z.side and now - z.t0 > 1.0 then
			local d = flat(posOf(list[2]) - z.home).Unit
			z.side = z.home + V3.new(-d.Z, 0, d.X) * 13
		end
		return z.side
	end)
	check(q.t0 and q.hits == 0 and Pack.count.skids == k0 + 1, "a rank: out of their way, they run past", q.hits)
	check(q.open == 3, "a rank: and stand there with their backs to you", q.open)
	q = play(3, RANKS, "rank", "ranks", "tele_line", { far = 16, spread = 0.5 }, function(now, z, list)
		if now - z.t0 > 1.1 and not z.done then
			z.done = true
			-- (the one whose lane I stand in)
			local best, bd = nil, 99
			for _, m in list do
				local d = flat(posOf(m) - z.home).Magnitude
				if d < bd then
					best, bd = m, d
				end
			end
			best.interruptAt = now
		end
		return nil
	end)
	check(q.t0 and q.hits == 0, "a rank: the one in front of you struck down, and there is a gap", q.hits)

	-- (a breath that sweeps)
	for _, kind in { { 4, "fire_drake" }, { 5, "basilisk" } } do
		q = play(kind[1], { { kind[2], 1 } }, "breath", "breaths", "tele_cone", { far = 12, seconds = 12 })
		if said(q, kind[2], { "inhale" }) then
			check(q.hits == 1, kind[2] .. ": who stands there gets it once, not three times", q.hits)
			check(q.hitAt and q.hitAt - q.seen >= 0.8, kind[2] .. ": seen before it comes", q.hitAt and q.hitAt - q.seen)
		end
		q = play(kind[1], { { kind[2], 1 } }, "breath", "breaths", "tele_cone", { far = 12, seconds = 12 }, function(_, z, list)
			z.back = z.back or posOf(list[1]) - list[1].model.PrimaryPart.CFrame.LookVector * 7
			return z.back
		end)
		check(q.t0 and q.hits == 0 and q.open == 1, kind[2] .. ": behind it nothing finds you, and it coughs", q.hits .. " hits, open " .. q.open)
	end

	-- (hop, hop, HOP)
	q = play(1, { { "slime", 2 } }, "hop", "hops", "tele_ring", { far = 18 })
	if said(q, "a hop", { "hop" }) then
		check(q.hits == 1, "a hop: who stands there is under it", q.hits)
		check(q.hitAt and q.hitAt - q.seen >= 0.8, "a hop: its ring is there before it", q.hitAt and q.hitAt - q.seen)
	end
	q = play(1, { { "slime", 2 } }, "hop", "hops", "tele_ring", { far = 18 }, function(now, z)
		return if now - z.t0 > 1.2 then z.home + V3.new(11, 0, 0) else nil
	end)
	check(q.t0 and q.hits == 0 and q.looks.flat and q.open >= 1, "a hop: out of its ring, and it lies flat", q.hits .. " hits, open " .. q.open)

	-- (a pillar by the wall: round it on the side where there is room, not into the gap where it hung for seven seconds)
	do
		local squeezed = 0
		for _, off in { -26, 26 } do
			for _, lean in { -2, -0.5, 0.5, 2 } do
				local m = { def = { size = 2 }, obstacles = { { x = off, z = 0, r = 4 } }, leash = { center = V3.zero, size = { X = 68, Y = 376 } } }
				local p = AI.steer(m, V3.new(off + lean, 0, -20), V3.new(off + lean, 0, 20))
				squeezed += if math.abs(p.X) > 34 - 4 then 1 else 0
			end
		end
		check(squeezed == 0, "nobody squeezes in between a pillar and the wall", squeezed)
	end

	-- (the client can draw all of it: a pose for every look, a picture for every sign)
	local fs2 = require("@lune/fs")
	local moves, anim = "\n" .. fs2.readFile("src/client/PackMoves.luau"), "\n" .. fs2.readFile("src/client/MonsterAnim.luau")
	local bare = {}
	for l in LOOKS do
		if l ~= "walk" and not string.find(moves, "\nACT." .. l .. " = {", 1, true) then
			table.insert(bare, l)
		end
	end
	for _, d in drawn do
		local w = tostring(d.d.what)
		if string.sub(w, 1, 4) == "pack" and not string.find(anim, "\nDRAW." .. w .. " = ", 1, true) and not table.find(bare, w) then
			table.insert(bare, w)
		end
	end
	check(#bare == 0, "every look has its pose, every sign its picture", table.concat(bare, ", "))

	-- (one of them fails: only the ways go off, and nobody keeps its pace or its place)
	local inst, room, list = stage(3, RANKS, { far = 16, spread = 0.5 })
	local g = room.formation
	g.clocks = { rank = env.now() + 0.5 }
	local real = Pack.together
	Pack.together = function()
		error("a fault, on purpose")
	end
	local before = #R.hits
	watch(inst, room, 7, nil)
	Pack.together = real
	check(g.wayless == true and not g.plain, "a fault in one of them switches the ways off, not the pack")
	check(#R.hits > before, "and they fight on", #R.hits - before)
	leave()
end

print(string.format("pack_ways_check: %d checks, %s", n, if fails == 0 then "all right" else fails .. " FAILED"))
process.exit(if fails == 0 then 0 else 1)
