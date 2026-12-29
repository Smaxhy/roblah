--[[
	WHAT THE MEASURE'S BOSSES SHARE (server/HunterLive/Measure; the three of act 4 are made of it: Twins, Crown,
	Gatewright). Nothing in here decides anything: it marks, waits, turns, opens and holds back the last tenth.

		local K = Kit.new(X, "TwinsDoes", TUNE)      TUNE: share, most, keep
		K.tele(inst, shape, at, opts, after, m)      a marked blow (Dungeon.telegraph)
		K.blow(key, extra)                           its options: how hard (TUNE.share), how much at most (TUNE.most)
		K.later(inst, g, secs, fn)                   once it is still up, and nothing is being shown
		K.show(m, what, secs, motion)                what it is doing, for its body and for the client
		K.once(inst, g, key, line, tone)             said once in a fight
		K.stand(room, boss) -> g                     it doesn't walk by itself; `at`, `face`, `up`, `told`, `bag`
		K.turn(g, to, most)                          a little toward somebody
		K.move(g, to)                                it is somewhere else now
		K.open(inst, boss, g, secs)                  it stands open
		K.keep(boss, g, got, now) -> got             it doesn't fall before its last tenth has been seen (g.seen10)
]]
local Kit = {}
local V3 = Vector3.new

function Kit.flat(a: Vector3, b: Vector3): number
	return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
function Kit.toward(a: Vector3, b: Vector3, other: Vector3?): Vector3
	local d = V3(b.X - a.X, 0, b.Z - a.Z)
	return if d.Magnitude > 0.5 then d.Unit else other or V3(0, 0, 1)
end

function Kit.new(X: any, does: string, T: any): any
	local K: any = { flat = Kit.flat, toward = Kit.toward }

	function K.tele(inst: any, shape: string, at: Vector3, opts: any, after: number, m: any)
		local D = X.D()
		if D then
			D.telegraph(inst, shape, at, opts, after, m.def.dmg, m)
		end
	end
	function K.blow(key: string, extra: any?): any
		local o = extra or {}
		o.share, o.most, o.motion, o.own = T.share[key], T.most[key] or T.most.blow, "slam", "weigher"
		return o
	end
	function K.alive(inst: any, g: any): boolean
		return not inst.done and X.hpOf(g.m) > 0
	end
	function K.later(inst: any, g: any, after: number, fn: () -> ())
		task.delay(after, function()
			if K.alive(inst, g) and not (inst.intro and os.clock() < inst.intro.untilT - 0.2) then
				fn()
			end
		end)
	end
	function K.show(m: any, what: string, secs: number, motion: string?)
		pcall(function()
			m.model:SetAttribute(does, what)
			m.model:SetAttribute("BossMotion", motion or "slam")
			m.model:SetAttribute("BossWind", secs)
			m.model:SetAttribute("BossImpact", workspace:GetServerTimeNow() + secs)
		end)
	end
	function K.once(inst: any, g: any, key: string, line: string, tone: string?)
		if not g.told[key] then
			g.told[key] = true
			X.say(inst, line, tone)
		end
	end
	function K.put(m: any, at: Vector3, up: number, face: Vector3)
		pcall(function()
			local p = V3(at.X, at.Y + up, at.Z)
			m.model:PivotTo(CFrame.lookAt(p, p + face))
		end)
	end
	function K.stand(room: any, boss: any, tag: string): any
		local m = boss.m
		local root = m.model.PrimaryPart
		local layout = room.layout
		local at = if root then V3(root.Position.X, layout.floorY, root.Position.Z) else layout.center
		local near = layout.near or (layout.center + V3(0, 0, 10))
		local face = V3(0, 0, if near.Z >= at.Z then 1 else -1)
		local g: any = { m = m, at = at, face = face, told = {}, bag = 0, up = if root then root.Position.Y - layout.floorY else 8 }
		m.busyUntil, m.noTurn = math.huge, true
		pcall(function()
			m.model:PivotTo(CFrame.lookAt(root.Position, root.Position + face))
			root.Anchored = true
			m.model:SetAttribute("Climb", tag)
		end)
		return g
	end
	function K.turn(g: any, to: Vector3, most: number)
		local want = Kit.toward(g.at, to, g.face)
		if want:Dot(g.face) < 0.995 then
			local a, b = math.atan2(g.face.X, g.face.Z), math.atan2(want.X, want.Z)
			local d = (b - a + math.pi) % (2 * math.pi) - math.pi
			a += math.clamp(d, -most, most)
			g.face = V3(math.sin(a), 0, math.cos(a))
			K.put(g.m, g.at, g.up, g.face)
		end
	end
	function K.move(g: any, to: Vector3)
		g.at = to
		g.moved = (g.moved or 0) + 1
		K.put(g.m, g.at, g.up, g.face)
	end
	function K.open(inst: any, boss: any, g: any, secs: number)
		g.openUntil = os.clock() + secs
		X.D().openBoss(inst, boss, secs, true)
	end
	function K.keep(boss: any, g: any, got: number, now: number): number
		local hp = X.hpOf(g.m)
		local least = boss.maxHp * (if not g.tenth then T.keep[1] elseif not g.seen10 then T.keep[2] else 0)
		if got > 0 and least > 0 and hp - got < least then
			g.keptAt = g.keptAt or now
			if now - g.keptAt < T.keep[3] then
				got = math.max(0, hp - least)
			end
		end
		return got
	end
	-- where everybody was at the last blow, for the ones that lead you
	function K.seen(g: any, here: { any })
		g.seen = {}
		for _, p in here do
			g.seen[p.player] = p.at
		end
	end
	function K.lead(g: any, p: any, most: number): Vector3
		local was = g.seen and g.seen[p.player]
		local go = if was then V3(p.at.X - was.X, 0, p.at.Z - was.Z) else V3(0, 0, 0)
		return if go.Magnitude > 1 then p.at + go.Unit * math.min(most, go.Magnitude * 2) else p.at
	end
	-- a part of the floor's furniture: theirs, seen by everybody, touched by nobody
	function K.part(inst: any, g: any, name: string, size: Vector3, cf: CFrame, color: Color3, o: any?): BasePart
		if not g.folder then
			g.folder = Instance.new("Folder")
			g.folder.Name = "ClimbThings"
			g.folder.Parent = inst.layout.model
		end
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, Enum.Material.SmoothPlastic
		for k, v in o or {} do
			(p :: any)[k] = v
		end
		p.Parent = g.folder
		return p
	end
	function K.sweep(g: any)
		if g and g.folder then
			pcall(function()
				g.folder:Destroy()
			end)
			g.folder = nil
		end
	end
	return K
end

return Kit
