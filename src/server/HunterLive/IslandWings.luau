--[[
	ACT THREE, THE WINGS (BitLeveling, server; a part of IslandActs, for an island whose story has `wings`:
	Games/BitLeveling/IslandStory). The gate breaks at dusk and the queen opens her wings over the crater (film).
	Then the crew goes down the stair into the nest, and she beats them:

	  the wind         every quarter of a minute a gust comes up the whole stair. It is told `warn` seconds before
	                   (a hum, and the wax that shelters lights up). Behind the wax you are safe; anybody else is
	                   blown back up the stair. It hurts nobody. The swarm has to hold on too: for a few seconds
	                   after it they don't move and take more, so hiding and then striking is the way down
	  Miss Maud        hangs in the glass at the bottom. When the stair is clear the crew chooses, each at one of two
	                   boards, the most votes: BREAK HER OUT (everything down there wakes, and she comes with you), or
	                   GO ON QUIETLY (the queen is still asleep and starts with less Health; Miss Maud stays)

		IslandWings.install(ctx, A, help) -> W
		W.step(now)             with every step of the operation
		W.hold(dt)              a film runs: its clocks stand still
		W.below(now) -> bool    the stair is clear: true while something is still to be decided there
		W.view(player, v)       what the HUD says
		W.clear()
]]
local Wings = {}
local V = Vector3.new

function Wings.install(c: any, A: any, h: any): any
	local T = A.story and A.story.wings
	local W: any = { state = "in", votes = {}, boards = {}, lees = {}, beats = 0, sheltered = 0, blown = 0 }
	local function nothing() end
	if not T then
		return { state = "none", step = nothing, hold = nothing, view = nothing, clear = nothing, over = nothing, below = function()
			return false
		end }
	end
	local R, run, ops, def = c.R, c.run, c.ops, c.def
	local Kit, Npcs = c.Kit, c.L.Npcs
	local ashore, alive = c.ashore, c.alive
	local M = T.maud
	W.T = T

	-- ── the way the wind goes ──
	local way = nil
	-- (how far beside the stair, which way is up, how high the stair is there)
	local function wind(pos: Vector3): (number, Vector3, number)
		if not way then
			way = {}
			for i, q in T.way do
				way[i] = run.origin + V(q[1], q[2], q[3])
			end
		end
		local best, dir, y = math.huge, V(0, 0, 1), 0
		for i = 1, #way - 1 do
			local a, b = way[i], way[i + 1]
			local ab = V(b.X - a.X, 0, b.Z - a.Z)
			local k = math.clamp(((pos.X - a.X) * ab.X + (pos.Z - a.Z) * ab.Z) / math.max(1, ab:Dot(ab)), 0, 1)
			local q = a:Lerp(b, k)
			local d = math.sqrt((q.X - pos.X) ^ 2 + (q.Z - pos.Z) ^ 2)
			if d < best then
				best, dir, y = d, ab.Unit, q.Y
			end
		end
		return best, dir, y
	end
	local function inside(pos: Vector3): boolean
		local d, _, y = wind(pos)
		return d < T.wide and math.abs(pos.Y - y) < 26 and pos.Z - run.origin.Z < T.from
	end
	local function sheltered(pos: Vector3): boolean
		for _, lee in W.lees do
			if Kit.flat(pos, lee) < T.lee and math.abs(pos.Y - lee.Y) < 12 then
				return true
			end
		end
		return false
	end
	W.inside, W.behind, W.wind = inside, sheltered, wind

	local function maudAt(): Vector3
		return run.at(M.at[1], M.at[2], 0)
	end
	local function build()
		local B, model = h.builder("Wings")
		W.model = model
		local WAX, RESIN, LIT = Color3.fromRGB(214, 160, 84), Color3.fromRGB(150, 96, 44), Color3.fromRGB(129, 233, 225)
		for k, q in T.covers do
			local base = run.at(q[1], q[2], 0)
			local _, dir = wind(base)
			local turn = CFrame.Angles(0, math.atan2(-dir.X, -dir.Z), 0) -- (its -Z looks up the stair)
			local x, y, z = q[1], base.Y - run.origin.Y, q[2]
			local function at(o: Vector3): Vector3
				return V(x, y, z) + turn:VectorToWorldSpace(o)
			end
			B.put("WaxLee", at(V(0, 6, 0)), V(13, 14, 5.4), WAX:Lerp(RESIN, (k % 3) * 0.12), Enum.Material.SmoothPlastic, true, turn, { role = "wax_swell" })
			for s = -1, 1, 2 do
				B.put("LeeRib", at(V(s * 5.8, 7.4, 0.6)), V(2.6, 17, 3.6), RESIN, Enum.Material.SmoothPlastic, true, turn * CFrame.Angles(0, 0, s * 0.12), { role = "resin_rib" })
			end
			local lee = at(V(0, 0.12, -7))
			local mark = B.drum("LeeMark", lee, T.lee * 2, 0.16, LIT, Enum.Material.Neon, false, { clear = 0.86 })
			mark.CastShadow = false
			W.lees[k] = run.origin + lee
		end
		-- Miss Maud, in the glass at the bottom of the stair
		local at = maudAt()
		W.parts = h.pod(B, M.at[1], M.at[2], at.Y - run.origin.Y)
		local w = A.stand("maud", at, run.at(M.look[1], M.look[2], 0))
		if w then
			pcall(function()
				w.r.model.PrimaryPart.Anchored = true
				w.r.model:SetAttribute("Doing", "held")
			end)
		end
		for k, o in T.choice do
			if type(k) == "number" then
				local p, look = run.at(o.at[1], o.at[2], 3.6), run.at(o.look[1], o.look[2], 3.6)
				local post, prompt = Kit.board(model, {
					name = "WayBoard", at = CFrame.lookAt(p, V(look.X, p.Y, look.Z)), size = V(7, 4, 0.4), fixed = true, text = o.board, color = Color3.fromRGB(o.color[1], o.color[2], o.color[3]),
					action = o.verb, object = if o.id == "free" then "Miss Maud" else "The way down", hold = 0.4, reach = 11,
					onUse = function(player)
						W.vote(player, o.id)
					end,
				})
				prompt.Enabled = false
				local leg = Instance.new("Part")
				leg.Name, leg.Anchored, leg.CanCollide, leg.CanTouch, leg.CanQuery = "BoardLeg", true, false, false, false
				leg.Size, leg.CFrame, leg.Color, leg.Material = V(0.4, 2.6, 0.4), CFrame.new(p - V(0, 2.8, 0)), Color3.fromRGB(150, 116, 80), Enum.Material.Wood
				leg.Parent = model
				W.boards[k] = { def = o, post = post, prompt = prompt }
			end
		end
	end

	-- ── the choice ──
	local function count(id: string): number
		local n = 0
		for p, v in W.votes do
			n += if v == id and p.Parent then 1 else 0
		end
		return n
	end
	local function there(): { any }
		local out = {}
		for _, p in ashore() do
			local root = Kit.rootOf(p)
			if root and Kit.flat(root.Position, maudAt()) < T.choice.near and root.Position.Y - run.origin.Y < 70 then
				table.insert(out, p)
			end
		end
		return out
	end
	function W.vote(player: any, id: string): boolean
		if W.state ~= "ask" or W.votes[player] == id then
			return false
		end
		W.votes[player] = id
		W.votedAt = os.clock()
		for _, b in W.boards do
			local n = count(b.def.id)
			Kit.boardText(b.post, if n > 0 then (string.gsub(b.def.board, "\n", string.format("  •  %d\n", n), 1)) else b.def.board)
		end
		return true
	end
	local function decide(now: number)
		local free, go = T.choice[1], T.choice[2]
		local a, b = count(free.id), count(go.id)
		local o = if a == 0 and b == 0 then nil elseif a >= b then free else go
		for _, q in W.boards do
			q.prompt.Enabled = false
		end
		A.chose.maud = if o then o.id else "none"
		if o == free then
			A.speak("maud", free.said, nil, 5)
			A.saved.maud = true
			for _, p in W.parts do
				if p.Name ~= "CellFoot" then
					h.kill(p)
				end
			end
			local at = maudAt()
			h.everyone({ fx = "isle", crack = { at.X, at.Y, at.Z } })
			local w = A.who.maud
			if w then
				pcall(function()
					w.r.model:SetAttribute("Doing", "hide")
				end)
			end
			for _, p in there() do
				c.points(p, 2)
			end
			W.pack = c.group("comb", at, 140)
			local n = T.pack + math.floor(T.per * #ashore())
			c.ring(W.pack, def.deep, n, 24, 54)
			W.packN = n
			W.state, W.packAt = "pack", now
		else
			A.speak("maud", if o then go.said else T.choice.none, nil, 5)
			A.gone.maud = true
			A.bonus.hp = (A.bonus.hp or 0) + T.quiet
			W.state, W.afterAt = "after", now + 3.6
		end
	end
	function W.below(now: number): boolean
		if W.state == "down" or W.state == "opens" then
			-- (the stair is clear: she rests, and it is quiet down there)
			W.state, W.askAt, W.hit = "ask", now, nil
			for _, b in W.boards do
				b.prompt.Enabled = true
			end
		end
		if W.state == "ask" then
			local here = there()
			if #here == 0 then
				W.askAt = now -- (nobody is down there yet)
				return true
			end
			if not W.asked then
				W.asked = true
				A.speak("maud", M.open[1], nil, 4)
			end
			local all = true
			for _, p in here do
				all = all and W.votes[p] ~= nil
			end
			if all and now - (W.votedAt or now) > 0.8 or now - W.askAt >= T.choice.seconds then
				decide(now)
			end
			return true
		elseif W.state == "pack" then
			if alive(W.pack.list) == 0 or now - W.packAt > T.most then
				A.speak("maud", T.choice[1].after, nil, 4)
				W.state, W.afterAt = "after", now + 3.2
			end
			return true
		elseif W.state == "after" then
			return now < W.afterAt
		end
		return false
	end
	function W.left(): number
		return if W.pack then alive(W.pack.list) else 0
	end

	-- ── the wind ──
	local function blow(now: number, who: { any })
		W.hit, W.next = nil, now + T.every
		W.beats += 1
		for _, p in who do
			local root = Kit.rootOf(p)
			if root then
				local _, dir = wind(root.Position)
				local safe = sheltered(root.Position)
				if safe then
					W.sheltered += 1
					c.points(p, 0.5)
				else
					W.blown += 1
				end
				h.tell(p, { fx = "isle", gust = { x = dir.X, z = dir.Z, safe = safe or nil, seconds = T.blow } })
			end
		end
		-- (they hold on, all of them, with everything they have)
		for _, g in ops.groups do
			for _, m in g.list or {} do
				local body = m.model and m.model.PrimaryPart
				if body and m.hum.Health > 0 and inside(body.Position) then
					m.busyUntil = math.max(m.busyUntil or 0, now + T.cling)
					m.cool = math.max(m.cool or 0, now + T.cling + 0.6)
					m.exposedUntil, m.exposeMult = math.max(m.exposedUntil or 0, now + T.cling), math.max(m.exposeMult or 1, T.open)
					pcall(function()
						m.hum:MoveTo(body.Position)
					end)
				end
			end
		end
	end
	local function rest()
		W.hit = nil
		for _, b in W.boards do
			b.prompt.Enabled = false
		end
	end
	function W.step(now: number)
		if W.state == "in" then
			if ops.stage == 3 and run.root and run.land then
				W.state, W.openAt = "opens", now + 1.4
				build()
				pcall(function()
					run.root:SetAttribute("Storm", nil)
				end)
				R.light(run.arc, "wings")
			end
			return
		elseif W.state == "over" then
			return
		end
		if ops.stage ~= 3 then
			W.over()
			return
		end
		if W.state == "opens" then
			if now >= W.openAt then
				W.state = "down"
				A.film("wings", { gate = h.v3(run.at(T.way[#T.way][1], T.way[#T.way][3], 0)) })
				W.next = math.max(now, run.hushUntil or 0) + T.first
			end
			return
		end
		-- (whoever comes near her glass: she speaks, once)
		if not W.seen and A.who.maud then
			local at = maudAt()
			if #c.near(at, M.see) > 0 then
				W.seen = true
				local lines = if A.saved.min then M.safe else M.lost
				A.speak("maud", lines[1], nil, 4)
				task.delay(4.6, function()
					if R.run == run and not run.over and A.who.maud and W.state ~= "over" then
						A.speak("maud", lines[2], nil, 4.5)
					end
				end)
			end
		end
		if W.state ~= "down" then
			return
		end
		local who = {}
		for _, p in ashore() do
			local root = Kit.rootOf(p)
			if root and inside(root.Position) then
				table.insert(who, p)
			end
		end
		if W.hit then
			if now >= W.hit then
				blow(now, who)
			end
		elseif now >= W.next then
			if #who == 0 then
				W.next = now + 3
				return
			end
			W.hit = now + T.warn
			local at = {}
			for k, lee in W.lees do
				at[k] = h.v3(lee)
			end
			for _, p in who do
				h.tell(p, { fx = "isle", wings = { warn = T.warn, at = at } })
			end
		end
	end
	function W.hold(dt: number)
		for _, k in { "openAt", "next", "hit", "askAt", "packAt", "afterAt" } do
			if W[k] then
				W[k] += dt
			end
		end
	end
	-- the crew is down in the hall: whatever was not decided is decided by that
	function W.over()
		if W.state == "over" or W.state == "in" then
			return
		end
		W.state = "over"
		rest()
		if not A.saved.maud and not A.gone.maud then
			A.gone.maud = true
		end
		if A.saved.maud then
			A.leave("maud")
		end
	end

	function W.view(player: any, v: any): boolean
		if W.state == "down" and W.hit then
			local root = Kit.rootOf(player)
			if not root or not inside(root.Position) then
				return false
			end
			if sheltered(root.Position) then
				v.objective = T.good
				return true
			end
			v.objective = T.say
			local best, d = nil, math.huge
			for _, lee in W.lees do
				local q = (lee - root.Position).Magnitude
				if q < d then
					best, d = lee, q
				end
			end
			if best and d < 120 then
				v.marks, v.markNames = { Kit.v3t(best + V(0, 4, 0)) }, { "Behind the wax" }
			end
			return true
		elseif W.state == "ask" then
			local left = math.max(1, math.ceil(T.choice.seconds - (os.clock() - W.askAt)))
			local a, b = count("free"), count("go")
			v.objective = string.format("%s %s%d s.", T.choice.ask, if a + b > 0 then string.format("(%d to %d) ", a, b) else "", left)
			local marks, names = {}, {}
			for _, q in W.boards do
				table.insert(marks, Kit.v3t(run.at(q.def.at[1], q.def.at[2], 5)))
				table.insert(names, if q.def.id == "free" then "Break her out" else "Go on quietly")
			end
			v.marks, v.markNames = marks, names
			return true
		elseif W.state == "pack" then
			v.objective = string.format("They heard it! Keep them off Miss Maud: %d left.", W.left())
			v.marks, v.markNames = { Kit.v3t(maudAt() + V(0, 4, 0)) }, { "Miss Maud" }
			return true
		end
		return false
	end

	function W.clear()
		rest()
		W.state = "over"
		if W.model then
			h.kill(W.model)
			W.model = nil
		end
		W.lees, W.boards = {}, {}
	end
	return W
end

return Wings
