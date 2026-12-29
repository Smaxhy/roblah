--[[
	THE GATEWRIGHT (server/HunterLive/Measure; act 4, the last floor). It built every Gate there is. It builds more
	of them while you fight it, and it opens them under you.

	ITS GATES. Up to MOST stand round the room, each an arch with a light in it.
		you walk into one      and come out behind the Gatewright. It has turned its back on that one: for a few
		                       seconds it stands open (once every so often for each of you; the Gate falls in after)
		it opens one under you marked first: stay, and you are dropped out of another one, a little hurt
		it strikes through one the blow comes out of every Gate at once, a lane right across the room from each
	FROM THE FRONT its stone apron takes most of a blow. From behind there is none: go round it, or through.
		maul     down in front of it, then the ground round that      compass   two circles drawn with its dividers
		keystone stones out of the ceiling, one on each of you, then where you go
	FROM HALF it builds faster, and strikes through twice.
	THE LAST TENTH: "This room was never finished." The floor goes, ring by ring, from the walls in; and then all of
	it at once. What stands in a Gate stays standing. After that it has nothing to build with, and stands open.
]]
local Wright = {}
local V3 = Vector3.new

Wright.TUNE = {
	front = 0.35, most = { blow = 0.33, through = 0.35, fall = 0.4, drop = 0.16 },
	gates = 4, build = { first = 4, every = { 11, 7.5 } }, reach = 6.5, use = 9, open = 3.2,
	drop = { first = 12, every = 15, mark = 1.25, r = 9 },
	through = { first = 15, every = { 17, 14 } },
	gap = { 2.3, 1.9, 1.7 },
	share = { maul = 2.1, compass = 1.7, keystone = 1.4, through = 2.1, fall = 2.5, drop = 1.0 },
	fall = { rings = 3, beat = 1.5, mark = 1.35, last = 3.4, r = 8 },
	openLast = 6,
	keep = { 0.095, 0.03, 30 },
}

function Wright.install(X: any, Kit: any): any
	local W: any = {}
	local T = Wright.TUNE
	local K = Kit.new(X, "WrightDoes", T)
	local flat, toward = K.flat, K.toward
	local STONE, GREY, BRASS, LIT = Color3.fromRGB(168, 164, 156), Color3.fromRGB(126, 124, 126), Color3.fromRGB(196, 152, 78), Color3.fromRGB(226, 232, 255)

	-- an arch: two piers of three stones, five over it, and what is through it
	local function arch(inst: any, g: any, at: Vector3, face: Vector3): any
		local base = CFrame.lookAt(at, at + face)
		local G: any = { at = at, face = face, parts = {} }
		local function put(name: string, size: Vector3, off: CFrame, color: Color3, o: any?)
			table.insert(G.parts, K.part(inst, g, name, size, base * off, color, o))
		end
		for s = -1, 1, 2 do
			for i = 0, 2 do
				put("GateStone", V3(2.4, 3.1, 2.6), CFrame.new(s * 5.4, 1.6 + i * 3.2, 0), if i % 2 == 0 then STONE else GREY, { Material = Enum.Material.Slate })
			end
			put("GateFoot", V3(3, 0.6, 3.2), CFrame.new(s * 5.4, 0.3, 0), BRASS, { Material = Enum.Material.Metal })
		end
		for i = 0, 4 do
			local a = math.rad(18 + 36 * i)
			put("GateStone", V3(2.4, 3.2, 2.6), CFrame.new(math.cos(a) * 5.4, 9.6 + math.sin(a) * 5.4, 0) * CFrame.Angles(0, 0, a), if i == 2 then BRASS elseif i % 2 == 0 then GREY else STONE, { Material = Enum.Material.Slate })
		end
		put("GateLight", V3(0.3, 9, 9), CFrame.new(0, 7.6, 0) * CFrame.Angles(0, math.rad(90), 0), LIT, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.35 })
		put("GateSill", V3(8.4, 0.12, 7), CFrame.new(0, 0.12, 0), LIT, { Material = Enum.Material.Neon, Transparency = 0.6 })
		return G
	end
	local function drop(g: any, G: any)
		for i, q in g.gates do
			if q == G then
				table.remove(g.gates, i)
				break
			end
		end
		for _, p in G.parts do
			pcall(function()
				p:Destroy()
			end)
		end
	end
	local function spots(room: any): { { any } }
		local c, s = room.layout.center, room.layout.size
		local out = {}
		for i, q in { { -0.34, -0.3 }, { 0.34, 0.3 }, { 0.34, -0.3 }, { -0.34, 0.3 }, { 0, 0.36 }, { 0.38, 0 }, { -0.38, 0 } } do
			local at = V3(c.X + q[1] * s.X, room.layout.floorY, c.Z + q[2] * s.Y)
			out[i] = { at, toward(at, V3(c.X, at.Y, c.Z)) }
		end
		return out
	end
	function W.build(inst: any, room: any, g: any): boolean
		local most = T.gates
		if #g.gates >= most then
			return false
		end
		local best, far = nil, -1
		for i, q in spots(room) do
			local n = flat(q[1], g.at) * 0.3 + (g.built * 7 + i * 5) % 11
			for _, G in g.gates do
				n -= if flat(G.at, q[1]) < 10 then 1000 else 0
			end
			n -= if flat(q[1], g.at) < 16 then 500 else 0
			if n > far then
				best, far = q, n
			end
		end
		if not best or far < 0 then
			return false
		end
		g.built += 1
		table.insert(g.gates, arch(inst, g, best[1], best[2]))
		return true
	end

	function W.boss(inst: any, room: any, boss: any)
		local g = K.stand(room, boss, "gatewright")
		boss.wright = g
		g.gates, g.built, g.used = {}, 0, {}
		g.markK = if inst.measureHelp == "tc_chalk" then 0.45 else 0
		local under = g.m.guard or X.H.guardHit
		g.m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			local now = os.clock()
			if now >= (g.openUntil or 0) then
				-- (from in front of it: stone. `life` is whose blow it is)
				for _, p in X.playersAt(inst) do
					local session = X.H.sessions[p.player]
					if life and session and X.L.lifeOf(session) == life then
						if toward(g.at, p.at, g.face):Dot(g.face) > 0.15 then
							amount *= T.front
							g.stone = (g.stone or 0) + 1
							K.once(inst, g, "front", "Its apron is solid stone! Go round behind it, or walk into one of its Gates.", nil)
						end
					end
				end
			end
			local got, soaked = under(x, amount, crit, life)
			return K.keep(boss, g, got, now), soaked
		end
	end

	-- somebody comes out of somewhere else
	local function send(player: Player, to: Vector3, look: Vector3)
		pcall(function()
			local ch = player.Character
			local p = to + V3(0, 3.2, 0)
			ch:PivotTo(CFrame.lookAt(p, p + look))
			ch.PrimaryPart.AssemblyLinearVelocity = V3(0, 0, 0)
		end)
	end
	local function behind(room: any, g: any): Vector3
		local c, s = room.layout.center, room.layout.size
		local at = g.at - g.face * 17
		return V3(math.clamp(at.X, c.X - s.X / 2 + 8, c.X + s.X / 2 - 8), room.layout.floorY, math.clamp(at.Z, c.Z - s.Y / 2 + 8, c.Z + s.Y / 2 - 8))
	end
	-- through one of its Gates, by your own choice
	local function through(inst: any, room: any, boss: any, g: any, p: any, G: any, now: number)
		g.used[p.player] = now + T.use
		g.went = (g.went or 0) + 1
		local to = behind(room, g)
		send(p.player, to, toward(to, g.at, g.face))
		local w = X.L.walking[p.player]
		if w then
			w.invulnUntil = math.max(w.invulnUntil or 0, now + 0.8)
		end
		drop(g, G)
		if not g.tenth then
			g.noTurnUntil = now + T.open
			K.once(inst, g, "went", "Out behind it! There's no stone on its back.", "good")
			K.open(inst, boss, g, T.open)
			g.nextAt = math.max(g.nextAt or 0, now + T.open)
		end
	end
	W.through = through

	local DO: any = {}
	W.blows = DO
	function DO.maul(inst: any, _room: any, g: any, here: { any }, stage: number): number
		K.show(g.m, "maul", 1.15)
		local n = if stage >= 2 then 2 else 1
		for k = 0, n - 1 do
			K.later(inst, g, k * 1.7, function()
				local all = X.playersAt(inst)
				local p = all[(g.bag + k) % math.max(1, #all) + 1] or here[1]
				local at = g.at + toward(g.at, p.at, g.face) * 15
				K.tele(inst, "circle", at, K.blow("maul", { radius = 16 }), 1.15, g.m)
				K.later(inst, g, 0.8, function()
					K.tele(inst, "ring", at, K.blow("maul", { radius = 34, inner = 16 }), 1.1, g.m)
				end)
			end)
		end
		return n * 1.7 + 0.6
	end
	function DO.compass(inst: any, room: any, g: any, here: { any }, stage: number): number
		-- (one foot of the dividers on somebody, the other goes round: a ring, and the point it stands on)
		K.show(g.m, "compass", 1.2)
		local n = if stage >= 2 then 3 else 2
		for k = 0, n - 1 do
			K.later(inst, g, k * 1.0, function()
				local all = X.playersAt(inst)
				local p = all[(g.bag + k) % math.max(1, #all) + 1] or here[1]
				local at = V3(p.at.X, room.layout.floorY, p.at.Z)
				if k % 2 == 0 then
					K.tele(inst, "circle", at, K.blow("compass", { radius = 7 }), 1.2, g.m)
					K.tele(inst, "ring", at, K.blow("compass", { radius = 27, inner = 17 }), 1.2, g.m)
				else
					K.tele(inst, "ring", at, K.blow("compass", { radius = 18, inner = 7 }), 1.2, g.m)
				end
			end)
		end
		return n * 1.0 + 0.8
	end
	function DO.keystone(inst: any, room: any, g: any, _here: { any }, stage: number): number
		K.show(g.m, "keystone", 1.1)
		local n = if stage >= 2 then 5 else 4
		for k = 0, n - 1 do
			K.later(inst, g, k * 0.5, function()
				for i, p in X.playersAt(inst) do
					if i <= 4 then
						local to = if k % 2 == 1 then K.lead(g, p, 12) else p.at
						K.tele(inst, "circle", V3(to.X, room.layout.floorY, to.Z), K.blow("keystone", { radius = 8.5 }), 1.1, g.m)
					end
				end
			end)
		end
		return n * 0.5 + 0.8
	end
	-- a Gate under you
	function DO.drop(inst: any, room: any, g: any, here: { any }): number
		if #g.gates == 0 then
			return 0.1
		end
		local D = T.drop
		local mark = D.mark + g.markK
		K.show(g.m, "drop", mark)
		K.once(inst, g, "drop", "It's opening one under your feet. Get off it!", "danger")
		for i, p in here do
			if i <= 3 then
				local at = V3(p.at.X, room.layout.floorY, p.at.Z)
				K.tele(inst, "circle", at, K.blow("drop", { radius = D.r }), mark, g.m)
				K.later(inst, g, mark, function()
					for _, q in X.playersAt(inst) do
						if q.player == p.player and flat(q.at, at) <= D.r then
							local G = g.gates[(g.bag + i) % math.max(1, #g.gates) + 1]
							if G then
								g.fell = (g.fell or 0) + 1
								g.used[q.player] = os.clock() + 2.5
								send(q.player, V3(G.at.X, room.layout.floorY, G.at.Z) + G.face * 10, G.face)
								local w = X.L.walking[q.player]
								if w then
									w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + 0.9)
								end
							end
						end
					end
				end)
			end
		end
		return mark + 0.5
	end
	-- out of all of them at once
	function DO.through(inst: any, room: any, g: any, stage: number): number
		if #g.gates == 0 then
			return 0.1
		end
		K.show(g.m, "through", 1.4)
		K.once(inst, g, "through", "It struck INTO a Gate. It comes out of all of them!", "danger")
		local n = if stage >= 2 then 2 else 1
		g.struck = (g.struck or 0) + 1
		for k = 0, n - 1 do
			K.later(inst, g, k * 1.7, function()
				for _, G in g.gates do
					local dir = G.face
					if k == 1 then
						-- (the second time from each at whoever is nearest to it)
						local near = nil
						for _, p in X.playersAt(inst) do
							near = if not near or flat(p.at, G.at) < flat(near, G.at) then p.at else near
						end
						dir = if near then toward(G.at, near, G.face) else dir
					end
					K.tele(inst, "line", V3(G.at.X, room.layout.floorY, G.at.Z) + dir * 5, K.blow("through", { dir = dir, length = 130, width = 15 }), 1.4, g.m)
				end
			end)
		end
		return n * 1.7 + 0.5
	end
	-- THE LAST TENTH
	local function unfinished(inst: any, room: any, boss: any, g: any): number
		local F = T.fall
		g.tenth = true
		local c, s = room.layout.center, room.layout.size
		local mid = V3(c.X, room.layout.floorY, c.Z)
		K.show(g.m, "fall", F.rings * F.beat + F.last)
		-- (four Gates, near the middle: there is one for everybody, whoever has used theirs or not)
		while g.gates[1] do
			drop(g, g.gates[1])
		end
		local r = math.min(s.X, s.Y) * 0.2
		for i = 0, 3 do
			local a = math.rad(45 + 90 * i)
			local at = V3(mid.X + math.cos(a) * r, mid.Y, mid.Z + math.sin(a) * r)
			table.insert(g.gates, arch(inst, g, at, toward(at, mid)))
		end
		g.stands = true -- (now they are to stand in, not to go through)
		X.say(inst, "\"THIS ROOM WAS NEVER FINISHED.\" The floor is going! What stands in a Gate stays standing!", "danger")
		local out = math.sqrt(s.X * s.X + s.Y * s.Y) / 2 + 6
		local from = r + 12
		for k = 1, F.rings do
			K.later(inst, g, 1.2 + (k - 1) * F.beat, function()
				local inner = out - (out - from) * k / F.rings
				K.tele(inst, "ring", mid, K.blow("fall", { radius = out, inner = inner }), F.mark, g.m)
			end)
		end
		local at = 1.2 + F.rings * F.beat
		K.later(inst, g, at, function()
			X.say(inst, "Into a Gate! Now!", "danger")
			g.lastFrom = os.clock()
			pcall(function()
				g.m.model:SetAttribute("WrightFalls", true)
			end)
			-- (where it is safe, drawn: a bright sill under each)
			for _, G in g.gates do
				table.insert(G.parts, K.part(inst, g, "GateSafe", V3(0.16, F.r * 2, F.r * 2), CFrame.new(G.at + V3(0, 0.16, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 226, 160), { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.55 }))
			end
		end)
		K.later(inst, g, at + F.last, function()
			for _, p in X.playersAt(inst) do
				local safe = false
				for _, G in g.gates do
					safe = safe or flat(p.at, G.at) <= F.r + 0.5
				end
				if safe then
					g.stood = (g.stood or 0) + 1
				else
					g.sank = (g.sank or 0) + 1
					K.tele(inst, "circle", V3(p.at.X, room.layout.floorY, p.at.Z), K.blow("fall", { radius = 12 }), 0.35, g.m)
				end
			end
		end)
		local all = at + F.last + 0.8
		K.later(inst, g, all, function()
			g.seen10 = true
			X.say(inst, "It has nothing left to build with. Now, all of you!", "good")
			K.open(inst, boss, g, T.openLast)
		end)
		return all + T.openLast
	end

	function W.step(inst: any, room: any, boss: any, now: number)
		local g = boss.wright
		if not g then
			return
		end
		g.m.busyUntil = math.huge
		if room.holdUntil or (g.m.inertUntil or 0) > now then
			g.nextAt = math.max(g.nextAt or 0, now + 1)
			return
		end
		local here = X.playersAt(inst)
		if #here == 0 then
			return
		end
		K.once(inst, g, "start", "It builds Gates. Walk into one, and you come out behind it, where there's no stone.", nil)
		local near = here[1]
		for _, p in here do
			near = if flat(p.at, g.at) < flat(near.at, g.at) then p else near
		end
		if now >= (g.noTurnUntil or 0) then
			K.turn(g, near.at, 0.075) -- (it is slow: you can get round it)
		end
		-- who has walked into one
		if not g.stands then
			for _, p in here do
				if now >= (g.used[p.player] or 0) then
					for _, G in g.gates do
						if flat(p.at, G.at) <= T.reach - 1.5 then
							through(inst, room, boss, g, p, G, now)
							break
						end
					end
				end
			end
		end
		if g.tenth then
			return
		end
		local stage = math.clamp(boss.phase or 1, 1, 3)
		if stage >= 3 then
			g.nextAt = now + unfinished(inst, room, boss, g)
			return
		end
		g.buildAt = g.buildAt or now + T.build.first
		if now >= g.buildAt then
			g.buildAt = now + T.build.every[stage]
			W.build(inst, room, g)
		end
		if now < (g.nextAt or 0) or now < (g.openUntil or 0) then
			return
		end
		g.dropAt = g.dropAt or now + T.drop.first
		g.throughAt = g.throughAt or now + T.through.first
		g.bag += 1
		local took
		if now >= g.throughAt and #g.gates > 0 then
			g.throughAt = now + T.through.every[stage]
			took = DO.through(inst, room, g, stage)
		elseif now >= g.dropAt and #g.gates > 0 then
			g.dropAt = now + T.drop.every
			took = DO.drop(inst, room, g, here)
		else
			g.turnN = (g.turnN or 0) + 1
			took = DO[({ "maul", "keystone", "compass" })[(g.turnN - 1) % 3 + 1]](inst, room, g, here, stage)
		end
		K.seen(g, here)
		g.nextAt = now + took + math.max(0.3, T.gap[stage] - 1.2)
	end

	function W.line(_inst: any, boss: any): string
		local g = boss.wright
		if g and g.tenth then
			return if g.seen10 then "The Gatewright: nothing left to build with" else "The Gatewright: stand in a Gate"
		end
		return "The Gatewright: get behind it, or go through a Gate"
	end
	function W.free(_inst: any, boss: any)
		local g = boss.wright
		if g then
			g.gates = {}
			K.sweep(g)
		end
	end
	return W
end

return Wright
