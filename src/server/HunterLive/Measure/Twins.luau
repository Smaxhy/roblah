--[[
	LONG AND SHORT (server/HunterLive/Measure; act 4, the third floor). One rule, broken in two: Long, who reaches
	across the whole room and never to his own feet; Short, who only ever reaches yours. One bar of Health between
	them.

	APART they can be hurt. TOGETHER (nearer than JOIN) they are one whole thing again: a blow does a third of what
	it should, and after a while they strike as one, right through the room. Short comes after whoever is closest,
	so he can be LED: walk him away from Long. Long sees that, and plants himself somewhere else, nearer to Short.

		Long     lanes   three lines through where you are and where you're going       comb   the room ruled, every other strip
		         prick   a point on everybody who stands far off                        (nothing of his lands within FOOT of him)
		Short    stomp   round his own feet, then round that                            hop    onto you, marked
	FROM HALF they have traded: Long strikes round his feet, Short across the room.
	THE LAST TENTH: they stand back to back in the middle, and call it out: LONG (get in), SHORT (get out), LONG …
	After the last of them they have come apart for good, and stand open.
]]
local Twins = {}
local V3 = Vector3.new

Twins.TUNE = {
	join = 27, joinFor = 2.6, joinEvery = 13, whole = 1.7,
	shut = 0.3,
	foot = 17, -- (Long's own feet: safe from him)
	plant = { first = 9, every = 12, mark = 1.1 },
	grow = 1.75,
	short = 9.5, -- (how fast Short comes, studs a second)
	gap = { 2.3, 1.9, 1.7 },
	share = { lanes = 1.9, comb = 1.8, prick = 1.5, stomp = 2.0, hop = 1.7, whole = 2.8, call = 2.2, plant = 1.2 },
	most = { blow = 0.33, whole = 0.46, call = 0.34 },
	call = { n = 7, beat = 1.75, mark = 1.35, inner = 22 },
	openLast = 6,
	keep = { 0.095, 0.03, 26 },
}

function Twins.install(X: any, Kit: any): any
	local W: any = {}
	local T = Twins.TUNE
	local K = Kit.new(X, "TwinsDoes", T)
	local flat, toward = K.flat, K.toward

	function W.boss(inst: any, room: any, boss: any)
		local g = K.stand(room, boss, "long")
		boss.twins = g
		g.boss = boss
		local c = room.layout.center
		-- (the other half, out of the floor on the far side of the room from him)
		local side = if g.at.X >= c.X then -1 else 1
		g.shortAt = V3(c.X + side * room.layout.size.X * 0.24, room.layout.floorY, c.Z - g.face.Z * room.layout.size.Y * 0.05)
		g.apartFrom = os.clock()
		local under = g.m.guard or X.H.guardHit
		local function guard(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local now = os.clock()
			if g.whole then
				amount *= T.shut
			end
			local got, soaked = under(g.m, amount, crit, life)
			return K.keep(boss, g, got, now), soaked
		end
		g.m.guard = guard
		g.guard = guard
	end
	-- Short: a body of his own; what he is hurt for comes off the bar they share
	local function short(inst: any, room: any, g: any): any
		if g.s then
			return g.s
		end
		local s = X.send(inst, room, {}, 1, 1, "measure_short")
		if not s then
			return nil
		end
		g.s = s
		s.busyUntil, s.noTurn, s.twin = math.huge, true, true
		s.guard = function(_x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local got, soaked = g.guard(g.m, amount, crit, life)
			if got > 0 then
				-- (one bar between them: what he is hurt for, Long is hurt for)
				g.m.hum.Health = math.max(0, g.m.hum.Health - got)
				if g.m.hum.Health <= 0 and life then
					for player in X.L.walking do
						local session = X.H.sessions[player]
						if session and X.L.lifeOf(session) == life then
							g.m.felledBy = player
						end
					end
				end
			end
			return got, soaked
		end
		s.hum.MaxHealth = g.m.hum.MaxHealth
		s.hum.Health = g.m.hum.Health
		-- (as big a boss as Long is, for his size; and his soles stay on the floor)
		local r = s.model.PrimaryPart
		local up = if r then math.clamp(r.Position.Y - room.layout.floorY, 1.5, 12) else 4
		local grown = pcall(function()
			s.model:ScaleTo(s.model:GetScale() * T.grow)
		end)
		g.shortUp = if grown then up * T.grow else up
		pcall(function()
			r.Anchored = true
			s.model:SetAttribute("Climb", "short")
		end)
		K.put(s, g.shortAt, g.shortUp, V3(0, 0, 1))
		return s
	end
	W.short = short

	local DO: any = {}
	W.blows = DO
	-- across the room, from `from`
	function DO.lanes(inst: any, room: any, g: any, from: Vector3, m: any, foot: number, stage: number): number
		K.show(m, "lanes", 1.15)
		local n = if stage >= 2 then 4 else 3
		for k = 0, n - 1 do
			K.later(inst, g, k * 0.7, function()
				for i, p in X.playersAt(inst) do
					if i <= 3 then
						local to = if k % 2 == 1 then K.lead(g, p, 12) else p.at
						local dir = toward(from, to, g.face)
						K.tele(inst, "line", V3(from.X, room.layout.floorY, from.Z) + dir * foot, K.blow("lanes", { dir = dir, length = 110, width = 9 }), 1.15, m)
					end
				end
			end)
		end
		return n * 0.7 + 0.9
	end
	function DO.comb(inst: any, room: any, g: any, from: Vector3, m: any, foot: number, _stage: number): number
		-- (strips across the room, every other one, then the others. By his own feet there is nothing)
		K.show(m, "comb", 1.3)
		local layout = room.layout
		local wide, deep = layout.size.X - 6, layout.size.Y - 6
		local w = 14
		local n = math.floor(deep / w)
		for turn = 0, 1 do
			K.later(inst, g, turn * 1.35, function()
				for i = 1, n do
					if i % 2 == turn then
						local z = layout.center.Z - deep / 2 + (i - 0.5) * w
						local gap = math.abs(z - from.Z) < foot
						local x0, x1 = layout.center.X - wide / 2, layout.center.X + wide / 2
						for _, q in if gap then { { x0, from.X - foot }, { from.X + foot, x1 } } else { { x0, x1 } } do
							if q[2] - q[1] > 5 then
								K.tele(inst, "line", V3(q[1], layout.floorY, z), K.blow("comb", { dir = V3(1, 0, 0), length = q[2] - q[1], width = w - 1 }), 1.3, m)
							end
						end
					end
				end
			end)
		end
		return 3.1
	end
	function DO.prick(inst: any, room: any, g: any, from: Vector3, m: any, foot: number, stage: number): number
		K.show(m, "prick", 1.05)
		local n = if stage >= 2 then 4 else 3
		for k = 0, n - 1 do
			K.later(inst, g, k * 0.5, function()
				for _, p in X.playersAt(inst) do
					local to = if k % 2 == 1 then K.lead(g, p, 11) else p.at
					if flat(to, from) > foot + 9 then
						K.tele(inst, "circle", V3(to.X, room.layout.floorY, to.Z), K.blow("prick", { radius = 9 }), 1.05, m)
					end
				end
			end)
		end
		return n * 0.5 + 0.8
	end
	-- at somebody's feet
	function DO.stomp(inst: any, room: any, g: any, from: Vector3, m: any, _foot: number, stage: number): number
		K.show(m, "stomp", 1)
		local at = V3(from.X, room.layout.floorY, from.Z)
		K.tele(inst, "circle", at, K.blow("stomp", { radius = 18 }), 1, m)
		K.later(inst, g, 0.75, function()
			K.tele(inst, "ring", at, K.blow("stomp", { radius = 32, inner = 18 }), 1.05, m)
		end)
		if stage >= 2 then
			K.later(inst, g, 1.5, function()
				K.tele(inst, "circle", at, K.blow("stomp", { radius = 18 }), 0.95, m)
			end)
			return 2.6
		end
		return 1.9
	end

	-- Short jumps: onto whoever is closest to him
	local function hop(inst: any, room: any, g: any, here: { any }): number
		local s = g.s
		local best = here[1]
		for _, p in here do
			if flat(p.at, g.shortAt) < flat(best.at, g.shortAt) then
				best = p
			end
		end
		local to = V3(best.at.X, room.layout.floorY, best.at.Z)
		K.show(s, "hop", 1.1)
		K.tele(inst, "circle", to, K.blow("hop", { radius = 13 }), 1.1, s)
		g.hopUntil = os.clock() + 1.15
		K.later(inst, g, 1.1, function()
			g.shortAt = to
			K.put(s, to, g.shortUp, toward(g.at, to))
		end)
		return 1.5
	end
	-- Long takes himself off, to wherever Short has been led
	local function plant(inst: any, room: any, g: any, here: { any }): number
		local c, s = room.layout.center, room.layout.size
		local best, near = nil, math.huge
		for _, q in { { -1, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { 0, 0 } } do
			local at = V3(c.X + q[1] * s.X * 0.23, room.layout.floorY, c.Z + q[2] * s.Y * 0.2)
			local n = math.abs(flat(at, g.shortAt) - T.join * 1.15)
			for _, p in here do
				n += if flat(p.at, at) < 11 then 30 else 0
			end
			if flat(at, g.at) > 12 and n < near then
				best, near = at, n
			end
		end
		if not best then
			return 0.2
		end
		K.show(g.m, "plant", T.plant.mark)
		K.tele(inst, "circle", best, K.blow("plant", { radius = 11 }), T.plant.mark, g.m)
		K.later(inst, g, T.plant.mark, function()
			K.move(g, best)
		end)
		return T.plant.mark + 0.3
	end
	-- they have come together
	local function whole(inst: any, room: any, g: any): number
		g.joined = (g.joined or 0) + 1
		K.once(inst, g, "whole", "They're one again! Get clear of the line between them!", "danger")
		K.show(g.m, "whole", T.whole)
		local a, b = g.at, g.shortAt
		local dir = toward(a, b, V3(1, 0, 0))
		local mid = V3((a.X + b.X) / 2, room.layout.floorY, (a.Z + b.Z) / 2)
		K.tele(inst, "line", mid - dir * 95, K.blow("whole", { dir = dir, length = 190, width = 26 }), T.whole, g.m)
		K.tele(inst, "circle", mid, K.blow("whole", { radius = 26 }), T.whole, g.m)
		K.later(inst, g, T.whole, function()
			-- (and it throws them apart again)
			local c, s = room.layout.center, room.layout.size
			local far = c
			for _, q in { { -1, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 } } do
				local at = V3(c.X + q[1] * s.X * 0.27, room.layout.floorY, c.Z + q[2] * s.Y * 0.24)
				if flat(at, g.at) > flat(far, g.at) then
					far = at
				end
			end
			g.shortAt, g.whole, g.nearFrom = far, false, nil
			g.nextJoin = os.clock() + T.joinEvery
			K.put(g.s, far, g.shortUp, toward(far, g.at))
		end)
		return T.whole + 0.8
	end
	-- THE LAST TENTH
	W.CALLS = { true, false, true, true, false, false, true } -- (true: LONG)
	local function calls(inst: any, room: any, boss: any, g: any): number
		local C = T.call
		g.tenth, g.whole = true, false
		local mid = V3(room.layout.center.X, room.layout.floorY, room.layout.center.Z)
		K.show(g.m, "call", C.n * C.beat)
		K.tele(inst, "circle", mid, K.blow("plant", { radius = 14 }), 1.2, g.m)
		K.later(inst, g, 1.2, function()
			K.move(g, mid + V3(0, 0, -4))
			g.shortAt = mid + V3(0, 0, 5)
			K.put(g.s, g.shortAt, g.shortUp, V3(0, 0, 1))
		end)
		X.say(inst, "Back to back! LONG strikes everything far off: get in. SHORT strikes everything close: get out!", "danger")
		for k = 1, C.n do
			local long = W.CALLS[k]
			K.later(inst, g, 1.6 + (k - 1) * C.beat, function()
				g.call = if long then "LONG" else "SHORT"
				pcall(function()
					g.m.model:SetAttribute("TwinsCall", g.call)
				end)
				X.say(inst, if long then "LONG!" else "SHORT!", "danger")
				if long then
					K.tele(inst, "ring", mid, K.blow("call", { radius = 100, inner = C.inner }), C.mark, g.m)
				else
					K.tele(inst, "circle", mid, K.blow("call", { radius = C.inner + 3 }), C.mark, g.m)
				end
			end)
		end
		local all = 1.6 + C.n * C.beat + 0.4
		K.later(inst, g, all, function()
			g.seen10, g.call = true, nil
			pcall(function()
				g.m.model:SetAttribute("TwinsCall", nil)
			end)
			X.say(inst, "They've come apart, and they can't find each other. Now!", "good")
			K.open(inst, boss, g, T.openLast)
		end)
		return all + T.openLast
	end

	function W.step(inst: any, room: any, boss: any, now: number)
		local g = boss.twins
		if not g then
			return
		end
		g.m.busyUntil = math.huge
		if not K.alive(inst, g) then
			W.free(inst, boss)
			return
		end
		local s = short(inst, room, g)
		local dt = math.clamp(now - (g.lastStep or now), 0, 0.5)
		g.lastStep = now
		if room.holdUntil or (g.m.inertUntil or 0) > now or not s then
			g.nextAt = math.max(g.nextAt or 0, now + 1)
			g.nearFrom = nil
			return
		end
		s.busyUntil = math.huge
		if s.hum.Health ~= g.m.hum.Health then
			s.hum.Health = g.m.hum.Health
		end
		local here = X.playersAt(inst)
		if #here == 0 then
			return
		end
		K.once(inst, g, "start", "Hurt either one and both feel it. But only while they're apart! Short follows you: lead him away from Long.", nil)
		local stage = math.clamp(boss.phase or 1, 1, 3)
		local near, first = here[1], here[1]
		for _, p in here do
			near = if flat(p.at, g.shortAt) < flat(near.at, g.shortAt) then p else near
			first = if flat(p.at, g.at) < flat(first.at, g.at) then p else first
		end
		K.turn(g, first.at, 0.2)
		if g.tenth then
			return
		end
		if stage >= 3 then
			g.nextAt = now + calls(inst, room, boss, g)
			return
		end
		-- (he trots after whoever is closest)
		if not g.whole and now >= (g.hopUntil or 0) and now >= (g.openUntil or 0) then
			local d = toward(g.shortAt, near.at)
			if flat(near.at, g.shortAt) > 9 then
				g.shortAt += d * ((if inst.measureHelp == "tc_watched" then T.short * 0.75 else T.short) * dt)
			end
			K.put(s, g.shortAt, g.shortUp, d)
		end
		-- together, or apart
		local dist = flat(g.at, g.shortAt)
		if dist < T.join and now >= (g.nextJoin or 0) and not g.whole and now >= (g.hopUntil or 0) then
			g.nearFrom = g.nearFrom or now
			if now - g.nearFrom >= T.joinFor then
				g.whole = true
				g.nextAt = now + whole(inst, room, g)
				return
			end
			K.once(inst, g, "near", "Short is getting too close to Long. Lead him off!", "danger")
		elseif dist >= T.join then
			g.nearFrom = nil
		end
		pcall(function()
			g.m.model:SetAttribute("TwinsNear", math.floor(dist))
		end)
		if stage >= 2 then
			K.once(inst, g, "trade", "They've traded! Long guards his own feet now, and Short reaches across the room!", "danger")
		end
		if now < (g.nextAt or 0) or g.whole then
			return
		end
		g.plantAt = g.plantAt or now + T.plant.first
		g.bag += 1
		local took
		local far, close = { "lanes", "prick", "comb" }, "stomp"
		if now >= g.plantAt then
			g.plantAt = now + T.plant.every
			took = plant(inst, room, g, here)
		elseif g.bag % 3 == 0 then
			-- (whichever of them only reaches feet)
			if stage >= 2 then
				took = DO[close](inst, room, g, g.at, g.m, 0, stage)
			elseif g.bag % 2 == 0 then
				took = hop(inst, room, g, here)
			else
				took = DO[close](inst, room, g, g.shortAt, s, 0, stage)
			end
		else
			local what = far[(math.floor(g.bag / 3) + g.bag) % 3 + 1]
			took = if stage >= 2 then DO[what](inst, room, g, g.shortAt, s, 13, stage) else DO[what](inst, room, g, g.at, g.m, T.foot, stage)
		end
		K.seen(g, here)
		g.nextAt = now + took + math.max(0.3, T.gap[stage] - 1.2)
	end

	function W.line(_inst: any, boss: any): string
		local g = boss.twins
		if g and g.tenth then
			return if g.seen10 then "Long and Short: apart for good" else "LONG: get in. SHORT: get out"
		end
		return if g and (g.whole or g.nearFrom) then "Long and Short: together! Lead Short away" else "Long and Short: keep them apart"
	end
	function W.free(_inst: any, boss: any)
		local g = boss.twins
		if g then
			K.sweep(g)
			if g.s and X.hpOf(g.m) <= 0 and X.hpOf(g.s) > 0 then
				g.s.guard = nil
				g.s.hum.Health = 0
			end
		end
	end
	return W
end

return Twins
