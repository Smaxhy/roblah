--[[
	THE PEOPLE WHO COME INTO A GATE WITH YOU: how they keep up, where they stand, what they do while you
	stand still (server; HunterLive/Allies asks, about four times a second for each of them).

	Before this they walked at 20, in a straight line, at a Hunter who runs at 35. The first corner held
	them: more than 45 studs off for nine tenths of a Gate, and not there for its boss (tests/npc_audit).

	  KEEPING UP   whoever leads leaves a trail, a crumb every four studs. Somebody who can see them goes
	               to a place of their own beside them (PLACE: the Tanker a step ahead, the ones who shoot
	               behind). Somebody who can't goes along the trail, so through the same doors and round
	               the same corners, at the lead's own pace and a bit more. Over sixty studs behind for
	               six seconds: they come out of the last corner behind you, never where anybody sees it.
	  IN A FIGHT   the Tanker goes for the biggest one, takes it, and walks round it so that its back is
	               to you. A Fighter stands to one side of it, never on yours. An Assassin goes round to
	               its back, cuts three times and is gone for a moment. A Ranger and a Mage pick a place
	               with a clear line that isn't in yours, and another one every few seconds. A Healer
	               keeps behind you, and close when you are hurt. Nobody stands still for long.
	  A PACK       (server/HunterLive/PackMind) one that hangs back is theirs: the quick ones and those who
	               shoot go for it. The leader, and whoever only plays dead, they leave to you. Whoever
	               blows for help is anybody's.
	  MARKED       out of marked ground with a roll: about four times out of five in all (DODGE; the
	               steps of a fight do the rest). A Tanker who doesn't get out plants the shield.
	  STANDING     you stop, and they do: a blade wiped and put away, a look round, a drink, two of
	               them talking, somebody sitting down when it takes a while. The model's Doing says
	               what (client/NpcPoses draws it).
	  THE WAY ON   nothing left to fight and you are still there a minute later: one of them goes a few
	               steps toward the way on and points.

		Mind.install(C) -> M        C = { Npcs, D, provoked, sheathe?(model, on), say?(st, r, when, now) }
		M.arms(r, out, now)         the weapon in hand, or on the back while nothing happens
		M.of(r, now) -> st?         its Gate: the lead, the trail, what is near (nil in the street)
		M.follow / M.rest / M.evade / M.stand / M.tooFar / M.face / M.go / M.pose
		M.near(r, pos, radius) -> { m }     what it may fight round there, off one list a turn
		M.pack(st, class, m, now) -> studs  one of a hall's pack: whose it is
	st = { inst, who, root, hum, at, dir, speed, still, pts, off }
	tests/npc_audit (the numbers), tests/npc_sense_check (their limits).
]]
local Mind = {
	CRUMB = 4, -- studs between two crumbs
	KEPT = 200, -- how many are kept
	LOST = 60,
	LOST_FOR = 6, -- this far behind for this long: out of the last corner behind you
	LEASH = 46, -- in a fight: further than this from the lead, and they come back first
	STILL = 0.6, -- the lead stands this long: they settle down
	SIT = 9, -- and this long: somebody sits
	DODGE = { tanker = 0.5, fighter = 0.68, healer = 0.68, mage = 0.6, ranger = 0.72, assassin = 0.8 }, -- how often a mark is seen in time
	WAY_ON = 50, -- seconds with nothing to do before somebody shows the way
}
local V3 = Vector3.new
local LOW = V3(0, 1.1, 0) -- (a ray at the height of a knee: what stops a leg)

-- where each walks: { to the side, ahead } of whoever leads
Mind.PLACE = {
	tanker = { 5.5, 3 }, fighter = { -5.5, 1 }, assassin = { 8.5, -2 },
	ranger = { -4, -7 }, mage = { 4, -8 }, healer = { 0.5, -5 },
}
-- how fast each is on its feet in a fight
Mind.PACE = { tanker = 22, fighter = 24, assassin = 29, ranger = 24, mage = 21, healer = 24 }
-- how far off the ones who shoot like to stand
Mind.BAND = { ranger = 29, mage = 23, healer = 24 }
-- how much nearer one of a pack counts that waits for its turn (studs): whoever is quick, or shoots, takes it
Mind.BACK = { assassin = 16, ranger = 18, mage = 9, fighter = 7, healer = 6, tanker = 0 }
-- what they do while nothing happens: { seconds from, to }
Mind.ACTS = {
	look = { 2.6, 4.4 }, drink = { 3, 3 }, wipe = { 3.4, 3.4 }, stretch = { 2.6, 2.6 }, kneel = { 3.4, 4.6 },
	talk = { 5.4, 8 }, sit = { 12, 30 }, lean = { 6, 10 }, check = { 3.2, 3.2 }, warm = { 4, 6 }, cheer = { 2.4, 3 },
}

local function flat(v: Vector3): Vector3
	return V3(v.X, 0, v.Z)
end
local function unit(v: Vector3, other: Vector3?): Vector3
	local f = V3(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else (other or V3(0, 0, -1))
end
local function turned(v: Vector3, a: number): Vector3
	local c, s = math.cos(a), math.sin(a)
	return V3(v.X * c - v.Z * s, 0, v.X * s + v.Z * c)
end
-- the turn from one way to another
local function between(a: Vector3, b: Vector3): number
	return math.atan2(a.X * b.Z - a.Z * b.X, a:Dot(b))
end
Mind.flat, Mind.unit, Mind.turned, Mind.between = flat, unit, turned, between

function Mind.install(C: any): any
	local Npcs = C.Npcs
	local M: any = { gates = setmetatable({}, { __mode = "k" }) }
	local gates = M.gates
	local MonsterAI = Npcs.MonsterAI

	local function see(a: Vector3, b: Vector3): boolean
		return Npcs.nav.visible(a - LOW, b - LOW)
	end
	M.see = see
	-- is there a floor there, about level with this one
	local under = RaycastParams.new()
	under.FilterType = Enum.RaycastFilterType.Exclude
	under.IgnoreWater = true
	local function floorAt(p: Vector3): boolean
		return workspace:Raycast(p + V3(0, 1, 0), V3(0, -9, 0), under) ~= nil
	end
	local function rootOf(r: any): BasePart?
		return r.model and r.model.PrimaryPart
	end
	local function up(r: any): boolean
		return r.model ~= nil and r.model.Parent ~= nil and r.hum.Health > 0 and not r.knocked
	end

	-- ── what there is to fight, once a turn for everybody ──
	local lists: { [any]: any } = {}
	local listAt = -1
	local function roster(dungeon: any): { any }
		local now = os.clock()
		if now - listAt > 0.1 then
			listAt, lists = now, {}
		end
		local key = dungeon or "street"
		local list = lists[key]
		if not list then
			list = {}
			lists[key] = list
			for _, m in Npcs.monsters do
				local mr = m.model and m.model.PrimaryPart
				if mr and m.hum.Health > 0 and not m.watcher and not m.rival and not m.leaveBe and (dungeon == nil or m.dungeon == dungeon) then
					table.insert(list, { m = m, p = mr.Position })
				end
			end
		end
		return list
	end
	function M.near(r: any, pos: Vector3, radius: number): { any }
		local out = {}
		for _, q in roster(r.dungeon) do
			-- (what sleeps is left to sleep until somebody wakes it: MonsterWake)
			if q.m.hum.Health > 0 and not q.m.unaware and (q.p - pos).Magnitude <= radius + (q.m.def.size or 1) * 2 then
				table.insert(out, q.m)
			end
		end
		return out
	end
	local function crowdAt(r: any, pos: Vector3, radius: number): number
		local n = 0
		for _, q in roster(r.dungeon) do
			if q.m.hum.Health > 0 and flat(q.p - pos).Magnitude < radius then
				n += 1
			end
		end
		return n
	end

	-- ── the one who leads, and the trail they leave ──
	local function lead(inst: any): (any, any, any)
		local who = inst.leadNow or inst.host
		local ch = who and who.Character
		return who, ch and ch:FindFirstChild("HumanoidRootPart"), ch and ch:FindFirstChildOfClass("Humanoid")
	end
	local function track(st: any, now: number)
		local who, root, hum = lead(st.inst)
		local dt = now - st.t
		st.t = now
		if not root then
			st.at = nil
			return
		end
		local p = root.CFrame.Position
		local was = st.at
		local other = st.who ~= who
		st.who, st.root, st.hum, st.at = who, root, hum, p
		local d = if was then p - was else V3(0, 0, 0)
		if not was or other or flat(d).Magnitude > math.max(30, 80 * dt) or math.abs(d.Y) > 24 then
			-- (carried off: a lift, a door that leads elsewhere, put back on firm ground)
			st.off += #st.pts
			st.pts, st.speed, st.still = { p }, 0, now
			st.jumpAt = if was then now else st.jumpAt
			return
		end
		local v = flat(d).Magnitude / math.max(dt, 0.05)
		st.speed += (v - st.speed) * 0.6
		if v > 3 then
			st.dir = unit(st.dir * 0.4 + flat(d).Unit * 0.6, st.dir)
			st.still = nil
		else
			st.still = st.still or now
		end
		if (p - st.pts[#st.pts]).Magnitude >= Mind.CRUMB then
			table.insert(st.pts, p)
			if #st.pts > Mind.KEPT + 40 then
				local keep = table.move(st.pts, 41, #st.pts, 1, {})
				st.pts = keep
				st.off += 40
			end
		end
	end
	function M.of(r: any, now: number): any
		if not r.dungeon then
			return nil
		end
		local Dg = C.D and C.D()
		local inst = Dg and Dg.instances and Dg.instances[r.dungeon]
		if not inst then
			return nil
		end
		if not M.heard and Dg.noteCast then
			-- (your ultimate goes off: theirs wait for it, and come right after)
			M.heard = true
			local real = Dg.noteCast
			Dg.noteCast = function(player: any, ab: any, ...)
				if ab and ab.slot == "G" then
					for _, g in gates do
						if g.who == player then
							g.leadUlt = os.clock()
						end
					end
				end
				return real(player, ab, ...)
			end
		end
		local st = gates[inst]
		if not st then
			st = { inst = inst, pts = {}, off = 0, speed = 0, dir = V3(0, 0, -1), t = now - 0.25, since = now, busyAt = now }
			gates[inst] = st
			if inst.layout and inst.layout.entry then
				st.dir = unit(inst.layout.entry.LookVector)
			end
		end
		if now - st.t > 0.1 then
			track(st, now)
			under.FilterDescendantsInstances = { r.model.Parent }
			st.n = 0
			for _, o in inst.allies or {} do
				st.n += if up(o) then 1 else 0
			end
			if C.turn then
				pcall(C.turn, st, now)
			end
		end
		return if st.at then st else nil
	end

	-- ── going somewhere ──
	function M.go(r: any, to: Vector3, speed: number?, now: number)
		if speed then
			speed *= r.quick or 1
			if math.abs((r.pace or 0) - speed) > 0.7 then
				r.pace = speed
				r.hum.WalkSpeed = speed
			end
		end
		r.hum:MoveTo(to)
		r.goal, r.goalAt = to, now
		if r.doing then
			M.stop(r)
		end
	end
	-- turn to something: half a step that way (a body turns as it walks)
	function M.face(r: any, pos: Vector3, at: Vector3, now: number): boolean
		local root = rootOf(r)
		local way = flat(at - pos)
		if not root or way.Magnitude < 1 or unit(root.CFrame.LookVector):Dot(way.Unit) > 0.86 then
			return false
		end
		r.hum.WalkSpeed, r.pace = 9, 9
		r.hum:MoveTo(pos + way.Unit * 1.5)
		r.goal = nil
		return true
	end
	function M.pose(r: any, id: string)
		if r.model then
			r.model:SetAttribute("ActionPose", id)
			r.model:SetAttribute("ActionAt", workspace:GetServerTimeNow())
		end
	end
	-- the weapon away while it's quiet, and out again when it isn't (WeaponModels.sheathe: on the back,
	-- at the hip): free hands are what they drink, talk and warm themselves with
	function M.arms(r: any, out: boolean, now: number)
		if (r.armsOut ~= false) == out or now < (r.armsAt or 0) or not C.sheathe then
			return
		end
		r.armsOut, r.armsAt = out, now + 0.7
		M.pose(r, if out then "draw" else "stow")
		task.delay(if out then 0.12 else 0.3, function()
			if r.model and r.model.Parent then
				pcall(C.sheathe, r.model, not out)
			end
		end)
	end
	-- what they have their eyes on (their head turns to it: client/NpcPoses)
	function M.eyes(r: any, at: Vector3?)
		local was = r.eyesOn
		if at == nil and was == nil or (at and was and (at - was).Magnitude < 2.5) then
			return
		end
		r.eyesOn = at
		r.model:SetAttribute("LookAt", at)
	end
	-- how far it came since its last turn, against how far it meant to
	function M.feel(r: any, pos: Vector3, now: number)
		local was, at = r.wasAt, r.wasT
		r.wasAt, r.wasT = pos, now
		if not was or not r.goal or now - at > 1 or now - at < 0.02 then
			return
		end
		local want = math.min(flat(r.goal - was).Magnitude, (r.pace or 16) * (now - at))
		if want > 1.2 and flat(pos - was).Magnitude < want * 0.3 then
			r.held = (r.held or 0) + now - at
		else
			r.held = math.max(0, (r.held or 0) - (now - at) * 2)
			if (r.held or 0) == 0 then
				r.helds = 0
			end
		end
	end
	-- a way worked out, when nothing it knows is in sight (one or two at a time, for all of them)
	local Paths = game:GetService("PathfindingService")
	local working = 0
	local function wayTo(r: any, pos: Vector3, goal: Vector3, now: number): Vector3?
		local w = r.way
		if w and now < w.untilT and flat(w.goal - goal).Magnitude < 26 then
			while w.points[w.i] and flat(w.points[w.i].Position - pos).Magnitude < 3 do
				w.i += 1
			end
			local wp = w.points[w.i]
			if wp then
				if wp.Action == Enum.PathWaypointAction.Jump then
					r.hum.Jump = true
				end
				return wp.Position
			end
			r.way = nil
		end
		if working < 2 and now >= (r.wayAt or 0) then
			r.wayAt = now + 1.5
			working += 1
			task.spawn(function()
				local ok, points = pcall(function()
					local path = Paths:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 })
					path:ComputeAsync(pos, goal)
					return if path.Status == Enum.PathStatus.Success then path:GetWaypoints() else nil
				end)
				working -= 1
				if ok and points and #points >= 2 then
					r.way = { points = points, i = 2, goal = goal, untilT = os.clock() + 7 }
				end
			end)
		end
		return nil
	end

	-- held up by something: a step to the side that is open and leads there best. Held up at the same spot again, it is
	-- wider than that step: further along the same side, then the other way, and a way round it is worked out meanwhile.
	-- (it was six steps left, back, six steps right, for as long as it stood there, and you were two halls on)
	local SIDES = { 0.9, -0.9, 1.6, -1.6, 2.4, -2.4 }
	local function round(r: any, pos: Vector3, to: Vector3, now: number): Vector3
		local barred = false
		if now < (r.roundUntil or 0) and (r.held or 0) > 0.55 then
			-- (held up on that way too: something stands in it. A step to the side first, and a new way from there)
			barred = true
			r.roundUntil, r.rounded, r.way, r.wayAt = 0, nil, nil, 0
		elseif now < (r.roundUntil or 0) then
			local wp = wayTo(r, pos, r.roundTo, now)
			if wp then
				return wp
			elseif r.rounded then
				r.roundUntil, r.rounded = 0, nil -- (walked to its end)
			end
			r.rounded = r.way ~= nil or nil
		end
		if now < (r.detourUntil or 0) then
			return r.detour
		end
		if (r.held or 0) > 0.55 then
			r.held = 0
			r.helds = (r.helds or 0) + 1
			if r.snagAt and now - r.snagT < 5 and flat(pos - r.snagAt).Magnitude < 12 then
				r.snags += 1
			else
				r.snags, r.snagAt = 1, pos
			end
			r.snagT = now
			if r.snags >= 2 and not barred then
				r.roundTo, r.roundUntil, r.way, r.wayAt = to, now + 7, nil, 0
				wayTo(r, pos, to, now)
			end
			local want = unit(to - pos)
			local long = 6.5 * math.min(3, math.ceil(r.snags / 2) + (if r.snags > 1 then 1 else 0))
			local other = r.snags % 4 == 3 or r.snags % 4 == 0
			for i = 1, #SIDES do
				local d = turned(want, SIDES[if other then (if i % 2 == 0 then i - 1 else i + 1) else i])
				if see(pos, pos + d * (long + 0.5)) then
					r.detour, r.detourUntil = pos + d * long, now + 0.55 * long / 6.5
					return r.detour
				end
			end
		end
		return to
	end

	-- TO A PLACE OUT IN THE OPEN (an island's ground, a street): round what stands in the way, over a ledge with a jump,
	-- and still once they are there. (it was straight at it, every turn: they ran against a rock for as long as the place
	-- lay behind it, and trod on the spot when they had arrived.) -> are they there
	function M.walk(r: any, to: Vector3, now: number): boolean
		local root = rootOf(r)
		if not root then
			return true
		end
		local pos = root.Position
		local far = flat(to - pos).Magnitude
		if far < (if r.there then 5 else 2.6) then
			if not r.there then
				r.there, r.goal, r.held, r.walkAt = true, nil, 0, nil
				r.hum:MoveTo(pos)
			end
			return true
		end
		r.there = nil
		-- (no nearer for a while: first a leap onto what is in front of them; and where nobody looks, they are simply there)
		if not r.walkAt or not r.walkTo or flat(r.walkTo - to).Magnitude > 4 or far < r.walkFar - 2 then
			r.walkAt, r.walkTo, r.walkFar, r.leapAt = now, to, far, nil
		end
		local late = now - r.walkAt
		if late > 1.6 and now > (r.leapAt or 0) and not see(pos, pos + unit(to - pos) * 4) then
			r.leapAt = now + 2.2
			local up = math.sqrt(2 * workspace.Gravity * 9)
			root.AssemblyLinearVelocity = unit(to - pos) * 15 + V3(0, up, 0)
			return false
		elseif late > 12 then
			local seen = false
			for _, p in game:GetService("Players"):GetPlayers() do
				local c = p.Character and p.Character.PrimaryPart
				seen = seen or c ~= nil and (c.Position - pos).Magnitude < 90
			end
			local hit = workspace:Raycast(to + V3(0, 6, 0), V3(0, -30, 0), under)
			if not seen and hit then
				r.walkAt = nil
				r.model:PivotTo(CFrame.new(hit.Position + V3(0, 3.1, 0)) * r.model:GetPivot().Rotation)
				return true
			end
		end
		M.go(r, round(r, pos, to, now), nil, now)
		return false
	end

	-- ── keeping up ──
	local function placeFor(st: any, r: any): any
		if r.place then
			return r.place
		end
		local p = table.clone(Mind.PLACE[r.class or "fighter"] or Mind.PLACE.fighter)
		for _ = 1, 3 do
			local taken = false
			for _, o in st.inst.allies or {} do
				if o ~= r and o.place and math.abs(o.place[1] - p[1]) < 3 and math.abs(o.place[2] - p[2]) < 3 then
					taken = true
				end
			end
			if not taken then
				break
			end
			if p[1] > 0 then
				p[1] = -p[1]
			else
				p[1], p[2] = -p[1] + 1, p[2] - 4
			end
		end
		r.place = p
		return p
	end
	local function placeOf(st: any, r: any): Vector3
		local p = placeFor(st, r)
		local right = V3(-st.dir.Z, 0, st.dir.X)
		local at = st.at + right * p[1] + st.dir * p[2]
		if see(st.at, at) then
			return at
		end
		-- (a wall there: closer in, else behind them on their own trail)
		at = st.at + right * p[1] * 0.45 + st.dir * math.min(p[2], -3)
		if see(st.at, at) then
			return at
		end
		return st.pts[math.max(1, #st.pts - (if p[2] < -4 then 2 else 1))]
	end
	local TRY = { 9, 5, 2, 1 }
	local function trail(st: any, r: any, pos: Vector3, now: number): (Vector3, number)
		local pts = st.pts
		local n = #pts
		local i = (r.crumb or 0) - st.off
		if i < 1 or i > n or (r.helds or 0) >= 2 then
			-- the nearest it can walk to
			r.helds = 0
			local best, bd = nil, math.huge
			local near, nd = 1, math.huge
			local tries = 0
			for k = n, 1, -1 do
				local d = (pts[k] - pos).Magnitude
				if d < nd then
					near, nd = k, d
				end
				if d < bd and d < 40 and tries < 8 then
					tries += 1
					if see(pos, pts[k]) then
						best, bd = k, d
					end
				end
			end
			i = best or near
			r.blind = best == nil
		end
		if r.blind then
			-- (none of it in sight from here: round by a way worked out, till some of it is)
			local wp = wayTo(r, pos, pts[math.max(1, n - 1)], now)
			local any = nil
			for k = n, math.max(1, n - 24), -4 do
				if (pts[k] - pos).Magnitude < 46 and see(pos, pts[k]) then
					any = k
					break
				end
			end
			if any then
				i, r.blind, r.way = any, nil, nil
			elseif wp then
				return wp, flat(st.at - pos).Magnitude
			end
		end
		for _, a in TRY do
			local k = math.min(n, i + a)
			if k > i and math.abs(pts[k].Y - pos.Y) < 7 and (pts[k] - pos).Magnitude < 48 and see(pos, pts[k]) then
				i = k
				break
			end
		end
		if i < n and flat(pts[i] - pos).Magnitude < 2.6 then
			i += 1
		end
		r.crumb = i + st.off
		return pts[i], (n - i) * Mind.CRUMB + flat(pts[i] - pos).Magnitude
	end
	-- nobody in here can see that spot: not from where they stand, nor over their shoulder
	local function unseen(st: any, p: Vector3): boolean
		for player in st.inst.players or {} do
			local ch = player.Parent and player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if root then
				local eye = root.CFrame.Position + V3(0, 1.6, 0)
				local back = eye - unit(root.CFrame.LookVector) * 9 + V3(0, 4, 0)
				local top = p + V3(0, 1.5, 0)
				if Npcs.nav.visible(eye, top) or (Npcs.nav.visible(eye, back) and Npcs.nav.visible(back, top)) then
					return false
				end
			end
		end
		return true
	end
	local function behindAll(st: any, p: Vector3): boolean
		for player in st.inst.players or {} do
			local ch = player.Parent and player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if root and unit(root.CFrame.LookVector):Dot(unit(p - root.CFrame.Position)) > -0.35 then
				return false
			end
		end
		return true
	end
	local function roomFor(st: any, r: any, p: Vector3): boolean
		for _, o in st.inst.allies or {} do
			local orr = o ~= r and up(o) and rootOf(o)
			if orr and (orr.Position - p).Magnitude < 3.2 then
				return false
			end
		end
		return true
	end
	local function putDown(st: any, r: any, p: Vector3, crumb: number?)
		local root = rootOf(r)
		pcall(function()
			r.model:PivotTo(CFrame.lookAt(p + V3(0, 0.2, 0), V3(st.at.X, p.Y + 0.2, st.at.Z) + V3(0.01, 0, 0)))
			if root then
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end)
		r.sneaks = (r.sneaks or 0) + 1
		r.lostAt, r.held, r.helds, r.wasAt, r.detourUntil = nil, 0, 0, nil, 0
		r.snagAt, r.roundUntil, r.rounded, r.way = nil, 0, nil, nil
		r.crumb = if crumb then crumb + st.off else nil
	end
	local function sneak(st: any, r: any, now: number): boolean
		local pts = st.pts
		local n = #pts
		local waited = now - r.lostAt
		-- (carried off without them: they came the same way, a moment later)
		if st.jumpAt and now - st.jumpAt < 14 and now - st.jumpAt > 0.8 and n < 24 then
			local p = placeOf(st, r)
			if roomFor(st, r, p) then
				putDown(st, r, p, n)
				return true
			end
		end
		if waited < Mind.LOST_FOR then
			return false
		end
		for k = n - 4, math.max(1, n - 20), -1 do
			if (pts[k] - st.at).Magnitude > 14 and roomFor(st, r, pts[k]) and unseen(st, pts[k]) then
				putDown(st, r, pts[k], k)
				return true
			end
		end
		if waited > Mind.LOST_FOR + 3 then
			for k = n - 3, math.max(1, n - 30), -1 do
				if (pts[k] - st.at).Magnitude > (if waited > Mind.LOST_FOR + 7 then 11 else 22) and roomFor(st, r, pts[k]) and behindAll(st, pts[k]) then
					putDown(st, r, pts[k], k)
					return true
				end
			end
		end
		return false
	end
	function M.tooFar(st: any, _r: any, pos: Vector3, _now: number): boolean
		return flat(st.at - pos).Magnitude > Mind.LEASH or math.abs(st.at.Y - pos.Y) > 16
	end
	-- after whoever leads. -> true: on its way (false: there already)
	function M.follow(st: any, r: any, pos: Vector3, now: number): boolean
		local Dg = C.D and C.D()
		local hatch = Dg and Dg.hatchFor and Dg.hatchFor(st.inst, pos, st.at)
		if hatch then
			M.go(r, hatch, 28, now)
			return true
		end
		local gap = (st.at - pos).Magnitude
		if gap > Mind.LOST or (st.jumpAt and now - st.jumpAt < 14 and gap > 34 and #st.pts < 24) then
			r.lostAt = r.lostAt or now
			if now >= (r.sneakAt or 0) then
				r.sneakAt = now + 0.7
				if sneak(st, r, now) then
					return true
				end
			end
		elseif gap < 44 then
			r.lostAt = nil
		end
		local to, left
		local sees = gap < 46 and math.abs(st.at.Y - pos.Y) < 8 and see(pos, st.at)
		if sees then
			r.crumb = st.off + #st.pts
			-- (somebody walks at you: out of their way)
			local rel = flat(pos - st.at)
			local ahead = rel:Dot(st.dir)
			if st.speed > 5 and ahead > 0 and ahead < 9 and (rel - st.dir * ahead).Magnitude < 3.2 then
				local side = V3(-st.dir.Z, 0, st.dir.X)
				side = if rel:Dot(side) >= 0 then side else -side
				M.go(r, pos + (if see(pos, pos + side * 5) then side else -side) * 5 + st.dir * 2, math.max(16, st.speed), now)
				return true
			end
			-- (settled, and the lead only takes a step or two: they stay as they are)
			if r.rest and gap < 16 and flat(r.rest.lead - st.at).Magnitude < 10 then
				return false
			end
			if st.still and now - st.still > Mind.STILL and gap < 14 then
				return false
			end
			to = placeOf(st, r)
			left = flat(to - pos).Magnitude
			if st.speed > 4 then
				to += st.dir * st.speed * 0.3
			end
		else
			to, left = trail(st, r, pos, now)
		end
		if sees and st.speed < 3 and left < 2 then
			return false
		end
		local pace
		if st.speed < 3 then
			pace = if left > 26 then 32 elseif left > 9 then 21 else 11
		else
			pace = math.clamp(st.speed + (left - 5) * 0.9, 9, math.max(st.speed + 16, 34))
		end
		-- (you went up on a ledge: up after you with a jump. They ran against its side until you were out of sight)
		local rise = to.Y - pos.Y
		if rise > 2.5 and rise < 8.5 and flat(to - pos).Magnitude < 9 and (r.held or 0) > 0.15 and (r.held or 0) < 1.3 then
			r.hum.JumpPower = math.max(r.hum.JumpPower, 64)
			r.hum.Jump = true
			pace = math.max(pace, 24)
		else
			to = round(r, pos, to, now)
		end
		-- (a gap in the floor on the way: over it, as you went)
		local ahead = pos + unit(to - pos) * math.min(5, flat(to - pos).Magnitude)
		if left > 4 and not floorAt(ahead) then
			r.hum.Jump = true
			pace = math.max(pace, 26)
		end
		M.go(r, to, math.min(pace, 60), now)
		return true
	end

	-- ── a healer, when the fight is over: beside whoever is worst off, hands out, till they're well again ──
	function M.tend(st: any, r: any, pos: Vector3, at: Vector3, self_: boolean, now: number): boolean
		if not st.still then
			return false
		end
		r.rest = nil
		if not self_ and flat(at - pos).Magnitude > 7 then
			M.go(r, at + unit(pos - at) * 4.5, 18, now)
			return true
		end
		if not self_ and M.face(r, pos, at, now) then
			return true
		end
		if r.doing ~= "mend" then
			M.stop(r)
			r.hum:MoveTo(pos)
			r.doing = "mend"
			r.model:SetAttribute("DoingAt", workspace:GetServerTimeNow())
			r.model:SetAttribute("Doing", "mend")
		end
		r.doingUntil = now + 1
		return true
	end

	-- ── standing about ──
	function M.stop(r: any)
		if r.doing then
			r.doing, r.doingUntil = nil, 0
			r.model:SetAttribute("Doing", nil)
			if r.with then
				r.with = nil
			end
		end
	end
	local function doing(r: any, id: string, now: number, rnd: number)
		local t = Mind.ACTS[id]
		r.doing = id
		r.doingUntil = now + t[1] + (t[2] - t[1]) * rnd
		r.did = r.did or {}
		r.did[id] = now
		r.model:SetAttribute("DoingAt", workspace:GetServerTimeNow())
		r.model:SetAttribute("Doing", id)
	end
	-- what each likes to do with a quiet minute
	local LIKES = {
		tanker = { "stretch", "look", "drink", "wipe", "lean", "look" },
		fighter = { "wipe", "drink", "stretch", "look", "kneel", "wipe" },
		assassin = { "kneel", "look", "wipe", "look", "lean", "kneel" },
		ranger = { "look", "kneel", "look", "drink", "check", "look" },
		mage = { "warm", "look", "drink", "lean", "warm", "kneel" },
		healer = { "check", "drink", "look", "kneel", "warm", "look" },
	}
	local BLADED = { tanker = true, fighter = true, assassin = true }
	local GLAD = { brave = "cheer", cheerful = "cheer", careful = "sit", proud = "lean", dry = "stretch", quiet = "drink" }
	local rnd = math.random
	function M.rest(st: any, r: any, pos: Vector3, now: number, busy: boolean?)
		-- a spot of its own near them, not in a doorway, and not in somebody's face
		if not r.rest or flat(r.rest.lead - st.at).Magnitude > 9 then
			local room = st.inst.rooms and st.inst.rooms[st.inst.at]
			local L = room and room.layout
			local best, bs = pos, -math.huge
			local base = unit(pos - st.at)
			for k = 0, 4 do
				local a = (k - 2) * 0.5 + (rnd() - 0.5) * 0.4
				local c = st.at + turned(base, a) * (6.5 + rnd() * 4.5)
				local s = -flat(c - pos).Magnitude * 0.6
				for _, o in st.inst.allies or {} do
					local orr = o ~= r and up(o) and rootOf(o)
					local op = if o ~= r and o.rest then o.rest.at elseif orr then orr.Position else nil
					if op then
						local d = flat(op - c).Magnitude
						s -= if d < 5 then (5 - d) * 6 else 0
					end
				end
				for _, door in { L and L.near, L and L.exitCF and L.exitCF.Position } do
					if door and flat(door - c).Magnitude < 8 then
						s -= 25
					end
				end
				if s > bs and see(st.at, c) and see(pos, c) then
					best, bs = c, s
				end
			end
			r.rest = { at = best, lead = st.at, since = now, acts = 0 }
			M.stop(r)
			r.nextAct = now + rnd() * 0.5
		end
		if flat(r.rest.at - pos).Magnitude > 2 and now - r.rest.since < 5 then
			M.go(r, r.rest.at, 10.5, now)
			return
		end
		if r.doing and now < r.doingUntil then
			-- (two who talk look at each other)
			local w = r.with
			if w and up(w) and rootOf(w) then
				M.face(r, pos, (rootOf(w) :: BasePart).Position, now)
			end
			return
		end
		if r.doing then
			M.stop(r)
			r.nextAct = now + 0.3 + rnd() * 0.9
		end
		if now < (r.nextAct or 0) then
			return
		end
		-- (a blade is wiped before it goes away; then their hands are free)
		if not busy and r.armsOut ~= false then
			if r.used and BLADED[r.class or "fighter"] then
				r.used = nil
				doing(r, "wipe", now, 0)
				r.doingUntil = now + 2.3
			else
				M.arms(r, false, now)
				r.nextAct = now + 0.8 + rnd() * 0.5
			end
			return
		end
		r.rest.acts += 1
		-- it is over, and they all stand
		if st.inst.done and not r.cheered then
			r.cheered = true
			doing(r, GLAD[r.temper or "quiet"] or "stretch", now, 0.5)
			return
		end
		if busy then
			-- (something in here is still alive: eyes open)
			M.face(r, pos, pos + turned(unit(pos - st.at), (rnd() - 0.5) * 2.4) * 10, now)
			doing(r, "look", now, rnd())
			return
		end
		local quiet = now - (st.still or now)
		-- two near each other: they talk
		if rnd() < 0.35 then
			for _, o in st.inst.allies or {} do
				local orr = o ~= r and up(o) and rootOf(o)
				if orr and o.rest and o.doing ~= "sit" and not o.with and o.armsOut == false and flat(orr.Position - pos).Magnitude < 13 and now - ((r.did or {}).talk or -99) > 14 then
					doing(r, "talk", now, rnd())
					doing(o, "talk", now, 0.5)
					r.with, o.with = o, r
					r.model:SetAttribute("DoingK", 1)
					o.model:SetAttribute("DoingK", 2)
					if C.say then
						C.say(st, r, "still", now)
					end
					return
				end
			end
		end
		if quiet > Mind.SIT and rnd() < 0.45 and r.class ~= "tanker" then
			doing(r, "sit", now, rnd())
			return
		end
		-- (turned to something new, more often than not: away from the lead, or at the way on)
		local look = turned(unit(pos - st.at), (rnd() - 0.5) * 2.4)
		if rnd() < 0.7 then
			M.face(r, pos, pos + look * 10, now)
		end
		local list = LIKES[r.class or "fighter"] or LIKES.fighter
		local id = list[(r.rest.acts + (r.tick or 0)) % #list + 1]
		r.tick = (r.tick or 0) + rnd(0, 2)
		if (r.did or {})[id] and now - r.did[id] < 7 then
			id = "look"
		end
		doing(r, id, now, rnd())
	end
	-- nothing left in here, and a minute later they're still here: this way
	function M.wayOn(st: any, r: any, pos: Vector3, now: number): boolean
		local inst = st.inst
		local room = inst.rooms and inst.rooms[inst.at]
		if not room or inst.done or inst.forest or room.state == "active" then
			st.busyAt = now
			return false
		end
		if st.roomAt ~= inst.at or st.roomState ~= room.state then
			st.roomAt, st.roomState, st.busyAt = inst.at, room.state, now
			return false
		end
		if now - st.busyAt < Mind.WAY_ON then
			return false
		end
		local L = room.layout
		local to = if room.state == "wait" then L.near else L.exitCF and L.exitCF.Position
		if not to or flat(to - st.at).Magnitude < 22 then
			return false
		end
		if st.guide ~= r then
			for _, o in inst.allies or {} do
				if up(o) and (st.guide == nil or not up(st.guide) or (o.rank or 1) > (st.guide.rank or 1)) then
					st.guide = o
				end
			end
			if st.guide ~= r then
				return false
			end
		end
		local at = st.at + unit(to - st.at) * math.min(15, flat(to - st.at).Magnitude - 6)
		if not see(st.at, at) then
			at = st.at + unit(to - st.at) * 7
		end
		if flat(at - pos).Magnitude > 3 and see(pos, at) then
			M.go(r, at, 16, now)
		elseif now > (st.pointAt or 0) then
			st.pointAt = now + 9
			M.face(r, pos, to, now)
			M.pose(r, "point")
			if C.say then
				C.say(st, r, "way", now)
			end
		end
		return true
	end

	-- ── marked ground ──
	local WAYS = { 0, 0.75, -0.75, 1.4, -1.4, 2.2, -2.2 }
	function M.evade(r: any, pos: Vector3, now: number, dangerAt: (any, Vector3) -> Vector3?): boolean
		local away = dangerAt(r, pos)
		local d = r.dodge
		if d and d.to and now < d.untilT then
			return true -- (on its way out)
		end
		if not away then
			if d and now - d.at > 1 then
				r.dodge = nil
			end
			return false
		end
		if not d or now - d.at > 2.4 then
			d = { at = now, goes = rnd() < (Mind.DODGE[r.class or "fighter"] or 0.68) * (if r.temper == "careful" then 1.12 else 1) }
			r.dodge = d
			if not d.goes and r.class == "tanker" then
				-- (behind the shield, and what comes is worth half)
				r.guardMult, r.guardUntil = math.min(0.55, if (r.guardUntil or 0) > now then r.guardMult or 1 else 1), math.max(r.guardUntil or 0, now + 1.6)
				M.pose(r, "brace")
			end
		end
		if not d.goes then
			return false
		end
		local to = nil
		for _, a in WAYS do
			local c = pos + turned(away, a) * 15
			if see(pos, c) then
				if not dangerAt(r, c) then
					to = c
					break
				end
				to = to or c
			end
		end
		d.to, d.untilT = to or pos + away * 14, now + 0.42
		M.go(r, d.to, 38, now)
		if now - (r.rollAt or -9) > 1.5 then
			r.rollAt = now
			r.rolls = (r.rolls or 0) + 1
			M.pose(r, "roll")
		end
		return true
	end

	-- ── where to stand in a fight ──
	-- a step along the circle round something, toward the side `want` (never through its middle)
	local function circle(c: Vector3, pos: Vector3, want: Vector3, radius: number, most: number): Vector3
		local from = unit(pos - c, want)
		local a = math.clamp(between(from, want), -most, most)
		local to = c + turned(from, a) * radius
		return V3(to.X, pos.Y, to.Z)
	end
	-- whoever it is after now
	local function heldBy(m: any, now: number): any
		local pv = C.provoked and C.provoked[m]
		if pv and pv.untilT > now then
			return pv.player or pv.responder
		end
		return (m.mind and m.mind.target) or m.target or m.chasing
	end
	M.heldBy = heldBy
	-- (what the Tanker goes for: a boss, else the toughest near the lead)
	-- (but: the biggest after this one, of those who aren't right at you)
	function M.biggest(st: any, r: any, but: any?): any
		local best, bs = nil, 0
		for _, q in roster(r.dungeon) do
			local m = q.m
			local off = flat(q.p - st.at).Magnitude
			if m.hum.Health > 0 and not m.unaware and off < 44 and math.abs(q.p.Y - st.at.Y) < 14 and (but == nil or m ~= but and off > 11) then
				local s = m.hum.MaxHealth * (if m.boss then 100 elseif m.mid then 20 elseif m.elite then 4 else 1) * (if m == r.big then 1.3 else 1)
				if s > bs then
					best, bs = m, s
				end
			end
		end
		if but == nil then
			r.big = best
		end
		return best
	end
	-- one of a hall's pack: how much further off than it is this one counts, for one of your party
	function M.pack(st: any, class: string, m: any, now: number): number
		local g = m.formation
		if not st or not g or g.plain or not g.awake or m.boss then
			return 0
		elseif g.hornBy == m and now - (g.hornAt or now) > 0.6 then
			return if class == "tanker" or class == "healer" then 0 else -45
		elseif m.feignTill and now < m.feignTill then
			return 80 -- (yours to find out)
		elseif m.lead then
			return if class == "tanker" then 0 else 12 -- (they say which one it is: T.turn's "lead")
		elseif m.waitsNow then
			return -(Mind.BACK[class] or 0)
		end
		return 0
	end
	-- (is there a Tanker on their feet in here)
	function M.tank(st: any): boolean
		for _, o in (st and st.inst.allies) or {} do
			if o.class == "tanker" and up(o) then
				return true
			end
		end
		return false
	end
	local function inLine(from: Vector3, to: Vector3, p: Vector3, wide: number): boolean
		local way = flat(to - from)
		local len = way.Magnitude
		if len < 2 then
			return false
		end
		local rel = flat(p - from)
		local along = rel:Dot(way / len)
		return along > 1 and along < len and (rel - way / len * along).Magnitude < wide
	end
	-- a place to shoot from: a clear line, nobody in reach, not in your line, near enough to you
	local function perch(st: any, r: any, tp: Vector3, pos: Vector3, band: number): Vector3?
		local base = unit(pos - tp)
		local list = {}
		for i = 0, 7 do
			local c = tp + turned(base, i * math.pi / 4 + (rnd() - 0.5) * 0.5) * band * (0.85 + rnd() * 0.3)
			c = V3(c.X, pos.Y, c.Z)
			local go = flat(c - pos).Magnitude
			local s = -go * 0.45 - (if go < 4 then 8 else 0)
			for _, q in roster(r.dungeon) do
				if q.m.hum.Health > 0 then
					local d = flat(q.p - c).Magnitude
					if d < 14 then
						s -= (14 - d) * 2.2
					end
				end
			end
			if st then
				local g = flat(c - st.at).Magnitude
				s -= if g > 34 then (g - 34) * 1.6 elseif g < 5 then 12 else 0
				if inLine(st.at, tp, c, 4) then
					s -= 16
				end
				for _, o in st.inst.allies or {} do
					local orr = o ~= r and up(o) and rootOf(o)
					if orr and flat(orr.Position - c).Magnitude < 7 then
						s -= 9
					end
				end
			end
			table.insert(list, { c, s })
		end
		table.sort(list, function(a, b)
			return a[2] > b[2]
		end)
		local other = nil
		for i = 1, 5 do
			local c = list[i][1]
			if see(pos, c) and see(c, tp) and floorAt(c) then
				-- (and where the one who leads is in sight: nobody ends up in a corner of their own)
				if not st or see(c, st.at) then
					return c
				end
				other = other or c
			end
		end
		return other
	end
	-- round what stands in the hall (the same steering the monsters have)
	local function past(st: any, pos: Vector3, to: Vector3): Vector3
		local room = st and st.inst.rooms and st.inst.rooms[st.inst.at]
		local L = room and room.layout
		if L and (L.obstacles or L.ledge) and MonsterAI and MonsterAI.steer then
			return MonsterAI.steer({ obstacles = L.obstacles, ledge = L.ledge, pits = L.pits, def = { size = 0.7 } }, pos, to)
		end
		return to
	end
	M.past = past

	-- one turn of footwork. -> nothing; it never stands on one spot for more than two seconds
	function M.stand(st: any, r: any, class: string, m: any, tp: Vector3, pos: Vector3, reach: number, weak: any, now: number)
		local speed = Mind.PACE[class] or 22
		local size = m.def.size or 1
		local dist = flat(tp - pos).Magnitude
		local lead = if st then st.at else nil
		local toLead = if lead then unit(lead - tp) elseif weak and weak.root then unit(weak.root.Position - tp) else unit(pos - tp)
		r.side = r.side or (if (r.slot or rnd() - 0.5) >= 0 then 1 else -1)
		if now >= (r.swayAt or 0) then
			r.swayAt = now + 1.1 + rnd() * 1.1
			r.sway = (rnd() - 0.5) * 0.9
			r.swayed = true
		end
		local want, radius = nil, nil
		if class == "tanker" then
			-- between it and you first; once it is after them, round it, so its back is to you
			radius = math.max(3.2, reach * 0.62)
			want = if heldBy(m, now) == r then -toLead else toLead
			want = turned(want, r.sway * 0.7)
		elseif class == "assassin" then
			radius = math.max(2.8, reach * 0.55)
			local look = unit((m.model.PrimaryPart :: BasePart).CFrame.LookVector)
			if now < (r.fadeUntil or 0) then
				-- (three cuts and gone)
				local out = turned(unit(pos - tp), r.side * 0.7)
				local c = tp + out * (12 + size * 2)
				if see(pos, c) then
					M.go(r, c, 33, now)
					return
				end
				r.fadeUntil = 0
			end
			want = if heldBy(m, now) == r then turned(unit(pos - tp), r.side * 0.9) else turned(-look, r.sway * 0.5)
			if lead and want:Dot(toLead) > 0.86 and flat(lead - tp).Magnitude < 14 then
				want = turned(want, r.side * 0.8) -- (you stand there)
			end
		elseif class == "fighter" then
			radius = math.max(3, reach * 0.62)
			want = turned(toLead, r.side * 1.75 + r.sway * 0.6)
		end
		-- (standing with their back to it: half a step round)
		local root = rootOf(r)
		local turnedAway = root ~= nil and unit((root :: BasePart).CFrame.LookVector):Dot(unit(tp - pos)) < 0.2
		if want then
			local to
			if dist > radius + 9 then
				to = tp + unit(turned(unit(pos - tp), math.clamp(between(unit(pos - tp), want), -0.5, 0.5))) * radius
				to = V3(to.X, pos.Y, to.Z)
			else
				to = circle(tp, pos, want, radius, 1.15)
			end
			local off = flat(to - pos).Magnitude
			if off > 1.7 or r.swayed then
				r.swayed = false
				if off < 1.7 then
					to = pos + turned(unit(tp - pos), r.side * 1.4) * 2.2
				end
				to = round(r, pos, past(st, pos, to), now)
				M.go(r, to, if dist > 14 then speed + 6 else speed, now)
			elseif turnedAway then
				M.face(r, pos, tp, now)
			end
			return
		end
		-- the ones who shoot, and the healer
		local close = crowdAt(r, pos, 10.5) > 0
		if class == "healer" and lead then
			local hurtNow = st.hum and st.hum.Health < st.hum.MaxHealth * 0.5
			if now >= (r.perchAt or 0) or close or (hurtNow and not r.nursing) then
				r.perchAt = now + 2 + rnd() * 1.2
				r.nursing = hurtNow
				local off = if hurtNow then 5.5 else 11
				local best, bs = nil, -math.huge
				for k = 0, 6 do
					local c = lead + turned(toLead, (k - 3) * 0.75 + (rnd() - 0.5) * 0.4) * off
					c = V3(c.X, pos.Y, c.Z)
					local s = -flat(c - pos).Magnitude * 0.3 - math.abs(k - 3) * 2 - crowdAt(r, c, 12) * 14
					if s > bs and see(lead, c) then
						best, bs = c, s
					end
				end
				r.perch = best
			end
		elseif now >= (r.perchAt or 0) or (close and now >= (r.fleeAt or 0)) or not r.perch then
			r.perchAt = now + 2.6 + rnd() * 1.6
			r.fleeAt = now + 0.9
			r.perch = perch(st, r, tp, pos, Mind.BAND[class] or 24)
				or (if close then pos - unit(tp - pos) * 9 else nil)
				or (if dist > reach then tp + unit(pos - tp) * reach * 0.7 else nil)
		end
		local to = r.perch
		if to and flat(to - pos).Magnitude > 2 then
			to = round(r, pos, past(st, pos, to), now)
			M.go(r, to, if close then speed + 6 else speed, now)
		elseif r.swayed then
			-- (there: a step to one side and back, never a post)
			r.swayed = false
			r.side = -r.side
			local c = pos + turned(unit(tp - pos), r.side * 1.15) * 3.2
			if see(pos, c) then
				M.go(r, c, 13, now)
			end
		elseif turnedAway then
			M.face(r, pos, tp, now)
		end
	end
	return M
end

return Mind
