--[[
	HOW HARD OLD BELLOWS IS (server/HunterLive/IslandBellows; Hunter/Scaling.BELLOWS), whoever beats the drum on a quiet day.
		lune run tests/bellows_check            (`show`: every fight's line; `seeds=20`: more of them)
	The Hunters are dressed and measured on the live server (tests/scaling_rig). Then his fight is fought: the real one,
	his breath, his floor, his marks, his valves, on its own clock, by hands that read what the game shows them: the
	marks, the glow, the lake. A hand sees a mark after a moment, now and then misses one, walks, rolls, and strikes when
	it stands near enough. What the hand is like is a model (HANDS); how a real Hunter plays, only a real one can show.

	  a good S-rank alone, in S gear      three to four minutes   (until 30 December 2026: six to eight; he was dull to fight)
	  a Monarch (SSS+) in their form      no longer than that
	  four good S-ranks                   two and a half to three
	  four A-ranks                        can
	  a melee Hunter                      can really hurt him in at least 60% of the fight, and never waits 6 seconds for it
	  a C-rank, or anybody weaker         never
	  whoever stands still                down in the first minute
	  Extreme                             harder than that
	Measured on 31 December 2026 (won, minutes, falls each): good S 20 of 24, 3.8, 0.2; on Extreme 3 of 8, 4.3, 0.6; Monarch
	8 of 8, 2.2, 0; on Extreme 2.5; four good S 8 of 8, 3.0, 1.2; four good A 8 of 8, 3.0, 0; eight good S with so-so hands
	8 of 8, 3.2, 6.9; typical S, B and C alone 0; four typical A 4 of 8, 12.1, 5.5; one mark in five missed: 0, down after
	1.6 minutes; standing still: after 0.3.
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new()
local env = rig.env
local check = env.check
local L, shared, server = env.Loader, env.shared, env.server
local SHOW, SEEDS, ONLY, NEED = false, 8, nil :: string?, nil :: string?
for _, a in process.args do
	SHOW = SHOW or a == "show"
	SEEDS = tonumber(string.match(a, "^seeds=(%d+)$")) or SEEDS
	ONLY = string.match(a, "^only=(%S+)$") or ONLY
	NEED = string.match(a, "^who=(%S+)$") or NEED -- (with `only`: measure these alone, "good6,monarch6")
end
local PW = env.S.HunterLive.power

-- ── THE HUNTERS ──
local STEP, SHARE = { 0.34, 0.38, 0.44, 0.78 }, { 1, 1.1, 1.3, 1.8 }
local REACH = { fighter = 7, tanker = 7, assassin = 6, mage = 60, ranger = 70, healer = 50 } -- (past his body)
local function measure(class: string, rank: number, kind: string): any
	if kind == "good" then
		-- (a forged weapon of the rank, a class upgrade, most points spent: tests/island_hard_check's prepared one)
		rig.dress({ class = class, rank = rank, kind = "typical", up = 1, level = ({ 30, 70, 140, 250, 400, 600 })[rank], stats = 0.6, weapon = rig.Weapons.gearId(rig.weapon(Rig.FAMILY[class], rank), 4, false, { { id = "keen", lv = 3 }, { id = "infuse", param = "fire", lv = 3 }, { id = "precision", lv = 2 } }) })
	elseif kind == "monarch" then
		rig.dress({ class = class, rank = 6, kind = "best", up = 3 })
	else
		rig.dress({ class = class, rank = rank, kind = "typical", up = 0 })
	end
	local m = rig.measure()
	local cs = env.S.HunterLive.combatOf(rig.life)
	local taken = PW.taken(rig.life, { cs.tough, if env.S.HunterLive.progress then env.S.HunterLive.progress.taken(rig.player, rig.session) else 1 })
	local time, sum = 0, 0
	for k = 1, 4 do
		time += STEP[k] * cs.haste * m.tempo
		sum += SHARE[k]
	end
	local plain = m.blow / 1.3 * sum / time * (1 + cs.crit * (cs.critMult - 1))
	local moves = {}
	for _, s in { "Q", "E", "R", "G" } do
		if (m[s] or 0) > 0 then
			table.insert(moves, { dmg = m[s], cd = (tonumber(rig.player.Character:GetAttribute("Cooldown" .. s)) or 20) })
		end
	end
	local u = { class = class, rank = rank, kind = kind, plain = plain, moves = moves, taken = taken, health = m.health, rate = 0 }
	u.rate = plain
	for _, q in moves do
		u.rate += q.dmg / (q.cd + 1)
	end
	print(string.format("        %-7s %s-rank %-8s  %11.0f a second at full tilt, Health %d, takes %.2f of a blow", kind, Rig.LETTER[rank], class, u.rate, m.health, taken))
	return u
end
print("who comes")
local WHO: any = {}
local function need(rank: number, kind: string, classes: { string })
	local key = kind .. rank
	WHO[key] = {}
	if NEED and not string.find("," .. NEED .. ",", "," .. key .. ",", 1, true) then
		return
	end
	for _, c in classes do
		table.insert(WHO[key], measure(c, rank, kind))
	end
end
need(6, "good", { "fighter", "mage", "assassin" })
need(6, "typical", { "fighter", "mage" })
need(6, "monarch", { "fighter", "mage" })
need(5, "good", { "fighter", "mage", "ranger", "healer" })
need(5, "typical", { "fighter", "mage", "ranger", "healer" })
need(4, "good", { "fighter", "mage" })
need(3, "good", { "fighter", "mage" })
local Hard = L.require(shared.Hunter.Scaling)
local EASE = Hard.EASE_CROWD

-- ── HIS FIGHT ── on a clock of its own: the modules anew, over it
local V3, CF = env.roblox.Vector3, require("./cframe") :: any -- (lune's own lookAt doesn't turn him round)
local clock = 0
local later: { any } = {}
L.clear()
do
	local G = L.globals
	G.os = setmetatable({ clock = function()
		return clock
	end }, { __index = os })
	G.workspace = { GetServerTimeNow = function()
		return clock
	end }
	G.task = {
		delay = function(s: number, f: any, ...)
			table.insert(later, { at = clock + s, f = f, a = { ... } })
		end,
		spawn = function(f: any, ...)
			f(...)
		end,
		wait = function() end, defer = function(f: any, ...)
			f(...)
		end,
	}
end
local Bellows = L.require(server.HunterLive.IslandBellows)
local Rules = L.require(shared.Games.BitLeveling.LavaRules)
local Attacks = L.require(shared.Hunter.LavaAttacks)
local Story = L.require(shared.Games.BitLeveling.IslandStory).ARC.kettlehorn
local Arc = L.require(shared.Games.BitLeveling.IslandArcs).ARC.kettlehorn
local Scaling = L.require(shared.Hunter.Scaling)
local T = Story.bellows
local BLOW: any = {}
for _, id in Attacks.HELD do
	BLOW[id] = Attacks.LIST[id]
end

-- a hand: see (seconds until a mark is read), lapse (marks it doesn't see at all), roll (a roll that saves it), pace
-- (studs a second), work (how much of the time it stands near him it really strikes)
local HANDS = {
	good = { see = 0.4, lapse = 0.03, roll = 0.7, pace = 22, work = 0.72 },
	fair = { see = 0.55, lapse = 0.07, roll = 0.5, pace = 21, work = 0.62 },
	poor = { see = 0.8, lapse = 0.2, roll = 0.3, pace = 20, work = 0.5 },
	still = { see = 99, lapse = 1, roll = 0, pace = 0, work = 1 },
}
local FILM = { wakes = T.wakes, rises = T.rises, climbs = T.climbs, sleeps = T.sleeps }

local function flat(a: any, b: any): number
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end

local function fight(team: { any }, hand: any, seed: number, o: any?): any
	o = o or {}
	later = {}
	clock += 100
	local s = seed * 7919 + 17
	local function R(): number
		s = (s * 16807) % 2147483647
		return s / 2147483647
	end
	local rng = { NextInteger = function(_, a: number, b: number)
		return a + math.floor(R() * (b - a + 1))
	end, NextNumber = function(_, a: number?, b: number?)
		return (a or 0) + R() * ((b or 1) - (a or 0))
	end }
	local attrs: any = {}
	local root = { FindFirstChild = function()
		return nil
	end, SetAttribute = function(_, k, v)
		attrs[k] = v
	end, GetAttribute = function(_, k)
		return attrs[k]
	end, Parent = true }
	local bodies = {}
	local crew: { any } = {}
	for i, u in team do
		local p: any = { u = u, Name = "H" .. i, DisplayName = "H" .. i, UserId = i, hp = 1, stun = 0, rolls = 2, rolled = -9, down = nil, known = {}, cools = {}, falls = 0 }
		p.root = { Position = V3.new(0, 260, -74) }
		p.hum = setmetatable({}, { __index = function(_, k)
			return if k == "Health" then math.max(0, p.hp) * u.health elseif k == "MaxHealth" then u.health else nil
		end, __newindex = function(_, k, v)
			if k == "Health" then
				p.hp = v / u.health
			end
		end })
		p.Character = { FindFirstChildOfClass = function()
			return p.hum
		end }
		table.insert(crew, p)
	end
	local function up(): { any }
		local out = {}
		for _, p in crew do
			if p.hp > 0 then
				table.insert(out, p)
			end
		end
		return out
	end
	local film = 0
	local word: string? = nil
	local marks: { any } = {}
	local log: any = { casts = 0, hits = 0, burns = 0, by = {}, parts = {} }
	local function lose(p: any, cut: number, why: string)
		if p.hp <= 0 or clock < film or clock < (p.safe or 0) then
			return
		end
		p.hp -= cut * p.u.taken
		log.by[why] = (log.by[why] or 0) + cut * p.u.taken
		if p.hp <= 0 then
			p.down = clock
			log.falls = (log.falls or 0) + 1
		end
	end
	local m: any
	do
		local ma: any = {}
		local prime = { CFrame = CF.new(0, 0, 0) }
		m = {
			boss = true, hum = { MaxHealth = 1, Health = 1 }, def = {}, open = { ease = if o.extreme then 1 else EASE },
			model = { PrimaryPart = prime, SetAttribute = function(_, k, v)
				ma[k] = v
			end, GetAttribute = function(_, k)
				return ma[k]
			end },
		}
	end
	local n = 0
	for _, p in crew do
		n += math.min(1, Scaling.typicalUnit(p.u.rank) / Scaling.typicalUnit(6))
	end
	local B = Scaling.BELLOWS
	n -= (1 - B.each) * (#crew - 1) -- (server/HunterLive/IslandOps' ops.lord)
	m.hum.MaxHealth = Scaling.openBoss(6, math.max(n, B.floor), nil, B.floor) * m.open.ease * B.hp
	m.hum.Health = m.hum.MaxHealth
	local run: any = { root = root, origin = V3.new(0, 0, 0) }
	local A: any = { story = Story }
	A.filming = function()
		return clock < film
	end
	A.film = function(id: string)
		film = clock + (FILM[id] or 0)
		return true
	end
	local own: any = nil
	A.lava = {
		move = function(_id, k, seconds)
			local now = Rules.word(word)
			local from = if now then Rules.moved(now, clock) else 0
			word = if k then string.format("%.4f %.4f %.3f %.2f", from, k, clock, seconds or 2) else nil
		end,
		bomb = function(pos, warn, share, r)
			table.insert(marks, { shape = "circle", at = pos, r = r, hits = clock + warn, born = clock, cut = share, kind = "rock" })
		end,
		hurt = function(p, cut)
			lose(p, cut, "his lake")
			if SHOW and process.env.TRACE then
				print(string.format("            %.1f his lake %.2f at %.0f %.0f %.0f %s", clock, cut, p.root.Position.X, p.root.Position.Y, p.root.Position.Z, tostring(attrs.Breath)))
			end
			return true
		end,
		sleep = function() end,
	}
	A.kin = {
		aim = function(p)
			return { kind = "player", victim = p, pos = p.root.Position }
		end,
		share = function(_, share: number)
			return function(v: any, mult: number)
				lose(v.victim, share * mult / 1.7 * Scaling.bossBite(m), v.by)
			end
		end,
		seat = function(_, at, look)
			m.model.PrimaryPart.CFrame = CF.lookAt(at, V3.new(look.X, at.Y, look.Z))
		end,
		clear = function() end,
		cast = function(_, id: string, tgt: any, q: any)
			local a = BLOW[id]
			local from = q.from or m.model.PrimaryPart.CFrame.Position
			log.casts += 1
			local dir = V3.new(tgt.pos.X - from.X, 0, tgt.pos.Z - from.Z)
			dir = if dir.Magnitude > 0.1 then dir.Unit else V3.new(0, 0, 1)
			table.insert(marks, {
				shape = a.shape, at = q.at or V3.new(tgt.pos.X, from.Y, tgt.pos.Z), from = from, dir = dir, r = a.r, inner = a.inner, len = a.len, angle = a.angle, wide = a.wide, lanes = a.lanes, gap = a.gap,
				hits = clock + a.t, born = clock, mult = a.mult, own = q.own, kind = id, times = a.hits or 1, every = a.gap or 0.5, follow = a.follow, who = tgt.victim, stun = a.status == "stun" and 0.7 or 0,
			})
			return true
		end,
	}
	for _, id in { "line" } do
		local _ = id -- (a line's `gap` is studs between its lanes; it strikes once)
	end
	local function inside(q: any, pos: any, more: number): boolean
		local d = V3.new(pos.X - (q.from or q.at).X, 0, pos.Z - (q.from or q.at).Z)
		if q.shape == "circle" then
			return flat(pos, q.at) < q.r + more
		elseif q.shape == "ring" then
			return d.Magnitude > q.inner - more and d.Magnitude < q.r + more
		elseif q.shape == "cone" then
			if d.Magnitude > q.len + more then
				return false
			end
			local along = d:Dot(q.dir)
			local side = math.abs(d.X * q.dir.Z - d.Z * q.dir.X)
			return math.deg(math.atan2(side - more, along)) < q.angle / 2
		elseif q.shape == "line" then
			local along, side = d:Dot(q.dir), d.X * q.dir.Z - d.Z * q.dir.X
			if along < -more or along > q.len + more then
				return false
			end
			for k = 1, q.lanes or 1 do
				local mid = (k - ((q.lanes or 1) + 1) / 2) * q.gap
				if math.abs(side - mid) < q.wide / 2 + more then
					return true
				end
			end
		end
		return false
	end
	local Kit = {
		rootOf = function(p)
			return p.root
		end,
		flat = flat, notice = function() end, gone = function()
			return false
		end,
	}
	local c: any = {
		L = { walking = {} }, run = run, def = { boss = { own = "bellows", split = Arc.boss.split } }, rng = rng, Kit = Kit, ashore = up, lifeOf = function(p)
			return p
		end,
		ops = { groups = {}, wild = true, effect = function(_, d)
			return d
		end },
		near = function(pos, r)
			local out = {}
			for _, p in up() do
				if flat(p.root.Position, pos) < r then
					table.insert(out, p)
				end
			end
			return out
		end,
		R = { lead = function(p, at)
			p.root = { Position = at }
			return true
		end },
	}
	local W = Bellows.install(c, A, { toast = function() end, everyone = function() end, v3 = function(p: any)
		return { p.X, p.Y, p.Z }
	end })
	local bout: any = { m = m, hall = V3.new(Rules.HALL[1], Rules.HEX.floor, Rules.HALL[2]), phase = 1 }
	bout.hall = V3.new(Rules.HALL[1], Rules.HEX.floor, Rules.HALL[2])
	assert(W.begin(clock, bout), "he wakes")
	local t0 = bout.openAt
	local floor = W.floorOf()
	local BREAK = Arc.boss.phases
	local function lakeAt(): number
		return Rules.level(Rules.BY.kettle, clock, 0, -166, if word then Rules.moved(Rules.word(word), clock) else 0)
	end
	-- (how high everything stands, once a step)
	local TOPS: { number }, DRY: { boolean }, LAKE = {}, {}, 0
	local function look()
		LAKE = lakeAt()
		for k in Rules.HEXES do
			local will = Rules.word(attrs["Hex_" .. k])
			local top = if will then Rules.moved(will, clock) else Rules.hexRest(k)
			TOPS[k] = top
			DRY[k] = top - LAKE > 1 and (not will or will.to >= top - 6 and will.to > Rules.HEX.under + 5)
		end
	end
	-- the ground at a place just now: a pillar that stands out of the lake, or the lake
	local function ground(x: number, z: number): (number, number?)
		local k = Rules.hexAt(x, z)
		if k then
			return TOPS[k], k
		elseif z > Rules.SHORE and math.abs(x) < 98 then
			return Rules.HEX.shore, nil
		end
		return -999, nil
	end
	-- the places a hand thinks of: the middle of every pillar and six more on it
	local SPOTS = {}
	for k, q in Rules.HEXES do
		table.insert(SPOTS, { k = k, x = q.x, z = q.z })
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			table.insert(SPOTS, { k = k, x = q.x + math.cos(a) * 10.5, z = q.z + math.sin(a) * 10.5 })
		end
	end
	local dt = 0.1
	local function wantsHigh(): boolean
		return W.now == "hold" or W.now == "out" and clock < W.til - 0.4 or W.now == "in" and W.til - clock < 0.6
	end
	local function choose(p: any): any
		local boss = m.model.PrimaryPart.CFrame.Position
		local reach = REACH[p.u.class] + T.bulk * 2
		local high = wantsHigh()
		local fist = W.lean or W.leans -- (his fist on a high stone, or the mark it comes down on)
		local best, score = nil, math.huge
		local job, r = nil, 0
		if W.mark and W.mark.kind == "gather" then
			job, r = W.mark.at, W.mark.r - 2
		elseif W.valves then
			local near = math.huge
			for i, q in W.valves.sites do
				if q.have < T.valve.need then
					-- (one each, if there are enough of them)
					local far = flat(q.at, p.root.Position) + (if #up() > 1 and (i - p.UserId) % #W.valves.sites ~= 0 then 40 else 0)
					if far < near then
						job, r, near = q.at, T.valve.r - 2, far
					end
				end
			end
		end
		local px, pz = p.root.Position.X, p.root.Position.Z
		for _, q in SPOTS do
			if not DRY[q.k] then
				continue
			end
			local top = TOPS[q.k]
			local at = V3.new(q.x, top + 3, q.z)
			local way = flat(at, p.root.Position)
			local cost = way * 0.55
			-- (over a stone that is under the lava is no way)
			if cost >= score then
				continue
			end
			for i = 1, if way > 8 then 3 else 0 do
				local on = Rules.hexAt(px + (q.x - px) * i / 4, pz + (q.z - pz) * i / 4)
				if on and TOPS[on] <= LAKE + 0.6 then
					cost += 70
				end
			end
			if high and not (W.high[q.k] and W.hot[q.k] == nil) then
				cost += 400
			end
			if W.hot[q.k] == "sinks" then
				cost += 300
			elseif W.hot[q.k] == "burns" and (high or W.now == "in" and W.til - clock < 2) then
				cost += 60
			end
			for _, w in marks do
				if p.known[w] and clock >= p.known[w] and w.hits > clock - 0.2 and inside(w, at, 2) then
					cost += 200
				end
			end
			if job then
				cost += math.max(0, flat(at, job) - r) * 2.5
			else
				local far = flat(at, boss) - reach + 1
				if fist then
					far = math.min(far, flat(at, fist.at) - REACH[p.u.class] - T.lean.r + 1)
				end
				-- (from a place he can't be struck from nobody strikes him: whoever can walk up to him does)
				cost += if far > 0 then 14 + far * 1.2 else 0
			end
			-- (not all of them on one stone: a mark on one is a mark on all)
			for _, w in crew do
				if w ~= p and w.hp > 0 and not (W.mark and W.mark.kind == "gather") and flat(w.root.Position, at) < 16 then
					cost += if W.mark and W.mark.kind == "spread" then 90 else 8
				end
			end
			if cost < score then
				best, score = at, cost
			end
		end
		return best
	end
	local nextLook = {}
	while clock < t0 + 60 * 30 do
		clock += dt
		-- (whoever he put out is let back in once, if somebody still stands: IslandWild)
		for _, p in crew do
			if p.hp <= 0 and p.down and not p.again and clock - p.down >= T.back.after and clock >= film and #up() > 0 then
				p.again, p.hp, p.safe = true, T.back.health, clock + 4
				p.root = { Position = V3.new(0, Rules.HEX.shore + 3, -74) }
			end
		end
		for i = #later, 1, -1 do
			local q = later[i]
			if clock >= q.at then
				table.remove(later, i)
				q.f(table.unpack(q.a))
			end
		end
		if clock < film then
			for _, q in marks do
				q.hits += dt
			end
			W.step(clock, bout)
			continue
		end
		local want = math.clamp(1 + math.floor((1 - m.hum.Health / m.hum.MaxHealth) * BREAK), 1, BREAK)
		if want > bout.phase then
			bout.phase = want
			log.parts[want] = clock - t0
			marks = {}
			W.phase(clock, bout)
		end
		W.step(clock, bout)
		look()
		local lake = LAKE
		-- the marks land
		for i = #marks, 1, -1 do
			local q = marks[i]
			if q.follow and clock - q.born < q.follow * (q.hits - q.born) and q.who and q.who.hp > 0 then
				q.at = V3.new(q.who.root.Position.X, q.at.Y, q.who.root.Position.Z)
			end
			if clock >= q.hits then
				for _, p in up() do
					if inside(q, p.root.Position, 0) then
						-- (a roll, right as it lands)
						if p.rolls >= 1 and p.known[q] and clock >= p.known[q] and p.stun < clock and R() < hand.roll then
							p.rolls -= 1
							p.safe = clock + 0.35
						elseif clock >= (p.safe or 0) then
							log.hits += 1
							if q.own then
								q.own({ kind = "player", victim = p, by = q.kind }, q.mult)
							else
								lose(p, q.cut, q.kind)
							end
							p.stun = math.max(p.stun, clock + (q.stun or 0))
						end
					end
				end
				q.times = (q.times or 1) - 1
				if q.times <= 0 or q.shape == "line" then
					table.remove(marks, i)
				else
					q.hits += 0.5
				end
			end
		end
		-- the Hunters
		local boss = m.model.PrimaryPart.CFrame.Position
		for _, p in up() do
			p.rolls = math.min(2, p.rolls + dt / 2.4)
			for _, q in marks do
				if p.known[q] == nil then
					p.known[q] = if R() < hand.lapse then math.huge else q.born + hand.see * (0.7 + 0.6 * R())
				end
			end
			if clock >= (nextLook[p] or 0) then
				nextLook[p] = clock + 0.2
				p.goal = if hand.pace > 0 then choose(p) else nil
			end
			local pos = p.root.Position
			local moving = false
			if p.goal and p.stun < clock then
				local d = V3.new(p.goal.X - pos.X, 0, p.goal.Z - pos.Z)
				if d.Magnitude > 1 then
					moving = d.Magnitude > 3
					local step = math.min(d.Magnitude, hand.pace * dt)
					pos = pos + d.Unit * step
				end
			end
			local top, k = ground(pos.X, pos.Z)
			-- (between two stones is a jump, not a swim)
			local feet = if top > lake + 0.4 then top elseif moving then math.max(top, lake + 2) else lake
			p.root = { Position = V3.new(pos.X, feet + 3, pos.Z) }
			local burning = top <= lake + 0.4 and (k ~= nil or not moving) or lake > feet - 0.1
			if burning and clock - (p.burnt or -9) > Rules.BURN.every then
				lose(p, if clock - (p.burnt or -9) > 4 then Rules.BURN.first else Rules.BURN.again, "the lava")
				p.burnt = clock
				if SHOW and process.env.TRACE then
					print(string.format("            %.1f burnt at %.0f %.0f: stone %s top %.1f lake %.1f, he is at %s %.1f, part %d, goal %s", clock - t0, pos.X, pos.Z, tostring(k), top, lake, tostring(W.now), clock - W.at, W.part, p.goal and string.format("%.0f %.0f", p.goal.X, p.goal.Z) or "-"))
				end
				log.burns += 1
			end
			if p.u.class == "healer" then
				local weak = nil
				for _, w in up() do
					if w.hp < 0.92 and (not weak or w.hp < weak.hp) then
						weak = w
					end
				end
				if weak then
					weak.hp = math.min(1, weak.hp + 0.02 * dt)
				end
			end
			-- what they do to him
			local near = flat(p.root.Position, boss) < REACH[p.u.class] + T.bulk * 2 or W.lean ~= nil and flat(p.root.Position, W.lean.at) < REACH[p.u.class] + T.lean.r
			local far = REACH[p.u.class] > 20
			if p == crew[1] and not far then
				-- (near enough, and what he does counts; or he has a valve to shut, or a ring to stand in with the others)
				local busy = W.valves ~= nil or W.mark ~= nil
				local can = near and not W.spent and W.take(bout) >= 0.45
				local part = if W.valves then "valves" elseif (W.gasp or 0) > clock then "gasp" else W.now or "roar"
				log.each = log.each or {}
				local e = log.each[part] or { 0, 0 }
				log.each[part] = e
				e[1] += dt
				e[2] += if can then dt else 0
				log.time, log.can = (log.time or 0) + dt, (log.can or 0) + (if can then dt else 0)
				if SHOW and clock % 0.5 < dt and (process.env.TRACE == "2" and clock - t0 < 90 or process.env.TRACE == "3" and (log.dry or 0) > 2.5) then
					local _, on = ground(p.root.Position.X, p.root.Position.Z)
					print(string.format("            %5.1f %-5s %4.1f  on %-3s at %4.0f %4.0f y %.0f goal %s  gap %.0f  take %.2f left %.3f%s%s", clock - t0, tostring(W.now), clock - (W.at or clock), tostring(on), p.root.Position.X, p.root.Position.Z, p.root.Position.Y, p.goal and string.format("%.0f %.0f", p.goal.X, p.goal.Z) or "-", flat(p.root.Position, boss) - T.bulk * 2, W.take(bout), W.left or -1, string.format(" part %d, %d marks, %d%% me, dry %.1f", W.part, #marks, p.hp * 100, log.dry or 0) .. (if W.spent then " spent" else "") .. (if W.lean then string.format(" fist at %.0f %.0f", W.lean.at.X, W.lean.at.Z) elseif W.leans then string.format(" (fist to %.0f %.0f)", W.leans.at.X, W.leans.at.Z) else ""), if near then " NEAR" else ""))
				end
				log.dry = if can or busy then 0 else (log.dry or 0) + dt
				if log.dry > (log.driest or 0) then
					log.driest, log.driestIn = log.dry, (W.now or "the start") .. " of part " .. W.part
				end
			end
			if near and p.stun < clock and not (W.valves and not far) then
				local much = if moving then (if far then 0.45 else 0.1) else 1
				local dmg = p.u.plain * dt * hand.work * much
				if not moving then
					for i, q in p.u.moves do
						if clock >= (p.cools[i] or 0) then
							-- (kept for his open ribs, if they aren't far off)
							local open = (m.exposedUntil or 0) > clock
							if open or R() < 0.02 then
								p.cools[i] = clock + q.cd * (1 + 0.15 * R())
								dmg += q.dmg * (0.75 + 0.25 * R())
								break
							end
						end
					end
				end
				if (m.exposedUntil or 0) > clock then
					dmg *= m.exposeMult or 1
				end
				dmg *= W.take(bout)
				if dmg > 0 then
					local cost = m.guard(m, dmg, false, p)
					m.hum.Health -= cost
				end
			end
		end
		if m.hum.Health <= 0 then
			log.won, log.t, log.breaths = true, (clock - t0) / 60, W.breaths
			break
		elseif #up() == 0 then
			break
		end
	end
	log.t = (clock - t0) / 60
	log.left, log.breaths, log.up = math.max(0, m.hum.Health / m.hum.MaxHealth), W.breaths, #up()
	W.off()
	local _ = bodies
	return log
end

local function many(name: string, pick: (number) -> { any }, hand: string, o: any?): any
	-- (times: more fights than the others. Whoever loses one time in twelve hardly shows in eight)
	local fights = SEEDS * ((o and o.times) or 1)
	local out = { won = 0, n = fights, minutes = 0, falls = 0, left = 0, long = 0, breaths = 0 }
	if ONLY and not string.find(string.gsub(name, " ", "_"), ONLY, 1, true) then
		return out
	end
	for seed = 1, fights do
		local r = fight(pick(seed), HANDS[hand], seed, o)
		out.long += r.t / fights
		out.falls += (r.falls or 0) / fights
		out.breaths += r.breaths / fights
		if r.time then
			out.time, out.can = (out.time or 0) + r.time, (out.can or 0) + (r.can or 0)
			out.each = out.each or {}
			for part, e in r.each do
				local s = out.each[part] or { 0, 0 }
				out.each[part] = { s[1] + e[1], s[2] + e[2] }
			end
			if (r.driest or 0) > (out.driest or 0) then
				out.driest, out.driestIn = r.driest, r.driestIn
			end
		end
		if r.won then
			out.won += 1
			out.minutes += r.t
		else
			out.left += r.left
		end
		if SHOW then
			local by = {}
			for k, v in r.by do
				table.insert(by, string.format("%s %.2f", k, v))
			end
			table.sort(by)
			local parts = {}
			for k = 2, 4 do
				table.insert(parts, if r.parts[k] then string.format("%.1f", r.parts[k] / 60) else "-")
			end
			print(string.format("          %d: %s %.1f min, %d breaths, %d%% of him left, %d of %d up; parts %s; %s", seed, if r.won then "won " else "lost", r.t, r.breaths, r.left * 100, r.up, #pick(seed), table.concat(parts, "/"), table.concat(by, ", ")))
		end
	end
	out.share = if out.time then out.can / out.time else nil
	out.minutes = if out.won > 0 then out.minutes / out.won else 0
	out.left = if out.won < fights then out.left / (fights - out.won) else 0
	print(string.format("        %-44s won %2d of %d%s, %.1f falls%s", name, out.won, fights, if out.won > 0 then string.format(" in %.2f minutes (%.0f breaths)", out.minutes, out.breaths) else string.format(", over after %.1f", out.long), out.falls, if out.won < fights then string.format("; %d%% of him left when it goes wrong", out.left * 100) else ""))
	if out.share then
		print(string.format("            hand to hand he can be hurt in %d%% of it; the longest wait %.1f s (%s)", out.share * 100, out.driest or 0, out.driestIn or "-"))
		local list = {}
		for part, e in out.each do
			table.insert(list, string.format("%s %d%% of %.0f s", part, 100 * e[2] / e[1], e[1] / fights))
		end
		print("            " .. table.concat(list, ", "))
	end
	return out
end
local function one(key: string): (number) -> { any }
	return function(seed)
		local list = WHO[key]
		return { list[(seed - 1) % #list + 1] }
	end
end
local function all(key: string, n: number): (number) -> { any }
	return function(seed)
		local out = {}
		for i = 1, n do
			out[i] = table.clone(WHO[key][(i + seed) % #WHO[key] + 1])
		end
		return out
	end
end

print("his fight")
local good = many("a good S-rank alone, in S gear", one("good6"), "good", { times = 3 })
local usual = many("a typical S-rank alone", one("typical6"), "fair")
local monarch = many("a Monarch alone", one("monarch6"), "good")
local four = many("four good A-ranks who read his breath", all("good5", 4), "good")
local fourS = many("four good S-ranks", all("good6", 4), "good")
local fourT = many("four typical A-ranks", all("typical5", 4), "fair")
local b1 = many("a good B-rank alone", one("good4"), "good")
local c1 = many("a good C-rank alone", one("good3"), "good")
local poor = many("a good S-rank who misses one mark in five", one("good6"), "poor")
local still = many("a good S-rank who stands still", one("good6"), "still")
local ex = many("a good S-rank alone, on Extreme", one("good6"), "good", { extreme = true })
local exM = many("a Monarch alone, on Extreme", one("monarch6"), "good", { extreme = true })
local eight = many("eight good S-ranks", all("good6", 8), "fair")

local N = SEEDS
check(good.won >= good.n * 0.4 and good.minutes >= 3 and good.minutes <= 4, "a good S-rank alone needs three to four minutes, and it can be done", string.format("%d of %d, %.1f", good.won, good.n, good.minutes))
check(good.falls > 0, "and doesn't always live to see it", good.falls)
check(monarch.won >= N * 0.7 and monarch.minutes >= 2.2 and monarch.minutes <= good.minutes, "a Monarch isn't slower, and it is still a fight", string.format("%d of %d, %.1f", monarch.won, N, monarch.minutes))
check(fourS.won >= N * 0.7 and fourS.minutes >= 2.4 and fourS.minutes <= 3.1, "four of them two and a half to three", string.format("%d of %d, %.1f", fourS.won, N, fourS.minutes))
check((good.share or 0) >= 0.6, "hand to hand he can be hurt in 60% of the fight", good.share)
check((good.driest or 99) <= 6, "and nobody waits longer than six seconds for it", string.format("%.1f in %s", good.driest or 0, tostring(good.driestIn)))
check(four.won >= N * 0.4, "four A-ranks who play the breath right can", four.won)
check(eight.won >= N * 0.4, "eight friends in good gear can, whoever he puts out is let back in once", eight.won)
check(usual.won <= N * 0.25, "a typical S-rank alone hardly ever", usual.won)
check(b1.won <= N * 0.25, "a B-rank alone hardly ever", b1.won)
check(c1.won == 0, "nobody below B alone", c1.won)
check(still.won == 0 and still.long < 1, "whoever stands in it is down within a minute", still.long)
check(poor.won <= N * 0.25, "one mark in five missed is too many", poor.won)
check(ex.won / ex.n < good.won / good.n or ex.minutes > good.minutes, "Extreme is harder", string.format("%d, %.1f", ex.won, ex.minutes))
check(exM.minutes > monarch.minutes or exM.won < monarch.won, "for a Monarch too", exM.minutes)
if env.fails() > 0 then
	print("bellows_check: " .. env.fails() .. " FAILED")
	process.exit(1)
end
print("bellows_check: all ok")
