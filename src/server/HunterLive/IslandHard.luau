--[[
	WHY AN ISLAND IS HARD (BitLeveling, server; beside IslandOps). Hard through what it asks, with
	every number in Hunter/Scaling.ISLAND:

	  packs    five or more together have a WARDEN: while it stands, little gets through to the
	           others near it. Later on one of them is a CALLER: leave it alone and it calls more
	  calls    every few minutes two tasks call at once. What isn't done in time is LOST: gone for
	           this arc, and the boss is stronger for each (Scaling.ISLAND.toll)
	  the lord four parts. SPLIT (second and last): three hives or vents, far apart, held at the same
	           time, or it goes wild for a while (never any Health back). MARKS all through: one that has to be carried away
	           from everybody, one that has to be shared by many. In the last part the ground closes in

		Hard.install(ctx) -> X      ctx: what IslandOps shares (below)
		X.pack(g, made)             a pack was just put down: its warden and its caller
		X.guard(m)                  a monster of a group (called for each)
		X.calls(now)                the two calls, while the island is open
		X.lose(g)                   a task is lost
		X.boss(now, fight)          the lord's own demands, beside its dances
		X.clear()
]]

local Hard = {}

local V = Vector3.new

function Hard.install(c: any): any
	local L, R, run, ops, def, rng = c.L, c.R, c.run, c.ops, c.def, c.rng
	local Kit, near, ashore, alive, say, note = c.Kit, c.near, c.ashore, c.alive, c.say, c.note
	local Scaling = c.Scaling
	local N = Scaling.ISLAND
	local X: any = { lost = 0, call = nil, nextCall = nil, parts = {} }

	local function badge(m: any, name: string, color: Color3)
		pcall(function()
			m.model:SetAttribute("PackRole", name)
			m.hum.DisplayName = name
			local h = Instance.new("Highlight")
			h.Name = "PackRole"
			h.OutlineColor, h.FillTransparency, h.DepthMode = color, 1, Enum.HighlightDepthMode.Occluded
			h.Parent = m.model
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Parent = color, 14, 2, m.model.PrimaryPart
		end)
	end
	local function standing(m: any): Vector3?
		local root = m and not Kit.gone(m.model) and m.hum.Health > 0 and m.model.PrimaryPart
		return root and root.Position or nil
	end

	-- ── the packs ──
	function X.guard(m: any)
		local before = m.guard
		m.guard = function(mm: any, amount: number, crit: boolean?, life: any): (number, boolean?)
			-- (a film runs: nothing of the swarm moves, and nothing of it is hurt, whoever skipped it)
			if (run.hushUntil or 0) > os.clock() then
				return 0, true
			end
			local soaked = nil
			if before then
				amount, soaked = before(mm, amount, crit, life)
			end
			local w = m.group and m.group.warden
			if w and w ~= m then
				local a, b = standing(w), standing(m)
				if a and b and Kit.flat(a, b) < 48 then
					amount *= Scaling.islandCrew(#ops.players()).warden
				end
			end
			return amount, soaked
		end
	end
	function X.pack(g: any, made: { any })
		if #made < 5 then
			return
		end
		if not standing(g.warden) then
			g.warden = made[1]
			made[1].hum.MaxHealth *= 1.6
			made[1].hum.Health = made[1].hum.MaxHealth
			pcall(function()
				made[1].model:ScaleTo(1.2)
			end)
			badge(made[1], "Warden", Color3.fromRGB(120, 190, 255))
			if not X.toldWarden then
				X.toldWarden = true
				say("A WARDEN covers its pack: your blows hardly reach the others. Bring the blue one down first.", "danger", true)
			end
		end
		if (ops.stage >= 3 or (ops.threat or 1) >= 2) and made[2] and not made[2].elite then
			made[2].caller = 2
			badge(made[2], "Caller", Color3.fromRGB(255, 186, 80))
		end
	end
	function X.callers(now: number)
		for _, m in table.clone(ops.ev.monsters) do
			local pos = m.caller and m.caller > 0 and standing(m)
			if not pos then
				continue
			end
			local by = near(pos, 90)
			if #by == 0 then
				m.callAt = nil
			elseif not m.callAt then
				m.callAt = now + 20
				if not X.toldCaller then
					X.toldCaller = true
					say("A CALLER is in this pack. Leave it standing and more will come.", "danger", true)
				end
			elseif now >= m.callAt then
				m.caller -= 1
				m.callAt = now + 26
				c.ring(m.group, def.swarm, 4, 0, 0, { pos })
			end
		end
	end

	-- ── two calls at once ──
	function X.lose(g: any)
		if g.state == "done" or g.state == "lost" then
			return
		end
		g.state = "lost"
		X.lost += 1
		for _, t in ops.things do
			if t.goal == g and not t.used then
				t.used = true
				pcall(function()
					t.part:Destroy()
				end)
			end
		end
		c.drop(g.group)
		for _, site in g.sites or {} do
			c.drop(site.group)
			for _, r in site.folk or {} do
				pcall(L.Npcs.removeResponder, r)
			end
			site.folk, site.gone = nil, true
		end
		for _, pk in g.packs or {} do
			c.drop(pk.group)
			pk.down = true
		end
		say(string.format("LOST: %s. %s%s is stronger for it.", g.def.name, if g.def.gone then g.def.gone .. " " else "", def.boss.name), "danger")
		if ops.acts then
			ops.acts.lost(g)
		end
	end
	local function openGoals(): { any }
		local list = {}
		for _, g in ops.goals do
			if g.state == "open" and g.have == 0 then
				table.insert(list, g)
			end
		end
		return list
	end
	function X.calls(now: number)
		local cfg = def.calls
		if not cfg then
			return
		end
		X.nextCall = X.nextCall or now + cfg.first
		local call = X.call
		if call then
			local left = 0
			for _, g in call.goals do
				left += if g.state == "done" or g.state == "lost" then 0 else 1
			end
			if left > 0 and now >= call.untilT then
				for _, g in call.goals do
					-- (one that is being held right now is allowed to finish)
					if g.state == "open" then
						X.lose(g)
						left -= 1
					end
				end
			end
			if left == 0 then
				X.call = nil
			end
			return
		end
		if now < X.nextCall then
			return
		end
		X.nextCall = now + cfg.every
		local list = openGoals()
		if #list < 2 then
			return
		end
		-- (two that are far from each other: one team can't do both)
		local a, b, far = nil, nil, -1
		for i, g in list do
			for k = i + 1, #list do
				local d = Kit.flat(g.at, list[k].at) * rng:NextNumber(0.7, 1)
				if d > far then
					a, b, far = g, list[k], d
				end
			end
		end
		X.call = { goals = { a, b }, untilT = now + cfg.left }
		say(string.format("TWO CALLS AT ONCE: %s, and %s. %s. What isn't done by then is lost.", a.def.name, b.def.name, R.data.leftWords(cfg.left)), "danger")
	end
	function X.callOf(g: any, now: number): number?
		local call = X.call
		if call and g.state ~= "done" and g.state ~= "lost" and (call.goals[1] == g or call.goals[2] == g) then
			return math.max(0, math.floor(call.untilT - now))
		end
		return nil
	end
	-- (no way left to finish enough of them: the way in opens by itself)
	function X.outOfTasks(): boolean
		local open = 0
		for _, g in ops.goals do
			open += if g.state == "open" or g.state == "busy" then 1 else 0
		end
		return ops.doneCount() + open < def.need
	end

	-- ── the lord ──
	local function part(name: string, pos: Vector3, r: number, high: number, color: Color3, mat: Enum.Material, clear: number): any
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = Enum.PartType.Cylinder
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.Size = V(high, r * 2, r * 2)
		p.CFrame = CFrame.new(pos + V(0, high / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		p.Color, p.Material, p.Transparency = color, mat, clear
		p.Parent = run.root
		table.insert(X.parts, p)
		return p
	end
	local function gone(p: any)
		if p then
			pcall(function()
				p:Destroy()
			end)
		end
	end
	local function ground(pos: Vector3): Vector3
		return V(pos.X, run.land.floor(pos.X - run.origin.X, pos.Z - run.origin.Z) + run.origin.Y + 0.2, pos.Z)
	end
	local function humOf(p: any): any
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		return if h and h.Health > 0 then h else nil
	end
	local function struck(fight: any, p: any, share: number)
		local h = humOf(p)
		if h then
			pcall(L.strikePlayer, fight.m, p, h.MaxHealth * share * ops.effect("dmg", 1) * (1 + N.toll[2] * X.lost))
		end
	end
	function X.share(fight: any): number
		return Scaling.islandCrew(#ops.players()).mark * N.dance[if fight.m.hum.Health <= fight.m.hum.MaxHealth * 0.45 then 2 else 1] * (if X.wild(fight) then N.frenzy.dmg else 1)
	end
	-- (a split was lost: it is wild for a while)
	function X.wild(fight: any): boolean
		return (fight.wildUntil or 0) > os.clock()
	end

	-- SPLIT: three places at once
	local function startSplit(now: number, fight: any)
		local B = def.boss.split
		local s: any = { sites = {}, have = 0, need = 9, untilT = now + 48 }
		local color = Color3.fromRGB(B.color[1], B.color[2], B.color[3])
		for k = 1, 3 do
			local pos = nil
			for r = 58, 26, -8 do
				local a = k * math.pi * 2 / 3 + 0.5
				local try = fight.hall + V(math.cos(a) * r, 0, math.sin(a) * r)
				local g = ground(try)
				if math.abs(g.Y - fight.hall.Y) < 9 then
					pos = g
					break
				end
			end
			pos = pos or ground(fight.hall + V((k - 2) * 26, 0, 0))
			table.insert(s.sites, { at = pos, mark = part("SplitSite", pos, 10, 1, color, Enum.Material.ForceField, 0.2), core = part("SplitCore", pos, 2.4, 9, color, Enum.Material.Neon, 0.1) })
		end
		fight.split = s
		note(B.name, B.say, "danger", 8)
	end
	local function stepSplit(now: number, dt: number, fight: any)
		local s, m = fight.split, fight.m
		local each = math.max(1, math.floor(#near(fight.hall, 200) / 6))
		local held = 0
		for _, site in s.sites do
			local n = 0
			for _, p in near(site.at + V(0, 3, 0), 13) do
				n += if humOf(p) then 1 else 0
			end
			site.on = n >= each
			held += if site.on then 1 else 0
			pcall(function()
				site.mark.Transparency = if site.on then 0 else 0.45
			end)
		end
		s.held = held
		-- (three at once is for three: who is alone, or two, holds as many as they are)
		if held >= math.min(3, math.max(1, #near(fight.hall, 200))) then
			s.have += dt
		end
		local won = s.have >= s.need
		if won or now >= s.untilT then
			for _, site in s.sites do
				gone(site.mark)
				gone(site.core)
			end
			fight.split = nil
			if won then
				-- (cut off from them: it staggers)
				m.busyUntil = math.max(m.busyUntil or 0, now + 6)
				m.exposedUntil, m.exposeMult = now + 6, 1.35
				note("CUT OFF", "It staggers. Hit it now.", "good", 5)
			else
				-- (its own blows: MonsterAI's empowered; its dances and marks: X.share, X.wild)
				fight.wildUntil = now + N.frenzy.time
				m.empoweredUntil = fight.wildUntil
				m.model:SetAttribute("Empowered", true)
				if m.baseSpeed then
					m.hum.WalkSpeed = m.baseSpeed * 1.2
				end
				fight.castAt = math.min(fight.castAt or math.huge, now + 3)
				note("FURIOUS", "They weren't held together. Keep back until it calms.", "danger", 5)
			end
		end
	end
	function X.take(fight: any): number
		return if fight and fight.split and not fight.mine then Scaling.islandCrew(#ops.players()).split else 1
	end

	-- MARKS: carry it away, or share it
	local function startMark(now: number, fight: any)
		local team = {}
		for _, p in near(fight.hall, 130) do
			if humOf(p) then
				table.insert(team, p)
			end
		end
		local who = team[rng:NextInteger(1, math.max(1, #team))]
		local root = who and Kit.rootOf(who)
		if not root then
			return
		end
		fight.marks = (fight.marks or 0) + 1
		if fight.marks % 2 == 1 then
			local pos = ground(root.Position)
			fight.mark = { kind = "gather", at = pos, r = 13, hitAt = now + 5.5, part = part("GatherMark", pos, 13, 0.6, Color3.fromRGB(120, 230, 150), Enum.Material.Neon, 0.45) }
			note("GATHER", "Stand together in the green ring: it's too much for a few.", "warning", 5.5)
		else
			local p = part("SpreadMark", ground(root.Position), 15, 0.6, Color3.fromRGB(255, 90, 80), Enum.Material.Neon, 0.5)
			fight.mark = { kind = "spread", who = who, r = 15, hitAt = now + 5, part = p }
			for _, q in team do
				note(if q == who then "IT'S ON YOU" else "KEEP AWAY FROM " .. string.upper(who.DisplayName or who.Name), if q == who then "Carry the red ring away from everybody." else "The red ring bursts round them.", "danger", 5, { q })
			end
		end
	end
	local function stepMark(now: number, fight: any)
		local k = fight.mark
		local root = k.who and Kit.rootOf(k.who)
		if k.kind == "spread" then
			if not root then
				gone(k.part)
				fight.mark = nil
				return
			end
			k.at = ground(root.Position)
			pcall(function()
				k.part.CFrame = CFrame.new(k.at + V(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			end)
		end
		if now < k.hitAt then
			return
		end
		gone(k.part)
		fight.mark = nil
		local inIt = {}
		for _, p in near(k.at + V(0, 3, 0), k.r + 3) do
			local r = Kit.rootOf(p)
			if humOf(p) and r and Kit.flat(r.Position, k.at) <= k.r then
				table.insert(inIt, p)
			end
		end
		local share = X.share(fight)
		if k.kind == "spread" then
			for _, p in inIt do
				struck(fight, p, if p == k.who then share * 0.5 else share)
			end
		elseif #inIt == 0 then
			for _, p in near(fight.hall, 130) do
				struck(fight, p, share)
			end
		else
			for _, p in inIt do
				struck(fight, p, share * Scaling.islandCrew(#ops.players()).gather / #inIt)
			end
		end
	end

	-- THE GROUND CLOSES IN, in the last part
	local function stepClose(now: number, dt: number, fight: any)
		local k = fight.close
		if not k then
			k = { from = now, r = 88 }
			k.wall = part("ClosingRing", ground(fight.hall), k.r, 18, Color3.fromRGB(def.color[1], def.color[2], def.color[3]), Enum.Material.ForceField, 0.4)
			fight.close = k
			note("NO WAY BACK", def.boss.close, "danger", 7)
		end
		k.r = math.max(fight.edge or 40, 88 - (now - k.from) * 0.5) -- (edge: IslandLast, the class's lamps)
		pcall(function()
			k.wall.Size = V(18, k.r * 2, k.r * 2)
		end)
		for _, p in near(fight.hall, 170) do
			local root, h = Kit.rootOf(p), humOf(p)
			local w = L.walking[p]
			if root and h and Kit.flat(root.Position, fight.hall) > k.r and not (w and (w.invulnUntil or 0) > now) then
				local cut = h.MaxHealth * 0.07 * dt
				if h.Health - cut <= 1 then
					R.fell(p, h)
				else
					h.Health -= cut
				end
			end
		end
	end

	local last = nil
	function X.boss(now: number, fight: any)
		local dt = math.clamp(now - (last or now), 0, 1)
		last = now
		if now < (fight.openAt or 0) or fight.mine then -- (mine: this one's demands are all its own, IslandBellows)
			return
		end
		fight.markAt = fight.markAt or now + 16
		if fight.wantSplit and not fight.mark then
			fight.wantSplit = nil
			startSplit(now, fight)
		end
		if fight.split then
			stepSplit(now, dt, fight)
		elseif fight.mark then
			stepMark(now, fight)
		elseif now >= fight.markAt and not fight.noMarks then -- (noMarks: the ground isn't there just now, IslandBellows)
			fight.markAt = now + (if fight.phase >= 3 then 19 else 26)
			startMark(now, fight)
		end
		if fight.phase >= def.boss.phases then
			stepClose(now, dt, fight)
		end
	end
	function X.phase(fight: any)
		if not fight.mine and (fight.phase == 2 or fight.phase == 4) then
			fight.wantSplit = true
		end
	end
	function X.clear()
		for _, p in X.parts do
			gone(p)
		end
		X.parts = {}
	end
	return X
end

return Hard
