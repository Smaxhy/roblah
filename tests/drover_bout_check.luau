--[[
	HOW HARD THE LAST DROVER IS (server/HunterLive/SteppeDrover, SteppeFight; Hunter/SteppeRules.DROVER).
		lune run tests/drover_bout_check            (`show`: every fight's line; `seeds=20`: more of them; `only=a_Monarch`;
		                                              `try=hp:3,most:0.02,open:0.04,hurt:1.2`: him with other numbers)
	Like tests/bellows_check: the Hunters are dressed and measured on the live server (tests/scaling_rig), then the real
	fight is fought on its own clock: his moves, his marks, his runs, his slabs, his guard. A hand sees a mark after a
	moment, now and then misses one, walks, rolls, and strikes when it stands near enough. How a real Hunter plays, only a
	real one can show.

	  a good S-rank alone, in S gear      about six minutes
	  a Monarch (SSS+) in their form      about four
	  four A-ranks                        can
	  anybody below A alone               never
	  whoever stands still                off the rock within a minute
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new()
local env = rig.env
local check = env.check
local L, shared, server = env.Loader, env.shared, env.server
local SHOW, SEEDS, ONLY = false, 8, nil :: string?
local TRIES: { { [string]: number } } = {}
for _, a in process.args do
	-- (other numbers for him, several in one go: try=hp:2.8,most:0.02,open:0.04,hurt:1.2)
	local q = string.match(a, "^try=(%S+)$")
	if q then
		local o = {}
		for k, v in string.gmatch(q, "(%w+):([%d%.]+)") do
			o[k] = tonumber(v)
		end
		table.insert(TRIES, o)
	end
	SHOW = SHOW or a == "show"
	SEEDS = tonumber(string.match(a, "^seeds=(%d+)$")) or SEEDS
	ONLY = string.match(a, "^only=(%S+)$") or ONLY
end
local PW = env.S.HunterLive.power
local V3, CF = env.roblox.Vector3, env.roblox.CFrame

-- ── THE HUNTERS ── (as tests/bellows_check dresses them)
local STEP, SHARE = { 0.34, 0.38, 0.44, 0.78 }, { 1, 1.1, 1.3, 1.8 }
local REACH = { fighter = 7, tanker = 7, assassin = 6, mage = 60, ranger = 70, healer = 50 }
local function measure(class: string, rank: number, kind: string): any
	if kind == "good" then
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
	local moves, most = {}, m.blow / 1.3 * SHARE[4] * cs.critMult
	for _, s in { "Q", "E", "R", "G" } do
		if (m[s] or 0) > 0 then
			table.insert(moves, { dmg = m[s], cd = (tonumber(rig.player.Character:GetAttribute("Cooldown" .. s)) or 20) })
			most = math.max(most, m[s])
		end
	end
	print(string.format("        %-7s %s-rank %-8s  Health %d, takes %.2f of a blow, biggest blow %d", kind, Rig.LETTER[rank], class, m.health, taken, most))
	local up = if kind == "good" then 1 elseif kind == "monarch" then 3 else 0
	return { up = up, class = class, rank = rank, kind = kind, plain = plain, moves = moves, taken = taken, health = m.health, most = most }
end
print("who comes")
local WHO: any = {}
local function need(rank: number, kind: string, classes: { string })
	local key = kind .. rank
	WHO[key] = {}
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

-- ── HIS FIGHT ── on a clock of its own: the modules anew, over it
local clock = 0
local later: { any } = {}
L.clear()
do
	local G = L.globals
	G.os = setmetatable({ clock = function()
		return clock
	end }, { __index = os })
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
local Drover = L.require(server.HunterLive.SteppeDrover)
local Land = L.require(shared.Hunter.SteppeLand)
local Rules = L.require(shared.Hunter.SteppeRules)
local Scaling = L.require(shared.Hunter.Scaling)
local D, N = Rules.DROVER, Land.EDGE
-- what a blow comes to while he is open, under the same ceiling as on the live server (HunterLive's strike)
local function opened(u: any, amount: number): number
	return Scaling.landed(amount * 1.5, u.rank, u.up, Scaling.weightOf("G", u.rank))
end

-- see: seconds until a mark is read; lapse: marks not seen at all; roll: a roll that saves it; pace: studs a second; work:
-- how much of the time near him it really strikes; meet: how often it meets his run in the saddle
local HANDS = {
	good = { see = 0.4, lapse = 0.03, roll = 0.7, pace = 22, work = 0.72, meet = 0.6 },
	fair = { see = 0.55, lapse = 0.07, roll = 0.5, pace = 21, work = 0.62, meet = 0.35 },
	poor = { see = 0.8, lapse = 0.2, roll = 0.3, pace = 20, work = 0.5, meet = 0.1 },
	still = { see = 99, lapse = 1, roll = 0, pace = 0, work = 1, meet = 0 },
}
local function flat(a: any, b: any): number
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end
-- the places a hand thinks of
local SPOTS = {}
do
	for _, r in { 0, 14, 28, 42, 56, 74, 92, 108 } do
		local n = if r == 0 then 1 else math.floor(r / 3.2) + 3
		for i = 1, n do
			local a = i / n * math.pi * 2
			table.insert(SPOTS, { x = math.sin(a) * r, z = -math.cos(a) * r, slab = if r > N.inner then math.floor(a / (math.pi * 2) * N.n + 0.5) % N.n + 1 else nil })
		end
	end
end

local function fight(team: { any }, hand: any, seed: number, o: any?): any
	o = o or {}
	later = {}
	clock += 1000
	local s = seed * 7919 + 17
	local function R(): number
		s = (s * 16807) % 2147483647
		return s / 2147483647
	end
	local log: any = { falls = 0, by = {}, parts = {}, met = 0 }
	local crew: { any } = {}
	local here: any, walking: any, sessions: any = {}, {}, {}
	local mid = Land.ORIGIN + V3.new(N.x, N.y, N.z)
	for i, u in team do
		local p: any = { u = u, Name = "H" .. i, DisplayName = "H" .. i, UserId = i, hp = 1, stun = 0, rolls = 2, cools = {}, known = {}, Parent = true, n = i }
		p.root = { Position = mid + V3.new(-12 - i * 4, 3, i * 3), AssemblyLinearVelocity = V3.new(0, 0, 0), Parent = true }
		p.hum = setmetatable({}, { __index = function(_, k)
			return if k == "Health" then math.max(0, p.hp) * u.health elseif k == "MaxHealth" then u.health else nil
		end, __newindex = function(_, k, v)
			if k == "Health" then
				p.hp = v / u.health
			end
		end })
		p.Character = { FindFirstChildOfClass = function()
			return p.hum
		end, PivotTo = function(_, cf)
			p.root.Position = cf.Position
		end, GetAttribute = function()
			return nil
		end }
		here[p], walking[p], sessions[p] = p.root, {}, p
		table.insert(crew, p)
	end
	local marks: { any } = {}
	local byId: any = {}
	local m: any = nil
	local X: any = {
		land = Land, rules = Rules, here = here, tiles = { need = function() end }, toast = function() end, light = function() end, came = {}, safe = {},
		safeFor = function(p, t)
			p.safe = math.max(p.safe or 0, clock + t)
		end,
		put = function(p, x, z)
			p.root.Position = Land.at(x, z, 4)
			return true
		end,
		prize = function() end,
		S = { sessions = sessions },
		E = { cine = function() end, ownIncident = function()
			return 0
		end, send = function(_, d)
			if d.fx == "telegraph" and not byId[d.id] then
				byId[d.id] = true
				table.insert(marks, { shape = d.shape, at = V3.new(d.at[1], d.at[2], d.at[3]), o = { radius = d.radius, inner = d.inner, length = d.length, width = d.width, angle = d.angle, dir = d.dir and V3.new(d.dir[1], 0, d.dir[3]) }, born = clock, hits = clock + d.time, ends = clock + d.time + (if d.shape == "line" then d.length / 110 else 0) })
			end
		end },
		Kit = {
			v3t = function(v)
				return { v.X, v.Y, v.Z }
			end,
			rootOf = function(p)
				return p.root
			end,
			boss = function(_, _, _, _, at, q)
				local attrs = {}
				local root: any = setmetatable({ Parent = true, Size = V3.new(5, 5, 8), cf = CF.new(at) }, { __index = function(t, k)
					return if k == "CFrame" then t.cf elseif k == "Position" then t.cf.Position else nil
				end, __newindex = function(t, k, v)
					rawset(t, if k == "CFrame" then "cf" else k, v)
				end })
				m = { kind = D.kind, rank = 6, hum = { MaxHealth = 1, Health = 1, WalkSpeed = 0, HipHeight = 6 }, def = {}, model = { PrimaryPart = root, Parent = true, SetAttribute = function(_, k, v)
					attrs[k] = v
				end, GetAttribute = function(_, k)
					return attrs[k]
				end, GetBoundingBox = function()
					return root.cf, V3.new(16, 30, 20)
				end } }
				m.hum.MoveTo = function(_, to)
					m.to = to
				end
				m.guard = function(mm, amount, _, life)
					return amount * q.take(mm, life), nil
				end
				return m
			end,
			fit = function(_, mm, q)
				local n = 0
				for _, p in q.near do
					n += math.min(1, Scaling.typicalUnit(p.u.rank) / Scaling.typicalUnit(6))
				end
				mm.open = { ease = if o.extreme then 1 else Scaling.EASE_CROWD }
				mm.hum.MaxHealth = Scaling.openBoss(6, math.max(n, q.floor), nil, q.floor) * mm.open.ease * q.times
				mm.hum.Health = mm.hum.MaxHealth
			end,
		},
	}
	X.L = { walking = walking, Npcs = { MonsterAI = { zones = {} }, removeMonster = function() end }, fx = function() end, lifeOf = function(p)
		return p
	end, strikePlayer = function(_, p, amount)
		if p.hp <= 0 or clock < (p.safe or 0) then
			return 0
		end
		if p.rolls >= 1 and p.stun < clock and R() < hand.roll then
			p.rolls -= 1
			p.safe = clock + 0.35
			return 0
		end
		local cut = amount / p.u.health * p.u.taken
		local why = tostring(X.Z.move)
		log.by[why] = (log.by[why] or 0) + cut
		p.hp -= cut
		p.stun = math.max(p.stun, clock + 0.35)
		p.safe = clock + 0.3
		if p.hp <= 0 then
			log.falls += 1
			p.back = nil
			m.onLethal(m, p, p.hum)
		end
		return amount
	end }
	X.tell = function(_, w)
		local d = w.drover
		-- (what goes on after the mark: he comes round on the slabs, they come down their lanes)
		if d and d.move == "round" then
			for _, q in marks do
				if q.shape == "ring" and q.born == clock then
					q.ends = q.hits + math.abs(d.turn) * d.radius / d.run
				end
			end
		elseif d and d.move == "drive" then
			X.drive = { at = clock + d.after, dir = V3.new(d.dir[1], 0, d.dir[3]), who = X.drive and X.drive.who }
		end
	end
	local Z = Drover.install(X)
	X.Z = Z
	X.fell = function(p, hum)
		return Z.fell(p, hum)
	end
	local ends = nil
	assert(Z.wake(crew[1]) == nil, "he comes")
	local t0 = clock + D.scene
	local dt = 0.1
	local function up(): { any }
		local out = {}
		for _, p in crew do
			if (Z.out[p] or 0) <= clock then
				table.insert(out, p)
			end
		end
		return out
	end
	local function choose(p: any): any
		local boss = m.model.PrimaryPart.Position
		local reach = REACH[p.u.class] + 9
		local best, score = nil, math.huge
		for _, q in SPOTS do
			local state = q.slab and Z.slabs[q.slab].state
			if state == "down" then
				continue
			end
			local at = V3.new(mid.X + q.x, mid.Y + 3, mid.Z + q.z)
			local cost = flat(at, p.root.Position) * 0.55
			if state == "crack" then
				cost += 300
			end
			if cost >= score then
				continue
			end
			for _, w in marks do
				if p.known[w] and clock >= p.known[w] and w.ends > clock - 0.1 and Z.F.inside(w.shape, w.at, w.o, at) then
					cost += 200
				end
			end
			cost += math.max(0, flat(at, boss) - reach + 1) * 1.2
			for _, w in crew do
				if w ~= p and flat(w.root.Position, at) < 12 then
					cost += 6
				end
			end
			if cost < score then
				best, score = at, cost
			end
		end
		return best
	end
	while clock < t0 + 60 * 25 do
		clock += dt
		for i = #later, 1, -1 do
			local q = later[i]
			if clock >= q.at then
				table.remove(later, i)
				q.f(table.unpack(q.a))
			end
		end
		local root = m.model.PrimaryPart
		if m.to and m.hum.WalkSpeed > 0 then
			local d = V3.new(m.to.X - root.Position.X, 0, m.to.Z - root.Position.Z)
			if d.Magnitude > 0.5 then
				root.CFrame = CF.new(root.Position + d.Unit * math.min(d.Magnitude, m.hum.WalkSpeed * dt))
			end
		end
		if Z.part ~= (log.part or 1) then
			log.part = Z.part
			log.parts[Z.part] = clock - t0
		end
		local was = Z.state
		Z.step(clock, dt)
		if Z.state == "still" then
			ends = was
			break
		end
		if Z.state ~= "fight" then
			continue
		end
		for i = #marks, 1, -1 do
			if marks[i].ends < clock - 0.3 then
				table.remove(marks, i)
			end
		end
		-- (a slab that fell takes whoever stood on it)
		for _, p in up() do
			local x, z = p.root.Position.X - mid.X, p.root.Position.Z - mid.Z
			local r = math.sqrt(x * x + z * z)
			if r > N.inner and r < N.outer + 4 then
				local k = math.floor(math.atan2(x, -z) / (math.pi * 2) * N.n + 0.5) % N.n + 1
				if Z.slabs[k].state == "down" then
					log.slips = (log.slips or 0) + 1
					Z.fell(p, nil)
				end
			end
		end
		-- his run, and whoever is quick enough to meet it
		local dr = X.drive
		if dr and dr.who == nil then
			dr.who = false
			for _, p in up() do
				if R() < hand.meet and dr.who == false then
					dr.who = p
				end
			end
		end
		if dr and clock > dr.at + 1.6 then
			X.drive = nil
		elseif dr and dr.who and clock >= dr.at - 0.1 then
			walking[dr.who].chargedAt = clock
			dr.who.root.AssemblyLinearVelocity = dr.dir * -60
		end
		local boss = root.Position
		for _, p in up() do
			-- (back on the rock: at a gallop from the rim)
			if flat(p.root.Position, mid) > N.outer + 10 then
				p.back = p.back or clock + 4
				if clock >= p.back then
					p.root.Position = mid + V3.new(-50, 3, 0)
					p.back = nil
				end
				continue
			end
			p.rolls = math.min(2, p.rolls + dt / 2.4)
			for _, q in marks do
				if p.known[q] == nil then
					p.known[q] = if R() < hand.lapse then math.huge else q.born + hand.see * (0.7 + 0.6 * R())
				end
			end
			local meets = dr and dr.who == p
			if clock >= (p.look or 0) then
				p.look = clock + 0.2
				p.goal = if hand.pace > 0 and not meets then choose(p) else nil
			end
			local pos, moving = p.root.Position, false
			if p.goal and p.stun < clock then
				local d = V3.new(p.goal.X - pos.X, 0, p.goal.Z - pos.Z)
				if d.Magnitude > 1 then
					moving = d.Magnitude > 3
					p.root.Position = pos + d.Unit * math.min(d.Magnitude, hand.pace * dt)
				end
			end
			if not meets then
				p.root.AssemblyLinearVelocity = V3.new(0, 0, 0)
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
			local far = REACH[p.u.class] > 20
			if flat(p.root.Position, boss) < REACH[p.u.class] + 10 and p.stun < clock and not meets then
				local open = (m.exposedUntil or 0) > clock
				local dmg = p.u.plain * dt * hand.work * (if moving then (if far then 0.45 else 0.1) else 1) * (if open then m.exposeMult or 1 else 1)
				if not moving then
					for i, q in p.u.moves do
						if clock >= (p.cools[i] or 0) and (open or Z.left > m.hum.MaxHealth * 0.01) then
							p.cools[i] = clock + q.cd * (1 + 0.15 * R())
							local blow = q.dmg * (0.75 + 0.25 * R())
							dmg += if open then math.min(blow * 1.5, math.max(blow, opened(p.u, blow))) else blow
							break
						end
					end
				end
				m.hum.Health -= (m.guard(m, dmg, false, p))
				if m.hum.Health <= 0 then
					m.felledBy = nil
				end
			end
		end
	end
	log.won = ends ~= nil and m.hum.Health <= 0
	log.t = (clock - t0) / 60
	log.left = math.max(0, m.hum.Health / m.hum.MaxHealth)
	return log
end

local function many(name: string, pick: (number) -> { any }, hand: string, o: any?): any
	local out = { won = 0, minutes = 0, falls = 0, left = 0, long = 0 }
	if ONLY and not string.find(string.gsub(name, " ", "_"), ONLY, 1, true) then
		return out
	end
	for seed = 1, SEEDS do
		local r = fight(pick(seed), HANDS[hand], seed, o)
		out.long += r.t / SEEDS
		out.falls += r.falls / SEEDS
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
			print(string.format("          %d: %s %.1f min, %d%% left, parts at %s/%s, %d falls, %d slips; %s", seed, if r.won then "won " else "lost", r.t, r.left * 100, if r.parts[2] then string.format("%.1f", r.parts[2] / 60) else "-", if r.parts[3] then string.format("%.1f", r.parts[3] / 60) else "-", r.falls, r.slips or 0, table.concat(by, ", ")))
		end
	end
	out.minutes = if out.won > 0 then out.minutes / out.won else 0
	out.left = if out.won < SEEDS then out.left / (SEEDS - out.won) else 0
	print(string.format("        %-46s won %2d of %d%s, %.1f falls%s", name, out.won, SEEDS, if out.won > 0 then string.format(" in %.1f minutes", out.minutes) else string.format(", over after %.1f", out.long), out.falls, if out.won < SEEDS then string.format("; %d%% of him left when it goes wrong", out.left * 100) else ""))
	return out
end
local function team(key: string, n: number): (number) -> { any }
	return function(seed)
		local out = {}
		for i = 1, n do
			out[i] = table.clone(WHO[key][(i + seed) % #WHO[key] + 1])
		end
		return out
	end
end

local function all(): any
	local good = many("a good S-rank alone, in S gear", team("good6", 1), "good")
	local usual = many("a typical S-rank alone", team("typical6", 1), "fair")
	local monarch = many("a Monarch alone", team("monarch6", 1), "good")
	local four = many("four good A-ranks", team("good5", 4), "good")
	local fourT = many("four typical A-ranks", team("typical5", 4), "fair")
	local aOne = many("a good A-rank alone", team("good5", 1), "good")
	local b1 = many("a good B-rank alone", team("good4", 1), "good")
	local poor = many("a good S-rank who misses one mark in five", team("good6", 1), "poor")
	local still = many("a good S-rank who stands still", team("good6", 1), "still")
	local ex = many("a good S-rank alone, on Extreme", team("good6", 1), "good", { extreme = true })
	local eight = many("eight good S-ranks", team("good6", 8), "fair")
	return { good = good, usual = usual, monarch = monarch, four = four, fourT = fourT, aOne = aOne, b1 = b1, poor = poor, still = still, ex = ex, eight = eight }
end
if #TRIES > 0 then
	local was, shares = table.clone(D), {}
	for id, o in D.MOVES do
		shares[id] = o.share
	end
	for _, o in TRIES do
		print(string.format("he with hp %s, most %s, open %s, his blows x %s", o.hp or was.hp, o.most or was.most, o.open or was.open, o.hurt or 1))
		D.hp, D.most, D.open = o.hp or was.hp, o.most or was.most, o.open or was.open
		for id, m in D.MOVES do
			m.share = shares[id] * (o.hurt or 1)
		end
		all()
	end
	process.exit(0)
end
print("his fight")
local A = all()
local good, usual, monarch, four, fourT, aOne, b1, poor, still, ex, eight = A.good, A.usual, A.monarch, A.four, A.fourT, A.aOne, A.b1, A.poor, A.still, A.ex, A.eight
local n = SEEDS
check(good.won >= n * 0.5 and good.minutes >= 5 and good.minutes <= 7.2, "a good S-rank alone needs about six minutes, and it can be done", string.format("%d of %d, %.1f", good.won, n, good.minutes))
check(monarch.won >= n * 0.7 and monarch.minutes >= 3.4 and monarch.minutes <= 4.7, "a Monarch about four", string.format("%d of %d, %.1f", monarch.won, n, monarch.minutes))
check(four.won >= n * 0.5, "four A-ranks who read him can", four.won)
check(eight.won >= n * 0.5, "eight friends in good gear can", eight.won)
check(usual.won <= n * 0.4, "a typical S-rank alone seldom", usual.won)
check(aOne.won <= n * 0.25 and b1.won == 0, "an A-rank alone hardly ever, a B-rank never", aOne.won .. ", " .. b1.won)
check(still.won == 0 and still.long < 1.2, "whoever stands still is off the rock within a minute", still.long)
check(poor.won <= n * 0.25, "one mark in five missed is too many", poor.won)
check(ex.won < good.won or ex.minutes > good.minutes, "Extreme is harder", string.format("%d, %.1f", ex.won, ex.minutes))
local most = 0
for _, key in { "good5", "typical5" } do
	for _, u in WHO[key] do
		most = math.max(most, u.most, opened(u, u.most))
	end
end
check(most <= 100000, "no A-rank's blow is over 100,000, not even while he is open", most)
local _ = fourT
if env.fails() > 0 then
	print("drover_bout_check: " .. env.fails() .. " FAILED")
	process.exit(1)
end
print("drover_bout_check: all ok")
