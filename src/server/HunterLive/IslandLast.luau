--[[
	ACT FOUR, THE QUEEN, AND THE END (BitLeveling, server; a part of IslandActs, for an island whose story has
	`last`: Games/BitLeveling/IslandStory). The fight is IslandOps' and IslandHard's; this is who is in it with you.

	  the helps    whoever was saved does something in her fight, each once, where you can see it: Birk's charges
	               take her guard, the class lets lamps down through the crater and the glass stops where their
	               light falls, the cape light blinds her, the school's bell calls some of her drones away, and
	               Miss Maud cracks her glass. Nobody saved: nobody comes. They are worth about what the crew's
	               choices cost it (tests/island_hard_check, ACTS)
	  the voices   the captain stands by the way in with the radio from the Tern: who can't be here speaks from it
	  the end      a film on the pier, told by who lived (won: the glass comes down off the mountain at dawn; lost:
	               the last boat leaves by night, and the captain stays with her lamp). The crew stands there too when
	               it is over, among them, each of them with a word. The news says it in a sentence, the ferry
	               harbour in the city fills with them, and everybody who had a part in it is brought a tin a year
	               later (Events/Tale_Salt; flags isle_sw, isle_sw_<who>)

		IslandLast.install(ctx, A, help) -> W
		W.begin()                         the crew goes down into the hall
		W.fight(now, fight)               with every step of her fight
		W.view(player, v) -> bool         what a help changes, while it does
		W.finish(outcome) -> string?, n   the news's sentence, and how many seconds the end's film needs
		W.home() -> { any }               who stands at the ferry harbour
		W.clear()
]]

local Last = {}
local V = Vector3.new

function Last.install(c: any, A: any, h: any): any
	local T = A.story and A.story.last
	local W: any = { state = "in", used = {}, phaseAt = {}, helps = {} }
	if not T then
		local function nothing() end
		return { state = "none", helps = {}, begin = nothing, fight = nothing, view = nothing, finish = nothing, clear = nothing, home = function()
			return {}
		end }
	end
	local R, run, ops, def = c.R, c.run, c.ops, c.def
	local Kit = c.Kit
	local ashore = c.ashore
	W.T = T

	-- (the keeper of the light is all right as long as his light is)
	local function lives(id: string): boolean
		if id == "hollis" then
			return A.saved.hollis == true or A.saved.light == true
		elseif id == "min" or id == "maud" or id == "birk" then
			return A.saved[id] == true
		end
		return true
	end
	W.lives = lives
	local function spot(q: any): Vector3
		return run.at(q[1], q[2], q.up or 0)
	end

	-- ── down in the hall ──
	function W.begin()
		if W.state ~= "in" then
			return
		end
		W.state = "fight"
		for id, q in T.hall do
			if lives(id) then
				local at = spot({ q.at[1], q.at[2], up = q.at.up })
				A.stand(id, at, run.at(q.look[1], q.look[2], 0), at.Y)
			end
		end
		-- the radio from the Tern, on the step beside the captain
		local at = CFrame.new(spot(T.radio)) * CFrame.Angles(0, -math.pi / 2, 0)
		local set = Instance.new("Model")
		set.Name = "HallRadio"
		local function piece(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material): BasePart
			local p = Instance.new("Part")
			p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = name, true, false, false, false
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			p.Size, p.CFrame, p.Color, p.Material, p.Parent = size, cf, color, mat, set
			return p
		end
		piece("Crate", V(2.4, 1.6, 1.8), at * CFrame.new(0, 0.8, 0), Color3.fromRGB(170, 132, 88), Enum.Material.WoodPlanks)
		local head = piece("Head", V(2.2, 1.5, 1.1), at * CFrame.new(0, 2.35, 0), Color3.fromRGB(66, 74, 84), Enum.Material.Metal)
		piece("Aerial", V(0.14, 3.4, 0.14), at * CFrame.new(-0.9, 4.6, 0.2), Color3.fromRGB(150, 158, 166), Enum.Material.Metal)
		local dial = piece("Dial", V(0.7, 0.7, 0.2), at * CFrame.new(0.5, 2.45, -0.56), Color3.fromRGB(129, 233, 225), Enum.Material.Neon)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = dial.Color, 10, 1.2, dial
		set.PrimaryPart = head
		set.Parent = run.root
		W.set, A.set = set, set
	end

	-- ── what each of them does ──
	local DO: { [string]: (any, any, number) -> () } = {}
	-- her guard was called for nothing: a tin with a fuse for each of them
	function DO.charges(_q: any, _fight: any, now: number)
		local from = A.who.birk and A.who.birk.at + V(0, 5, 0) or spot(T.hall.birk.at)
		local ats = {}
		for _, m in W.doomed or {} do
			local root = m.model and m.model.PrimaryPart
			if root and m.hum.Health > 0 then
				table.insert(ats, h.v3(root.Position))
			end
		end
		h.everyone({ fx = "isle", help = { id = "charges", from = h.v3(from), at = ats, fly = 1.1 } })
		W.boomAt = now + 1.15
	end
	-- lamps on strings through the crater. The glass that closes in stops where their light falls
	function DO.lamps(q: any, fight: any)
		run.root:SetAttribute("Lanterns", true)
		fight.edge = q.edge
	end
	-- the great light of the cape, straight down into her eyes
	function DO.light(q: any, fight: any, now: number)
		local m = fight.m
		m.busyUntil = math.max(m.busyUntil or 0, now + q.seconds)
		m.cool = math.max(m.cool or 0, now + q.seconds + 0.4)
		fight.castAt = math.max(fight.castAt or 0, now + q.seconds + 0.6)
		h.everyone({ fx = "isle", help = { id = "light", model = m.model, seconds = q.seconds } })
	end
	-- some of those she called hear something they like better
	function DO.bell(q: any, fight: any, now: number)
		local g = ops.groups.queen
		local mine = {}
		for _, m in g.list do
			if m ~= fight.m and not m.elite and not Kit.gone(m.model) and m.hum.Health > 0 then
				table.insert(mine, m)
			end
		end
		local n = math.min(q.most, math.floor(#mine * q.share + 0.5))
		local g2 = c.group("called", g.at, 400)
		local models = {}
		for i = 1, n do
			local m = mine[i]
			local k = table.find(g.list, m)
			if k then
				table.remove(g.list, k)
			end
			table.insert(g2.list, m)
			m.busyUntil, m.cool = now + 20, now + 20
			pcall(function()
				m.model.PrimaryPart.Anchored = true
			end)
			table.insert(models, m.model)
		end
		W.called, W.calledAt = g2, now + 2.8
		h.everyone({ fx = "isle", help = { id = "bell", who = models } })
	end
	function DO.crack(q: any, fight: any, now: number)
		local m = fight.m
		m.busyUntil = math.max(m.busyUntil or 0, now + q.seconds)
		m.exposedUntil, m.exposeMult = now + q.seconds, q.open
		fight.castAt = math.max(fight.castAt or 0, now + q.seconds + 0.6)
		h.everyone({ fx = "isle", help = { id = "crack", model = m.model, seconds = q.seconds, from = A.who.maud and h.v3(A.who.maud.at + V(0, 4, 0)) or nil } })
	end
	local function free(q: any, fight: any, now: number): boolean
		if q.kind == "light" or q.kind == "crack" then
			-- (when she is about to do something herself it waits, and never beside another opening)
			return not fight.split and not fight.mark and now >= (fight.m.busyUntil or 0) and now >= (fight.m.exposedUntil or 0)
		elseif q.kind == "bell" then
			return #ops.groups.queen.list > 2
		end
		return true
	end
	function W.fight(now: number, fight: any)
		if W.state ~= "fight" then
			return
		end
		if not W.since then
			W.since = now
			W.f = fight
			-- (Birk's crew is off the reef: her guard still comes to the call, and stands there)
			if A.saved.birk then
				local g = ops.groups.queen
				local had = #g.list
				c.ring(g, { def.elite, def.deep[1] }, T.guards, 22, 42)
				W.doomed = {}
				for i = had + 1, #g.list do
					local m = g.list[i]
					m.busyUntil, m.cool = now + 60, now + 60
					table.insert(W.doomed, m)
				end
			end
		end
		for p = 1, fight.phase do
			W.phaseAt[p] = W.phaseAt[p] or (if p == 1 then fight.openAt or now else now)
		end
		if not W.opened and now >= W.phaseAt[1] then
			W.opened = true
			local anyone = false
			for _, q in T.helps do
				anyone = anyone or A.saved[q.id] == true
			end
			A.speak("ros", if anyone then T.with else T.alone, nil, 4.4)
		end
		if W.boomAt and now >= W.boomAt then
			W.boomAt = nil
			for _, m in W.doomed or {} do
				if not Kit.gone(m.model) and m.hum.Health > 0 then
					m.hum.Health = 0
				end
			end
		end
		if W.called and now >= W.calledAt then
			c.drop(W.called)
			W.called = nil
		end
		if now < (W.next or 0) then
			return
		end
		for _, q in T.helps do
			local from = W.phaseAt[q.part]
			if not W.used[q.id] and A.saved[q.id] and from and now >= from + q.after and free(q, fight, now) then
				W.used[q.id] = now
				table.insert(W.helps, q.id)
				A.speak(q.who, q.line, nil, 4.6)
				DO[q.kind](q, fight, now)
				W.now, W.nowUntil, W.next = q, now + math.max(4.5, q.seconds or 0), now + 5
				break
			end
		end
	end
	function W.view(_player: any, v: any): boolean
		if W.state ~= "fight" or not W.now or os.clock() > W.nowUntil or W.f and W.f.split then
			return false
		end
		v.objective = W.now.hud
		return true
	end

	-- ── the end ──
	-- how many came home, and who with a name did not
	local function tally(): (number, { string })
		local n, missing = 0, {}
		for _, k in A.story.keep do
			local ok = if k.id == "hollis" then lives("hollis") else A.saved[k.id] == true
			if k.of then
				n += if ok then math.min(k.of, A.count[k.id] or 0) else 0
			elseif k.people then
				n += if ok then k.people else 0
				if not ok then
					table.insert(missing, k.name)
				end
			end
		end
		return n, missing
	end
	W.tally = tally
	local function join(list: { string }): string
		if #list < 2 then
			return list[1] or ""
		end
		return table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list]
	end
	-- they stand on the pier now, the ones who are there to stand on it (after the last boat: only the captain)
	local function pier(won: boolean)
		if R.run ~= run or not run.root or not run.root.Parent then
			return
		end
		W.stands = {}
		for id, q in T.pier do
			if not won and id ~= "ros" then
				A.leave(id)
			elseif lives(id) then
				local at = run.at(q[1][1], q[1][2], 0, 5)
				local w = A.stand(id, at, run.at(60, 780, 0), 5 + run.origin.Y)
				if w then
					local other = if id == "ros" then lives("birk") elseif id == "tilda" then lives("hollis") elseif id == "maud" then lives("min") else true
					A.talkTo(id, { if other or not q[3] then q[2] else q[3] })
					w.thing.keep = true -- (a word with them, now that it is over: IslandOps, use)
					pcall(function()
						w.thing.prompt.Enabled = true
					end)
					table.insert(W.stands, id)
				end
			end
		end
	end
	-- and so does the crew: the boat home is right there. (Whoever lies in the camp's tent stays in it)
	local function bring()
		for i, p in ashore() do
			local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				local q = T.crew
				task.spawn(R.lead, p, run.at(q[1] + ((i - 1) % 4 - 1.5) * q.gap, q[2] - math.floor((i - 1) / 4) * q.gap, 3, 5), run.at(q.look[1], q.look[2], 3, 5), true)
			end
		end
	end
	-- her glass is off the mountain for good
	local function bare()
		local peak = run.root and run.root:FindFirstChild("Peak")
		for _, d in peak and peak:GetDescendants() or {} do
			if d:IsA("BasePart") and (string.find(d.Name, "Glass", 1, true) or d.Name == "CrownLight") and d.Position.Y - run.origin.Y > T.glass then
				d:Destroy()
			end
		end
	end
	function W.finish(outcome: string): (string?, number?)
		if W.state == "over" then
			return nil, nil
		end
		W.state = "over"
		if W.called then
			c.drop(W.called)
			W.called = nil
		end
		if ops.nobody or outcome ~= "won" and outcome ~= "lost" then
			return nil, nil
		end
		if not lives("hollis") then
			A.gone.hollis = true
		end
		-- (what nobody went to by now is gone: they pulled back without it)
		for _, k in A.story.keep do
			if not k.of and not A.saved[k.id] and k.id ~= "hollis" then
				A.gone[k.id] = true
			end
		end
		local n, missing = tally()
		W.n, W.missing = n, missing
		local won = outcome == "won"
		-- what a life keeps of it, and the tin that comes a year later (once in a life: Events/Tale_Salt)
		for p, s in ops.ev.scores or {} do
			local life = p.Parent and s.pts >= R.data.LOOT.minPoints and c.lifeOf(p)
			if life and life.alive and life.flags then
				life.flags.isle_sw = true
				life.flags.isle_sw_won = won or life.flags.isle_sw_won or nil
				for _, k in A.story.keep do
					life.flags["isle_sw_" .. k.id] = (if k.id == "hollis" then lives("hollis") else A.saved[k.id] == true) or nil
				end
				life.flags.isle_sw_both = A.saved.birk == true and A.saved.min == true or nil
				local had = life.history and life.history.tl_salt_1
				for _, q in life.scheduled or {} do
					had = had or q.event == "tl_salt_1"
				end
				if not had and life.scheduled then
					table.insert(life.scheduled, { event = "tl_salt_1", age = life.age + 1 })
				end
			end
		end
		-- the film: everybody who is still on the island, together
		local wait = nil
		if #ashore() > 0 then
			local from = if won then T.wait.won else T.wait.lost
			local id = if won then "home" else "away"
			local long = A.story.films[id].seconds
			wait = from + long + 0.4
			-- (the pier is a long way from the hall: it is asked for now, while they still see her fall)
			for _, p in ashore() do
				task.spawn(pcall, function()
					p:RequestStreamAroundAsync(run.at(60, 836, 8, 5), from + 2)
				end)
			end
			task.delay(from, function()
				if R.run ~= run or W.cleared then
					return
				end
				local who = {}
				for one in T.pier do
					if lives(one) then
						table.insert(who, one)
					end
				end
				table.sort(who)
				A.film(id, { sub = string.format(A.story.films[id].sub, n), who = who, n = n, more = (A.count.pier or 0) + (A.count.street or 0) + (A.count.water or 0), light = A.saved.light == true, bell = A.saved.bell == true })
				task.delay(1, function()
					if not W.cleared then
						pcall(pier, won)
						pcall(bring)
					end
				end)
				if won then
					task.delay(long - 1, function()
						if not W.cleared then
							pcall(bare)
						end
					end)
				end
			end)
		end
		local line = string.format("%d people came home on the boats.", n)
		if #missing > 0 then
			line ..= string.format(" Still missing: %s.", join(missing))
		end
		return line, wait
	end
	-- for the ferry harbour in the city (IslandHarbor.after): who they are, what they look like, what they say
	function W.home(): { any }
		local out = {}
		for _, id in { "ros", "birk", "maud", "min", "tilda", "hollis", "corin" } do
			local d, q = A.story.cast[id], T.pier[id]
			if lives(id) and d and q then
				local other = if id == "ros" then lives("birk") elseif id == "tilda" then lives("hollis") elseif id == "maud" then lives("min") else true
				table.insert(out, { id = id, name = d.name, look = d.look, small = d.small, line = if other or not q[3] then q[2] else q[3] })
			end
		end
		return out
	end

	function W.clear()
		W.cleared = true
		W.state = "over"
		if W.set then
			h.kill(W.set)
			W.set = nil
		end
		if W.called then
			c.drop(W.called)
			W.called = nil
		end
		pcall(function()
			run.root:SetAttribute("Lanterns", nil)
		end)
	end
	return W
end

return Last
