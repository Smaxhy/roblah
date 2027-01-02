--[[
	WHAT THERE IS TO DO ON THE HOLLOW STEPPE (BitLeveling, server; beside Steppe). The numbers and words are
	Hunter/SteppeRules'.

	  the camp      stands while somebody is near it: people who say a line, five notes on the job board, the race's board
	  jobs          one at a time; a light stands over what it is about and the line at the top points there
	  the race      sixteen rings through the grass, against the clock and against whoever presses with you
	  the hunted    a pack in the deep grass: first you see the grass move beside you, then they come. Outrun it and it
	                lies down again and runs after you once more; end it and it pays
	  chests        each once a day
	  the blue wind on the trails: ride through it and it carries you
	  the wagons    three sails to the lake, and raiders on the way

		Play.install(X) -> P       X: HunterLive/Steppe's
		P.take(player, job)        P.join(player)     P.start() (the wagons)     P.hunt(pack, player) (now, for the mod menu)
		P.onTile(t) P.offTile(t)   P.step(now, dt)    P.idle(now)    P.left(player)    P.view(player, card, root)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Play = {}
local V = Vector3.new

function Play.install(X: any): any
	local L, S, Land, Rules = X.L, X.L.S, X.land, X.rules
	local Kit, E = X.tools.Kit, X.tools.E
	local Npcs, walking = L.Npcs, L.walking
	local Camp = require(script.Parent:WaitForChild("SteppeCamp")) :: any
	local Day = require(script.Parent:WaitForChild("IslandDay")) :: any
	local Talk = require(script.Parent:WaitForChild("NpcTalk")) :: any
	local BLUE = Color3.fromRGB(96, 170, 255)
	local P: any = { jobs = {}, racers = {}, packs = {}, best = {}, camp = nil, folk = {}, chests = {}, bags = {}, gusted = {}, rung = {}, said = {} }
	local rng = Random.new()

	local function world(x: number, z: number, up: number?): Vector3
		return Land.at(x, z, up)
	end
	local function flat(a: Vector3, x: number, z: number): number
		local ax, az = Land.of(a)
		return math.sqrt((ax - x) ^ 2 + (az - z) ^ 2)
	end
	local function nearest(x: number, z: number, reach: number): (any, number)
		local best, bd = nil, reach
		for p, r in X.here do
			if r.Parent then
				local d = flat(r.Position, x, z)
				if d < bd then
					best, bd = p, d
				end
			end
		end
		return best, bd
	end
	local function alive(p: any): any
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		return if h and h.Health > 0 then h else nil
	end
	local function money(p: any, share: number): string
		return Kit.cash(S, math.max(1, math.floor(Kit.data().MISSION_PAY[X.rank(p)] * share + 0.5)))
	end
	local function board(at: CFrame, name: string, text: string, size: Vector3, action: string, object: string, use: (any) -> (), reach: number?): any
		return (Kit.board(P.camp, { name = name, at = at, size = size, fixed = true, text = text, color = BLUE, action = action, object = object, hold = 0.25, reach = reach or 10, onUse = use }))
	end

	-- ── the camp ──
	local function raceWords(): string
		local list = P.best
		local lines = { Rules.RACE.sign }
		if list[1] then
			lines[1] = "THE WIND RUN\nBest today: " .. list[1].name .. ", " .. Day.clock(list[1].t)
		end
		return table.concat(lines, "\n")
	end
	local function raise()
		if P.camp then
			return
		end
		P.camp = Camp.raise(X.tiles.root)
		local R = Rules.CAMP
		local n = #Rules.JOBS
		for k, j in Rules.JOBS do
			local x = R.jobs[1] + (k - (n + 1) / 2) * 8.4
			local post = board(CFrame.new(world(x, R.jobs[2], 6.6)), "Job_" .. j.id, string.upper(j.name) .. "\n" .. j.line, V(7.8, 6, 0.4), "Take the job", j.name, function(p)
				local res = P.take(p, j.id)
				if res.toast or res.error then
					X.toast(p, res.toast or res.error)
				end
			end, 7)
			local _ = post
		end
		P.raceBoard = board(CFrame.new(world(R.race[1], R.race[2], 6.4)), "WindRun", raceWords(), V(11, 6, 0.4), Rules.RACE.verb, Rules.RACE.name, function(p)
			local res = P.join(p)
			if res.toast or res.error then
				X.toast(p, res.toast or res.error)
			end
		end)
		board(CFrame.new(world(R.home[1], R.home[2] + 13, 5)) * CFrame.Angles(0, math.pi / 2, 0), "WayHome", "WIND GATE\nBack to the city", V(7, 4, 0.4), "Go back", "The city", function(p)
			X.home(p, "The wind gate brings you back to the city.")
		end)
		for _, f in R.folk do
			local at, look = world(f[2], f[3], 3), world(f[4], f[5], 3)
			local ok, r = pcall(Npcs.responder, "civilian", at, look)
			if ok and r then
				table.insert(P.folk, r)
				pcall(function()
					r.model.Name, r.hum.DisplayName = f[1], f[1]
					local pp = Instance.new("ProximityPrompt")
					pp.Name, pp.ActionText, pp.ObjectText = "CampTalk", "Talk", f[1]
					pp.HoldDuration, pp.MaxActivationDistance, pp.RequiresLineOfSight = 0.15, 9, false
					pp.Parent = r.model.PrimaryPart
					local n2 = 0
					pp.Triggered:Connect(function(p)
						n2 = n2 % #f[6] + 1
						Talk.bubble(r.model, f[6][n2], 5)
						if f[1] == "Odrun" then
							P.beast(p)
						end
					end)
				end)
			end
		end
	end
	local function lower()
		if P.camp then
			P.camp:Destroy()
			P.camp, P.raceBoard = nil, nil
		end
		for _, r in P.folk do
			pcall(Npcs.removeResponder, r)
		end
		P.folk = {}
	end
	-- the camp's man brings a beast to whoever has none under them
	function P.beast(p: any)
		local session = S.sessions[p]
		local U = S.HunterLive and S.HunterLive.upgrades
		if session and U and U.callBeast and p.Character and p.Character:GetAttribute("Mounted") == nil then
			pcall(U.callBeast, p, session)
		end
	end

	-- ── chests, once a day for everybody ──
	local function chest(model: Instance, k: any, hang: any?)
		local q = hang or Rules.CHESTS[k]
		local x, z = q[1], q[2]
		if not hang then
			x, z = Land.ashore(x, z, 14)
		end
		local m, box = Camp.chest(model, x, z, if hang then 3 else k, hang and hang[3])
		local pp = Instance.new("ProximityPrompt")
		pp.Name, pp.ActionText, pp.ObjectText = "ChestPrompt", "Open", "Rider's chest"
		pp.HoldDuration, pp.MaxActivationDistance, pp.RequiresLineOfSight = 0.4, 13, false
		pp.Parent = box
		P.chests[k] = { model = m, at = box.Position, def = hang and hang.def }
		pcall(function()
			pp.Triggered:Connect(function(p)
				P.open(p, k)
			end)
		end)
	end
	P.chest = chest
	function P.open(p: any, k: any): boolean
		local session, life = X.sessionOf(p)
		local root = Kit.rootOf(p)
		local c = P.chests[k]
		if not session or not life or not root or not c or (root.Position - c.at).Magnitude > 26 then
			return false
		end
		local b, key = X.book(p), Land.ID .. "_chest" .. k
		if b[key] == X.today() then
			X.toast(p, "Empty. You had this one today.")
			return false
		end
		b[key] = X.today()
		local C, own = c.def or Rules.CHEST, X.rank(p)
		local cash = math.max(1, math.floor(Kit.data().MISSION_PAY[own] * C.pay + 0.5))
		local had = S.opened and S.opened.have(life)
		E.give(p, session, { xp = math.floor(Rules.XP[own] * C.xp + 0.5), money = 0, shards = 0, why = "event", stats = {} })
		Kit.grant(L, p, {
			money = cash, loot = { rank = own, chance = C.chance, minStars = C.stars },
			log = "You found a rider's chest on the Hollow Steppe.",
		}, "Rider's chest: " .. Kit.cash(S, cash), nil, { title = "RIDER'S CHEST", what = "hoard", rank = own }, had)
		return true
	end

	-- ── what comes and goes with the ground ──
	local ci, cj = Land.tileOf(Rules.CAMP.entry[1], -10)
	function P.onTile(t: any)
		if t.ti == ci and (t.tj == cj or t.tj == cj + 1) then
			raise()
		end
		for k, q in Rules.CHESTS do
			local ti, tj = Land.tileOf(q[1], q[2])
			if ti == t.ti and tj == t.tj then
				chest(t.model, k)
			end
		end
		for k, q in Rules.JOB.ribbons.spots do
			local ti, tj = Land.tileOf(q[1], q[2])
			if ti == t.ti and tj == t.tj then
				Camp.stone(t.model, q[1], q[2], k)
			end
		end
		for _, q in Rules.GUSTS do
			local ti, tj = Land.tileOf(q[1], q[2])
			if ti == t.ti and tj == t.tj then
				Camp.gust(t.model, q[1], q[2])
			end
		end
	end
	function P.offTile(t: any)
		if t.ti == ci and (t.tj == cj or t.tj == cj + 1) then
			local other = if t.tj == cj then cj + 1 else cj
			if not X.tiles.by[ci * 100 + other] then
				lower()
			end
		end
		for k, q in Rules.CHESTS do
			local ti, tj = Land.tileOf(q[1], q[2])
			if ti == t.ti and tj == t.tj then
				P.chests[k] = nil
			end
		end
	end

	-- ── jobs ──
	local function drop(p: any, line: string?)
		if P.jobs[p] then
			P.jobs[p] = nil
			X.tell(p, { goal = false })
			if line then
				X.toast(p, line)
			end
		end
	end
	P.drop = drop
	-- where a job sends somebody now: { x, z, name }
	local function goalOf(p: any, j: any): any
		local def = Rules.JOB[j.id]
		if def.spots then
			local root = X.here[p]
			local best, bd = nil, 1e9
			for k, q in def.spots do
				if not j.got[k] and root then
					local d = flat(root.Position, q[1], q[2])
					-- (the bags lie along the way out: the nearest; the stones too)
					if d < bd then
						best, bd = { x = q[1], z = q[2], name = if j.id == "bags" then "Saddlebag" else "Wind stone" }, d
					end
				end
			end
			return best
		elseif j.id == "hunt" then
			local pack = P.packs[j.pack or 2]
			local at = pack.pos or pack.def.at
			return { x = at[1], z = at[2], name = "The pack's grass" }
		elseif j.id == "caravan" then
			local c = P.caravan
			local w = c and c.list[1]
			if w and w.at then
				return { x = w.at[1], z = w.at[2], name = "The wagons" }
			end
			local x, z = P.along(Rules.WAGONS.trail, Rules.WAGONS.from)
			return { x = x, z = z, name = "The wagons" }
		elseif j.id == "lamps" and X.canyon then
			return X.canyon.goal(X.here[p])
		elseif j.id == "bones" then
			return { x = Land.SKULL.x, z = Land.SKULL.z, name = "The skull" }
		else
			return { x = Land.LAKE.x - Land.LAKE.rx + 60, z = Land.LAKE.z + 40, name = "The Salt Mirror" }
		end
	end
	P.goalOf = goalOf
	local function point(p: any, j: any)
		local g = goalOf(p, j)
		if g then
			local at = world(g.x, g.z, 6)
			if not j.at or (j.at - at).Magnitude > 8 then
				j.at, j.name = at, g.name
				X.tell(p, { goal = { at = Kit.v3t(at), name = g.name } })
			end
		end
	end
	function P.take(p: any, id: string): any
		local def = Rules.JOB[id]
		if not def or not X.here[p] and not X.on((Kit.rootOf(p) or { Position = Vector3.zero }).Position) then
			return { ok = false, error = "That job is gone." }
		end
		local cur = P.jobs[p]
		if cur and cur.id == id then
			return { ok = false, error = "You have this job already." }
		end
		X.here[p] = X.here[p] or Kit.rootOf(p)
		local j: any = { id = id, n = 0, need = def.need, got = {}, since = os.clock(), ends = if def.seconds then os.clock() + def.seconds else nil }
		if id == "hunt" then
			-- (a pack that isn't too much for them: the hardest of their own rank or under)
			local own, best = X.rank(p), 1
			for k, pack in P.packs do
				local r = pack.rank
				if r <= math.max(2, own) and r >= P.packs[best].rank then
					best = k
				end
			end
			j.pack = best
			P.packs[best].calm = math.min(P.packs[best].calm or 0, os.clock() + 4)
			P.packs[best].back = nil
		elseif id == "caravan" then
			P.start()
		elseif id == "lamps" and X.canyon then
			X.canyon.ask()
		end
		P.jobs[p] = j
		point(p, j)
		return { ok = true, toast = def.name .. ": follow the blue light." }
	end
	-- a job done, by one more. -> finished?
	function P.count(p: any, id: string, by: number?): boolean
		local j = P.jobs[p]
		if not j or j.id ~= id then
			return false
		end
		j.n += by or 1
		if j.n < j.need then
			point(p, j)
			return false
		end
		local def = Rules.JOB[id]
		drop(p)
		local worth = X.worth(p, "job_" .. id)
		X.pay(p, { money = def.pay * worth, xp = Rules.JOB_XP * worth, title = "JOB DONE: " .. string.upper(def.name), text = if worth == 1 then "The camp thanks you" else "Paid less: you did this one today", key = "job", log = def.name .. ": done, on the Hollow Steppe.", stats = {} })
		return true
	end
	local function stepJobs(now: number)
		for p, j in table.clone(P.jobs) do
			local root = X.here[p]
			if not root or not root.Parent then
				continue
			end
			local def = Rules.JOB[j.id]
			if j.ends and now > j.ends then
				drop(p, def.name .. ": the wind has turned. Take it again at the camp.")
				continue
			end
			if def.spots then
				for k, q in def.spots do
					if not j.got[k] and flat(root.Position, q[1], q[2]) < (if j.id == "bags" then 15 else 19) then
						j.got[k] = true
						if j.id == "ribbons" then
							for o in X.here do
								X.tell(o, { ring = k, at = Kit.v3t(world(q[1], q[2], 14)), n = j.n + 1 })
							end
						else
							X.tell(p, { got = true, at = Kit.v3t(world(q[1], q[2], 4)) })
						end
						if not P.count(p, j.id) then
							X.toast(p, string.format("%s: %d of %d", def.goal, j.n, j.need))
						else
							break
						end
					end
				end
			end
			if P.jobs[p] == j and (j.id == "caravan" or now >= (j.pointAt or 0)) then
				j.pointAt = now + 1
				point(p, j)
			end
		end
		-- the lost bags lie there while somebody looks for them
		for k, q in Rules.JOB.bags.spots do
			local want = false
			for p, j in P.jobs do
				local root = X.here[p]
				if j.id == "bags" and not j.got[k] and root and root.Parent and flat(root.Position, q[1], q[2]) < 900 then
					want = true
				end
			end
			if want and not P.bags[k] and X.tiles.stands(q[1], q[2]) then
				P.bags[k] = Camp.bag(X.tiles.root, q[1], q[2])
			elseif not want and P.bags[k] then
				P.bags[k]:Destroy()
				P.bags[k] = nil
			end
		end
	end

	-- ── the race ──
	local race = Rules.RACE
	local rings, long = nil :: any, 0
	local function course(): any
		if not rings then
			local list
			list, long = Day.rings({ way = race.way, gap = race.gap, r = race.r }, function(x, z)
				return (Land.y(x, z))
			end)
			rings = {}
			for _, r in list do
				table.insert(rings, { at = Land.ORIGIN + r.at, dir = r.dir })
			end
			P.par = { long / race.par[1], long / race.par[2], long / race.par[3] }
		end
		return rings
	end
	P.course = course
	function P.join(p: any): any
		local list = course()
		local root = Kit.rootOf(p)
		if not root or not X.on(root.Position) then
			return { ok = false, error = "The race is closed." }
		end
		if P.racers[p] then
			P.out(p)
		end
		local now = os.clock()
		if not P.heat or P.heat.at <= now then
			P.heat = { at = now + Day.COUNT, n = 0, done = 0 }
		end
		P.heat.n += 1
		P.racers[p] = { heat = P.heat, k = 1, t = 0, last = root.Position, seen = P.heat.at }
		local out = {}
		for _, r in list do
			table.insert(out, { r.at.X, r.at.Y, r.at.Z, r.dir.X, r.dir.Y, r.dir.Z })
		end
		L.event:FireClient(p, { fx = "isle", day = { race = race.id, name = race.name, rings = out, r = race.r, count = P.heat.at - now, par = P.par } })
		return { ok = true, toast = race.name .. ": get ready." .. (if p.Character and p.Character:GetAttribute("Mounted") then "" else " Call your beast (V).") }
	end
	function P.out(p: any, line: string?)
		if P.racers[p] then
			P.racers[p] = nil
			L.event:FireClient(p, { fx = "isle", day = { over = true } })
			if line then
				X.toast(p, line)
			end
		end
	end
	local MEDALS = { "gold", "silver", "bronze" }
	function P.finish(p: any, q: any, t: number)
		P.racers[p] = nil
		local medal = "done"
		for i, m in MEDALS do
			if t <= P.par[i] then
				medal = m
				break
			end
		end
		q.heat.done += 1
		local session, life = X.sessionOf(p)
		local flag = "race_steppe_" .. race.id
		local mine = life and life.flags and tonumber(life.flags[flag])
		local better = mine == nil or t < mine
		if life and life.flags and better then
			life.flags[flag] = math.floor(t * 10) / 10
		end
		local list = P.best
		for n, one in list do
			if one.id == p.UserId then
				if t < one.t then
					table.remove(list, n)
				else
					list = nil :: any
				end
				break
			end
		end
		if list then
			table.insert(list, { id = p.UserId, name = p.DisplayName or p.Name, t = t })
			table.sort(list, function(a, b)
				return a.t < b.t
			end)
			list[6] = nil
			if P.raceBoard then
				Kit.boardText(P.raceBoard, raceWords())
			end
		end
		-- (a medal pays today what a lesser one hasn't already)
		local b, key = X.book(p), Land.ID .. "_race"
		local was = b[key]
		local had = if type(was) == "table" and was.day == X.today() then tonumber(was.worth) or 0 else 0
		local worth = race.pay[medal]
		b[key] = { day = X.today(), worth = math.max(had, worth) }
		local more = math.max(0, worth - had)
		local bits = { Day.clock(t) }
		if q.heat.n > 1 then
			table.insert(bits, string.format("#%d of %d", q.heat.done, q.heat.n))
		end
		if better and mine then
			table.insert(bits, string.format("%.1f s faster than ever", (mine :: number) - t))
		end
		L.event:FireClient(p, { fx = "isle", day = { done = t, medal = medal } })
		if session then
			X.pay(p, { money = more, xp = race.xp * more / race.pay.gold, title = string.upper(race.name) .. ": " .. (if medal == "done" then "FINISHED" else string.upper(medal)), text = table.concat(bits, "  ·  "), key = "race", log = string.format("%s: %s in %s.", race.name, if medal == "done" then "finished" else medal, Day.clock(t)) })
		end
	end
	local function stepRace(now: number)
		for p, q in table.clone(P.racers) do
			local root = p.Parent and Kit.rootOf(p)
			if not root or not X.on(root.Position) then
				P.out(p)
				continue
			end
			local at = root.Position
			if now >= q.heat.at then
				q.t = now - q.heat.at
				local ring = rings[q.k]
				if Day.through(ring, race.r, q.last, at) then
					q.k += 1
					q.seen = now
					if q.k > #rings then
						P.finish(p, q, q.t)
						continue
					end
					L.event:FireClient(p, { fx = "isle", day = { ring = q.k, t = q.t } })
				elseif now - q.seen > Day.LOST or (at - ring.at).Magnitude > Day.FAR then
					P.out(p, "You left the course. The board starts you again.")
					continue
				end
			end
			q.last = at
		end
	end

	-- ── the blue wind ──
	local function stepGusts(now: number)
		local G = Rules.GUST
		for p, root in X.here do
			local w = walking[p]
			if not w or not root.Parent or root.AssemblyLinearVelocity.Magnitude < 14 then
				continue
			end
			local x, z, y = Land.of(root.Position)
			for k, q in Rules.GUSTS do
				if math.abs(x - q[1]) < G.reach and math.abs(z - q[2]) < G.reach and y - (Land.y(q[1], q[2])) < 26 and now >= (P.gusted[p] or 0) then
					P.gusted[p] = now + G.again
					w.rush, w.rushEnd = G.boost, now + G.seconds
					pcall(L.refreshSpeed, p)
					task.delay(G.seconds + 0.05, function()
						if walking[p] == w and (w.rushEnd or 0) <= os.clock() then
							pcall(L.refreshSpeed, p)
						end
					end)
					X.tell(p, { gust = k, secs = G.seconds })
				end
			end
		end
	end

	-- ── WHAT HUNTS YOU ──
	-- a pack is: calm; "stalk" (it runs in the grass beside somebody: only the grass shows it); "out" (you see them);
	-- then either ended (it pays), or outrun: it goes back under the grass, and tries again
	for k, def in Rules.PACKS do
		local rank = 1
		pcall(function()
			local Monsters = require((_G.LifeSimTree or ReplicatedStorage.LifeSim).Hunter.Monsters) :: any
			rank = Monsters.DEFS[def.lead or def.kinds[1]].rank
		end)
		P.packs[k] = { def = def, rank = rank, state = "calm", calm = 0, list = {}, k = k }
	end
	local PK = Rules.PACK
	local function grassAt(x: number, z: number): number
		return Land.grass(x, z)
	end
	local function clear(pack: any)
		for _, m in pack.list do
			pcall(Npcs.removeMonster, m)
		end
		pack.list = {}
	end
	-- where each of them runs under the grass
	local function spread(pack: any, now: number): { { number } }
		local out = {}
		local at, d = pack.pos, pack.dir or { 1, 0 }
		for i = 1, pack.left do
			local row = math.floor(i / 2)
			local side = if i % 2 == 0 then 1 else -1
			local wob = math.sin(now * 2.1 + i * 1.7) * 3
			local bx, bz = -row * 9, side * row * 9 + wob
			out[i] = { at[1] + d[1] * bx - d[2] * bz, at[2] + d[2] * bx + d[1] * bz }
		end
		return out
	end
	-- (a killing blow out here sets you back to where you last stood safe, and never kills)
	local function spare(_: any, p: any, hum: any): boolean
		return X.fell(p, hum)
	end
	local function tellNear(x: number, z: number, reach: number, d: any)
		for p, r in X.here do
			if r.Parent and flat(r.Position, x, z) < reach then
				X.tell(p, table.clone(d))
			end
		end
	end
	function P.hunt(k: number, p: any): boolean
		local pack, root = P.packs[k], X.here[p] or Kit.rootOf(p)
		if not pack or not root or pack.state ~= "calm" then
			return false
		end
		local x, z = Land.of(root.Position)
		local v = root.AssemblyLinearVelocity
		local dir = if v.Magnitude > 8 then V(v.X, 0, v.Z).Unit else V(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		local best, score = nil, -1
		for i = 0, 11 do
			-- (behind and beside them, where the grass is highest)
			local a = i / 12 * math.pi * 2
			local px, pz = x + math.cos(a) * PK.from, z + math.sin(a) * PK.from
			local g = grassAt(px, pz) - 0.35 * (math.cos(a) * dir.X + math.sin(a) * dir.Z)
			if Land.solid(px, pz) and g > score then
				best, score = { px, pz }, g
			end
		end
		if not best then
			return false
		end
		pack.state, pack.target, pack.pos, pack.since, pack.off = "stalk", p, best, os.clock(), 0
		pack.left = pack.left or pack.def.n + (if pack.def.lead then 1 else 0)
		pack.by = pack.by or {}
		pack.tries = (pack.tries or 0) + 1
		if os.clock() - (P.said[p] or -99) > 40 then
			P.said[p] = os.clock()
			X.toast(p, "Something moves in the grass.")
		end
		return true
	end
	local function leap(pack: any, now: number)
		local pts = spread(pack, now)
		pack.state, pack.outAt = "out", now
		pack.incident = pack.incident or E.ownIncident()
		local out = {}
		for i, q in pts do
			local x, z = Land.ashore(q[1], q[2], 4)
			local kind = if pack.def.lead and i == 1 and pack.left > pack.def.n then pack.def.lead else pack.def.kinds[1 + (i - 1) % #pack.def.kinds]
			local ok, m = pcall(Npcs.spawnMonster, pack.rank, world(x, z, 3), pack.incident, kind, true)
			if ok and m then
				m.steppe = pack
				m.onLethal = spare
				m.home = world(x, z, 0)
				-- (they run down a trot, never a gallop)
				m.def.speed = math.max(m.def.speed or 16, 33)
				m.baseSpeed = m.def.speed
				m.hum.WalkSpeed = m.def.speed
				m.def.aggro = math.max(m.def.aggro or 90, 170)
				table.insert(pack.list, m)
				table.insert(out, { x, (Land.y(x, z)), z })
			end
		end
		tellNear(pack.pos[1], pack.pos[2], 420, { leap = out })
	end
	local function payPack(pack: any, x: number, z: number)
		local names = {}
		for p in pack.by do
			local root = X.here[p]
			if p.Parent and root and root.Parent and flat(root.Position, x, z) < 420 then
				table.insert(names, p)
			end
		end
		for _, p in names do
			local worth = X.worth(p, "pack" .. pack.k)
			if not (P.jobs[p] and P.jobs[p].id == "hunt" and P.jobs[p].pack == pack.k and P.count(p, "hunt")) then
				X.pay(p, { money = PK.pay * worth, xp = PK.xp * worth, title = "THE HUNT IS OVER", text = "You ended " .. pack.def.name, key = "pack", stats = {} })
			end
		end
	end
	local function rest(pack: any, seconds: number, now: number)
		clear(pack)
		pack.state, pack.calm, pack.target, pack.pos = "calm", now + seconds, nil, nil
	end
	local function stepPack(pack: any, now: number, dt: number, second: boolean)
		local def = pack.def
		if pack.state == "calm" then
			if not second or now < (pack.calm or 0) then
				return
			end
			local p = nearest(def.at[1], def.at[2], def.r)
			local root = p and X.here[p]
			if root and alive(p) then
				local x, z = Land.of(root.Position)
				if grassAt(x, z) > 0.3 and not P.racers[p] and not (X.rider and X.rider.has(p)) then
					P.hunt(pack.k, p)
				end
			end
		elseif pack.state == "stalk" then
			local p = pack.target
			local root = p and X.here[p]
			if not root or not root.Parent or not alive(p) then
				rest(pack, 8, now)
				return
			end
			local x, z = Land.of(root.Position)
			local v = root.AssemblyLinearVelocity
			local speed = V(v.X, 0, v.Z).Magnitude
			local gx, gz = x + v.X * 0.7 - pack.pos[1], z + v.Z * 0.7 - pack.pos[2]
			local d = math.sqrt((x - pack.pos[1]) ^ 2 + (z - pack.pos[2]) ^ 2)
			local g = math.max(1e-3, math.sqrt(gx * gx + gz * gz))
			local want = { gx / g, gz / g }
			local old = pack.dir or want
			local dx, dz = old[1] + (want[1] - old[1]) * 0.22, old[2] + (want[2] - old[2]) * 0.22
			local m = math.max(1e-3, math.sqrt(dx * dx + dz * dz))
			pack.dir = { dx / m, dz / m }
			local seen = now - pack.since
			-- (at first it only runs beside them; then it closes in)
			local go = if seen < PK.seen then math.min(PK.speed, math.max(speed, 26) + (d - 110) * 0.4) else math.min(PK.speed, math.max(speed * 1.15, 40) + (d - PK.near) * 0.3)
			go = math.max(0, go)
			local nx, nz = pack.pos[1] + pack.dir[1] * go * dt, pack.pos[2] + pack.dir[2] * go * dt
			if grassAt(nx, nz) > 0.16 then
				pack.pos = { nx, nz }
				pack.off = 0
			else
				-- (it never leaves the grass)
				pack.off += dt
			end
			if d > PK.lose or pack.off > 5 or not Land.inside(x, z) then
				rest(pack, PK.calm, now)
				if d > PK.lose then
					X.toast(p, "You outran them.")
				end
				return
			end
			if now >= (pack.tellAt or 0) then
				pack.tellAt = now + 0.2
				local out = {}
				for i, q in spread(pack, now) do
					out[i] = { math.floor(q[1] * 10) / 10, math.floor(q[2] * 10) / 10 }
				end
				tellNear(pack.pos[1], pack.pos[2], 520, { stir = out, pack = pack.k, dir = pack.dir })
			end
			if seen >= PK.seen and d < PK.near then
				leap(pack, now)
			end
		else
			local near, bd = nil, 1e9
			local left = 0
			local lx, lz = pack.pos[1], pack.pos[2]
			for i = #pack.list, 1, -1 do
				local m = pack.list[i]
				local mr = m.model and m.model.PrimaryPart
				if m.removed or m.hum.Health <= 0 or not mr or not mr.Parent then
					table.remove(pack.list, i)
					pack.left -= 1
					if mr and not m.removed then
						local at = mr.Position
						lx, lz = Land.of(at)
						L.fx("kill", { at = { at.X, at.Y, at.Z }, rank = m.rank, kind = m.kind })
						if rng:NextNumber() < 0.2 then
							pcall(L.dropCrystal, at, m.rank, Land.ORIGIN.Y + (Land.y(lx, lz)))
						end
						task.delay(0.6, function()
							pcall(Npcs.removeMonster, m)
						end)
					end
				else
					left += 1
					local x, z, y = Land.of(mr.Position)
					if y < Land.FALL + 60 then
						m.hum.Health = 0
					end
					local _, d = nearest(x, z, 1e9)
					if d < bd then
						bd, near = d, { x, z }
					end
				end
			end
			pack.pos = near or { lx, lz }
			if left == 0 then
				payPack(pack, lx, lz)
				pack.left, pack.by, pack.tries = nil, {}, 0
				rest(pack, PK.back, now)
			elseif bd > 150 and now - pack.outAt > 4 then
				-- outrun: they lie down in the grass and run after you again, twice at most
				local p = nearest(pack.pos[1], pack.pos[2], PK.lose)
				clear(pack)
				local again = p ~= nil and (pack.tries or 0) < 3 and grassAt(pack.pos[1], pack.pos[2]) > 0.2
				if again then
					pack.state, pack.target, pack.since, pack.off = "stalk", p, now, 0
					pack.tries += 1
				else
					pack.left, pack.tries = nil, 0
					rest(pack, PK.calm, now)
					if p then
						X.toast(p, "You outran them.")
					end
				end
			end
		end
	end

	-- ── THE SAIL WAGONS ──
	local W = Rules.WAGONS
	-- a place along a trail, 0 to 1. -> x, z, dx, dz, how long the trail is
	function P.along(name: string, t: number): (number, number, number, number, number)
		local n = Land.TRAILS[1].nodes
		for _, q in Land.TRAILS do
			n = if q.id == name then q.nodes else n
		end
		local total = 0
		for i = 2, #n do
			total += math.sqrt((n[i][1] - n[i - 1][1]) ^ 2 + (n[i][2] - n[i - 1][2]) ^ 2)
		end
		local want = math.clamp(t, 0, 1) * total
		for i = 2, #n do
			local ax, az, bx, bz = n[i - 1][1], n[i - 1][2], n[i][1], n[i][2]
			local d = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
			if want <= d or i == #n then
				local u = if d > 0 then want / d else 0
				return ax + (bx - ax) * u, az + (bz - az) * u, (bx - ax) / math.max(1e-3, d), (bz - az) / math.max(1e-3, d), total
			end
			want -= d
		end
		return n[1][1], n[1][2], 1, 0, total
	end
	-- where a wagon stands at `s` studs along the way: upright on the slope it is on
	local function wagonAt(s: number, total: number): (CFrame, number, number)
		local x, z, dx, dz = P.along(W.trail, s / total)
		-- (it takes a bend in a wide line)
		local _, _, ex, ez = P.along(W.trail, (s + 26) / total)
		local d = V(dx + ex, 0, dz + ez).Unit
		local y, sx, sz = Land.y(x, z)
		local up = V(-sx, 1, -sz).Unit
		local right = d:Cross(up).Unit
		return CFrame.fromMatrix(Land.ORIGIN + V(x, y, z), right, up, -(up:Cross(right))), x, z
	end
	P.wagonAt = wagonAt
	function P.start(): boolean
		if P.caravan then
			return false
		end
		local _, _, _, _, total = P.along(W.trail, 0)
		local c: any = { s = W.from * total, total = total, list = {}, state = "wait", at = os.clock() + W.wait, raids = {}, by = {}, foes = {}, hp = W.hp }
		P.caravan = c
		for i = 1, W.n do
			local s = c.s - (i - 1) * W.gap
			local cf, x, z = wagonAt(s, total)
			X.tiles.need(x, z)
			local model = Camp.wagon(X.tiles.root, cf, i, true)
			local root = model.PrimaryPart
			local w = { model = model, root = root, at = { x, z }, i = i }
			-- (pulled along by its own body, so every client sees it roll smoothly)
			pcall(function()
				local a = Instance.new("Attachment")
				a.Parent = root
				local ap, ao = Instance.new("AlignPosition"), Instance.new("AlignOrientation")
				ap.Mode, ao.Mode = Enum.PositionAlignmentMode.OneAttachment, Enum.OrientationAlignmentMode.OneAttachment
				ap.Attachment0, ao.Attachment0 = a, a
				ap.MaxForce, ap.Responsiveness, ap.MaxVelocity = 1e7, 26, 120
				ao.MaxTorque, ao.Responsiveness = 1e7, 12
				ap.Position, ao.CFrame = root.Position, root.CFrame
				ap.Parent, ao.Parent = root, root
				w.pull, w.turn = ap, ao
				root.Anchored = false
				root:SetNetworkOwner(nil)
			end)
			c.list[i] = w
		end
		return true
	end
	local function endCaravan(won: boolean, line: string)
		local c = P.caravan
		P.caravan = nil
		if not c then
			return
		end
		for _, m in c.foes do
			pcall(Npcs.removeMonster, m)
		end
		local x, z = c.list[1].at[1], c.list[1].at[2]
		for p, root in X.here do
			if root.Parent and flat(root.Position, x, z) < 420 or (P.jobs[p] and P.jobs[p].id == "caravan") then
				local rode = c.by[p] or 0
				if won and rode > 8 then
					if not P.count(p, "caravan") then
						local worth = X.worth(p, "caravan")
						X.pay(p, { money = Rules.JOB.caravan.pay * 0.6 * worth, xp = Rules.JOB_XP * 0.6 * worth, title = "THE WAGONS ARE THROUGH", text = "You rode with them", key = "caravan" })
					end
				else
					drop(p)
					X.toast(p, line)
				end
			end
		end
		task.delay(if won then 14 else 3, function()
			for _, w in c.list do
				w.model:Destroy()
			end
		end)
	end
	local function raid(c: any, r: any)
		local head = c.list[1]
		local a = rng:NextNumber() * 6.28
		c.incident = c.incident or E.ownIncident()
		c.pack = Npcs.streetPack(nil)
		for i = 1, r.n do
			local t = a + (i / r.n - 0.5) * 1.2
			local x, z = Land.ashore(head.at[1] + math.cos(t) * 95, head.at[2] + math.sin(t) * 95, 6)
			local kind = r.kinds[1 + (i - 1) % #r.kinds]
			local ok, m = pcall(Npcs.spawnMonster, 3, world(x, z, 4), c.incident, kind, true)
			if ok and m then
				m.steppe = c
				m.onLethal = spare
				m.formation = c.pack
				m.def.speed = math.max(m.def.speed or 16, 28)
				m.baseSpeed, m.hum.WalkSpeed = m.def.speed, m.def.speed
				m.home = world(head.at[1], head.at[2])
				table.insert(c.foes, m)
			end
		end
		for p, root in X.here do
			if root.Parent and flat(root.Position, head.at[1], head.at[2]) < 500 then
				X.toast(p, "Raiders! Keep them off the wagons.")
			end
		end
	end
	P.raid = raid
	local function stepCaravan(now: number, dt: number)
		local c = P.caravan
		if not c then
			return
		end
		local head = c.list[1]
		local friend = 0
		for p, root in X.here do
			if root.Parent and flat(root.Position, head.at[1], head.at[2]) < W.near then
				friend += 1
				c.by[p] = (c.by[p] or 0) + dt
			end
		end
		c.lonely = if friend > 0 then 0 else (c.lonely or 0) + dt
		-- the raiders
		local close = 0
		for i = #c.foes, 1, -1 do
			local m = c.foes[i]
			local mr = m.model and m.model.PrimaryPart
			if m.removed or m.hum.Health <= 0 or not mr or not mr.Parent then
				table.remove(c.foes, i)
				if mr and not m.removed then
					local at = mr.Position
					local x, z = Land.of(at)
					L.fx("kill", { at = { at.X, at.Y, at.Z }, rank = m.rank, kind = m.kind })
					if rng:NextNumber() < 0.2 then
						pcall(L.dropCrystal, at, m.rank, Land.ORIGIN.Y + (Land.y(x, z)))
					end
					task.delay(0.6, function()
						pcall(Npcs.removeMonster, m)
					end)
				end
			else
				m.home = world(head.at[1], head.at[2])
				for _, w in c.list do
					if flat(mr.Position, w.at[1], w.at[2]) < 24 then
						close += 1
						break
					end
				end
			end
		end
		c.hp -= close * W.hurt * dt
		c.close = close
		if c.hp <= 0 then
			endCaravan(false, "The raiders took the wagons. Try again at the camp.")
			return
		elseif c.lonely > 60 then
			endCaravan(false, "The wagons turned back without you.")
			return
		end
		if c.state == "wait" then
			if now >= c.at and friend > 0 then
				c.state = "go"
			end
			return
		end
		-- (they roll while somebody is with them, and stand while raiders are near)
		local want = if friend == 0 then 0 elseif #c.foes > 0 then W.speed * 0.25 else W.speed
		c.v = (c.v or 0) + math.clamp(want - (c.v or 0), -14 * dt, 7 * dt)
		c.s += c.v * dt
		for i, r in W.raids do
			if not c.raids[i] and c.s >= r.at * c.total then
				c.raids[i] = true
				raid(c, r)
			end
		end
		for _, w in c.list do
			local cf, x, z = wagonAt(math.max(0, c.s - (w.i - 1) * W.gap), c.total)
			w.at = { x, z }
			local goal = cf * CFrame.new(0, 5, 0)
			if w.pull and (w.root.Position - goal.Position).Magnitude < 40 and not P.stiff then
				w.pull.Position, w.turn.CFrame = goal.Position, goal.Rotation
			else
				w.model:PivotTo(goal)
			end
		end
		if c.s >= W.to * c.total then
			endCaravan(true, "")
		end
	end

	-- ── what somebody hits belongs to them ──
	do
		local hooks = S.HunterLive and S.HunterLive.killHooks
		if hooks then
			table.insert(hooks, function(m: any, life: any)
				local pack = m.steppe
				if pack and pack.by then
					for p in X.here do
						local session = S.sessions[p]
						if session and L.lifeOf(session) == life then
							pack.by[p] = pack.by[p] or true
							if pack == P.caravan then
								pack.by[p] = math.max(if type(pack.by[p]) == "number" then pack.by[p] else 0, 9)
							end
						end
					end
				end
			end)
		end
	end

	-- ── the card on the right: only while there is something to do ──
	function P.view(p: any, card: any, root: any): boolean
		local q, j = P.racers[p], P.jobs[p]
		if q and rings then
			card.title, card.sub = race.name, "Ride through every ring"
			card.objective = "Rings"
			card.progress = { have = q.k - 1, need = #rings, label = "Rings" }
			card.at = Kit.v3t(rings[math.min(q.k, #rings)].at)
			return true
		elseif j then
			local def = Rules.JOB[j.id]
			card.title, card.sub = def.name, def.line
			card.objective = def.goal
			card.progress = { have = j.n, need = j.need, label = def.goal }
			card.at = if j.at then Kit.v3t(j.at) else card.at
			if j.ends then
				card.left = math.max(0, math.ceil(j.ends - os.clock()))
			end
			local c = P.caravan
			if j.id == "caravan" and c then
				card.progress = { have = math.floor(math.clamp((c.s / c.total - W.from) / (W.to - W.from), 0, 1) * 100), need = 100, label = "Way to the lake" }
				card.objective = if c.state == "wait" then "Ride to the wagons" elseif #c.foes > 0 then string.format("Raiders: %d  ·  Wagons %d%%", #c.foes, math.max(1, math.floor(c.hp))) else string.format("Ride along  ·  Wagons %d%%", math.max(1, math.floor(c.hp)))
			end
			return true
		end
		local _ = root
		return false
	end

	function P.left(p: any)
		P.out(p)
		drop(p)
		P.gusted[p], P.said[p] = nil, nil
		for _, pack in P.packs do
			if pack.target == p then
				pack.target = nil
			end
			if pack.by then
				pack.by[p] = nil
			end
		end
	end
	local secondAt = 0
	function P.step(now: number, dt: number)
		local second = now >= secondAt
		if second then
			secondAt = now + 1
		end
		stepRace(now)
		stepGusts(now)
		stepJobs(now)
		for _, pack in P.packs do
			stepPack(pack, now, dt, second)
		end
		stepCaravan(now, dt)
	end
	-- nobody is there any more: nothing of it stays
	function P.idle(now: number)
		for _, pack in P.packs do
			if pack.state ~= "calm" or #pack.list > 0 then
				pack.left, pack.tries = nil, 0
				rest(pack, 5, now)
			end
		end
		if P.caravan then
			local c = P.caravan
			P.caravan = nil
			for _, m in c.foes do
				pcall(Npcs.removeMonster, m)
			end
			for _, w in c.list do
				w.model:Destroy()
			end
		end
		for k, b in P.bags do
			b:Destroy()
			P.bags[k] = nil
		end
	end
	return P
end

return Play
