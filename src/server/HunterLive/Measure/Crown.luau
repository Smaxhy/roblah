--[[
	THE EMPTY CROWN (server/HunterLive/Measure; act 4, the fourth floor). A Monarch with nobody in it, made after
	you: it has your Ultimate. And its floor is dark, with one lamp.

	THE LAMP. Whoever walks up to it carries it (a friend without a crown first: theirs is the lamp). In its light
	the armor can be hurt; outside of it a blow finds nobody in there and does a fifth. Every so often the Crown
	steps out of the light, and somebody has to bring the light after it. Set down, the lamp stays lit.

	YOUR ULTIMATE. It raises it, slowly, by its name. Three blows from in the light while it does, and it drops it
	and stands open. Otherwise it comes down: round it, or through the room, as yours does.

		edict   a wide cut in front of it       march   it runs a line through somebody      court   four blots round each of you
		kneel   out from it, then in to it
	FROM HALF it puts the lamp out now and then: it is lit again somewhere else, under a tall light. Fetch it.
	THE LAST TENTH: "Which of these are you?" Five lights on the floor, one of them warm. Stand in the warm one,
	three times. Then it knows whose crown it isn't, and stands open.
]]
local Crown = {}
local V3 = Vector3.new

Crown.TUNE = {
	light = 32, wide = 42, take = 8, dark = 0.2,
	away = { first = 10, every = 13, mark = 1.0 },
	mine = { first = 17, every = 25, wind = 3.4, blows = 3, open = 3.5 },
	snuff = { first = 8, every = 22 },
	gap = { 2.3, 1.9, 1.7 },
	share = { edict = 2.0, march = 1.8, court = 1.4, kneel = 1.9, mine = 3.0, ask = 2.4, away = 1.2 },
	most = { blow = 0.33, mine = 0.5, ask = 0.36 },
	ask = { n = 3, beat = 4.0, mark = 3.0, r = 9 },
	openLast = 6,
	keep = { 0.095, 0.03, 26 },
}

function Crown.install(X: any, Kit: any): any
	local W: any = {}
	local T = Crown.TUNE
	local K = Kit.new(X, "CrownDoes", T)
	local flat, toward = K.flat, K.toward
	local BRASS, LIT, GLASS = Color3.fromRGB(196, 152, 78), Color3.fromRGB(255, 226, 160), Color3.fromRGB(255, 240, 206)
	local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
	local LONG = { beam = true, projectile = true, dash = true, chain = true, volley = true, wave = true, blink = true }

	-- the lamp: a brass foot, a glass, a ring to carry it by, and how far it reaches drawn on the floor
	local function lamp(inst: any, g: any)
		local L: any = { parts = {} }
		local function put(name: string, size: Vector3, off: CFrame, color: Color3, o: any?)
			table.insert(L.parts, { K.part(inst, g, name, size, CFrame.new(0, -400, 0), color, o), off })
		end
		put("LampFoot", V3(0.5, 2.2, 2.2), CFrame.new(0, 0.3, 0) * UPRIGHT, BRASS, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal })
		put("LampGlass", V3(2, 2.6, 2), CFrame.new(0, 1.8, 0), GLASS, { Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Transparency = 0.1 })
		put("LampCap", V3(0.5, 1.9, 1.9), CFrame.new(0, 3.2, 0) * UPRIGHT, BRASS, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal })
		put("LampRing", V3(0.3, 1.2, 1.2), CFrame.new(0, 3.9, 0) * CFrame.Angles(0, math.rad(90), 0), BRASS, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal })
		pcall(function()
			local l = Instance.new("PointLight")
			l.Range, l.Brightness, l.Color, l.Shadows = g.reach + 14, 2.6, LIT, false
			l.Parent = L.parts[2][1]
			L.light = l
		end)
		-- (its reach: a ring of short brass marks, laid round it)
		L.ring = {}
		for i = 1, 24 do
			L.ring[i] = K.part(inst, g, "LampReach", V3(2.6, 0.12, 0.3), CFrame.new(0, -400, 0), LIT, { Material = Enum.Material.Neon, Transparency = 0.45 })
		end
		return L
	end
	local function putLamp(g: any, at: Vector3, floorY: number, carried: boolean)
		local L = g.lamp
		g.lampAt = V3(at.X, floorY, at.Z)
		local base = CFrame.new(at.X, if carried then at.Y + 2.4 else floorY, at.Z)
		pcall(function()
			for _, q in L.parts do
				q[1].CFrame = base * q[2]
			end
			for i, p in L.ring do
				local a = i / #L.ring * math.pi * 2
				p.CFrame = CFrame.new(at.X + math.cos(a) * g.reach, floorY + 0.14, at.Z + math.sin(a) * g.reach) * CFrame.Angles(0, -a + math.pi / 2, 0)
			end
		end)
	end
	local function lit(g: any, at: Vector3): boolean
		return g.lampAt ~= nil and not g.out and flat(at, g.lampAt) <= g.reach
	end
	W.lit = lit
	-- the room's own lights: down, while it stands
	local function dim(inst: any, room: any, g: any)
		g.lights = {}
		local c, s = room.layout.center, room.layout.size
		pcall(function()
			for _, l in inst.layout.model:GetDescendants() do
				if l:IsA("Light") and l.Parent and l.Parent:IsA("BasePart") then
					local p = l.Parent.Position
					if math.abs(p.X - c.X) < s.X / 2 + 8 and math.abs(p.Z - c.Z) < s.Y / 2 + 8 then
						table.insert(g.lights, { l, l.Brightness })
						l.Brightness *= 0.16
					end
				end
			end
		end)
	end
	-- whose it copies: the name and the shape of the leader's Ultimate
	local function mineOf(inst: any): any
		local player = inst.host
		local session = player and X.H.sessions[player]
		local life = session and X.L.lifeOf(session)
		local bar = life and X.L.barOf and X.L.barOf(session, life, X.L.classOf and X.L.classOf(life)) or {}
		local out = { name = "Your Ultimate", kind = "aoe" }
		pcall(function()
			local Abilities = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Abilities")) :: any
			local ab = bar.G and Abilities.byId[bar.G]
			if ab then
				out = { name = ab.name or out.name, kind = tostring(ab.kind) }
			end
		end)
		return out
	end

	function W.boss(inst: any, room: any, boss: any)
		local g = K.stand(room, boss, "crown")
		boss.empty = g
		g.reach = if inst.measureHelp == "tc_oil" then T.wide else T.light
		g.mine = mineOf(inst)
		g.lamp = lamp(inst, g)
		local c = room.layout.center
		putLamp(g, c + g.face * (room.layout.size.Y * 0.2), room.layout.floorY, false)
		dim(inst, room, g)
		local under = g.m.guard or X.H.guardHit
		g.m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local now = os.clock()
			local seen = lit(g, g.at) or g.tenth
			if not seen then
				amount *= T.dark
			end
			local got, soaked = under(x, amount, crit, life)
			if got > 0 and seen and g.raising and life and (x.byCast or x.byBlow) and now >= (g.lastRaise or 0) + 0.12 then
				g.lastRaise = now
				g.raising += 1
			end
			return K.keep(boss, g, got, now), soaked
		end
	end

	local DO: any = {}
	W.blows = DO
	function DO.edict(inst: any, _room: any, g: any, here: { any }, stage: number): number
		K.show(g.m, "edict", 1.15)
		local n = if stage >= 2 then 3 else 2
		for k = 0, n - 1 do
			K.later(inst, g, k * 0.85, function()
				local all = X.playersAt(inst)
				local p = all[(g.bag + k) % math.max(1, #all) + 1] or here[1]
				K.tele(inst, "cone", g.at, K.blow("edict", { radius = 60, angle = 84, dir = toward(g.at, p.at, g.face) }), 1.15, g.m)
			end)
		end
		return n * 0.85 + 0.8
	end
	function DO.march(inst: any, room: any, g: any, here: { any }, stage: number): number
		-- (it goes where the line goes; and it can be led into the light)
		K.show(g.m, "march", 1.05)
		local n = if stage >= 2 then 2 else 1
		local c, s = room.layout.center, room.layout.size
		for k = 0, n - 1 do
			K.later(inst, g, k * 1.5, function()
				local far = here[1]
				for _, p in X.playersAt(inst) do
					far = if flat(p.at, g.at) > flat(far.at, g.at) then p else far
				end
				local dir = toward(g.at, far.at, g.face)
				local to = g.at + dir * math.clamp(flat(g.at, far.at) + 14, 24, 80)
				to = V3(math.clamp(to.X, c.X - s.X / 2 + 14, c.X + s.X / 2 - 14), room.layout.floorY, math.clamp(to.Z, c.Z - s.Y / 2 + 14, c.Z + s.Y / 2 - 14))
				K.tele(inst, "line", g.at, K.blow("march", { dir = toward(g.at, to, dir), length = math.max(10, flat(g.at, to)), width = 14 }), 1.05, g.m)
				K.later(inst, g, 1.05, function()
					K.move(g, to)
				end)
			end)
		end
		return n * 1.5 + 0.5
	end
	function DO.court(inst: any, room: any, g: any, _here: { any }, stage: number): number
		K.show(g.m, "court", 1.15)
		local n = if stage >= 2 then 3 else 2
		for k = 0, n - 1 do
			K.later(inst, g, k * 0.9, function()
				for i, p in X.playersAt(inst) do
					if i <= 4 then
						for q = 0, 3 do
							local a = math.rad(90 * q + (if k % 2 == 0 then 0 else 45))
							K.tele(inst, "circle", V3(p.at.X + math.cos(a) * 11, room.layout.floorY, p.at.Z + math.sin(a) * 11), K.blow("court", { radius = 7.5 }), 1.15, g.m)
						end
						if k % 2 == 1 then
							K.tele(inst, "circle", V3(p.at.X, room.layout.floorY, p.at.Z), K.blow("court", { radius = 5 }), 1.15, g.m)
						end
					end
				end
			end)
		end
		return n * 0.9 + 0.8
	end
	function DO.kneel(inst: any, _room: any, g: any, _here: { any }, stage: number): number
		K.show(g.m, "kneel", 1.1)
		K.tele(inst, "ring", g.at, K.blow("kneel", { radius = 46, inner = 20 }), 1.15, g.m)
		K.later(inst, g, 0.95, function()
			K.tele(inst, "circle", g.at, K.blow("kneel", { radius = 21 }), 1.15, g.m)
		end)
		if stage >= 2 then
			K.later(inst, g, 1.9, function()
				K.tele(inst, "ring", g.at, K.blow("kneel", { radius = 46, inner = 20 }), 1.1, g.m)
			end)
			return 3
		end
		return 2.1
	end
	-- out of the light: the place furthest from the lamp nobody stands in
	function DO.away(inst: any, room: any, g: any, here: { any }): number
		local c, s = room.layout.center, room.layout.size
		local best, far = nil, -1
		for _, q in { { -1, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { 0, -1 }, { 0, 1 } } do
			local at = V3(c.X + q[1] * s.X * 0.25, room.layout.floorY, c.Z + q[2] * s.Y * 0.23)
			local n = flat(at, g.lampAt or c)
			for _, p in here do
				n -= if flat(p.at, at) < 12 then 30 else 0
			end
			if n > far then
				best, far = at, n
			end
		end
		K.show(g.m, "away", T.away.mark)
		K.tele(inst, "circle", best, K.blow("away", { radius = 12 }), T.away.mark, g.m)
		K.later(inst, g, T.away.mark, function()
			K.move(g, best)
			K.once(inst, g, "away", "It stepped out of the light. Out there nobody's in that armor: bring the lamp to it!", nil)
		end)
		return T.away.mark + 0.4
	end
	-- your Ultimate
	function DO.mine(inst: any, room: any, boss: any, g: any): number
		local M = T.mine
		g.raised = (g.raised or 0) + 1
		g.raising = 0
		K.show(g.m, "mine", M.wind)
		X.say(inst, string.format("It raises %s. That's YOURS! Light on it, and hit it %d times!", g.mine.name, M.blows), "danger")
		local from = os.clock()
		local at = g.at
		local open = false
		local function check()
			K.later(inst, g, 0.1, function()
				if open or not g.raising then
					return
				end
				if g.raising >= M.blows then
					open = true
					g.raising = nil
					g.dropped = (g.dropped or 0) + 1
					g.nextAt = os.clock() + M.open
					X.say(inst, "It dropped it! Now!", "good")
					K.open(inst, boss, g, M.open)
				elseif os.clock() - from < M.wind - 1.3 then
					check()
				end
			end)
		end
		check()
		K.later(inst, g, M.wind - 1.3, function()
			if open then
				return
			end
			g.raising = nil
			g.cast = (g.cast or 0) + 1
			if LONG[g.mine.kind] then
				local d0 = toward(at, (X.playersAt(inst)[1] or { at = at + g.face }).at, g.face)
				local a0 = math.atan2(d0.Z, d0.X)
				for k = -1, 1 do
					local a = a0 + k * math.rad(34)
					K.tele(inst, "line", at, K.blow("mine", { dir = V3(math.cos(a), 0, math.sin(a)), length = 120, width = 22 }), 1.3, g.m)
				end
			else
				K.tele(inst, "ring", at, K.blow("mine", { radius = 62, inner = 15 }), 1.3, g.m)
			end
		end)
		return M.wind + 0.6
	end
	-- FROM HALF: the lamp goes out, and is lit again a long way off
	local function snuff(inst: any, room: any, g: any)
		local c, s = room.layout.center, room.layout.size
		g.snuffed = (g.snuffed or 0) + 1
		local best, far = c, -1
		for i, q in { { -1, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 } } do
			local at = V3(c.X + q[1] * s.X * 0.3, room.layout.floorY, c.Z + q[2] * s.Y * 0.28)
			local n = flat(at, g.at) + (g.snuffed * i) % 5
			if n > far then
				best, far = at, n
			end
		end
		g.carrier, g.noTake = nil, os.clock() + 0.6
		putLamp(g, best, room.layout.floorY, false)
		X.say(inst, "It blew the lamp out! It's lit again over there. Fetch it!", "danger")
		pcall(function()
			local beam = K.part(inst, g, "LampCall", V3(40, 1.6, 1.6), CFrame.new(best + V3(0, 20, 0)) * UPRIGHT, LIT, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.55 })
			g.callBeam = beam
		end)
	end
	-- THE LAST TENTH
	local function ask(inst: any, room: any, boss: any, g: any): number
		local Q = T.ask
		g.tenth, g.raising = true, nil
		local c, s = room.layout.center, room.layout.size
		local mid = V3(c.X, room.layout.floorY, c.Z)
		K.show(g.m, "ask", Q.n * Q.beat)
		K.tele(inst, "circle", mid, K.blow("away", { radius = 12 }), 1.1, g.m)
		K.later(inst, g, 1.1, function()
			K.move(g, mid)
		end)
		X.say(inst, "It takes its crown off and holds it out. \"WHICH OF THESE ARE YOU?\" One light is warm. Stand in it!", "danger")
		for k = 1, Q.n do
			K.later(inst, g, 1.6 + (k - 1) * Q.beat, function()
				local warm = (g.bag * 3 + k * 2) % 5 + 1
				local rings, truth = {}, nil
				for i = 1, 5 do
					local a = math.rad(72 * i + 25 * k)
					local r = math.min(s.X, s.Y) * 0.25
					local at = V3(mid.X + math.cos(a) * r, mid.Y, mid.Z + math.sin(a) * r)
					local col = if i == warm then LIT else Color3.fromRGB(120, 140, 190)
					truth = if i == warm then at else truth
					for q = 1, 14 do
						local b = q / 14 * math.pi * 2
						table.insert(rings, K.part(inst, g, "AskRing", V3(3.2, 0.14, 0.5), CFrame.new(at.X + math.cos(b) * Q.r, at.Y + 0.16, at.Z + math.sin(b) * Q.r) * CFrame.Angles(0, -b + math.pi / 2, 0), col, { Material = Enum.Material.Neon, Transparency = if i == warm then 0.1 else 0.5 }))
					end
					if i == warm then
						table.insert(rings, K.part(inst, g, "AskLight", V3(26, 1.3, 1.3), CFrame.new(at + V3(0, 13, 0)) * UPRIGHT, LIT, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.6 }))
					end
				end
				g.warm = truth
				K.later(inst, g, Q.mark, function()
					for _, p in X.playersAt(inst) do
						if flat(p.at, truth) > Q.r + 1 then
							g.missed = (g.missed or 0) + 1
							K.tele(inst, "circle", V3(p.at.X, room.layout.floorY, p.at.Z), K.blow("ask", { radius = 8 }), 0.7, g.m)
						else
							g.right = (g.right or 0) + 1
						end
					end
				end)
				task.delay(Q.mark + 0.4, function()
					for _, p in rings do
						pcall(function()
							p:Destroy()
						end)
					end
				end)
			end)
		end
		local all = 1.6 + Q.n * Q.beat + 0.5
		K.later(inst, g, all, function()
			g.seen10 = true
			X.say(inst, "It puts the crown down on the floor in front of you. There's nobody in there. Finish it!", "good")
			K.open(inst, boss, g, T.openLast)
		end)
		return all + T.openLast
	end

	function W.step(inst: any, room: any, boss: any, now: number)
		local g = boss.empty
		if not g then
			return
		end
		g.m.busyUntil = math.huge
		local here = X.playersAt(inst)
		-- the lamp: carried, or waiting for somebody
		local held = nil
		for _, p in here do
			if p.player == g.carrier then
				held = p
			end
		end
		if held then
			putLamp(g, held.at, room.layout.floorY, true)
		else
			if g.carrier and g.lampAt then
				putLamp(g, g.lampAt, room.layout.floorY, false)
			end
			g.carrier = nil
			if now >= (g.noTake or 0) then
				-- (whoever has no crown of their own carries it, if they are there as well)
				local best, score = nil, math.huge
				for _, p in here do
					local d = flat(p.at, g.lampAt)
					local life = X.L.lifeOf(X.H.sessions[p.player])
					local n = d + (if life and X.Arc.climb and X.Arc.climb.crowned(life) then 20 else 0)
					if d <= T.take and n < score then
						best, score = p, n
					end
				end
				if best then
					g.carrier = best.player
					g.taken = (g.taken or 0) + 1
					if g.callBeam then
						pcall(function()
							g.callBeam:Destroy()
						end)
						g.callBeam = nil
					end
				end
			end
		end
		if room.holdUntil or (g.m.inertUntil or 0) > now then
			g.nextAt = math.max(g.nextAt or 0, now + 1)
			return
		end
		if #here == 0 then
			return
		end
		K.once(inst, g, "start", "It's dark up here, and there's one lamp. The Crown can only be hurt in its light.", nil)
		local near = here[1]
		for _, p in here do
			near = if flat(p.at, g.at) < flat(near.at, g.at) then p else near
		end
		K.turn(g, near.at, 0.24)
		if g.tenth then
			return
		end
		local stage = math.clamp(boss.phase or 1, 1, 3)
		if stage >= 3 then
			g.nextAt = now + ask(inst, room, boss, g)
			return
		end
		if now < (g.nextAt or 0) or now < (g.openUntil or 0) then
			return
		end
		g.awayAt = g.awayAt or now + T.away.first
		g.mineAt = g.mineAt or now + T.mine.first
		if stage >= 2 then
			g.snuffAt = g.snuffAt or now + T.snuff.first
		end
		g.bag += 1
		local took
		if g.snuffAt and now >= g.snuffAt then
			g.snuffAt = now + T.snuff.every
			snuff(inst, room, g)
			took = 0.6
		elseif now >= g.mineAt then
			g.mineAt = now + T.mine.every
			took = DO.mine(inst, room, boss, g)
		elseif now >= g.awayAt then
			g.awayAt = now + T.away.every
			took = DO.away(inst, room, g, here)
		else
			g.turnN = (g.turnN or 0) + 1
			local what = ({ "edict", "court", "march", "kneel", "court", "edict", "kneel", "march" })[(g.turnN - 1) % 8 + 1]
			took = DO[what](inst, room, g, here, stage)
		end
		K.seen(g, here)
		if g.nextAt == nil or g.nextAt < now + took then
			g.nextAt = now + took + math.max(0.3, T.gap[stage] - 1.2)
		end
	end

	function W.line(_inst: any, boss: any): string
		local g = boss.empty
		if g and g.tenth then
			return if g.seen10 then "The Empty Crown: nobody in there" else "The Empty Crown: stand in the warm light"
		end
		return if g and g.raising then "The Empty Crown: hit it before it throws your Ultimate!" elseif g and not lit(g, g.at) then "The Empty Crown: bring the lamp to it" else "The Empty Crown: it's in the light. Hit it"
	end
	function W.free(_inst: any, boss: any)
		local g = boss.empty
		if g then
			for _, q in g.lights or {} do
				pcall(function()
					q[1].Brightness = q[2]
				end)
			end
			g.lights = {}
			K.sweep(g)
		end
	end
	return W
end

return Crown
