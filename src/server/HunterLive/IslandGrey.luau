--[[
	ACT TWO, THE GREY (BitLeveling, server; a part of IslandActs, for an island whose story has a `grey`:
	Games/BitLeveling/IslandStory, Jeju). At the height of the tasks the mountain breathes out over everything
	(film), and for two and a half minutes nobody sees further than their own lamp:

	  somebody lost      five people stand still out there, each with a little light. Take their hand, and they
	                     come along behind you; two at most, one for each hand
	  not too fast       they follow your lamp: who loses sight of it stops, and waits again
	  a shelter          the village, or a grandfather who is awake (whoever you woke in time stands nearer now)
	  the girl           holds a pony by his rope and won't go without him: take her alone, quickly, or lead them
	                     both, slowly, and he can be heard

	While it lasts the mountain has no breath for anything else (the ash that hurts waits: IslandOps), and
	nothing of the operation waits for it: the tasks and the calls go on.

		IslandGrey.install(ctx, A, help) -> W
		W.step(now)            called with every step of the operation from the second stage on
		W.start(now) -> bool   it begins now (else when the tasks or the clock say so)
		W.view(player, v)      what the HUD says while it lasts
		W.clear()
]]
local Grey = {}
local V = Vector3.new

function Grey.install(c: any, A: any, h: any): any
	local T = A.story and A.story.grey
	local W: any = { state = "in", lost = {}, trail = {}, saved = 0 }
	local function nothing() end
	if not T then
		return { state = "none", step = nothing, hold = nothing, start = function()
			return false
		end, view = nothing, clear = nothing }
	end
	local L, R, run, ops = c.L, c.R, c.run, c.ops
	local Kit, Npcs = c.Kit, L.Npcs
	local ashore = c.ashore
	local Talk = require(script.Parent:WaitForChild("NpcTalk")) :: any
	W.T = T
	local rng = c.rng

	-- (where they are safe: the village as long as it stands, and whoever is awake)
	local function shelter(pos: Vector3): boolean
		if not (ops.camp and ops.camp.lost) and Kit.flat(pos, run.camp) < T.wide then
			return true
		end
		for _, w in ops.wards do
			if w.lit and Kit.flat(pos, w.at) < w.r then
				return true
			end
		end
		return false
	end
	W.shelter = shelter
	local function nearest(pos: Vector3): (Vector3, string)
		local best, name, most = run.camp, "The village", Kit.flat(pos, run.camp)
		if ops.camp and ops.camp.lost then
			most = math.huge
		end
		for _, w in ops.wards do
			if w.lit and Kit.flat(pos, w.at) < most then
				best, name, most = w.at, w.goal.def.name, Kit.flat(pos, w.at)
			end
		end
		return best, name
	end
	-- how many somebody leads
	local function led(player: any): number
		local n = 0
		for _, f in W.lost do
			n += if f.by == player and f.state == "comes" then 1 else 0
		end
		return n
	end
	W.led = led
	local function drop(f: any)
		if f.thing then
			f.thing.used = true
			h.kill(f.thing.part)
			f.thing = nil
		end
		if f.also then
			f.also.used = true
			h.kill(f.also.part)
			f.also = nil
		end
	end
	local wait: any = nil
	-- they come along: behind whoever took their hand
	local function follow(player: any, f: any, both: boolean?)
		drop(f)
		f.state, f.by, f.both, f.off = "comes", player, both == true, led(player)
		pcall(function()
			f.r.model:SetAttribute("Doing", nil)
			f.r.model.PrimaryPart.Anchored = false
		end)
		W.trail[player] = W.trail[player] or {}
		-- (what else has heard them)
		local n = T.wake + math.floor(#ashore() / 4) + (if both then T.pony.pack + math.floor(T.pony.per * #ashore()) else 0)
		if not f.woke or both and not f.wokeBoth then
			f.woke, f.wokeBoth = true, f.wokeBoth or both
			local spots = {}
			for k = 1, n do
				local a = k * 2.399 + f.k
				table.insert(spots, f.at + V(math.cos(a) * 30, 0, math.sin(a) * 30))
			end
			c.ring(W.g, T.swarm, n, 0, 0, spots)
		end
		h.everyone({ fx = "isle", hand = { model = f.r.model, by = player.UserId } })
	end
	local function take(player: any, f: any, both: boolean?): boolean
		if f.state ~= "lost" or W.state ~= "out" then
			return false
		elseif led(player) >= T.hands then
			h.toast(player, T.full)
			return false
		end
		if f.girl and not W.chose then
			W.chose = if both then "both" else "girl"
			A.chose.cloud = both == true
			Talk.bubble(f.r.model, if both then T.pony.said.both else T.pony.said.girl, 5)
		elseif not f.spoke then
			f.spoke = true
			Talk.bubble(f.r.model, f.line, 5)
		end
		c.points(player, 1)
		follow(player, f, both)
		return true
	end
	-- somebody who waits: a light in the ash, a voice
	wait = function(f: any, at: Vector3)
		if f.by then
			h.everyone({ fx = "isle", hand = { model = f.r.model } })
		end
		f.state, f.by = "lost", nil
		local ground = run.land.floor(at.X - run.origin.X, at.Z - run.origin.Z) + run.origin.Y
		f.at = V(at.X, ground, at.Z)
		pcall(function()
			f.r.model:PivotTo(CFrame.new(f.at + V(0, 3, 0)) * CFrame.Angles(0, f.k * 1.9, 0))
			f.r.model.PrimaryPart.Anchored = true
			f.r.model:SetAttribute("Doing", "hide")
			Npcs.plant(f.r, run.camp, ground)
		end)
		local pony = f.girl and (not W.chose or W.chose == "both")
		f.thing = c.thing({
			name = "LostHand", at = f.at + V(0, 3, 0), size = V(3, 5, 3), clear = 1, verb = if pony then T.pony.verb.girl else T.verb, object = if f.girl then "Boram" else T.object, hold = T.hold, reach = 11,
			on = function(player, _t)
				if f.girl and W.chose == "both" then
					return take(player, f, true)
				end
				return take(player, f)
			end,
		})
		if pony and not W.chose then
			f.also = c.thing({
				name = "PonyRope", at = f.at + V(3.6, 3, 0), size = V(3, 5, 3), clear = 1, verb = T.pony.verb.both, object = T.pony.name, hold = T.hold, reach = 11,
				on = function(player, _t)
					return take(player, f, true)
				end,
			})
		end
	end
	local function people()
		W.g = c.group("grey", run.camp, 620)
		local list = table.clone(T.lost)
		table.insert(list, T.girl)
		for k, q in list do
			local f: any = { k = k, line = q[3], girl = q == T.girl, small = q.small, last = 0 }
			local at = run.at(q[1], q[2], 0)
			f.at = at
			local r = nil
			if f.girl then
				local w = A.stand("boram", at, run.camp)
				r = w and w.r
				if w and w.thing then
					-- (nobody chats with her now)
					w.thing.used = true
					h.kill(w.thing.part)
					w.thing = nil
				end
			else
				local ok, made = pcall(Npcs.responder, "civilian", at, run.camp)
				r = if ok then made else nil
				if r and q.small then
					pcall(function()
						r.model:ScaleTo(0.78)
					end)
				end
			end
			if r then
				f.r = r
				pcall(function()
					r.model:SetAttribute("Lost", true) -- (their little light: client/JejuWorld)
				end)
				table.insert(W.lost, f)
			end
		end
		-- the pony: where he stands; what he looks like is each screen's own (client/JejuWorld)
		local q = T.girl
		local at = run.at(q[1] + 3.6, q[2] + 1, 0)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Transparency = "Pony", true, false, false, false, 1
		p.Size, p.CFrame = V(2, 4, 5), CFrame.new(at + V(0, 2, 0)) * CFrame.Angles(0, 2.2, 0)
		p.Parent = run.root
		W.pony = p
	end
	-- one step of everybody who has a hand in theirs. They walk where you walked (what you got over, they get over)
	local function comes(now: number)
		for player, list in W.trail do
			local root = player.Parent and Kit.rootOf(player)
			local hum = root and player.Character:FindFirstChildOfClass("Humanoid")
			local up = hum ~= nil and hum.Health > 0 and R.on(root.Position) == run.arc
			if up then
				local last = list[#list]
				if not last or (last - root.Position).Magnitude > 3 then
					local x, z = root.Position.X - run.origin.X, root.Position.Z - run.origin.Z
					table.insert(list, V(root.Position.X, math.max(root.Position.Y - 3, run.origin.Y + run.land.floor(x, z)), root.Position.Z))
					if #list > 40 then
						table.remove(list, 1)
					end
				end
			end
			for _, f in W.lost do
				if f.by ~= player or f.state ~= "comes" then
					continue
				end
				local mine = f.r.model.PrimaryPart
				if not up or not mine or not mine.Parent then
					wait(f, mine and mine.CFrame.Position or f.at)
					continue
				end
				local pos = mine.CFrame.Position
				local far = Kit.flat(pos, root.Position)
				if far > (if f.both then T.pony.close else T.close) and now - f.last > 1.5 then
					-- (your lamp is gone: they stop where they are)
					Talk.bubble(f.r.model, T.wait[f.k % #T.wait + 1], 4)
					h.toast(player, T.behind)
					wait(f, pos)
					continue
				end
				if shelter(pos) and shelter(root.Position) then
					W.safe(player, f, pos)
					continue
				end
				-- (the place on the trail that is one step behind whoever is in front of them)
				local want = 5 + 4 * (f.off or 0)
				local spot, walked = nil, 0
				for k = #list, 2, -1 do
					walked += (list[k] - list[k - 1]).Magnitude
					if walked >= want then
						spot = list[k - 1]
						break
					end
				end
				if spot then
					local d = Kit.flat(pos, spot)
					if d > 2.5 then
						f.r.hum.WalkSpeed = math.clamp(d * 2.4, 12, if f.both then T.pony.pace else T.pace)
						f.r.hum:MoveTo(spot)
						f.to = spot
						-- (a ledge: over it with a jump, where you went; and if that fails too, up it they go)
						if f.was and Kit.flat(f.was, pos) < 0.7 then
							f.held = (f.held or 0) + (now - (f.wasAt or now))
							if f.held > 1.4 then
								f.held = 0
								f.r.model:PivotTo(CFrame.new(spot + V(0, 3, 0)) * f.r.model:GetPivot().Rotation)
							elseif f.held > 0.4 then
								local up = math.sqrt(2 * 196.2 * (math.clamp(spot.Y + 3 - pos.Y, 0, 18) + 4))
								f.r.hum.Jump = true
								mine.AssemblyLinearVelocity = V(spot.X - pos.X, 0, spot.Z - pos.Z) / (up / 196.2 * 1.5) + V(0, up, 0)
							end
						else
							f.held = 0
						end
						f.was, f.wasAt = pos, now
					end
					if f.both and W.pony then
						local head = V(root.Position.X, spot.Y, root.Position.Z)
						local side = V(-(head - spot).Z, 0, (head - spot).X)
						side = if side.Magnitude > 0.1 then side.Unit * 2.4 else V(2.4, 0, 0)
						local at = spot + side + V(0, 2, 0)
						W.pony.CFrame = CFrame.lookAt(at, V(head.X, at.Y, head.Z) + side)
					end
				end
			end
		end
	end
	function W.safe(player: any, f: any, at: Vector3)
		f.state, f.by = "safe", nil
		pcall(function()
			f.r.model:SetAttribute("Lost", nil)
		end)
		h.everyone({ fx = "isle", hand = { model = f.r.model } })
		c.points(player, 3)
		if f.girl then
			A.saved.boram = true
			if f.both then
				A.saved.cloud = true
			else
				A.gone.cloud = true
			end
			Talk.bubble(f.r.model, if f.both then T.pony.safe.both else T.pony.safe.girl, 6)
		else
			W.saved += 1
			A.count.grey = W.saved
			A.saved.grey = true
			Talk.bubble(f.r.model, f.safe or T.thanks[f.k % #T.thanks + 1], 5)
		end
		-- (into the village, out of the way; whoever is only at a statue sits down at his feet until it is over)
		task.delay(3, function()
			pcall(function()
				if f.girl then
					A.back("boram")
				elseif Kit.flat(at, run.camp) < T.wide then
					f.r.hum.WalkSpeed = 15
					local to = run.camp + V(rng:NextNumber(-12, 12), 0, rng:NextNumber(-12, 12))
					for _ = 1, 24 do
						if Npcs.walk then
							Npcs.walk(f.r, to, os.clock())
						else
							f.r.hum:MoveTo(to)
						end
						task.wait(0.25)
					end
					Npcs.removeResponder(f.r)
				else
					f.r.model:SetAttribute("Doing", "sit")
				end
			end)
		end)
	end
	function W.left(): number
		local n = 0
		for _, f in W.lost do
			n += if f.state == "lost" or f.state == "comes" then 1 else 0
		end
		return n
	end

	local function finish()
		for _, f in W.lost do
			drop(f)
			if f.state == "lost" or f.state == "comes" then
				if f.by then
					h.everyone({ fx = "isle", hand = { model = f.r.model } })
				end
				f.state = "gone"
				if f.girl then
					A.gone.boram, A.gone.cloud = true, true
					A.leave("boram")
				end
			end
			if not f.girl then
				local r = f.r
				task.delay(if f.state == "safe" then 8 else 0, function()
					pcall(Npcs.removeResponder, r)
				end)
			end
		end
		if W.pony and not A.saved.cloud then
			h.kill(W.pony)
			W.pony = nil
		elseif W.pony then
			-- (he stands in the village from now on)
			pcall(function()
				W.pony.CFrame = CFrame.new(run.at(T.pony.home[1], T.pony.home[2], 2)) * CFrame.Angles(0, T.pony.home[3] or 0, 0)
			end)
			table.insert(A.things, { part = W.pony })
		end
		c.drop(W.g)
		W.trail = {}
	end
	function W.clear()
		if W.state == "out" then
			finish()
		end
		W.state = "over"
		pcall(function()
			run.root:SetAttribute("Grey", nil)
		end)
	end

	function W.start(now: number): boolean
		if W.state ~= "in" or not run.land or not run.root then
			return false
		end
		W.state = "comes"
		people()
		for _, p in ashore() do
			task.spawn(function()
				pcall(function()
					p:RequestStreamAroundAsync(run.camp, 3)
				end)
			end)
		end
		W.filmAt = now + 3
		return true
	end
	function W.step(now: number)
		if W.state == "in" then
			if ops.stage == 2 and (ops.doneCount() >= T.tasks or now - ops.ev.stageAt >= T.after) and #ashore() > 0 and ops.ash.state == "clear" then
				W.start(now)
			end
		elseif W.state == "comes" then
			if ops.stage ~= 2 then
				-- (the way up is open already: the mountain keeps its breath)
				W.state = "out"
				W.clear()
				return
			elseif now < W.filmAt then
				return
			end
			W.state = "out"
			A.light("grey")
			pcall(function()
				run.root:SetAttribute("Grey", true)
			end)
			h.everyone({ fx = "isle", state = true })
			local q = T.girl
			A.film("grey", { camp = h.v3(run.camp), girl = h.v3(run.at(q[1], q[2], 0)) })
			W.untilT = math.max(run.hushUntil or now, now) + T.seconds
			for _, f in W.lost do
				wait(f, f.at)
			end
			-- (four times a second: whoever has your hand is never far behind it)
			task.spawn(function()
				while R.run == run and not run.over and W.state == "out" do
					task.wait(0.25)
					if W.state == "out" and not A.filming() then
						local ok, err = pcall(comes, os.clock())
						if not ok then
							warn("[IslandGrey] " .. tostring(err))
						end
					end
				end
			end)
			task.delay(math.max(0, (run.hushUntil or now) - now) + 0.2, function()
				if R.run == run and not run.over and W.state == "out" then
					h.note(T.open)
				end
			end)
		elseif W.state == "out" then
			-- (nobody can hear a mountain that has no breath left: the ash that hurts comes after)
			if ops.ash.next then
				ops.ash.next = math.max(ops.ash.next, now + 45)
			end
			if now >= W.untilT or W.left() == 0 or ops.stage ~= 2 then
				local girl = A.saved.boram
				finish()
				W.clear()
				if ops.stage == 2 then
					A.light(nil)
				end
				local n, all = W.saved, #T.lost
				h.note(string.format(if n >= all and girl then T.shut.all elseif n > 0 or girl then T.shut.some else T.shut.none, n + (if girl then 1 else 0), all + 1))
				if n == 0 then
					A.gone.grey = true
				end
			end
		end
	end
	function W.hold(dt: number)
		if W.untilT and W.state == "out" then
			W.untilT += dt
		end
	end

	function W.view(player: any, v: any): boolean
		if W.state ~= "out" then
			return false
		end
		local left = math.max(0, math.ceil((W.untilT or 0) - os.clock()))
		local clock = string.format("It lifts in %d:%02d.", left // 60, left % 60)
		local root = Kit.rootOf(player)
		if not root then
			return false
		end
		local n = led(player)
		local marks, names = {}, {}
		if n > 0 then
			local to, name = nearest(root.Position)
			table.insert(marks, Kit.v3t(to + V(0, 6, 0)))
			table.insert(names, name)
			v.objective = string.format("%s %s", T.lead, clock)
		else
			v.objective = string.format("%s (%d of %d). %s", T.ask, W.saved + (if A.saved.boram then 1 else 0), #W.lost, clock)
		end
		if n < T.hands then
			for _, f in W.lost do
				if f.state == "lost" then
					table.insert(marks, Kit.v3t(f.at + V(0, 3, 0)))
					table.insert(names, if f.girl then "Boram" else "Lost")
				end
			end
		end
		v.marks, v.markNames = marks, names
		return true
	end
	return W
end

return Grey
