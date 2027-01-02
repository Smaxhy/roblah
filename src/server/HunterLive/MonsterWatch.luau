--[[
	NOBODY STANDS STILL (BitLeveling, server; HunterLive/Npcs asks it once a beat for every monster that is after
	somebody). The owner: "dungeon mobs also sometimes freeze". What made them stand is mended where it was
	(MonsterAI.hold, Pursuit, Npcs.stepMonsters, Dungeon.step); this is for whatever comes next. It looks at what a
	monster DOES, not at why: one that should be on its way to you and hasn't got a step nearer for a while is helped.

		Watch.look(m, pos, dist, now, tools)
		    pos, dist   whom it is after, and how far off
		    tools       keep(root): the server moves it again; clear(at): is there nothing in the way there?
		Watch.LEVELS    after how long: shaken loose (its pace, its state, what it was still "busy" with), sent round by a
		                path whether it sees you or not, and at last put down on a free spot of its own hall
		Watch.count     how often each had to happen (tests, and the Output in Studio: it should be seldom)

	It never touches one that is meant to stand: still being shown, asleep, a statue, held by you, a rule's own piece,
	one that lies in wait, or a boss whose place is fixed.
]]
local Watch = {}

Watch.LEVELS = { 2.5, 5, 10 } -- seconds on one spot
Watch.STEP = 3 -- studs: less than this in all that time is no way made (it may tread on the spot)
Watch.NEAR = 3 -- studs over its reach: it is there
Watch.IDLE = 9 -- seconds beside you without a single blow
Watch.ACT = 2 -- seconds after its move is over that it may still look as if it was at it
Watch.count = { loose = 0, path = 0, place = 0, act = 0, idle = 0 }

-- what a move puts on a body while it lasts (MonsterAI's `tele`, a leap, a burrow): left on it, a body keeps the pose
Watch.ACTS = { "Casting", "Charging", "Airborne", "Burrowed" }

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- is it meant to stand where it is?
function Watch.still(m: any, now: number): boolean
	return m.byHand or m.noTurn or m.asleep or m.leaveBe or m.watcher or m.disguised or m.twin or m.unaware == true
		or (m.inertUntil or 0) > now or (m.busyUntil or 0) > now or (m.airUntil or 0) > now
		or (m.lureUntil or 0) > now or (m.feignTill or 0) > now or (m.shakenUntil or 0) > now
		or m.def.speed == 0 or m.baseSpeed == 0
end

-- what was left on it by a move that never came to its end
function Watch.acts(m: any, now: number)
	if m.byHand or m.noTurn or m.asleep or m.twin or m.boss or m.mid or now < (m.busyUntil or 0) + Watch.ACT or now < (m.cool or 0) then
		m.actOn = nil
		return
	end
	local on = nil
	for _, a in Watch.ACTS do
		if m.model:GetAttribute(a) ~= nil then
			on = a
		end
	end
	if not on then
		m.actOn = nil
		return
	end
	m.actOn = m.actOn or now
	if now - m.actOn < Watch.ACT then
		return
	end
	m.actOn = nil
	Watch.count.act += 1
	for _, a in Watch.ACTS do
		m.model:SetAttribute(a, nil)
	end
	local under = m.model:FindFirstChild("Underground")
	if under then
		under:Destroy() -- (or nothing could ever hurt it again)
	end
	if m.baseHip and m.hum.HipHeight < m.baseHip then
		m.hum.HipHeight = m.baseHip
	end
end

local function loose(m: any, root: any, now: number, tools: any)
	Watch.count.loose += 1
	local hum = m.hum
	pcall(function()
		hum.PlatformStand, hum.Sit = false, false
	end)
	if m.dungeon and root.Anchored then
		root.Anchored = false
	end
	if tools.keep then
		tools.keep(root)
	end
	-- (its pace: what slows it now, or its own)
	tools.pace(m, now)
	if hum.WalkSpeed < 1 and not m.holds then
		hum.WalkSpeed = m.baseSpeed or m.def.speed
	end
	pcall(function()
		hum:ChangeState(Enum.HumanoidStateType.Running)
	end)
	m.lane, m.pursuit, m.shiftTo, m.regroupTo, m.hangs = nil, nil, nil, nil, nil
	m.probe, m.escapeUntil = nil, nil
end

-- a free spot of its own hall: nearer to whom it is after if it can be, but never on top of them
local function spot(m: any, root: any, pos: Vector3, tools: any): Vector3?
	local hall = m.leash
	local y = if m.home then m.home.Y else root.CFrame.Position.Y
	local here = root.CFrame.Position
	local best, bs = nil, math.huge
	local function try(p: Vector3)
		if hall and hall.size then
			local d = p - hall.center
			if math.abs(d.X) > hall.size.X / 2 - 5 or math.abs(d.Z) > hall.size.Y / 2 - 5 then
				return
			end
		end
		for _, o in m.obstacles or {} do
			if (Vector3.new(o.x - p.X, 0, o.z - p.Z)).Magnitude < (o.r or 2) + 2 + (m.def.size or 1) * 1.6 then
				return
			end
		end
		local off = flat(p - pos).Magnitude
		local s = math.abs(off - 22) + (if flat(p - here).Magnitude < 4 then 60 else 0)
		if off >= 12 and s < bs and (not tools.clear or tools.clear(p, pos)) then
			best, bs = p, s
		end
	end
	for k = 0, 11 do
		local a = k * math.pi / 6
		for _, r in { 16, 24 } do
			try(Vector3.new(pos.X + math.cos(a) * r, y, pos.Z + math.sin(a) * r))
		end
	end
	if m.home then
		try(Vector3.new(m.home.X, y, m.home.Z))
	end
	if not best and m.home and flat(m.home - here).Magnitude > 4 then
		best = Vector3.new(m.home.X, y, m.home.Z)
	end
	return best
end

function Watch.look(m: any, pos: Vector3?, dist: number, now: number, tools: any): string?
	local root = m.model and m.model.PrimaryPart
	if not root or m.hum.Health <= 0 or not (m.dungeon or m.formation) then
		return nil -- (a world boss, a rival of a trial: they have keepers of their own)
	end
	Watch.acts(m, now)
	local w = m.watched
	if not w then
		w = { at = root.CFrame.Position, t = now, level = 0, hitT = now }
		m.watched = w
	end
	local here = root.CFrame.Position
	if (m.cool or 0) ~= w.cool then
		w.cool, w.hitT = m.cool or 0, now -- (it struck, or shot)
	end
	if not pos or Watch.still(m, now) or flat(here - w.at).Magnitude > Watch.STEP or w.seen and now - w.seen > 1.5 then
		w.at, w.t, w.level, w.seen = here, now, 0, now
		if not pos or Watch.still(m, now) then
			w.hitT = now
		end
		return nil
	end
	w.seen = now
	local off = flat(pos - here).Magnitude
	local reach = (m.def.reach or 6) + Watch.NEAR
	if off <= reach or m.def.range and dist <= m.def.range and now - w.hitT < Watch.IDLE then
		-- it is there. It needn't walk, but it does strike
		w.t, w.level = now, 0
		if now - w.hitT > Watch.IDLE and dist <= reach and not m.waitsNow then
			w.hitT = now
			Watch.count.idle += 1
			m.lane, m.waitsNow, m.cool, m.nextSpecial = nil, nil, now, now
			local lanes = m.formation and m.formation[m.target]
			if type(lanes) == "table" and lanes.nextSwing and lanes.nextSwing > now + 2 then
				lanes.nextSwing = now
			end
			return "idle"
		end
		return nil
	end
	local stood = now - w.t
	if w.level < 1 and stood >= Watch.LEVELS[1] then
		w.level = 1
		loose(m, root, now, tools)
		return "loose"
	elseif w.level < 2 and stood >= Watch.LEVELS[2] then
		-- (it may not see you: it knows where to look all the same, and a path is asked for)
		w.level = 2
		Watch.count.path += 1
		m.lastSeen = { target = m.target, at = pos, time = now }
		m.pursuit = nil
		m.escapeUntil = now + 0.8
		m.escapeSign = -(m.escapeSign or 1)
		m.hum.Jump = true -- (over a kerb, a rib, somebody else's corpse)
		return "path"
	elseif w.level < 3 and stood >= Watch.LEVELS[3] then
		w.level = 3
		-- (only in a hall, which is closed: and never one that stands under you because you are up on something)
		if m.dungeon and not m.boss and not m.mid and off > 9 then
			local to = spot(m, root, pos, tools)
			if to then
				Watch.count.place += 1
				loose(m, root, now, tools)
				local look = flat(pos - to)
				pcall(function()
					root.AssemblyLinearVelocity = Vector3.zero
				end)
				m.model:PivotTo(CFrame.lookAt(to, to + (if look.Magnitude > 0.1 then look else Vector3.new(0, 0, -1))))
				w.at, w.t, w.level = to, now, 0
				if tools.fx then
					tools.fx({ fx = "monster", what = "dust", at = { to.X, to.Y, to.Z }, r = 3 + (m.def.size or 1) })
				end
				return "place"
			end
		end
		w.t, w.level = now - Watch.LEVELS[1], 1 -- (from the start, without the first)
	end
	return nil
end

return Watch
