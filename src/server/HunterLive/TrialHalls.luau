--[[
	THE HALLS THAT ASK FOR MORE THAN A KILL (server/HunterLive/ClassTrial runs them; the data is
	Games/BitLeveling/ClassTrials). Each is one class's skill made into a room:

		seals   place     foes only count when they fall inside the lit ring; it moves each time
		lamps   unseen    put out the lamps while a sweep of light goes round; seen, one is lit again
		marks   choosing  the marked one, then the next; fell another and you're set back one
		guard   standing  they go for a door, a ferry, a gate: it has to last
		tend    mending   people in beds who are getting worse: your heals reach them, foes go for them

		local G = TrialHalls.install(H)    H: { say, hpOf, npcs, playersAt }
		G[goal].fill(inst, room, stage, T)
		G[goal].step(inst, room, stage, T, now, dt, left) -> done, keepComing
		G[goal].line(stage, T) -> string   the line at the top
		G.beds(center, radius, out)        the people in beds a heal reaches
		G.lit(inst, room, now, dt) -> (Vector3, number)?    the keeper's lit ring

	What they guard never makes you fail the trial: it goes down, the hall starts again.
]]
local TrialHalls = {}

local GOLD = Color3.fromRGB(236, 200, 112)
local V = Vector3.new

function TrialHalls.install(H: any): any
	local G: any = {}
	local all: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- (rooms with beds in them)

	local function part(room: any, name: string, size: Vector3, cf: CFrame, color: Color3, o: any?): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color = size, cf, color
		p.Material = Enum.Material.SmoothPlastic
		for k, v in o or {} do
			(p :: any)[k] = v
		end
		p.Parent = room.trial.folder
		return p
	end
	local function folder(inst: any, room: any)
		if room.trial.folder then
			return
		end
		local f = Instance.new("Folder")
		f.Name = "TrialHall"
		f.Parent = inst.layout.model
		room.trial.folder = f
	end
	-- a ring on the floor out of short bars, that can be moved
	local function ring(room: any, radius: number, color: Color3): any
		local bars = {}
		local n = 24
		for i = 1, n do
			table.insert(bars, part(room, "TrialRing", V(0.4, 0.14, radius * 2 * math.pi / n * 0.62), CFrame.new(0, -400, 0), color, { Material = Enum.Material.Neon }))
		end
		local y = room.layout.floorY + 0.14
		return function(at: Vector3, tone: Color3?)
			for i, p in bars do
				local a = i / n * math.pi * 2
				p.CFrame = CFrame.new(at.X + math.cos(a) * radius, y, at.Z + math.sin(a) * radius) * CFrame.Angles(0, -a, 0)
				if tone then
					p.Color = tone
				end
			end
		end
	end
	-- the k-th place of a hall: a third of the way out, round the middle, never two alike in a row
	local function place(room: any, k: number, far: number): Vector3
		local c, size = room.layout.center, room.layout.size
		local a = k * 2.399 + room.index
		local rx, rz = 18, 18
		if typeof(size) == "Vector2" or typeof(size) == "Vector3" then
			rx = size.X / 2
			rz = (if typeof(size) == "Vector3" then size.Z else size.Y) / 2
		end
		return V(c.X + math.cos(a) * math.min(rx * far, 34), room.layout.floorY, c.Z + math.sin(a) * math.min(rz * far, 34))
	end
	local function flat(a: Vector3, b: Vector3): number
		return V(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local function rootOf(m: any): BasePart?
		if m.gone then
			return nil
		end
		local ok, r = pcall(function() -- (its body may just have been taken away)
			return m.model.PrimaryPart
		end)
		return if ok then r else nil
	end
	local function bar(room: any, at: Vector3, w: number, color: Color3): any
		part(room, "TrialBarBack", V(w + 0.3, 0.7, 0.2), CFrame.new(at), Color3.fromRGB(28, 26, 32))
		local f = part(room, "TrialBar", V(w, 0.45, 0.3), CFrame.new(at), color, { Material = Enum.Material.Neon })
		return function(k: number)
			k = math.clamp(k, 0.01, 1)
			f.Size = V(w * k, 0.45, 0.3)
			f.CFrame = CFrame.new(at - V(w * (1 - k) / 2, 0, 0))
			f.Color = if k < 0.35 then Color3.fromRGB(214, 78, 66) else color
		end
	end
	-- foes that go for a thing instead of a Hunter, until a Hunter hits them or calls them off
	local function drive(room: any, now: number, to: (m: any) -> Vector3?, bite: (m: any) -> ())
		for _, m in room.monsters do
			local r = rootOf(m)
			if r and H.hpOf(m) > 0 then
				local hp = H.hpOf(m)
				if hp < (m.trialHp or hp) then
					m.trialStruck = now
				end
				m.trialHp = hp
				local by = H.npcs and H.npcs.provoked
				local pv = by and by[m]
				if (pv and pv.untilT > now) or (m.trialStruck or 0) > now - 3.5 then
					m.lureUntil = 0
				else
					local at = to(m)
					if at then
						m.lureAt, m.lureUntil = at, now + 0.6
						if flat(r.Position, at) < 9 and now >= (m.trialBite or 0) then
							m.trialBite = now + 1.5
							bite(m)
						end
					end
				end
			end
		end
	end
	local function again(room: any, T: any)
		-- (it starts over: what was sent goes, what was won doesn't count)
		for _, m in room.monsters do
			if H.hpOf(m) > 0 then
				m.summoned, m.trialCounted = true, true
				m.hum.Health = 0
			end
		end
		T.t, T.kills, T.times = 0, 0, (T.times or 0) + 1
		T.sentAt = os.clock() + 3
	end

	-- ── seals: where they fall ──
	G.seals = {
		fill = function(inst, room, stage, T)
			folder(inst, room)
			T.radius = stage.radius or 9
			T.move = ring(room, T.radius, GOLD)
			T.spot = place(room, 1, 0.45)
			T.move(T.spot)
		end,
		step = function(inst, room, stage, T, now, _dt, _left)
			for _, m in room.monsters do
				if m.fallen and not m.trialCounted then
					m.trialCounted = true
					local r = rootOf(m)
					if r and flat(r.Position, T.spot) <= T.radius + 2 then
						T.kills += 1
						T.spot = place(room, T.kills + 1, 0.45)
						T.move(T.spot)
						T.movedAt = now
					else
						T.missed = now
					end
				end
			end
			-- (kinds that shoot from afar never come near it by themselves: with a Hunter standing in the ring,
			-- whatever has hung back for a few seconds is drawn into it)
			local stands = false
			for _, p in H.playersAt(inst) do
				stands = stands or flat(p.at, T.spot) <= T.radius
			end
			for _, m in room.monsters do
				local r = H.hpOf(m) > 0 and rootOf(m)
				if r then
					if not stands or flat(r.Position, T.spot) <= T.radius - 1.5 then
						m.trialFar = nil
					else
						m.trialFar = m.trialFar or now
						if now - m.trialFar > 4 then
							m.lureAt, m.lureUntil = T.spot, now + 0.6
						end
					end
				end
			end
			return T.kills >= stage.count, true
		end,
		line = function(stage, T)
			return string.format("%d of %d fell in the lit ring%s", T.kills, stage.count, if (T.missed or 0) > os.clock() - 3 then ". That one fell outside" else "")
		end,
	}

	-- ── lamps: not being seen ──
	G.lamps = {
		fill = function(inst, room, stage, T)
			folder(inst, room)
			T.lamps, T.dark, T.seen = {}, 0, 0
			for i = 1, stage.count do
				local at = place(room, i * 3, 0.7)
				part(room, "TrialLampPost", V(0.5, 5, 0.5), CFrame.new(at + V(0, 2.5, 0)), Color3.fromRGB(60, 54, 58), { Material = Enum.Material.Metal })
				local head = part(room, "TrialLamp", V(1.4, 1.6, 1.4), CFrame.new(at + V(0, 5.6, 0)), GOLD, { Material = Enum.Material.Neon })
				table.insert(T.lamps, { at = at, head = head, on = true, by = 0 })
			end
			-- (the sweep: two circles of light on the floor, walking round the hall)
			T.lights = {}
			for i = 1, stage.sweeps or 2 do
				local p = part(room, "TrialSweep", V(0.16, 13, 13), CFrame.new(0, -400, 0), Color3.fromRGB(255, 236, 180), { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.45 })
				table.insert(T.lights, { part = p, turn = i / (stage.sweeps or 2) * math.pi * 2 })
			end
		end,
		step = function(_inst, room, stage, T, now, dt, _left)
			local c = room.layout.center
			local far = flat(place(room, 3, 0.7), c)
			local caught = nil
			for i, l in T.lights do
				l.turn += dt * (0.5 + 0.12 * i) * (if i % 2 == 0 then -1 else 1)
				local r = far * (0.55 + 0.45 * math.sin(l.turn * 1.7 + i))
				l.at = V(c.X + math.cos(l.turn) * r, room.layout.floorY + 0.12, c.Z + math.sin(l.turn) * r)
				l.part.CFrame = CFrame.new(l.at) * CFrame.Angles(0, 0, math.pi / 2)
				for _, p in H.playersAt(_inst) do
					-- (a dash goes through the light unseen)
					if flat(p.at, l.at) < 6.5 and not p.dashing then
						caught = p
					end
				end
			end
			if caught and now > T.seen then
				T.seen = now + 4
				T.kills = 0
				for _, l in T.lamps do
					if not l.on then
						l.on, l.by = true, 0
						l.head.Color, l.head.Material = GOLD, Enum.Material.Neon
						break
					end
				end
				T.called = 2
				H.say(_inst, "You were seen. One lamp is lit again.", "danger")
			end
			if now > T.seen + 4 then
				T.called = 0
			end
			T.dark = 0
			for _, l in T.lamps do
				if l.on then
					local by = false
					for _, p in H.playersAt(_inst) do
						if flat(p.at, l.at) < 6 and now > T.seen - 3 then
							by = true
						end
					end
					l.by = math.max(0, l.by + (if by then dt else -dt))
					if l.by >= (stage.hold or 1.2) then
						l.on = false
						l.head.Color, l.head.Material = Color3.fromRGB(70, 62, 62), Enum.Material.SmoothPlastic
					end
				end
				if not l.on then
					T.dark += 1
				end
			end
			return T.dark >= stage.count, true
		end,
		line = function(stage, T)
			return string.format("%d of %d lamps out. Stand by one to put it out, and keep out of the light", T.dark or 0, stage.count)
		end,
	}

	-- ── marks: that one, and only that one ──
	G.marks = {
		fill = function(_inst, _room, _stage, T)
			T.last = os.clock()
		end,
		step = function(_inst, room, stage, T, now, _dt, _left)
			for _, m in room.monsters do
				if m.fallen and not m.trialCounted then
					m.trialCounted = true
					if m == T.mark then
						T.kills += 1
						T.mark, T.last = nil, now
					else
						T.kills = math.max(0, T.kills - 1)
						T.wrong = now
					end
				end
			end
			if T.mark and now > T.until_ then
				-- (too slow: it slips back into the crowd)
				T.mark.exposedUntil = 0
				T.mark, T.slow = nil, now
			end
			if not T.mark then
				local up = {}
				for _, m in room.monsters do
					if H.hpOf(m) > 0 and rootOf(m) then
						table.insert(up, m)
					end
				end
				if #up > 0 then
					T.k = (T.k or 0) + 1
					T.mark = up[T.k * 7 % #up + 1]
					T.until_ = now + stage.gap
					T.mark.exposeMult, T.mark.exposedUntil = 1, T.until_
				end
			end
			return T.kills >= stage.count, true
		end,
		line = function(stage, T)
			return string.format("%d of %d marked foes%s", T.kills, stage.count, if (T.wrong or 0) > os.clock() - 3 then ". Not that one: one back" elseif (T.slow or 0) > os.clock() - 3 then ". Too slow: a new mark" else string.format(", %d seconds each", stage.gap))
		end,
	}

	-- ── guard: it has to last ──
	local LOOKS: { [string]: any } = {
		door = { V(12, 13, 1.6), Color3.fromRGB(112, 82, 56), Enum.Material.Wood },
		ferry = { V(9, 3, 20), Color3.fromRGB(96, 74, 58), Enum.Material.WoodPlanks },
		shelves = { V(16, 11, 2.4), Color3.fromRGB(104, 70, 50), Enum.Material.Wood },
		shelter = { V(16, 9, 10), Color3.fromRGB(132, 130, 128), Enum.Material.Concrete },
		cart = { V(7, 5, 11), Color3.fromRGB(214, 208, 196), Enum.Material.Fabric },
	}
	G.guard = {
		fill = function(inst, room, stage, T)
			folder(inst, room)
			local look = LOOKS[stage.thing or "door"] or LOOKS.door
			local c = room.layout.center
			T.at = V(c.X, room.layout.floorY, c.Z)
			part(room, "TrialWard", look[1], CFrame.new(T.at + V(0, look[1].Y / 2, 0)), look[2], { Material = look[3], CanCollide = true, CanQuery = true, CastShadow = true })
			part(room, "TrialWardTrim", V(look[1].X + 0.6, 0.6, look[1].Z + 0.6), CFrame.new(T.at + V(0, look[1].Y, 0)), GOLD, { Material = Enum.Material.Metal })
			T.bar = bar(room, T.at + V(0, look[1].Y + 2.4, 0), 10, Color3.fromRGB(126, 190, 120))
			T.hp = 100
		end,
		step = function(inst, room, stage, T, now, dt, _left)
			drive(room, now, function()
				return T.at
			end, function(m)
				T.hp -= stage.bite or 4
				local r = rootOf(m)
				if r then
					m.model:SetAttribute("Attacking", (m.model:GetAttribute("Attacking") or 0) + 1)
				end
			end)
			T.bar(T.hp / 100)
			if T.hp <= 0 then
				T.hp = 100
				again(room, T)
				H.say(inst, "It went down. Everyone's out. From the start again.", "danger")
			else
				T.t += dt
			end
			return T.t >= stage.time, true
		end,
		line = function(stage, T)
			return string.format("%s: %d%%. Hold for %d more seconds", stage.what or "The door", math.max(0, math.ceil(T.hp or 100)), math.max(0, math.ceil(stage.time - T.t)))
		end,
	}

	-- ── tend: mending is the fight ──
	G.tend = {
		fill = function(inst, room, stage, T)
			folder(inst, room)
			T.beds = {}
			local c = room.layout.center
			for i = 1, stage.count do
				local a = i / stage.count * math.pi * 2 + 0.5
				local at = V(c.X + math.cos(a) * 9, room.layout.floorY, c.Z + math.sin(a) * 9)
				local cf = CFrame.lookAt(at, V(c.X, at.Y, c.Z))
				part(room, "TrialBed", V(3, 1.4, 6.4), cf * CFrame.new(0, 0.7, 0), Color3.fromRGB(120, 92, 70), { Material = Enum.Material.Wood })
				part(room, "TrialSheet", V(2.6, 0.9, 4.2), cf * CFrame.new(0, 1.7, -0.7), Color3.fromRGB(222, 220, 212), { Material = Enum.Material.Fabric })
				part(room, "TrialPillow", V(2, 0.4, 1.2), cf * CFrame.new(0, 1.55, 2.3), Color3.fromRGB(240, 238, 232), { Material = Enum.Material.Fabric })
				local head = part(room, "TrialHead", V(1.2, 1.2, 1.2), cf * CFrame.new(0, 2, 2.2), ({ Color3.fromRGB(226, 180, 148), Color3.fromRGB(142, 98, 74), Color3.fromRGB(196, 148, 112) })[i % 3 + 1])
				-- (what a heal sees: something with Health, somewhere)
				local model = { PrimaryPart = head, SetAttribute = function() end }
				table.insert(T.beds, { bed = true, kind = "bed", at = at, model = model, hum = { Health = 62, MaxHealth = 100 }, bar = bar(room, at + V(0, 5.4, 0), 4, Color3.fromRGB(126, 190, 120)) })
			end
			all[room] = T
		end,
		step = function(inst, room, stage, T, now, dt, _left)
			local worst, lost = nil, false
			for _, b in T.beds do
				b.hum.Health -= (stage.drain or 3) * dt
				if not worst or b.hum.Health < worst.hum.Health then
					worst = b
				end
			end
			drive(room, now, function(m)
				-- (each goes for the bed nearest to it)
				local r, best, bd = rootOf(m), nil, math.huge
				for _, b in T.beds do
					local d = flat((r :: BasePart).Position, b.at)
					if d < bd then
						best, bd = b, d
					end
				end
				m.trialBed = best
				return best and best.at
			end, function(m)
				local b = m.trialBed
				if b then
					local soak = if (b.guardUntil or 0) > now then b.guardMult or 1 else 1
					b.hum.Health -= (stage.bite or 7) * soak
					m.model:SetAttribute("Attacking", (m.model:GetAttribute("Attacking") or 0) + 1)
				end
			end)
			for _, b in T.beds do
				b.bar(b.hum.Health / b.hum.MaxHealth)
				lost = lost or b.hum.Health <= 0
			end
			T.low = worst and worst.hum.Health or 0
			if lost then
				for _, b in T.beds do
					b.hum.Health = 62
				end
				again(room, T)
				H.say(inst, "We're losing one. Carry them out, and start again.", "danger")
			else
				T.t += dt
			end
			local done = T.t >= stage.time
			if done then
				all[room] = nil
			end
			return done, true
		end,
		line = function(stage, T)
			return string.format("Keep all %d alive for %d more seconds. The worst is at %d%%", stage.count, math.max(0, math.ceil(stage.time - T.t)), math.max(0, math.ceil(T.low or 62)))
		end,
	}

	function G.beds(center: Vector3, radius: number, out: { any })
		for room, T in all do
			if room.state == "active" and T.folder and T.folder.Parent then
				for _, b in T.beds do
					if flat(b.at, center) < radius then
						table.insert(out, b)
					end
				end
			end
		end
	end

	-- the keeper's lit ring: it walks to a new place every nine seconds
	-- (o, for a boss in a hall as wide as a square: { near, reach } it opens within so many studs of there, and
	-- { every } seconds it stays)
	function G.lit(inst: any, room: any, now: number, o: any?): (Vector3, number)
		local T = room.trial
		if not T then
			T = { goal = "keeper", kills = 0, t = 0 }
			room.trial = T
		end
		folder(inst, room)
		T.radius = 13
		if not T.move then
			T.move = ring(room, T.radius, GOLD)
			T.k, T.nextRing = 0, 0
		end
		if now >= T.nextRing then
			T.nextRing = now + (o and o.every or 9)
			T.k += 1
			T.spot = place(room, T.k, 0.4)
			if o and o.near then
				local off = V(T.spot.X - o.near.X, 0, T.spot.Z - o.near.Z)
				if off.Magnitude > o.reach then
					T.spot = V(o.near.X, T.spot.Y, o.near.Z) + off.Unit * o.reach
				end
			end
			T.move(T.spot)
		end
		return T.spot, T.radius
	end
	function G.dark(room: any)
		local T = room.trial
		if T and T.move and T.spot then
			T.move(V(0, -900, 0))
			T.nextRing = 0
			for _, p in T.folder:GetChildren() do
				if p.Name == "TrialRing" then
					p.CFrame = CFrame.new(0, -400, 0)
				end
			end
			T.spot = nil
		end
	end
	return G
end

return TrialHalls
