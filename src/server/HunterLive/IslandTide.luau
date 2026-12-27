--[[
	ACT TWO, THE TIDE (BitLeveling, server; a part of IslandActs, for an island whose story has a `tide`:
	Games/BitLeveling/IslandStory). At the height of the eight tasks the storm comes and the sea leaves the bay
	(film). The old town under it lies dry for a while, and in its street people stand in the glass:

	  break the glass   whoever does it has them on their back at once; what slept beside them wakes
	  carry them up     to the steps at the top of the street: safe there, no button to press
	  the sea gate      a winch by the steps: more time down there, and the noise brings a pack
	  the sea comes back: whoever still stands in the street is brought to the steps by it, with whoever they
	                    carry; the glass that is still whole goes under

	Nothing of the operation waits for it: the tasks and the calls go on, so every minute down there is a minute
	less up here. That is the price; the people are what it buys (IslandActs: what they do in the queen's fight).

		IslandTide.install(ctx, A, help) -> W
		IslandTide.pod(B, x, z, y, small?) -> parts    the glass itself
		W.step(now)            called with every step of the operation from the second stage on
		W.start(now) -> bool   it begins now (else when the tasks or the clock say so)
		W.view(player, v)      what the HUD says while the bay is dry
		W.clear()
]]
local Tide = {}
local V = Vector3.new

-- somebody in the swarm's glass: amber on a foot of resin, three ribs that hold it (act three has one too)
local AMBER, RESIN = Color3.fromRGB(255, 190, 96), Color3.fromRGB(150, 96, 44)
function Tide.pod(B: any, x: number, z: number, y: number, small: boolean?): { BasePart }
	local out = {}
	local tall = if small then 8.4 else 10
	local turn = (x * 0.37 + z * 0.11) % 6.28
	local function round(name: string, at: Vector3, size: Vector3, color: Color3, mat: any, clear: number, cf: CFrame?): BasePart
		local p = B.put(name, at, size, color, mat, false, cf, { clear = clear })
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		table.insert(out, p)
		return p
	end
	round("GlassCell", V(x, y + tall * 0.47, z), V(6.6, tall, 6.2), AMBER, Enum.Material.Glass, 0.52, CFrame.Angles(0, turn, 0.04))
	round("CellFoot", V(x, y + 0.5, z), V(9, 2.6, 8.4), RESIN, Enum.Material.SmoothPlastic, 0, CFrame.Angles(0, turn, 0))
	for k = 0, 2 do
		local a = turn + k * 2.094
		local out1 = V(math.sin(a), 0, math.cos(a))
		-- (three ribs of resin that hold it, leaning in over the top)
		round("CellRib", V(x, y + tall * 0.5, z) + out1 * 3.3, V(1.1, tall * 1.04, 1.5), RESIN:Lerp(AMBER, 0.25), Enum.Material.SmoothPlastic, 0, CFrame.Angles(0, a, 0) * CFrame.Angles(-0.13, 0, 0))
	end
	return out
end

function Tide.install(c: any, A: any, h: any): any
	local T = A.story and A.story.tide
	local W: any = { state = "in", cells = {}, carry = {}, saved = 0 }
	if not T then
		return { state = "none", step = function() end, start = function()
			return false
		end, view = function() end, clear = function() end }
	end
	local L, R, run, ops, def = c.L, c.R, c.run, c.ops, c.def
	local Kit, Npcs = c.Kit, L.Npcs
	local ashore = c.ashore
	local Island: any = nil
	local Talk = require(script.Parent:WaitForChild("NpcTalk")) :: any
	local function steps(): Vector3
		return run.at(T.steps[1], T.steps[2], 0)
	end
	W.T = T

	local function everyone(d: any)
		for _, p in ashore() do
			h.tell(p, d)
		end
	end
	local function drain(k: number)
		W.k = k
		pcall(function()
			Island = Island or require(script.Parent:WaitForChild(def.module)) :: any
			Island.drain(run.root, math.min(k, 0.985)) -- (1 would take the water away for good)
		end)
	end
	-- (down there: in the bay's own ground, below the quay)
	local function below(p: any): boolean
		local root = Kit.rootOf(p)
		if not root then
			return false
		end
		local x, z = root.Position.X - run.origin.X, root.Position.Z - run.origin.Z
		local b = T.bay
		return x > b[1] and z > b[2] and x < b[3] and z < b[4] and root.Position.Y - run.origin.Y < 1
	end
	W.below = below
	-- (out of the bay, whichever way they came up)
	local function dry(pos: Vector3): boolean
		local x, z = pos.X - run.origin.X, pos.Z - run.origin.Z
		local b = T.bay
		return pos.Y > run.origin.Y - 1 and (x > b[3] or x < b[1] or z < b[2] or z > b[4])
	end

	-- ── the street ──
	local function lift(player: any, f: any)
		W.carry[player] = f
		f.state, f.by = "carried", player
		if f.thing then
			f.thing.used = true
			h.kill(f.thing.part)
			f.thing = nil
		end
		pcall(function()
			f.r.model.PrimaryPart.Anchored = true
			f.r.model:SetAttribute("Doing", "carried")
			player.Character:SetAttribute("Carrying", "person")
		end)
		everyone({ fx = "isle", carry = { model = f.r.model, by = player.UserId } })
	end
	local function letGo(player: any): any
		local f = W.carry[player]
		W.carry[player] = nil
		pcall(function()
			player.Character:SetAttribute("Carrying", nil)
		end)
		if f then
			f.by = nil
			pcall(function()
				f.r.model:SetAttribute("Doing", nil)
			end)
			everyone({ fx = "isle", carry = { model = f.r.model } })
		end
		return f
	end
	-- somebody who can't be carried on (their carrier fell, or had their hands full): they wait where they are
	local function lie(f: any, at: Vector3)
		f.state = "waits"
		local ground = run.land.floor(at.X - run.origin.X, at.Z - run.origin.Z) + run.origin.Y
		f.at = V(at.X, ground, at.Z)
		pcall(function()
			f.r.model.PrimaryPart.CFrame = CFrame.new(f.at + V(0, 3, 0))
			f.r.model:SetAttribute("Doing", "puff")
			Npcs.plant(f.r, steps(), ground)
		end)
		f.thing = c.thing({
			name = "WaitsInStreet", at = f.at + V(0, 3, 0), size = V(3, 5, 3), clear = 1, verb = T.lift, object = T.freed, hold = 0.5, reach = 10,
			on = function(player, _t)
				if f.state ~= "waits" or W.carry[player] then
					return false
				end
				lift(player, f)
				return true
			end,
		})
	end
	local function cells()
		local B, model = h.builder("OldStreet")
		W.model = model
		W.g = c.group("street", run.at(T.cells[1][1], T.cells[1][2], 1), 420)
		for k, q in T.cells do
			local x, z = q[1], q[2]
			local y = run.land.floor(x, z)
			local at = run.origin + V(x, y, z)
			local f: any = { k = k, at = at, line = q[3], state = "glass", parts = Tide.pod(B, x, z, y, q.small) }
			W.cells[k] = f
			local ok, r = pcall(Npcs.responder, "civilian", at, steps())
			if ok and r then
				f.r = r
				pcall(function()
					if q.small then
						r.model:ScaleTo(0.78)
					end
					r.model:SetAttribute("Doing", "held")
				end)
				Npcs.plant(r, steps(), at.Y)
				pcall(function()
					r.model.PrimaryPart.Anchored = true
				end)
			else
				f.state = "none"
			end
		end
		-- the winch by the steps: two iron cheeks, a drum with its chain, a wheel to turn
		local g = T.gate
		if g then
			local x, z = g.at[1], g.at[2]
			local y = run.land.floor(x, z)
			local iron, rust = Color3.fromRGB(74, 82, 90), Color3.fromRGB(150, 92, 62)
			local turn = CFrame.Angles(0, g.turn or 0, 0)
			local cf = CFrame.new(x, y, z) * turn
			local function put(name: string, at: Vector3, size: Vector3, color: Color3, mat: any, cf1: CFrame?, more: any?): BasePart
				return B.put(name, cf:PointToWorldSpace(at), size, color, mat, false, turn * (cf1 or CFrame.identity), more)
			end
			put("GateBase", V(0, 0.5, 0), V(8, 1, 5), Color3.fromRGB(150, 146, 142), Enum.Material.Limestone)
			for s = -1, 1, 2 do
				put("GateCheek", V(s * 2.8, 3, 0), V(0.7, 5, 3.4), iron, Enum.Material.Metal, CFrame.Angles(0, 0, s * 0.06))
			end
			put("GateDrum", V(0, 3.6, 0), V(5.2, 2.2, 2.2), rust, Enum.Material.CorrodedMetal, nil, { shape = Enum.PartType.Cylinder })
			for q = -2, 2 do
				put("GateChain", V(q * 0.8, 3.6, 0), V(0.35, 2.7, 2.7), iron:Lerp(Color3.new(1, 1, 1), 0.2), Enum.Material.Metal, nil, { shape = Enum.PartType.Cylinder })
			end
			put("GateWheel", V(3.5, 3.6, 0), V(0.5, 5, 5), Color3.fromRGB(176, 62, 48), Enum.Material.Metal, nil, { shape = Enum.PartType.Cylinder })
			put("GateHub", V(3.8, 3.6, 0), V(0.5, 1.4, 1.4), iron, Enum.Material.Metal, nil, { shape = Enum.PartType.Cylinder })
			W.gate = c.thing({
				name = "SeaGate", at = run.origin + V(x, y + 3.4, z), size = V(5, 5, 5), clear = 1, verb = g.verb, object = g.object, hold = g.hold, reach = 11, enabled = false,
				on = function(player, th)
					if W.state ~= "out" or W.wound then
						return false
					end
					W.wound = player
					th.used = true
					th.prompt.Enabled = false
					W.untilT += g.more
					A.chose.gate = true
					c.points(player, 2)
					local pack = c.group("gate", run.origin + V(x, y, z), 120)
					c.ring(pack, def.swarm, g.pack + math.floor(g.per * #ashore()), 34, 56)
					everyone({ fx = "isle", gate = { x = x + run.origin.X, y = y + run.origin.Y + 3.6, z = z + run.origin.Z } })
					h.note(g.say)
					return true
				end,
			})
		end
	end
	-- the glass gives way: they are on your back before they know it. What slept beside it doesn't sleep now
	local function crack(player: any, f: any)
		for _, p in f.parts do
			if p.Name ~= "CellFoot" then
				h.kill(p)
			end
		end
		everyone({ fx = "isle", crack = { f.at.X, f.at.Y, f.at.Z } })
		c.points(player, 1.5)
		if W.carry[player] then
			lie(f, f.at)
		else
			lift(player, f)
		end
		local spots = {}
		for k = 0, 5 do
			local a = k * 1.047 + f.k
			table.insert(spots, f.at + V(math.cos(a) * 19, 0, math.sin(a) * 19))
		end
		c.ring(W.g, { "ant_worker", "wasp_lancer" }, T.wake + math.floor(#ashore() / 4), 0, 0, spots)
	end
	local function open()
		for _, f in W.cells do
			if f.state == "glass" then
				f.thing = c.thing({
					name = "GlassCell", at = f.at + V(0, 4, 0), size = V(4, 6, 4), clear = 1, verb = T.verb, object = T.object, hold = T.hold, reach = 11,
					on = function(player, th)
						if f.state ~= "glass" or W.state ~= "out" then
							return false
						end
						th.used = true
						h.kill(th.part)
						f.thing = nil
						crack(player, f)
						return true
					end,
				})
			end
		end
		if W.gate then
			W.gate.prompt.Enabled = true
		end
	end
	local function safe(player: any?, f: any, at: Vector3)
		f.state = "safe"
		W.saved += 1
		A.count.street = W.saved
		A.saved.street = true
		if player then
			c.points(player, 3)
		end
		local ground = run.land.floor(at.X - run.origin.X, at.Z - run.origin.Z) + run.origin.Y
		pcall(function()
			f.r.model.PrimaryPart.CFrame = CFrame.new(V(at.X, ground + 3, at.Z))
			Npcs.plant(f.r, at + V(20, 0, 0), ground)
		end)
		Talk.bubble(f.r.model, f.line, 5)
		task.delay(3.4, function()
			pcall(function()
				f.r.model.PrimaryPart.Anchored = false
				f.r.hum.WalkSpeed = 15
				f.r.hum:MoveTo(run.at(T.up[1], T.up[2], 0))
			end)
		end)
		task.delay(10, function()
			pcall(Npcs.removeResponder, f.r)
		end)
	end

	function W.left(): number
		local n = 0
		for _, f in W.cells do
			n += if f.state == "glass" or f.state == "waits" or f.state == "carried" then 1 else 0
		end
		return n
	end
	local function carriers()
		local top = steps()
		for player, f in table.clone(W.carry) do
			local root = player.Parent and Kit.rootOf(player)
			local hum = root and player.Character:FindFirstChildOfClass("Humanoid")
			if not root or not hum or hum.Health <= 0 or R.on(root.Position) ~= run.arc then
				letGo(player)
				lie(f, f.last or f.at)
				continue
			end
			f.last = root.Position
			if Kit.flat(root.Position, top) < T.wide or dry(root.Position) then
				letGo(player)
				safe(player, f, root.Position)
			else
				pcall(function()
					f.r.model.PrimaryPart.CFrame = root.CFrame * CFrame.new(0, 1, 1.35)
				end)
			end
		end
	end
	-- (R.fell: they are put down in the camp at once, and what they carried stays where they fell)
	local dropped = ops.dropped
	function ops.dropped(player: any)
		local f = letGo(player)
		if f then
			lie(f, f.last or f.at)
		end
		if dropped then
			dropped(player)
		end
	end
	-- the sea is back: it carries whoever is down there to the steps, and whoever they carry with them
	local function sweep()
		local top = steps()
		for _, p in ashore() do
			if below(p) then
				local f = letGo(p)
				local spot = top + V((p.UserId % 5 - 2) * 3, 4, (p.UserId % 3) * 3)
				R.lead(p, spot, run.camp)
				if f then
					safe(p, f, spot)
				end
			end
		end
		for player, f in table.clone(W.carry) do
			letGo(player)
			safe(player, f, top)
		end
		for _, f in W.cells do
			if f.state == "glass" or f.state == "waits" then
				f.state = "gone"
				if f.thing then
					f.thing.used = true
					h.kill(f.thing.part)
					f.thing = nil
				end
				pcall(Npcs.removeResponder, f.r)
			end
		end
		c.drop(W.g)
	end

	function W.start(now: number): boolean
		if W.state ~= "in" or not run.land or not run.root then
			return false
		end
		W.state = "comes"
		cells()
		-- (whoever is far away gets the bay sent before it is filmed)
		for _, p in ashore() do
			task.spawn(function()
				pcall(function()
					p:RequestStreamAroundAsync(run.at(T.view[1], T.view[2], 12), 3)
				end)
			end)
		end
		W.filmAt = now + 3
		return true
	end
	function W.step(now: number)
		if W.state == "in" then
			if ops.stage == 2 and (ops.doneCount() >= T.tasks or now - ops.ev.stageAt >= T.after) and #ashore() > 0 then
				W.start(now)
			end
		elseif W.state == "comes" then
			if ops.stage ~= 2 then
				W.clear() -- (the way down is open already: the sea stays where it is)
				return
			elseif now < W.filmAt then
				return
			end
			W.state = "out"
			R.light(run.arc, "tide")
			pcall(function()
				run.root:SetAttribute("Storm", true)
			end)
			local top = steps()
			A.film("tide", { steps = { top.X, top.Y, top.Z } })
			local long = math.max(0, (run.hushUntil or now) - now)
			W.untilT = now + long + T.seconds
			W.dryAt = now
			everyone({ fx = "isle", state = true })
			-- (it runs out while the film shows it; on the server in steps, for whoever sees none)
			task.spawn(function()
				for k = 1, 24 do
					if R.run ~= run or run.over or W.state ~= "out" then
						return
					end
					drain(k / 24)
					task.wait(0.2)
				end
				W.dry = true
			end)
			task.delay(long + 0.2, function()
				if R.run == run and not run.over and W.state == "out" then
					open()
					h.note(T.open)
				end
			end)
		elseif W.state == "out" then
			carriers()
			if W.untilT - now < T.warn and not W.warned then
				W.warned = true
				everyone({ fx = "isle", surge = { left = W.untilT - now, rise = T.rise } })
			end
			if now >= W.untilT or (W.dry and W.left() == 0 and next(W.carry) == nil) then
				W.state, W.backAt = "back", now
			end
		elseif W.state == "back" then
			carriers()
			local k = 1 - (now - W.backAt) / T.rise
			drain(math.max(0, k))
			if k < 0.42 and not W.swept then
				W.swept = true
				sweep()
			end
			if k <= 0 then
				W.state = "over"
				local n, all = W.saved, #W.cells
				h.note(if n >= all then T.shut.all elseif n > 0 then string.format(T.shut.some, n, all) else T.shut.none)
				if n == 0 then
					A.gone.street = true
				end
				h.kill(W.model)
				W.model = nil
				if W.gate then
					W.gate.used = true
					h.kill(W.gate.part)
				end
				if W.onOver then
					W.onOver(n)
				end
			end
		end
	end
	-- (the clock of the sea stands still while a film runs, like the operation's own)
	function W.hold(dt: number)
		if W.untilT and W.state == "out" and W.dry then
			W.untilT += dt
		elseif W.backAt and W.state == "back" then
			W.backAt += dt
		end
	end

	function W.view(player: any, v: any): boolean
		if W.state ~= "out" and W.state ~= "back" then
			return false
		end
		local left = math.max(0, math.ceil((W.untilT or 0) - os.clock()))
		local clock = if W.state == "back" then "The sea is coming back!" else string.format("The sea is back in %d:%02d.", left // 60, left % 60)
		local root = Kit.rootOf(player)
		local marks, names = v.marks or {}, v.markNames or {}
		if W.carry[player] then
			v.objective = string.format("%s %s", T.carry, clock)
			v.marks, v.markNames = { Kit.v3t(steps() + V(0, 3, 0)) }, { "The steps" }
			return true
		end
		if root and Kit.flat(root.Position, run.at(T.view[1], T.view[2], 0)) < T.near then
			v.objective = string.format("%s (%d of %d). %s", T.ask, W.saved, #W.cells, clock)
			marks, names = {}, {}
			for _, f in W.cells do
				if f.state == "glass" or f.state == "waits" then
					table.insert(marks, Kit.v3t(f.at + V(0, 5, 0)))
					table.insert(names, if f.state == "glass" then "In the glass" else "Waits for you")
				end
			end
			if W.gate and not W.wound and W.state == "out" then
				table.insert(marks, Kit.v3t(W.gate.at))
				table.insert(names, "The sea gate")
			end
			v.marks, v.markNames = marks, names
			return true
		end
		-- (far away, at a task: the bay is one more mark on their map)
		if W.state == "out" and #marks < 9 then
			table.insert(marks, Kit.v3t(run.at(T.cells[1][1], T.cells[1][2], 6)))
			names[#marks] = string.format("The dry bay  %d:%02d", left // 60, left % 60)
			v.marks, v.markNames = marks, names
		end
		return false
	end

	function W.clear()
		for player in table.clone(W.carry) do
			letGo(player)
		end
		for _, f in W.cells do
			if f.r then
				pcall(Npcs.removeResponder, f.r)
			end
			if f.thing then
				h.kill(f.thing.part)
			end
		end
		W.cells = {}
		if W.model then
			h.kill(W.model)
			W.model = nil
		end
		if W.gate then
			h.kill(W.gate.part)
			W.gate = nil
		end
		pcall(function()
			run.root:SetAttribute("Storm", nil)
		end)
		if W.state ~= "over" then
			W.state = "over"
		end
	end
	return W
end

return Tide
