--[[
	ACT THREE, THE SIXTH GRANDFATHER (BitLeveling, server; a part of IslandActs, for an island whose story has a
	`sixth`: Games/BitLeveling/IslandStory, Jeju). The mountain splits at dusk (film), and from then on fire runs
	down the crater stair. At its foot stands a sixth stone grandfather, half carved, that never had a heart:

	  the choice       each at one of two boards, the most votes: GIVE HIM A HEART (one of the woken grandfathers
	                   gives his: his circle goes dark, and the drake gets back what he took from it), or LET HIM
	                   SLEEP (nobody gives anything; you go up without him)
	  he walks         as stone walks: from one edge of his foot to the other. He goes when somebody goes with him,
	                   and stops for enemies and for a magma heart. At the top he is one more shelter, and more
	                   (IslandLast)
	  the fire         every twenty seconds it comes down the middle of the stair. It is told `warn` seconds before.
	                   Behind him, or at the edge, you are safe; it burns and throws whoever stands in its way. What
	                   lives in fire stops to bathe in it: for a few seconds after, they don't move and take more

	The ash waits while this lasts: the fire is in its place.

		IslandSixth.install(ctx, A, help) -> W
		W.step(now)             with every step of the operation
		W.hold(dt)              a film runs: its clocks stand still
		W.below(now) -> bool    the hearts are broken: true while he is still on his way up (T.wait seconds at most)
		W.view(player, v)       what the HUD says
		W.over()                the crew is in the crater
		W.clear()
]]
local Sixth = {}
local V = Vector3.new

function Sixth.install(c: any, A: any, h: any): any
	local T = A.story and A.story.sixth
	local W: any = { state = "in", votes = {}, boards = {}, fires = 0, hid = 0, burnt = 0, seen = {} }
	local function nothing() end
	if not T then
		return { state = "none", step = nothing, hold = nothing, view = nothing, clear = nothing, over = nothing, below = function()
			return false
		end }
	end
	local R, run, ops, L = c.R, c.run, c.ops, c.L
	local Kit = c.Kit
	local ashore = c.ashore
	local Story = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("IslandStory")) :: any
	W.T = T
	local total = Story.along(T.way, math.huge)

	-- (a place on the stair in the world, and which way is up from there)
	local function stair(s: number): (Vector3, Vector3)
		local _, p, dir = Story.along(T.way, s)
		return run.origin + p, dir
	end
	-- how far up the stair somebody is, how far beside its middle, how high it is there
	local function where(pos: Vector3): (number, number, number, Vector3)
		local best, at, y, way = math.huge, 0, 0, V(0, 0, -1)
		local gone = 0
		for i = 1, #T.way - 1 do
			local a, b = T.way[i], T.way[i + 1]
			local ab = V(b[1] - a[1], 0, b[3] - a[3])
			local q = V(pos.X - run.origin.X - a[1], 0, pos.Z - run.origin.Z - a[3])
			local long = ab.Magnitude
			local k = math.clamp(q:Dot(ab) / math.max(1, long * long), 0, 1)
			local d = (q - ab * k).Magnitude
			-- (the stair folds over itself: the leg at your own height)
			local up = math.abs(pos.Y - run.origin.Y - 3 - (a[2] + (b[2] - a[2]) * k))
			if d + up * 0.7 < best then
				best, at, y, way = d + up * 0.7, gone + long * k, a[2] + (b[2] - a[2]) * k, ab.Unit
			end
			gone += long
		end
		local mid = stair(at)
		return at, Kit.flat(pos, mid), y + run.origin.Y, way
	end
	W.where, W.stair, W.total = where, stair, total
	local function onStair(pos: Vector3): (boolean, number, number, Vector3)
		local s, side, y, way = where(pos)
		return side < T.wide and pos.Y - y < 12 and pos.Y - y > -6, s, side, way
	end

	-- ── him ──
	local function put(state: string?)
		if not (W.part and W.part.Parent) then
			return
		end
		if state and W.shown ~= state then
			W.shown = state
			W.part:SetAttribute("State", state)
		end
	end
	local function stands(at: Vector3, look: Vector3)
		W.part.CFrame = CFrame.lookAt(at, V(look.X, at.Y, look.Z))
	end
	-- the grandfather who gives his: the one nearest to the village
	local function giver(): any
		local best, d = nil, math.huge
		for _, w in ops.wards do
			local q = Kit.flat(w.at, run.camp)
			if w.lit and not w.sixth and q < d then
				best, d = w, q
			end
		end
		return best
	end
	-- (round him it is safe, like round the others)
	local function circle()
		W.ward = { at = W.part.CFrame.Position, r = T.circle, lit = true, sixth = true, goal = { def = { name = T.name } } }
		table.insert(ops.wards, W.ward)
	end
	local function build()
		local model = Instance.new("Model")
		model.Name = "SixthPlace"
		model.Parent = run.root
		W.model = model
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Transparency = "Sixth", true, false, false, false, 1
		p.Size = V(8, 1, 8)
		p.Parent = run.root
		W.part = p
		stands(run.at(T.seat[1], T.seat[2], 0), run.at(T.look[1], T.look[2], 0))
		put("sleeps")
		A.stand("ko", run.at(T.ko.at[1], T.ko.at[2], 0), run.at(T.ko.look[1], T.ko.look[2], 0))
		for k, o in T.choice do
			if type(k) == "number" then
				local q, look = run.at(o.at[1], o.at[2], 3.6), run.at(o.look[1], o.look[2], 3.6)
				local post, prompt = Kit.board(model, {
					name = "SixthBoard", at = CFrame.lookAt(q, V(look.X, q.Y, look.Z)), size = V(7, 4, 0.4), fixed = true, text = o.board, color = Color3.fromRGB(o.color[1], o.color[2], o.color[3]),
					action = o.verb, object = "The sixth grandfather", hold = 0.4, reach = 11,
					onUse = function(player)
						W.vote(player, o.id)
					end,
				})
				prompt.Enabled = false
				local leg = Instance.new("Part")
				leg.Name, leg.Anchored, leg.CanCollide, leg.CanTouch, leg.CanQuery = "BoardLeg", true, false, false, false
				leg.Size, leg.CFrame, leg.Color, leg.Material = V(0.4, 2.6, 0.4), CFrame.new(q - V(0, 2.8, 0)), Color3.fromRGB(150, 116, 80), Enum.Material.Wood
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
			if root and Kit.flat(root.Position, W.part.CFrame.Position) < T.choice.near then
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
	local function rest()
		for _, b in W.boards do
			b.prompt.Enabled = false
		end
	end
	local function decide(now: number)
		local wake, sleep = T.choice[1], T.choice[2]
		local a, b = count(wake.id), count(sleep.id)
		local o = if a == 0 and b == 0 then nil elseif a >= b then wake else sleep
		rest()
		for _, q in W.boards do
			-- (they have been answered: gone from the stair)
			for _, p in W.model:GetChildren() do
				if p == q.post or p.Name == "BoardLeg" then
					h.kill(p)
				end
			end
		end
		W.boards = {}
		A.chose.sixth = if o then o.id else "none"
		W.next = now + T.first
		if o ~= wake then
			A.speak("ko", if o then sleep.said else T.choice.none, nil, 5)
			W.state = "alone"
			return
		end
		-- whose heart it is
		local w = giver()
		if w then
			w.lit = false
			A.gone.ward = true
			A.bonus.hp = (A.bonus.hp or 0) - (T.back or w.goal.def.hp or 0)
			W.gave = w.goal.def.name
			pcall(function()
				for _, p in run.root["Grandfather" .. w.goal.def.spot[2]]:GetChildren() do
					if p.Name == "Eye" then
						p.Color, p.Material = Color3.fromRGB(150, 152, 156), Enum.Material.Slate
					end
				end
			end)
			for _, p in run.root:GetChildren() do
				if p.Name == "ShelterRing" and Kit.flat(p.CFrame.Position, w.at) < 6 then
					h.kill(p)
				end
			end
		end
		A.speak("ko", string.format(if w then wake.said else T.choice.own, W.gave or ""), nil, 6)
		for _, p in there() do
			c.points(p, 2)
		end
		W.state, W.at, W.wakesTo = "walks", select(1, where(W.part.CFrame.Position)), now + T.wakes
		circle()
		put("wakes")
	end

	-- ── the fire ──
	local function burn(player: any, root: any, way: Vector3)
		local w = L.walking[player]
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 or w and (w.invulnUntil or 0) > os.clock() then
			return
		end
		W.burnt += 1
		local mid = stair((where(root.Position)))
		local off = V(root.Position.X - mid.X, 0, root.Position.Z - mid.Z)
		local side = if off.Magnitude > 0.4 then off.Unit else V(-way.Z, 0, way.X)
		h.tell(player, { fx = "isle", burnt = { x = side.X, z = side.Z } })
		local cut = hum.MaxHealth * T.hurt
		if hum.Health - cut <= 1 then
			R.fell(player, hum)
		else
			hum.Health -= cut
		end
	end
	local function light_(now: number)
		local top, low = -1, math.huge
		for _, p in ashore() do
			local root = Kit.rootOf(p)
			if root then
				local on, s = onStair(root.Position)
				if on then
					top, low = math.max(top, s), math.min(low, s)
				end
			end
		end
		if top < 0 then
			W.next = now + 3 -- (nobody is on the stair)
			return
		end
		-- (it comes from above the highest of you, and from above him)
		local from, to = math.min(total - T.top + 20, math.max(top, if W.state == "walks" then W.at else 0) + T.ahead), math.max(0, low - 24)
		local stops = false
		if W.state == "walks" and W.at < from - 8 then
			to, stops = W.at + 5, true
		end
		if from - to < 10 then
			W.next = now + 3
			return
		end
		W.fires += 1
		W.fire = { from = from, to = to, t0 = now + T.warn, stops = stops, done = {} }
		h.everyone({ fx = "isle", fire = { from = from, to = to, warn = T.warn, speed = T.speed, stops = stops or nil } })
	end
	local function stepFire(now: number)
		local f = W.fire
		if not f then
			if now >= W.next and (W.state == "walks" and now > W.wakesTo + 2 or W.state == "alone") then
				light_(now)
			end
			return
		end
		if f.stops and now > f.t0 - 0.8 then
			put("holds")
		end
		local front = f.from - math.max(0, now - f.t0) * T.speed
		if now < f.t0 then
			return
		end
		for _, p in ashore() do
			local root = Kit.rootOf(p)
			if root and not f.done[p] then
				local on, s, side, way = onStair(root.Position)
				if on and s <= f.from and s >= f.to and s >= front then
					f.done[p] = true
					if side < T.half then
						burn(p, root, way)
					end
				elseif on and f.stops and s < W.at and s > W.at - 50 and front <= f.to then
					f.done[p] = true
					W.hid += 1
					c.points(p, 0.5)
				end
			end
		end
		-- (they were made in it: they stand still and bathe)
		for _, g in ops.groups do
			for _, m in g.list or {} do
				local body = m.model and m.model.PrimaryPart
				if body and m.hum.Health > 0 and not f.done[m] then
					local on, s, side = onStair(body.CFrame.Position)
					if on and s >= math.max(front, f.to) and s <= f.from and side < T.half + 6 then
						f.done[m] = true
						m.busyUntil = math.max(m.busyUntil or 0, now + T.bathe)
						m.cool = math.max(m.cool or 0, now + T.bathe + 0.6)
						m.exposedUntil, m.exposeMult = math.max(m.exposedUntil or 0, now + T.bathe), math.max(m.exposeMult or 1, T.open)
						pcall(function()
							m.hum:MoveTo(body.CFrame.Position)
						end)
					end
				end
			end
		end
		if front <= f.to then
			if not f.over then
				f.over = now + (if f.stops then 1.4 else 0.2)
			elseif now >= f.over then
				W.fire, W.next = nil, now + T.every
			end
		end
	end

	-- ── he walks ──
	local function walk(now: number, dt: number)
		if W.state ~= "walks" then
			return
		elseif now < W.wakesTo then
			return
		elseif W.top then
			put("stands")
			return
		end
		if W.fire and W.fire.stops then
			return
		end
		local pos = W.part.CFrame.Position
		local near = #c.near(pos, T.near) > 0
		local held = false
		if ops.hearts then
			for _, q in ops.hearts do
				local s = select(1, where(q.at))
				held = held or not q.broken and s > W.at - 4 and s - W.at < T.short
			end
		end
		if near and not held then
			for _, g in ops.groups do
				for _, m in g.list or {} do
					local body = m.model and m.model.PrimaryPart
					if body and m.hum.Health > 0 and (body.CFrame.Position - pos).Magnitude < T.foe then
						held = true
					end
				end
			end
		end
		W.stopped = if held then "held" elseif not near then "alone" else nil
		if W.stopped and not W.hurry then
			put("waits")
			return
		end
		put("walks")
		W.at = math.min(total - T.top, W.at + dt * T.pace * (if W.hurry then 2.4 else 1))
		local at, dir = stair(W.at)
		-- (off his seat first, then along the middle of the stair)
		local step = at - pos
		local most = dt * T.pace * (if W.hurry then 3 else 1.6)
		if step.Magnitude > most then
			at = pos + step.Unit * most
		end
		stands(at, at + dir)
		W.ward.at = at
		if W.at >= total - T.top - 0.5 then
			W.top = true
			for _, p in ashore() do
				local root = Kit.rootOf(p)
				if root and Kit.flat(root.Position, at) < 80 then
					c.points(p, 3)
				end
			end
		end
	end
	local function loop()
		local last = os.clock()
		while R.run == run and not run.over and W.state ~= "over" and W.part and W.part.Parent do
			task.wait(0.25)
			local now = os.clock()
			local dt = math.min(1, now - last)
			last = now
			if (W.state == "walks" or W.state == "alone") and not A.filming(now) then
				local ok, err = pcall(function()
					stepFire(now)
					walk(now, dt)
				end)
				if not ok then
					warn("[IslandSixth] " .. tostring(err))
				end
			end
		end
	end

	function W.step(now: number)
		if W.state == "in" then
			if ops.stage == 3 and run.root and run.land then
				W.state, W.openAt = "opens", now + 1.4
				build()
				A.light("stair")
			end
			return
		elseif W.state == "over" then
			-- (where his circle is in the crater, there he stands)
			if W.ward and W.ward.finale and not W.placed and ops.fight and W.part then
				W.placed = true
				local mid = ops.fight.hall
				local out = V(W.ward.finale.X - mid.X, 0, W.ward.finale.Z - mid.Z).Unit
				stands(W.ward.finale + out * 8, mid)
				put("stands")
			end
			return
		end
		if ops.stage ~= 3 then
			W.over()
			return
		end
		if ops.ash.next then
			ops.ash.next = math.max(ops.ash.next, now + 60)
		end
		if W.state == "opens" then
			if now >= W.openAt then
				W.state = "ask"
				A.film("stair", { seat = h.v3(W.part.CFrame.Position) })
				task.spawn(loop)
				for _, b in W.boards do
					b.prompt.Enabled = true
				end
			end
		elseif W.state == "ask" then
			-- (a heart is broken: they have gone up without him)
			local broke = false
			for _, q in ops.hearts or {} do
				broke = broke or q.broken
			end
			local here = there()
			if broke then
				decide(now)
				return
			elseif #here == 0 then
				W.askAt = nil
				return
			end
			if not W.askAt then
				W.askAt = now
				if not W.asked then
					W.asked = true
					A.speak("ko", if giver() then T.ko.open else T.ko.none, nil, 6)
				end
			end
			local all = true
			for _, p in here do
				all = all and W.votes[p] ~= nil
			end
			if all and now - (W.votedAt or now) > 0.8 or now - W.askAt >= T.choice.seconds then
				decide(now)
			end
		end
	end
	function W.below(now: number): boolean
		if W.state ~= "walks" or W.top then
			return false
		end
		W.hurry = W.hurry or now
		return now - W.hurry < T.wait
	end
	function W.hold(dt: number)
		for _, k in { "openAt", "next", "askAt", "wakesTo", "hurry" } do
			if W[k] then
				W[k] += dt
			end
		end
		if W.fire then
			W.fire.t0 += dt
		end
	end
	function W.over()
		if W.state == "over" or W.state == "in" and not A.saved.sixth then
			return
		elseif W.state == "in" then
			build() -- (nobody has seen the stair: the mod menu, IslandActs.saveAll)
		end
		rest()
		if W.state == "walks" then
			A.saved.sixth = true
		elseif not A.chose.sixth then
			A.chose.sixth = "none"
		end
		W.state, W.fire = "over", nil
		if A.saved.sixth then
			-- (at the top of the stair, wherever he had got to: he looks down at the one in the crater)
			if W.part and W.part.Parent then
				local at = stair(total - T.top)
				stands(at, run.at(0, -150, 0))
				W.part:SetAttribute("Tall", 30) -- (up here he stands as tall as he can)
				if not W.ward then
					circle()
				end
			end
			put("stands")
		end
	end

	-- the drake's fight (IslandLast): he walks up behind that one, takes hold of it, and lets go after `seconds`.
	-- held(): the moment he has it
	function W.grip(model: any, walk_: number, seconds: number, held: () -> ())
		if W.state ~= "over" or not (W.part and W.part.Parent) or W.gripping then
			return
		end
		W.gripping = true
		local home = W.part.CFrame
		local function behind(): Vector3?
			local body = model.Parent and model.PrimaryPart
			if not body then
				return nil
			end
			local p, look = body.CFrame.Position, body.CFrame.LookVector
			local flat = V(look.X, 0, look.Z)
			local at = p - (if flat.Magnitude > 0.1 then flat.Unit else V(0, 0, 1)) * (body.Size.Z * 0.5 + 4.5)
			return V(at.X, home.Position.Y, at.Z)
		end
		-- (as stone walks: not fast, but he doesn't stop for anything)
		local function go(to: () -> Vector3?, long: number)
			if not (W.part and W.part.Parent) or W.cleared then
				return -- (called off while he had him)
			end
			local from, t0 = W.part.CFrame.Position, os.clock()
			put("walks")
			while W.part and W.part.Parent and R.run == run and not W.cleared do
				local k = math.min(1, (os.clock() - t0) / long)
				local at = to()
				if not at then
					return
				end
				local p = from:Lerp(at, k)
				if (at - p).Magnitude > 0.5 then
					stands(p, at)
				end
				if k >= 1 then
					return
				end
				task.wait(0.2)
			end
		end
		task.spawn(function()
			go(behind, walk_)
			local body = model.Parent and model.PrimaryPart
			if body and W.part and W.part.Parent and R.run == run and not W.cleared then
				stands(W.part.CFrame.Position, body.CFrame.Position)
				put("grips")
				held()
				-- (whatever that one does: he doesn't let go)
				local till = os.clock() + seconds
				while os.clock() < till and W.part and W.part.Parent and not W.cleared do
					local at = behind()
					if not at then
						break
					elseif (at - W.part.CFrame.Position).Magnitude > 1.5 then
						stands(at, model.PrimaryPart.CFrame.Position)
					end
					task.wait(0.2)
				end
			end
			go(function()
				return home.Position
			end, walk_ * 1.4)
			if W.part and W.part.Parent then
				W.part.CFrame = home
				put("stands")
			end
			W.gripping = nil
		end)
	end

	function W.view(player: any, v: any): boolean
		local root = Kit.rootOf(player)
		if not root or not W.part then
			return false
		end
		local him = Kit.v3t(W.part.CFrame.Position + V(0, 12, 0))
		if W.state == "ask" then
			if not W.askAt then
				return false
			end
			local left = math.max(1, math.ceil(T.choice.seconds - (os.clock() - W.askAt)))
			local a, b = count(T.choice[1].id), count(T.choice[2].id)
			v.objective = string.format("%s %s%d s.", T.choice.ask, if a + b > 0 then string.format("(%d to %d) ", a, b) else "", left)
			local marks, names = {}, {}
			for _, q in W.boards do
				table.insert(marks, Kit.v3t(run.at(q.def.at[1], q.def.at[2], 5)))
				table.insert(names, q.def.mark)
			end
			v.marks, v.markNames = marks, names
			return true
		elseif W.state ~= "walks" and W.state ~= "alone" then
			return false
		end
		local on, s = onStair(root.Position)
		if W.fire and on and s <= W.fire.from + 10 then
			local behind = W.fire.stops and s < W.at
			v.objective = if behind then T.good elseif W.fire.stops then T.say else T.edge
			if W.fire.stops then
				v.marks, v.markNames = { him }, { "Behind him" }
			end
			return true
		end
		if W.state == "walks" and not W.top then
			local far = Kit.flat(root.Position, W.part.CFrame.Position)
			local left = #(ops.hearts or {})
			for _, q in ops.hearts or {} do
				left -= if q.broken then 1 else 0
			end
			v.objective = string.format(if W.hurry then T.last elseif W.stopped == "alone" and far > T.near then T.alone elseif W.stopped == "held" then T.held else T.walks, left)
			v.marks, v.markNames = v.marks or {}, v.markNames or {}
			table.insert(v.marks, him)
			table.insert(v.markNames, "The sixth")
			return true
		end
		return false
	end

	function W.clear()
		rest()
		W.state, W.cleared = "over", true
		for _, k in { "model", "part" } do
			if W[k] then
				h.kill(W[k])
				W[k] = nil
			end
		end
		W.boards = {}
	end
	return W
end

return Sixth
