--[[
	A HUNTER WHO CAN READ (tests/beneath_fight_check): it sees only what a player sees: the marks and the cues its own
	client is sent, the slabs, and where everybody stands. It knows them a quarter of a second after they came, walks as
	fast as a Hunter does, and hits as hard as it is told to. One that doesn't read walks straight to what it hits.

		local b = Bot.new(t, w, inst, { dps, reach, reads, speed, name, react = seconds until it sees a mark, slip = share of them it never sees })
		b.tick(dt)   b.stats   b.dead()
]]
local Bot = {}

local function seg(px, pz, ax, az, bx, bz): number
	local dx, dz = bx - ax, bz - az
	local l = dx * dx + dz * dz
	local t = if l > 0 then math.clamp(((px - ax) * dx + (pz - az) * dz) / l, 0, 1) else 0
	return math.sqrt((ax + dx * t - px) ^ 2 + (az + dz * t - pz) ^ 2)
end

function Bot.new(t: any, w: any, inst: any, o: any): any
	local V = t.Vector3
	local now = t.h.now
	local b: any = { w = w, o = o, stats = { struck = 0, fell = 0, hits = {}, downs = 0, lowest = 1, moved = 0 }, marks = {}, cues = {}, seenN = #t.h.pushes, vy = 0 }
	local B = t.S.HunterLive.dungeons.beneath
	local Lay = B.Lay
	local tiles = inst.tiles
	local react = o.react or 0.25
	local function root(): any
		local ch = w.p.Character
		return ch and ch:FindFirstChild("HumanoidRootPart")
	end
	local function hum(): any
		local ch = w.p.Character
		return ch and ch:FindFirstChildOfClass("Humanoid")
	end
	b.root, b.hum = root, hum
	local c = inst.layout.plate
	local function read()
		for i = b.seenN + 1, #t.h.pushes do
			local q = t.h.pushes[i]
			if q.player == w.p and type(q.payload) == "table" then
				local d = q.payload
				if d.fx == "telegraph" then
					b.marks[d.id] = { d = d, at = V.new(d.at[1], d.at[2], d.at[3]), dir = d.dir and V.new(d.dir[1], 0, d.dir[3]), land = now() + d.time, seen = now() + (if o.slip and math.random() < o.slip then 9 else react) }
				elseif d.fx == "telegraphEnd" then
					b.marks[d.id] = nil
				elseif d.fx == "beneath" and d.cue then
					b.stats.hits["cue_" .. d.cue] = (b.stats.hits["cue_" .. d.cue] or 0) + 1
					if d.cue == "sysFigure" then
						local pts = {}
						for k, p in d.pts do
							pts[k] = V.new(p[1], p[2], p[3])
						end
						b.figure = { n = d.n, pts = pts, from = now() + d.up, land = now() + d.up + d.judge, untilT = now() + d.up + d.stays }
					elseif d.cue == "sysFigureEnd" then
						b.figure = nil
					elseif d.cue == "sysLift" then
						b.lift = { slabs = d.slabs, untilT = now() + d.wind + d.secs, from = now() }
					elseif d.cue == "sysDown" then
						b.lift = nil
					elseif d.cue == "sysSphere" then
						b.sphere = { safe = d.safe, land = now() + d.time }
					elseif d.cue == "sysSphereEnd" then
						b.sphere = nil
					elseif d.cue == "sysHush" then
						b.hush = d.on
					elseif d.cue == "sysClear" then
						b.figure, b.lift, b.sphere = nil, nil, nil
					end
				end
			end
		end
		b.seenN = #t.h.pushes
	end
	local function inside(m: any, p: any, more: number): boolean
		local d = m.d
		local x, z = p.X - m.at.X, p.Z - m.at.Z
		local r = math.sqrt(x * x + z * z)
		if d.shape == "circle" then
			return r <= d.radius + more
		elseif d.shape == "ring" then
			return r <= d.radius + more and r >= d.inner - more
		elseif d.shape == "line" then
			local along = x * m.dir.X + z * m.dir.Z
			return along > -more and along < d.length + more and math.abs(x * m.dir.Z - z * m.dir.X) <= d.width / 2 + more
		elseif d.shape == "cone" then
			if r > d.radius + more then
				return false
			end
			if r < 3 + more then
				return true
			end
			local cos = (x * m.dir.X + z * m.dir.Z) / r
			return math.deg(math.acos(math.clamp(cos, -1, 1))) <= d.angle / 2 + math.deg(more / math.max(4, r))
		end
		return false
	end
	local function poly(p: any, pts: any): boolean
		local yes, j = false, #pts
		for i = 1, #pts do
			local a, q = pts[i], pts[j]
			if (a.Z > p.Z) ~= (q.Z > p.Z) and p.X < (q.X - a.X) * (p.Z - a.Z) / (q.Z - a.Z) + a.X then
				yes = not yes
			end
			j = i
		end
		return yes
	end
	local function crosses(a: any, q: any, pts: any): boolean
		local n = math.max(1, math.ceil((q - a).Magnitude / 3))
		local was = poly(a, pts)
		for k = 1, n do
			if poly(a:Lerp(q, k / n), pts) ~= was then
				return true
			end
		end
		return false
	end
	-- somebody it wants to hit, and where from
	local function foes(): { any }
		local g = inst.boss and inst.boss.system
		local out = {}
		if not g then
			return out
		end
		if g.part == 1 then
			for _, q in g.G.list do
				if not q.down and not q.under then
					table.insert(out, { m = q.m, at = q.b.at, r = 5, q = q, open = (q.m.exposedUntil or 0) > now() })
				end
			end
		else
			table.insert(out, { m = g.m, at = g.F.b.at, r = 7, boss = true, open = (g.m.exposedUntil or 0) > now() })
			for _, q in g.P.copies.list do
				local r = q.m.model.PrimaryPart
				if r and not q.gone then
					table.insert(out, { m = q.m, at = r.Position, r = 1.5, copy = true, open = (q.m.exposedUntil or 0) > now() })
				end
			end
		end
		for _, s in g.F.stones do
			if s.look == "thread" or (s.look == "corner" and o.cuts ~= false) then
				table.insert(out, { m = s.m, at = s.at, r = 1, stone = s, open = false })
			end
		end
		return out
	end
	local function target(me: any): any
		local best, bd = nil, math.huge
		for _, f in foes() do
			local d = (V.new(f.at.X, 0, f.at.Z) - V.new(me.X, 0, me.Z)).Magnitude
			local w_ = d
			if f.stone then
				w_ -= if f.stone.look == "thread" then 400 else 60
			elseif f.open then
				w_ -= 70
			elseif f.q and f.q.who == "sentinel" and not f.q.bare and not f.q.stuck then
				w_ += 45
			elseif f.copy then
				w_ -= 20
			end
			if b.sphere and not f.boss then
				w_ += 900
			end
			if b.on == f.m then
				w_ -= 12
			end
			if w_ < bd then
				best, bd = f, w_
			end
		end
		b.on = best and best.m
		return best
	end
	function b.dead(): boolean
		return inst.players[w.p] ~= "in"
	end
	-- (the slabs, looked at once a moment: which hold, how high, which crack)
	local slab: { any } = {}
	local function look_()
		for i = 1, #Lay.TILES do
			local s, y, holds = tiles.state(i)
			slab[i] = { s = s, y = (y or 0), holds = holds }
		end
	end
	local function over(p: any): number?
		return Lay.tileAt(p.X - c.X, p.Z - c.Z)
	end
	local function ground(p: any): number?
		local i = over(p)
		local s = i and slab[i]
		return if s and s.holds and c.Y + s.y <= p.Y + 1 then c.Y + s.y else nil
	end
	local function warned(p: any): boolean
		local i = over(p)
		return not i or slab[i].s == "warn"
	end
	local CAND = {}
	for a = 0, 15 do
		for _, r in { 5, 11, 18, 27, 38 } do
			table.insert(CAND, V.new(math.cos(a / 16 * 2 * math.pi) * r, 0, math.sin(a / 16 * 2 * math.pi) * r))
		end
	end
	local function choose(me: any, want: any, speed: number): any
		local t0 = now()
		local g = inst.boss.system
		local best, bs = me, -math.huge
		local airborne = b.air and b.lift ~= nil
		local function try(p: any)
			local d = (V.new(p.X, 0, p.Z) - V.new(me.X, 0, me.Z)).Magnitude
			local gy = ground(V.new(p.X, if airborne then me.Y else me.Y - 1, p.Z))
			local score = 0
			if b.lift then
				local i = over(p)
				local up = i and table.find(b.lift.slabs, i) ~= nil
				score += if up then 0 else -700
				if airborne then
					gy = gy or 0
				end
			elseif not gy then
				return
			end
			if gy and not airborne and d > 4 then
				-- (the way there is over ground; a short gap is jumped)
				local gap = 0
				local n = math.ceil(d / 4)
				for k = 1, n do
					local q = me:Lerp(V.new(p.X, me.Y, p.Z), k / n)
					gap = if ground(q) then 0 else gap + 4
					if gap > 11 then
						return
					end
				end
			end
			if not b.lift and not airborne and warned(p) then
				score -= 500
			end
			for _, m in b.marks do
				if t0 >= m.seen and not (b.lift and m.land > b.lift.untilT) then
					local left = m.land - t0
					local k = if d > 0.1 then math.clamp(speed * left / d, 0, 1) else 1
					local at = me:Lerp(p, k)
					if m.d.plain and m.d.motion == "arc_sentence" then
						if not g.F.covered(m.at, at) or left < 0.3 and not g.F.covered(m.at, p) then
							score -= 900 - math.min(200, left * 30)
						end
					elseif inside(m, at, 1.6) then
						score -= 1000 - math.min(300, left * 90)
					elseif (left > 0.5 or left < 0.3) and inside(m, p, 1.2) then
						-- (nor back onto it in the very moment it lands: it waits until it has seen the blow)
						score -= 400
					end
				end
			end
			local fig = b.figure
			if fig and t0 < fig.untilT then
				if t0 > fig.from - d / speed and crosses(V.new(me.X, 0, me.Z), V.new(p.X, 0, p.Z), fig.pts) then
					score -= if t0 < fig.land and poly(me, fig.pts) then 260 else 420
				end
				if t0 < fig.land and poly(p, fig.pts) then
					score -= 500
				end
			end
			if b.sphere then
				local left = b.sphere.land - t0
				local top = tiles.top(b.sphere.safe)
				local away = (V.new(top.X, 0, top.Z) - V.new(p.X, 0, p.Z)).Magnitude
				local hp = inst.boss.m.hum.Health
				local sure = hp / math.max(1, o.dps * 1.5) < left - 1.5
				if not sure and left < away / speed + 2.2 then
					score -= away * 30
				end
			end
			if want then
				score -= (V.new(want.X, 0, want.Z) - V.new(p.X, 0, p.Z)).Magnitude * 1.5
			end
			score -= d * 0.15
			if score > bs then
				best, bs = p, score
			end
		end
		try(me)
		for _, k in CAND do
			try(me + k)
		end
		if want then
			try(V.new(want.X, me.Y, want.Z))
		end
		if b.lift then
			for _, i in b.lift.slabs do
				local p = tiles.top(i)
				try(V.new(p.X, me.Y, p.Z))
			end
		end
		if b.sphere then
			local p = tiles.top(b.sphere.safe)
			try(V.new(p.X, me.Y, p.Z))
		end
		for _, tl in Lay.TILES do
			local p = V.new(c.X + tl.x, me.Y, c.Z + tl.z)
			if (V.new(p.X, 0, p.Z) - V.new(me.X, 0, me.Z)).Magnitude < 75 then
				try(p)
			end
		end
		return best, bs
	end
	function b.strike(m: any, amount: number, id: string?): number
		if not m.guard or m.hum.Health <= 0 then
			return 0
		end
		m.byCast, m.byBlow = if id then { id = id } else nil, id == nil
		m.byMove = id ~= nil
		local ok, through = pcall(m.guard, m, amount, false, w.life)
		m.byCast, m.byBlow, m.byMove = nil, nil, nil
		if not ok then
			error(through)
		end
		if through > 0 then
			if (m.exposedUntil or 0) > now() then
				through *= m.exposeMult or 1
				local phase = inst.boss and inst.boss.m == m
				local _ = phase
			end
			m.hum.Health = math.max(0, m.hum.Health - through)
			b.stats.dealt = (b.stats.dealt or 0) + through
		end
		return through
	end
	local hitAt = 0
	local MOVES = { "one", "two", "three", "four" }
	function b.tick(dt: number)
		read()
		local r, h = root(), hum()
		if not r or not h or b.dead() then
			return
		end
		local g = inst.boss.system
		if not g or g.over then
			return
		end
		local me = r.Position
		b.stats.lowest = math.min(b.stats.lowest, h.Health / h.MaxHealth)
		if b.hp and h.Health < b.hp - 1 then
			b.stats.struck += 1
			b.stats.lost = (b.stats.lost or 0) + (b.hp - h.Health) / h.MaxHealth
		end
		local speed = o.speed or 24
		-- up and down
		local model = inst.layout.model
		local st = now()
		local pg = if (model:GetAttribute("PullUntil") or 0) > st and (model:GetAttribute("PullFrom") or 0) <= st then model:GetAttribute("PullG") else -196
		local feet = me.Y - 3
		look_()
		local gy = tiles.ground(V.new(me.X, feet + 1.5, me.Z))
		if pg > 0 then
			b.vy = math.clamp(math.max(b.vy, 15) + pg * dt, -60, 52)
			b.air = true
		elseif gy and feet <= gy + 0.3 and b.vy <= 0 then
			b.vy, b.air = 0, false
			feet = gy
		else
			b.vy = math.max(b.vy + pg * dt, -110)
			b.air = true
		end
		local y = feet + b.vy * dt
		if b.vy < 0 and gy and y < gy then
			y, b.vy, b.air = gy, 0, false
		end
		local f = target(me)
		local want = nil
		if f then
			local d = V.new(f.at.X - me.X, 0, f.at.Z - me.Z)
			local off = f.r + (if f.stone then math.min(o.reach, 8) else o.reach) * 0.7
			if d.Magnitude > off then
				want = me + d.Unit * (d.Magnitude - off)
			elseif o.reach > 25 and d.Magnitude < 22 then
				want = me - d.Unit * 20
			else
				want = me
			end
		end
		local to = if o.reads then (choose(me, want, speed)) else want or me
		if o.trace then
			for _, k in b.marks do
				if k.d.motion == o.trace then
					local rest = ""
					for _, e in b.marks do
						if e ~= k then
							rest ..= string.format(" + %s %.2f left, %.0f off", tostring(e.d.motion), e.land - now(), (V.new(e.at.X - me.X, 0, e.at.Z - me.Z)).Magnitude)
						end
					end
					print(string.format("          %s: %.2f left, %.0f off it (%s), goes to %.0f off it%s", o.trace, k.land - now(), (V.new(k.at.X - me.X, 0, k.at.Z - me.Z)).Magnitude, tostring(k.d.radius), (V.new(k.at.X - to.X, 0, k.at.Z - to.Z)).Magnitude, rest))
				end
			end
		end
		local go = V.new(to.X - me.X, 0, to.Z - me.Z)
		local step = math.min(go.Magnitude, speed * dt)
		local next_ = if go.Magnitude > 0.05 then me + go.Unit * step else me
		b.stats.moved += step
		-- (the floor ends here and it goes on over there: it jumps, as anybody would)
		if not b.air and not b.lift and pg < 0 and step > 0.01 and not tiles.ground(V.new(next_.X + go.Unit.X * 1.5, feet + 1.5, next_.Z + go.Unit.Z * 1.5)) then
			b.vy, b.air = 52, true
			y = feet + b.vy * dt
		end
		local look = f and V.new(f.at.X - next_.X, 0, f.at.Z - next_.Z) or V.new(0, 0, -1)
		local at = V.new(next_.X, y + 3, next_.Z)
		w.p.Character:PivotTo(t.CFrame.lookAt(at, at + (if look.Magnitude > 0.1 then look.Unit else V.new(0, 0, -1))))
		if y < c.Y - 8 and not b.falling then
			b.falling = true
			if o.says then
				print(string.format("          fell at %.0f, %.0f: %s, %s, air %s", me.X - c.X, me.Z - c.Z, tostring(b.lift and "lifted"), tostring(tiles.state(over(me) or 0)), tostring(b.air)))
			end
			b.stats.fell += 1
		elseif y > c.Y - 1 then
			b.falling = nil
		end
		-- and it strikes, as often as it can
		hitAt += dt
		if f and hitAt >= 0.25 then
			local d = V.new(f.at.X - me.X, 0, f.at.Z - me.Z).Magnitude - f.r
			local high = math.abs(f.at.Y - (me.Y - 3)) < 30
			if d <= (if f.stone then math.max(8, o.reach) else o.reach) and high then
				b.turn = (b.turn or 0) + 1
				local id = if b.hush or b.turn % 3 ~= 0 then nil else (if o.same then "one" else MOVES[(b.turn // 3) % 4 + 1])
				b.strike(f.m, o.dps * hitAt, id)
				if id then
					local own = t.S.HunterLive.dungeons.classTrial.measure.own.system
					own.cast(inst, inst.boss, w.p, { id = id, name = id })
				end
			end
			hitAt = 0
		end
		b.hp = h.Health
	end
	return b
end

return Bot
