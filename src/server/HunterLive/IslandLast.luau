--[[
	ACT FOUR, THE QUEEN, AND THE END (BitLeveling, server; a part of IslandActs, for an island whose story has
	`last`: Games/BitLeveling/IslandStory). The fight is IslandOps' and IslandHard's; this is who is in it with you.

	  the helps    whoever was saved does something in her fight, each once, where you can see it: Birk's charges
	               take her guard, the class lets lamps down through the crater and the glass stops where their
	               light falls, the cape light blinds her, the school's bell calls some of her drones away, and
	               Miss Maud cracks her glass. (Jeju: seawater on his guard, lamps along the rim, the cape light, a
	               nurse with six boxes, a pony's bell, and a stone giant who takes hold of him.)
	               Nobody saved: nobody comes. They are worth about what the crew's
	               choices cost it (tests/island_hard_check, ACTS)
	  the voices   the captain stands by the way in with the radio from the Tern: who can't be here speaks from it
	  the end      a film on the pier, told by who lived (won: the glass comes down off the mountain at dawn; lost:
	               the last boat leaves by night, and the captain stays with her lamp). The crew stands there too when
	               it is over, among them, each of them with a word. The news says it in a sentence, the ferry
	               harbour in the city fills with them, and everybody who had a part in it is brought a tin a year
	               later (Events/Tale_Salt, Tale_Tangerine; flags isle_sw, isle_sw_<who>, isle_jj...)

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
	local L = c.L
	local Hunter = (_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter")
	local Rides, Progression = require(Hunter:WaitForChild("Rides")) :: any, require(Hunter:WaitForChild("Progression")) :: any
	local ashore = c.ashore
	local Npcs = c.L.Npcs
	W.T = T

	-- (who has to have been saved to be there, by any of these: the keeper is all right as long as his light is)
	local function lives(id: string): boolean
		local need = T.needs[id]
		if not need then
			return true
		end
		for _, k in need do
			if A.saved[k] == true then
				return true
			end
		end
		return false
	end
	local function kept(k: any): boolean
		return if T.needs[k.id] then lives(k.id) else A.saved[k.id] == true
	end
	-- (what somebody says changes with whom they have, or miss)
	local function word(id: string, q: any): string
		local other = T.with_[id]
		return if q[3] and other and not A.saved[other] and not (T.needs[other] and lives(other)) then q[3] else q[2]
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
		-- (Cloud comes up the stair behind her, if he was led in: his place is each screen's own, client/JejuWorld)
		local pony = T.pony and A.saved.cloud and run.root:FindFirstChild("Pony")
		if pony then
			pony.CFrame = CFrame.lookAt(spot(T.pony) + V(0, 2, 0), run.at(T.hall.oh.look[1], T.hall.oh.look[2], 2))
		end
		-- the boat's radio, on the step beside them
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
	-- the divers of Jeju, each with a bucket of the sea: what was made of fire goes out
	function DO.steam(q: any, fight: any, now: number)
		local one, two = "oh", "ko"
		if q.from then
			one, two = q.from[1], q.from[2]
		end
		local w = A.who[one]
		local mid = (V(T.hall[one].at[1], 0, T.hall[one].at[2]) + V(T.hall[two].at[1], 0, T.hall[two].at[2])) / 2
		local from = (w and w.at or spot(T.hall[one].at)) + V(0, 4, 0)
		local ats = {}
		for _, m in W.doomed or {} do
			local root = m.model and m.model.PrimaryPart
			if root and m.hum.Health > 0 then
				table.insert(ats, h.v3(root.Position))
			end
		end
		-- (four of them have come up the stair behind her; when it is done they go down again for more)
		W.divers = {}
		local throws = {}
		for i, x in { -9, -4.5, 4.5, 9 } do
			local at = spot({ mid.X + x * 1.5, T.hall[one].at[2] + 7 + math.abs(x) * 0.3 })
			local ok, one = pcall(Npcs.responder, "civilian", at, fight.hall)
			if ok and one then
				pcall(function()
					one.model:SetAttribute("Doing", "cheer")
					Npcs.plant(one, fight.hall, at.Y)
					one.model.PrimaryPart.Anchored = true
				end)
				table.insert(W.divers, one)
			end
			throws[i] = h.v3(at + V(0, 4, 0))
		end
		task.delay(24, function()
			for _, one in W.divers or {} do
				pcall(Npcs.removeResponder, one)
			end
			W.divers = nil
		end)
		h.everyone({ fx = "isle", help = { id = "steam", from = h.v3(from), hands = throws, at = ats, fly = 0.9 } })
		W.boomAt = now + 0.95
	end
	-- the people who were led out of the ash, along the edge of the crater, each with a lamp
	function DO.rim(q: any, fight: any)
		fight.edge = q.edge
		W.rim = {}
		local mid = Vector3.new(fight.hall.X - run.origin.X, 0, fight.hall.Z - run.origin.Z)
		local n = math.clamp(A.count[q.id] or 1, 1, q.most)
		for i = 1, n do
			-- (the first place on the rim, on their side of it, where the ground is high and level)
			local a = -math.pi * 0.5 + (i - (n + 1) / 2) * 0.62 + (if i % 2 == 0 then 0.12 else 0)
			for r = 96, 190, 4 do
				local x, z = mid.X + math.cos(a) * r, mid.Z + math.sin(a) * r
				local y = run.land.floor(x, z)
				if y > run.land.floor(mid.X, mid.Z) + 34 and math.abs(run.land.floor(x + math.cos(a) * 3, z + math.sin(a) * 3) - y) < 1 then
					local at = V(run.origin.X + x, run.origin.Y + y, run.origin.Z + z)
					local ok, one = pcall(Npcs.responder, "civilian", at, fight.hall)
					if ok and one then
						pcall(function()
							one.model:SetAttribute("Lost", true) -- (their lamp: client/JejuWorld)
							one.model:SetAttribute("Doing", "cheer")
							Npcs.plant(one, fight.hall, at.Y)
							one.model.PrimaryPart.Anchored = true
						end)
						table.insert(W.rim, one)
					end
					break
				end
			end
		end
		run.root:SetAttribute("Rim", true)
		h.everyone({ fx = "isle", help = { id = "rim" } })
	end
	-- a nurse with six boxes: once, everybody who stands there
	function DO.heal(q: any, _fight: any)
		local who = {}
		for _, p in ashore() do
			local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * q.share)
				table.insert(who, p.UserId)
			end
		end
		h.everyone({ fx = "isle", help = { id = "heal", who = who } })
	end
	-- the sixth grandfather gets up from his place, takes hold of him from behind, and doesn't let go
	function DO.hold(q: any, fight: any)
		local m = fight.m
		A.sixth.grip(m.model, q.walk, q.seconds, function()
			if W.state ~= "fight" or m.hum.Health <= 0 then
				return
			end
			local t = os.clock()
			m.busyUntil = math.max(m.busyUntil or 0, t + q.seconds)
			m.exposedUntil, m.exposeMult = t + q.seconds, q.open
			fight.castAt = math.max(fight.castAt or 0, t + q.seconds + 0.6)
			h.everyone({ fx = "isle", help = { id = "hold", model = m.model, seconds = q.seconds } })
		end)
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
		h.everyone({ fx = "isle", help = { id = "crack", model = m.model, seconds = q.seconds, from = A.who[if A.who.maud then "maud" else q.who] and h.v3(A.who[if A.who.maud then "maud" else q.who].at + V(0, 4, 0)) or nil } })
	end
	-- (Kettlehorn) two tons of cold sea out of a helicopter: the lava in the crater is rock for a while
	function DO.casks(q: any, fight: any)
		A.bellows.freeze(q.seconds)
		h.everyone({ fx = "isle", help = { id = "casks", at = h.v3(fight.hall), seconds = q.seconds } })
	end
	-- (Kettlehorn) everybody who can hit anything plays the Long Beat, and he listens
	function DO.beat(q: any, fight: any, now: number)
		DO.crack(q, fight, now)
		h.everyone({ fx = "isle", help = { id = "beat", model = fight.m.model, seconds = q.seconds } })
	end
	local function free(q: any, fight: any, now: number): boolean
		if q.kind == "light" or q.kind == "crack" or q.kind == "hold" or q.kind == "beat" then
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
			-- (somebody has something for them: a guard still comes to the call, and stands there)
			local first = T.helps[1]
			if A.saved[first.id] and (first.kind == "charges" or first.kind == "steam") then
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
			A.speak(T.voice, if anyone then T.with else T.alone, nil, 4.4)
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
				W.now, W.nowUntil, W.next = q, now + math.max(4.5, (q.walk or 0) + (q.seconds or 0)), now + math.max(5, (q.walk or 0) + (q.seconds or 0))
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
			local ok = kept(k)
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
			if not won and id ~= T.stays then
				A.leave(id)
			elseif lives(id) then
				local at = run.at(q[1][1], q[1][2], 0, 5)
				local w = A.stand(id, at, run.at(T.face[1], T.face[2], 0), 5 + run.origin.Y)
				if w then
					A.talkTo(id, { word(id, q) })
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
		if not T.glass then
			return
		end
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
		-- (what nobody went to by now is gone: they pulled back without it)
		for _, k in A.story.keep do
			if not k.of and not k.loss and not kept(k) then
				A.gone[k.id] = true
			end
		end
		local n, missing = tally()
		W.n, W.missing = n, missing
		local won = outcome == "won"
		-- what a life keeps of it, and what is brought to the door a year later (once in a life: Events/Tale_Salt, Tale_Tangerine)
		for p, s in ops.ev.scores or {} do
			local life = p.Parent and s.pts >= R.data.LOOT.minPoints and c.lifeOf(p)
			if life and life.alive and life.flags then
				local F = T.flag
				life.flags[F] = true
				local ram = won and Rides.wonBy(F .. "_won", Progression.classKey(L.classOf(life)), life.flags)
				if ram then
					Kit.grant(L, p, { log = string.format("A %s followed you down off the mountain. It lets you ride it.", ram.name) }, nil)
				end
				life.flags[F .. "_won"] = won or life.flags[F .. "_won"] or nil
				for _, k in A.story.keep do
					life.flags[F .. "_" .. k.id] = kept(k) or nil
				end
				for flag, two in T.both do
					life.flags[flag] = A.saved[two[1]] == true and A.saved[two[2]] == true or nil
				end
				local had = life.history and life.history[T.tale]
				for _, q in life.scheduled or {} do
					had = had or q.event == T.tale
				end
				if not had and life.scheduled then
					table.insert(life.scheduled, { event = T.tale, age = life.age + 1 })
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
					p:RequestStreamAroundAsync(run.at(T.stream[1], T.stream[2], 8, 5), from + 2)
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
				local more: any = { sub = string.format(A.story.films[id].sub, n), who = who, n = n, more = 0 }
				for _, k in T.count do
					more.more += A.count[k] or 0
				end
				for key, k in T.ends do
					more[key] = A.saved[k] == true
				end
				if T.light then
					A.light(T.light[id])
				end
				if won and T.snow then
					run.root:SetAttribute("Snow", true) -- (each screen lays it: client/JejuFilm, JejuWorld)
				end
				A.film(id, more)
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
		if won then
			A.pay(4, (wait or 0) + 1.5) -- (what this act leaves with you: theirs now, said when the film is over)
		end
		local line = string.format(T.home, n)
		if #missing > 0 then
			line ..= string.format(" Still missing: %s.", join(missing))
		end
		return line, wait
	end
	-- for the ferry harbour in the city (IslandHarbor.after): who they are, what they look like, what they say
	function W.home(): { any }
		local out = {}
		for _, id in T.order do
			local d, q = A.story.cast[id], T.pier[id]
			if lives(id) and d and q then
				table.insert(out, { id = id, name = d.name, look = d.look, small = d.small, line = word(id, q) })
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
		for _, one in W.rim or {} do
			pcall(Npcs.removeResponder, one)
		end
		for _, one in W.divers or {} do
			pcall(Npcs.removeResponder, one)
		end
		W.rim, W.divers = nil, nil
		pcall(function()
			run.root:SetAttribute("Rim", nil)
			run.root:SetAttribute("Lanterns", nil)
		end)
	end
	return W
end

return Last
