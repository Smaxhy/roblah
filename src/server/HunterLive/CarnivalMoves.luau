--[[
	THE NIGHT CARNIVAL'S 56 ATTACKS, LANDED (BitLeveling, server). server/HunterLive/MonsterAI starts them as
	any other special (mech = "show"); what they are is Hunter/CarnivalAttacks, and nothing is measured twice: who
	stands in the shape that was on the floor is hit, whoever stands beside it is not. client/CarnivalFx draws
	them, client/CarnivalAnim moves the body.

		CarnivalMoves.install(MonsterAI, tools)          MonsterAI calls it once
		CarnivalMoves.canUse(m, sp, dist, ctx)           is there any use in it from here
		CarnivalMoves.play(m, id, tgt, ctx, o?) -> cast  o: { mult, from, at, dir, quiet (no status), stay, own(v, mult) (lands it) }
		CarnivalMoves.off(cast, ctx)                     it never lands (its mark goes)

	A cast goes: its mark is shown for `t` (and may go after you for a share of that) -> it lands, once or
	twice -> what it leaves lies there. A body that runs goes down its line as it lands, one that jumps is
	over its circle by then. Told to every client as fx "monster": cv_tele, cv_lock, cv_hit, cv_off, cv_pull.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Attacks = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("CarnivalAttacks")) :: any

local Moves = {}
local M: any = nil -- MonsterAI
local T: any = nil -- its tools
Moves.n = 0 -- (every cast has a number of its own: its mark on the clients goes by it)
Moves.list = Attacks.LIST
Moves.landed = {} :: { [string]: number } -- (how often each has landed: tests)

local function v3(v: Vector3): { number }
	return { v.X, v.Y, v.Z }
end
local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local function alive(m: any): boolean
	return m.model ~= nil and m.model.Parent ~= nil and m.hum.Health > 0
end
local function here(m: any): Vector3
	return (m.model.PrimaryPart :: BasePart).CFrame.Position
end
-- the floor under it, and the floor under whoever it is after
local function floorOf(m: any): number
	local root = m.model.PrimaryPart :: BasePart
	return root.CFrame.Position.Y - root.Size.Y / 2 - (m.hum.HipHeight or 0)
end
local function under(p: Vector3): Vector3
	return Vector3.new(p.X, p.Y - 3, p.Z)
end
local function way(from: Vector3, to: Vector3, or_: Vector3): Vector3
	local d = flat(to - from)
	if d.Magnitude > 0.1 then
		return d.Unit
	end
	d = flat(or_)
	return if d.Magnitude > 0.1 then d.Unit else Vector3.new(0, 0, -1)
end

-- one of its own it can do something for: whom it mends, or whom it puts a coat on (never a boss: it could hardly
-- be touched)
local function friend(m: any, a: any, ctx: any): any?
	if a.mend then
		return T.mostHurt(m, 34, ctx)
	end
	local best, d = nil, 34
	for _, k in ctx.allies(m, 34) do
		local r = k.model and k.model.PrimaryPart
		if r and k ~= m and k.hum.Health > 0 and not k.boss and not k.mid and not k.model:GetAttribute("Warded") then
			local off = (r.CFrame.Position - here(m)).Magnitude
			if off < d then
				best, d = k, off
			end
		end
	end
	return best
end
Moves.friend = friend

function Moves.canUse(m: any, sp: any, dist: number, ctx: any): boolean
	local a = sp.a
	if a.at == "ally" then
		return dist < 60 and friend(m, a, ctx) ~= nil
	elseif a.call and (m.summons or 0) >= a.call.cap then
		return false
	elseif a.shape == "ring" or a.at == "self" then
		-- (whoever stands at its very feet stands in the quiet middle: no use then)
		return dist <= (a.far or a.r - 1) and dist >= (a.inner or 0) * 0.55
	elseif a.shape == "circle" then
		return dist <= (a.range or 24)
	end
	return dist <= a.len * 0.9 and dist >= (if a.go == "run" then math.min(7, a.len * 0.3) else 0)
end

-- the marks an ally of yours reads (MonsterAI.dangerAt)
local function zones(m: any, a: any, at: Vector3, dir: Vector3, untilT: number)
	if a.shape == "circle" then
		T.zone(m, { shape = "circle", at = at, r = a.r, untilT = untilT })
	elseif a.shape == "ring" then
		T.zone(m, { shape = "ring", at = at, r = a.r, inner = a.inner, untilT = untilT })
	elseif a.shape == "cone" then
		T.zone(m, { shape = "cone", at = at, dir = dir, len = a.len, angle = a.angle / 2, untilT = untilT })
	else
		local side = Vector3.new(-dir.Z, 0, dir.X)
		for _, lane in Attacks.lanes(a) do
			T.zone(m, { shape = "line", at = at + side * lane, dir = dir, len = a.len, r = a.wide / 2, untilT = untilT })
		end
	end
end

-- everyone in the shape
local function caught(a: any, at: Vector3, dir: Vector3, ctx: any): { any }
	local mid, r = at, (a.r or 0) + 4
	if a.shape == "line" then
		mid, r = at + dir * (a.len / 2), a.len / 2 + a.wide * (a.lanes or 1) + (a.gap or 0) + 6
	elseif a.shape == "cone" then
		r = a.len + 4
	end
	local out = {}
	for _, v in ctx.targets(mid + Vector3.new(0, 3, 0), r + 6) do
		if Attacks.inside(a, at, dir, v.pos) and math.abs(v.pos.Y - 3 - at.Y) < 11 then
			table.insert(out, v)
		end
	end
	return out
end
Moves.caught = caught

local function healthOf(v: any): number
	local h = nil
	if v.kind == "player" then
		local ch = v.victim.Character
		h = ch and ch:FindFirstChildOfClass("Humanoid")
	else
		h = v.victim and v.victim.hum
	end
	return if h then h.Health else 0
end
-- it hits one of them; and if it got to them (no dodge, no guard over it), they are dragged along
local function hit(cast: any, v: any, mult: number, ctx: any)
	local a, m = cast.a, cast.m
	local was = healthOf(v)
	if cast.own then
		cast.own(v, mult * cast.mult) -- (whoever started it lands it himself: a lord whose blows are a share of your Health)
	else
		T.strike(m, v, mult * cast.mult, ctx, if cast.quiet then nil else cast.sp)
	end
	cast.got += 1
	if a.pull and healthOf(v) < was then
		if v.kind == "player" then
			T.fx(ctx, { what = "cv_pull", player = v.victim.UserId, at = v3(v.pos), to = v3(cast.at), by = a.pull, c = a.c[1] })
		else
			local r = v.victim and v.victim.model and v.victim.model.PrimaryPart
			if r then
				pcall(function()
					r.AssemblyLinearVelocity = way(v.pos, cast.at, -cast.dir) * a.pull * 3.2 + Vector3.new(0, 14, 0)
				end)
			end
		end
	end
end

function Moves.off(cast: any, ctx: any)
	if not cast.over then
		cast.over = true
		T.fx(ctx, { what = "cv_off", key = cast.key })
	end
end

function Moves.play(m: any, id: string, tgt: any, ctx: any, o: any?): any?
	o = o or {}
	local a = Attacks.find(id)
	local root = m.model.PrimaryPart :: BasePart
	if not a or not root then
		return nil
	end
	local sp = M.SPECIALS[id]
	local start = ctx.now
	local mine = here(m)
	local floor = floorOf(m)
	local from = Vector3.new(mine.X, floor, mine.Z)
	local who = nil
	if a.at == "ally" and not o.at then
		who = friend(m, a, ctx)
		if not who then
			return nil
		end
	end
	local cast: any = { a = a, id = id, m = m, sp = table.clone(sp), mult = o.mult or 1, quiet = o.quiet, own = o.own, got = 0, at = from, dir = way(mine, tgt.pos, root.CFrame.LookVector) }
	cast.sp.id = id
	Moves.n += 1
	cast.key = Moves.n
	local function live(): Vector3
		return tgt.live and tgt.live() or tgt.pos
	end
	local function aim()
		if o.dir then
			cast.dir = o.dir
		end
		if o.at then
			cast.at = o.at
		elseif a.at == "ally" then
			local p = who.model.PrimaryPart
			cast.at = Vector3.new(p.CFrame.Position.X, floorOf(who), p.CFrame.Position.Z)
		elseif a.shape == "circle" and a.at ~= "self" then
			cast.at = under(live())
			-- (somebody in the air: it comes down on the floor under them)
			if cast.at.Y > floor and cast.at.Y < floor + 7 and not tgt.up then
				cast.at = Vector3.new(cast.at.X, floor, cast.at.Z)
			end
		else
			cast.at = o.from or from
			if not o.dir then
				cast.dir = way(cast.at, live(), cast.dir)
			end
		end
	end
	aim()
	T.face(m, cast.at + cast.dir)
	if a.shape == "circle" and a.at == "you" then
		T.face(m, cast.at)
	end
	if not o.stay then
		ctx.move(m, mine)
	end
	local lock = if a.follow and not (o.at or o.dir) then a.t * a.follow else 0
	T.fx(ctx, {
		what = "cv_tele", key = cast.key, id = id, at = v3(cast.at), dir = v3(cast.dir), t = a.t, by = v3(from), size = m.def.size,
		follow = if lock > 0 then lock else nil, uid = if lock > 0 and tgt.kind == "player" then tgt.victim.UserId else nil,
	})
	zones(m, a, cast.at, cast.dir, start + (if lock > 0 then lock else a.t) + 0.1)
	T.setTele(m, sp.tele, id)
	local run = Attacks.runFor(a)
	local hits, gap = a.hits or 1, a.gap or 0
	m.busyUntil = start + a.t + run + (hits - 1) * gap + 0.35

	-- (what can be broken: the one it is for is tied to it by a line of light, as a mender's is)
	local tied = nil
	if a.coat or a.mend then
		T.mendLine(m, who, cast.sp, ctx)
		tied = m.mending
		if tied then
			tied.off = function()
				Moves.off(cast, ctx)
			end
		end
	end
	-- (thrown off it: only what it does every few seconds, and what is for its kin)
	local function broken(): boolean
		if cast.over then
			return true
		elseif not alive(m) or (tied and m.mending ~= tied) or (o.basic and not m.boss and (m.interruptAt or -1) >= start) then
			if tied and m.mending == tied then
				M.unmend(m)
			end
			if m.model and m.model.Parent then
				T.setTele(m, sp.tele, nil)
			end
			Moves.off(cast, ctx)
			return true
		end
		return false
	end
	if lock > 0 then
		T.schedule(start + lock, function()
			if broken() then
				return
			end
			aim()
			T.face(m, if a.shape == "circle" then cast.at else cast.at + cast.dir * 10)
			zones(m, a, cast.at, cast.dir, start + a.t + 0.1)
			T.fx(ctx, { what = "cv_lock", key = cast.key, at = v3(cast.at), dir = v3(cast.dir) })
		end)
	end
	-- (its body jumps to the circle, and is over it as the warning ends: client/CarnivalAnim lifts it)
	local air = Attacks.airFor(a)
	if air > 0 and not o.stay then
		T.schedule(start + a.t - air, function()
			if broken() then
				return
			end
			local p = here(m)
			local to = Vector3.new(cast.at.X, p.Y, cast.at.Z)
			local left = math.max(0.2, start + a.t - ctx.now)
			local stop = to - way(p, to, cast.dir) * math.min(a.r * 0.35, flat(to - p).Magnitude * 0.4)
			m.hum.WalkSpeed = math.max(m.baseSpeed or 16, flat(stop - p).Magnitude / left * 1.1)
			ctx.move(m, stop)
			cast.jumped = stop
		end)
	end
	T.schedule(start + a.t, function()
		if broken() then
			return
		end
		if tied then
			M.unmend(m)
		end
		T.done(m, sp)
		if cast.jumped then
			m.hum.WalkSpeed = m.baseSpeed or m.hum.WalkSpeed
			local r = m.model.PrimaryPart :: BasePart
			local off = flat(cast.jumped - r.CFrame.Position)
			if off.Magnitude > 2.5 and off.Magnitude < 40 then
				r.CFrame = r.CFrame + off
			end
			ctx.move(m, here(m))
		end
		if who and not alive(who) then
			who = nil
		end
		for k = 1, hits do
			local function land()
				if not m.model.Parent or (k > 1 and not alive(m)) then
					return
				end
				Moves.landed[id] = (Moves.landed[id] or 0) + 1
				T.fx(ctx, { what = "cv_hit", key = cast.key, id = id, n = k, at = v3(cast.at), dir = v3(cast.dir), by = v3(here(m)), size = m.def.size, run = if run > 0 then run else nil, again = if k < hits and gap > 0.5 then gap else nil })
				if run > 0 then
					return -- (it hits as it comes by)
				end
				for _, v in caught(a, cast.at, cast.dir, ctx) do
					hit(cast, v, a.mult, ctx)
				end
				if k == hits and cast.got == 0 and T.packOf(m) then
					M.ask(m.formation, "missed", m, sp, ctx.now, ctx)
				end
			end
			if k == 1 then
				land()
			else
				if gap > 0.5 then
					zones(m, a, cast.at, cast.dir, ctx.now + gap + 0.1)
				end
				T.schedule(start + a.t + (k - 1) * gap, land)
			end
		end
		if run > 0 then
			-- (down its line: as far as nothing stands in its way)
			local p = here(m)
			local far = a.len
			if ctx.navigation and ctx.navigation.visible then
				for _, share in { 1, 0.75, 0.5, 0.3 } do
					far = a.len * share
					local ok, clear = pcall(ctx.navigation.visible, p, p + cast.dir * far)
					if not ok or clear then
						break
					end
				end
			end
			-- (something of the place stands in its way: server/HunterLive/SkyGuard's well)
			if m.onRush then
				far = m.onRush(cast, p, far) or far
			end
			local began = ctx.now
			if not o.stay then
				m.hum.WalkSpeed = math.max(m.baseSpeed or 16, far / run * 1.05)
				ctx.move(m, p + cast.dir * far)
			end
			local seen: { [any]: boolean } = {}
			local function tick()
				if not alive(m) then
					return
				end
				local gone = math.clamp((ctx.now - began + 0.2) / run, 0, 1) * a.len
				if m.onRush then
					gone = math.min(gone, far + 8) -- (what stopped it stands before whoever is behind it)
				end
				for _, v in caught(a, cast.at, cast.dir, ctx) do
					if not seen[v.victim] and flat(v.pos - cast.at):Dot(cast.dir) <= gone + 2 then
						seen[v.victim] = true
						hit(cast, v, a.mult, ctx)
					end
				end
				if ctx.now - began < run then
					T.schedule(math.min(ctx.now + 0.12, began + run), tick)
				else
					m.hum.WalkSpeed = m.baseSpeed or m.hum.WalkSpeed
					if not o.stay then
						ctx.move(m, here(m))
					end
				end
			end
			tick()
		end
		if a.pool then
			local ticks, every, mult = a.pool[1], a.pool[2], a.pool[3]
			zones(m, a, cast.at, cast.dir, ctx.now + ticks * every)
			for k = 1, ticks do
				T.schedule(ctx.now + k * every, function()
					if m.model.Parent then
						for _, v in caught(a, cast.at, cast.dir, ctx) do
							if cast.own then
								cast.own(v, mult * cast.mult)
							else
								T.strike(m, v, mult * cast.mult, ctx, nil)
							end
						end
					end
				end)
			end
		end
		if who and a.coat then
			T.shellOn(who, a.coat, ctx, a.c[1])
		elseif who and a.mend then
			M.mend(who, a.mend)
			local to = v3(here(who))
			T.fx(ctx, { what = "heal", at = v3(T.headPos(m)), to = to, points = { to }, c = a.c[2] })
		end
		if a.call then
			for k = 1, a.call.n do
				if (m.summons or 0) >= a.call.cap then
					break
				end
				local turn = k / a.call.n * math.pi * 2 + ctx.rand() * 2
				local s = ctx.spawn(a.call.kind, cast.at + Vector3.new(math.cos(turn) * 3, 3, math.sin(turn) * 3), m)
				if s then
					m.summons = (m.summons or 0) + 1
				end
			end
		end
	end)
	return cast
end

function Moves.install(MonsterAI: any, tools: any)
	M, T = MonsterAI, tools
	local function learn(id: string, a: any)
		M.SPECIALS[id] = {
			name = a.name, mech = "show", windup = a.t, cd = a.cd, mult = a.mult, a = a, c = a.c[1],
			-- (its hands and its breath are a spell to the client, its weight a charge)
			tele = if a.go or a.shape == "ring" then "Charging" else "Casting",
			range = if a.shape == "circle" then a.range or 24 elseif a.shape == "ring" then a.r - 1 else a.len * 0.92,
		}
		M.STATUS[id] = a.status
	end
	for id, a in Attacks.LIST do
		learn(id, a)
	end
	-- (the kettlekin fight by the same rules: Hunter/LavaAttacks)
	for id, a in (require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("LavaAttacks")) :: any).LIST do
		learn(id, a)
	end
	-- (and the beasts of the Shattered Sky: Hunter/SkyAttacks)
	for id, a in (require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("SkyAttacks")) :: any).LIST do
		learn(id, a)
	end
	T.START.show = function(m: any, sp: any, tgt: any, ctx: any)
		if not Moves.play(m, sp.id, tgt, ctx, { basic = sp.basic }) then
			m.cds[sp.id] = ctx.now + 2
		end
	end
end

return Moves
