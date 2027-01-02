--[[
	KINGS WITHOUT WORLDS (server/HunterLive/Measure, act 3; the data is Games/BitLeveling/MeasureKings): one of the
	four Monarchs of the hourly invasion, in its own finished world, and what is asked in its halls.

	THE HALLS
		carry    four things are left of that world. Walk up to one and it comes with you; bring it into the ring in
		         the middle and it has its color back. Whoever falls or leaves drops it where they stood.
		hang     its people hang on white lines. Strike a line at its foot, CUT times (a move counts double): it
		         breaks, and whatever is near falls over.
		cut      one line across the hall. No blow gets over it: only what stands on your side can be hurt. Every so
		         often it moves, marked first.
		king     (sent away) the Monarch itself. Its blows are the street's (Invasion/Monarch MOVES), smaller; it
		         yields before it falls.
	THE MONARCH, when it isn't that:
		trusted  walks with you through every hall and fights what you fight. The last blow is always left to you.
		made to pay   stands in the last room and fights the Measure for itself: its great blows are marked, and they
		         don't look who is standing there.
		Nobody can hurt it. The Plumb Line can pin it (Plumb), and a pin that isn't cut takes it out for DOWN seconds.
	It is a body of the game's own (Hunter/MonsterPack inv_*), never one of Npcs.monsters: no blow of yours lands on it.

		G.carry, G.hang, G.cut, G.king   { fill, step, line }, as Measure/Halls'
		G.arrive(...)     the scene on the roof, the first time (client/KingScenes)
		G.walk(inst)      every step of a hall: where it is, what it strikes       G.fight(inst, room, boss, now)   and in the last room
		G.where(inst) -> Vector3?   G.pin(inst) -> Vector3?   G.freed(inst, cut)   for Plumb
		G.blows(inst, at, near, keep) -> n    how many blows were struck there since the last time
		G.last(inst)      its one great blow at the very end     G.over(inst, won)      G.free(inst)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kings = {}

local V3 = Vector3.new
local WHITE, PALE, BRASS, OLD = Color3.fromRGB(244, 242, 236), Color3.fromRGB(214, 212, 206), Color3.fromRGB(206, 160, 82), Color3.fromRGB(132, 98, 54)
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

Kings.CARRY = { n = 4, near = 6.5, ring = 11 }
Kings.HANG = { n = 5, near = 9.5, blows = 4, reach = 20, stun = 2.4 }
Kings.CUT = { every = 13, warn = 1.7, width = 7, most = 0.16, over = 0.05 }
Kings.KING = { hp = 0.34, yield = 0.06, gap = { 2.2, 1.5 }, k = 0.62, share = 5.2, most = 0.32 } -- (hp: of what the boss behind it has)
Kings.ALLY = { scale = 0.74, speed = 25, reach = 13, every = 2.5, hall = 0.17, boss = 0.006, fury = 8, down = 26, tall = 12 }
Kings.THIRD = { every = 7.5, boss = 0.011, share = 3.2, most = 0.24 }

-- each of the four: the color its things have again, and the move of the street it strikes with beside you
local LOOK = {
	corrow = { Color3.fromRGB(214, 164, 78), Color3.fromRGB(96, 80, 64) },
	isaura = { Color3.fromRGB(128, 196, 236), Color3.fromRGB(196, 222, 240) },
	marrowen = { Color3.fromRGB(196, 44, 56), Color3.fromRGB(226, 178, 92) },
	saverne = { Color3.fromRGB(92, 176, 160), Color3.fromRGB(206, 160, 104) },
}

function Kings.install(X: any): any
	local G: any = { walking = X.L.walking }
	local shared = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim"))
	local function lib(path: { string }): any
		local ok, m = pcall(function()
			local at: any = shared
			for _, n in path do
				at = at:WaitForChild(n)
			end
			return require(at)
		end)
		return if ok then m else nil
	end
	local BossLooks, Lords = lib({ "Hunter", "BossLooks" }), lib({ "Hunter", "Invasion", "Lords" })
	local Street: any = nil
	pcall(function()
		Street = (require(script.Parent.Parent:WaitForChild("Invasion"):WaitForChild("Monarch")) :: any).MOVES
	end)
	local function row(id: string): any
		return X.Arc.kings.KINGS[id] or X.Arc.kings.KINGS.marrowen
	end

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
		if not room.trial.folder then
			local f = Instance.new("Folder")
			f.Name = "MeasureHall"
			f.Parent = inst.layout.model
			room.trial.folder = f
		end
	end
	local function flat(a: Vector3, b: Vector3): number
		return V3(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local function unit(v: Vector3, other: Vector3): Vector3
		local f = V3(v.X, 0, v.Z)
		return if f.Magnitude > 0.5 then f.Unit else other
	end
	local function rootOf(m: any): BasePart?
		local ok, r = pcall(function()
			return if m.gone then nil else m.model.PrimaryPart
		end)
		return if ok then r else nil
	end
	local function line(inst: any, id: string, what: string, tone: string?)
		local L, W = Lords and Lords.byId[id], row(id)
		for player in inst.players do
			pcall(function()
				X.L.event:FireClient(player, { fx = "story", who = if L then L.name else "", tone = tone, line = string.gsub(W.says[what] or "", "{you}", player.DisplayName) })
			end)
		end
	end
	-- (as many of them at once as the hall says, until all have come)
	local function keepUp(inst: any, room: any, stage: any, T: any, now: number, left: number, more: boolean): any
		if more and left < stage.alive + (T.players - 1) and now >= (T.sentAt or 0) then
			T.sentAt = now + 0.8
			T.sent = (T.sent or 0) + 1
			local n = T.sent
			return X.send(inst, room, stage, n * 3 + 1, stage.hp, if n % 3 == 0 then "measure_weight" elseif n % 3 == 1 then stage.kind else "measure_clerk")
		end
		return nil
	end
	local function spots(layout: any, n: number, edge: number): { Vector3 }
		-- (as far from one another, and from the middle, as the open floor lets them be)
		local all = {}
		for _, p in layout.spawns or {} do
			local q = V3(p.X, layout.floorY, p.Z)
			if math.abs(p.X - layout.center.X) < layout.size.X / 2 - edge and math.abs(p.Z - layout.center.Z) < layout.size.Y / 2 - edge and flat(q, layout.center) > 18 then
				table.insert(all, q)
			end
		end
		if #all < n then
			for i = 1, n do
				local a = i / n * math.pi * 2 + 0.6
				table.insert(all, V3(layout.center.X + math.cos(a) * (layout.size.X / 2 - edge - 2), layout.floorY, layout.center.Z + math.sin(a) * (layout.size.Y / 2 - edge - 4)))
			end
		end
		local out = { all[1] }
		while #out < n do
			local best, far = all[1], -1
			for _, p in all do
				local d = math.huge
				for _, q in out do
					d = math.min(d, flat(p, q))
				end
				if d > far then
					best, far = p, d
				end
			end
			table.insert(out, best)
		end
		return out
	end
	-- blows struck within `near` of a place since the last time it was asked (`keep` remembers): a swing is one, a move two
	function G.blows(inst: any, at: Vector3, near: number, keep: any): number
		keep.saw = keep.saw or {}
		local n = 0
		for _, p in X.playersAt(inst) do
			local w = X.L.walking[p.player]
			local id = w and tonumber(w.blowId) or 0
			local moves = (inst.kingCasts and inst.kingCasts[p.player]) or 0
			local was = keep.saw[p.player]
			keep.saw[p.player] = { id, moves }
			if was and flat(p.at, at) <= near then
				n += math.clamp(id - was[1], 0, 2) + math.clamp(moves - was[2], 0, 1) * 2
			end
		end
		return n
	end
	function G.cast(inst: any, player: Player)
		inst.kingCasts = inst.kingCasts or {}
		inst.kingCasts[player] = (inst.kingCasts[player] or 0) + 1
	end

	-- ══ its body ═══════════════════════════════════════════════════════════════════════════
	-- (a clean body beside the monsters', standing with its feet on the floor)
	local function stand(a: any, at: Vector3, face: Vector3)
		a.at, a.face = V3(at.X, a.floorY, at.Z), face
		pcall(function()
			local p = V3(at.X, a.floorY + a.up, at.Z)
			a.model:PivotTo(CFrame.lookAt(p, p + face))
		end)
	end
	local function dress(m: any, id: string, scale: number, floorY: number, at: Vector3): number
		pcall(function()
			m.model:ScaleTo(scale)
		end)
		if BossLooks then
			pcall(BossLooks.apply, m.model, "inv_" .. id, { rank = 6 })
		end
		local lo = math.huge
		local r = m.model.PrimaryPart
		pcall(function()
			local cf, size = m.model:GetBoundingBox()
			lo = cf.Position.Y - size.Y / 2
		end)
		local up = if r and lo < math.huge then r.Position.Y - lo else 6 * scale
		-- (never more than a tall body's worth: a cape or a blade that hangs lower isn't its feet)
		up = math.clamp(up, 3 * scale, 11 * scale)
		pcall(function()
			local L = Lords and Lords.byId[id]
			m.model.Name = if L then L.name else "Monarch"
			m.hum.DisplayName = m.model.Name
			m.model:SetAttribute("King", id)
			m.model:SetAttribute("BossName", m.model.Name)
			m.model:PivotTo(CFrame.new(at.X, floorY + up, at.Z))
			game:GetService("CollectionService"):AddTag(m.model, "King") -- (client/KingsLook)
		end)
		return up
	end
	local function motion(model: any, what: string, secs: number)
		pcall(function()
			model:SetAttribute("BossMotion", what)
			model:SetAttribute("BossWind", secs)
			model:SetAttribute("BossImpact", workspace:GetServerTimeNow() + secs)
			model:SetAttribute("KingN", (model:GetAttribute("KingN") or 0) + 1)
		end)
	end
	-- one of the four, standing: { model, m, id, at, floorY, up, face } or nil. No blow lands on it (KingCall asks too)
	function G.body(id: string, at: Vector3, floorY: number, parent: Instance, whose: string): any
		local ok, m = pcall(function()
			return X.npcs.spawnMonster(6, V3(at.X, floorY + 6, at.Z), nil :: any, "demon_noble", true)
		end)
		if not ok or not m then
			return nil
		end
		local i = table.find(X.npcs.monsters, m)
		if i then
			table.remove(X.npcs.monsters, i)
		end
		local a: any = { m = m, model = m.model, id = id, floorY = floorY, up = 6, at = at, face = V3(0, 0, -1) }
		a.up = dress(m, id, Kings.ALLY.scale, floorY, at)
		pcall(function()
			m.model.PrimaryPart.Anchored = true
			m.model:SetAttribute("Ally", whose)
			m.hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			m.hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			for _, p in m.model:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide, p.CanQuery = false, false
				end
			end
			m.model.Parent = parent -- (it goes when the Gate goes)
		end)
		stand(a, at, a.face)
		return a
	end
	G.stand, G.motion = stand, motion
	-- the one who stands with you: made once a Gate, moved along with it
	local function come(inst: any, at: Vector3, floorY: number): any
		local def = inst.storyDef
		if inst.kingAlly or not def or not def.king then
			return inst.kingAlly
		end
		local third = def.pact == "tk_pay"
		local a = G.body(def.king, at, floorY, inst.layout.model, if third then "own" else "yours")
		if a then
			a.nextAt, a.strikes, a.third, a.saved = 0, 0, third, 0
		end
		inst.kingAlly = a or { gone = true }
		return inst.kingAlly
	end
	local function hurtBy(m: any, amount: number)
		-- (what guards it guards it from anybody; and the last blow is yours)
		local hp = X.hpOf(m)
		if hp <= 0 then
			return
		end
		local ok, got = pcall(function()
			return (m.guard or X.H.guardHit)(m, amount, false, nil)
		end)
		m.hum.Health = math.max(math.min(hp, m.hum.MaxHealth * 0.02), hp - (if ok and type(got) == "number" then got else 0))
	end
	local function show(inst: any, a: any, shape: string, at: Vector3, o: any)
		-- (drawn by client/KingsLook, in its own way: bells, glass, red grass, water)
		for player in inst.players do
			pcall(function()
				X.L.event:FireClient(player, { fx = "kingBlow", king = a.id, shape = shape, at = { at.X, at.Y, at.Z }, dir = { a.face.X, 0, a.face.Z }, radius = o.radius, big = o.big })
			end)
		end
	end
	-- where it goes: a step at a time, in between two steps of the Gate
	local function toward(a: any, to: Vector3, stop: number, dt: number, face: Vector3?)
		local d = flat(to, a.at)
		local dir = unit(to - a.at, a.face)
		local go = math.min(math.max(0, d - stop), Kings.ALLY.speed * dt)
		stand(a, a.at + dir * go, face or dir)
	end
	local function hostAt(inst: any): Vector3?
		local here = X.playersAt(inst)
		for _, p in here do
			if p.player == inst.host then
				return p.at
			end
		end
		return here[1] and here[1].at
	end
	local function say1(inst: any, a: any, what: string, tone: string?)
		a.said = a.said or {}
		if not a.said[what] then
			a.said[what] = true
			line(inst, a.id, what, tone)
		end
	end

	-- a hall: beside you, if you trusted it
	function G.walk(inst: any, room: any, now: number)
		local def = inst.storyDef
		if not def or def.pact ~= "tk_trust" or room.kind == "boss" then
			return
		end
		local you = hostAt(inst)
		if not you then
			return
		end
		local floorY = room.layout.floorY
		local a = come(inst, you + V3(8, 0, 4), floorY)
		if a.gone then
			return
		end
		local dt = math.clamp(now - (a.stepAt or now), 0, 0.5)
		a.stepAt = now
		if a.room ~= room.index or flat(a.at, you) > 90 then
			a.room, a.floorY = room.index, floorY
			stand(a, you + V3(8, 0, 4), a.face)
			say1(inst, a, ({ "enter", "hang" })[room.index] or "carry")
		end
		if room.index == 1 and room.state == "active" and (room.trial and now - (room.trial.fromT or now) > 6) then
			say1(inst, a, "carry")
		end
		local near, best = nil, 70
		for _, m in room.monsters do
			local r = rootOf(m)
			if r and X.hpOf(m) > 0 then
				local d = flat(r.Position, a.at)
				if d < best then
					near, best = r.Position, d
				end
			end
		end
		if not near then
			toward(a, you, 11, dt)
			return
		end
		toward(a, near, 8, dt)
		if best < Kings.ALLY.reach + 4 and now >= a.nextAt then
			a.nextAt = now + Kings.ALLY.every
			a.strikes += 1
			motion(a.model, "swing", 0.4)
			task.delay(0.4, function()
				if inst.done or not a.model.Parent then
					return
				end
				show(inst, a, "blow", V3(near.X, a.floorY, near.Z), { radius = Kings.ALLY.reach })
				for _, m in room.monsters do
					local r = rootOf(m)
					if r and X.hpOf(m) > 0 and flat(r.Position, near) <= Kings.ALLY.reach then
						hurtBy(m, m.hum.MaxHealth * Kings.ALLY.hall)
					end
				end
			end)
		end
	end

	-- the street's own blows, brought to a hall's size: `strike(shape, at, o, after, share)` is what a mark is made of
	local function context(inst: any, room: any, from: Vector3, face: Vector3, second: boolean, count: number, mark: any): any
		local K = Kings.KING.k
		local here = X.playersAt(inst)
		local rng = Random.new((inst.id or 1) * 131 + count * 17)
		local c, s, y = room.layout.center, room.layout.size, room.layout.floorY
		local feet = here[count % math.max(1, #here) + 1]
		local there = if feet then V3(feet.at.X, y, feet.at.Z) else V3(c.X, y, c.Z)
		local C: any = { here = from, there = there, dir = unit(there - from, face), second = second, count = count, rng = rng, folk = here }
		-- (they think in the street's size: what they hand back is brought down round `from`)
		local function small(p: Vector3): Vector3
			return V3(from.X + (p.X - from.X) * K, y, from.Z + (p.Z - from.Z) * K)
		end
		C.there = from + (there - from) / K
		function C.spot(i: number, off: number): Vector3
			local now_ = X.playersAt(inst)
			local p = now_[(i - 1) % math.max(1, #now_) + 1]
			local at = if p then V3(p.at.X, y, p.at.Z) else there
			local a, r = rng:NextNumber(0, math.pi * 2), off * K * math.sqrt(rng:NextNumber())
			at = V3(math.clamp(at.X + math.cos(a) * r, c.X - s.X / 2 + 3, c.X + s.X / 2 - 3), y, math.clamp(at.Z + math.sin(a) * r, c.Z - s.Y / 2 + 3, c.Z + s.Y / 2 - 3))
			return from + (at - from) / K
		end
		C.later = function(after: number, fn: () -> ())
			task.delay(after, function()
				if not inst.done then
					fn()
				end
			end)
		end
		C.safe = function() end
		C.mark = function(shape: string, at: Vector3, o: any, after: number, share: number)
			local q: any = { dir = o.dir }
			for _, key in { "radius", "inner", "length", "width" } do
				q[key] = if o[key] then o[key] * K else nil
			end
			q.angle = o.angle
			mark(shape, small(at), q, math.max(0.95, after), share)
		end
		return C
	end
	local function streetMove(id: string, count: number, second: boolean): any
		local L = Lords and Lords.byId[id]
		if not (Street and L) then
			return nil
		end
		local list = {}
		for _, name in if second then L.last else L.first do
			if name ~= "lastbell" and name ~= "shatter" and name ~= "harvest" and name ~= "flood" and Street[name] then
				table.insert(list, name)
			end
		end
		local name = list[(count - 1) % #list + 1]
		return name, Street[name]
	end

	-- the last room: beside you, or for itself
	function G.fight(inst: any, room: any, boss: any, now: number)
		local def = inst.storyDef
		if not def or (def.pact ~= "tk_trust" and def.pact ~= "tk_pay") then
			return
		end
		local g = boss.plumb
		local you = hostAt(inst)
		if not g or not you then
			return
		end
		local layout = room.layout
		local a = come(inst, V3(layout.center.X + 22, 0, layout.center.Z), layout.floorY)
		if a.gone then
			return
		end
		local dt = math.clamp(now - (a.stepAt or now), 0, 0.5)
		a.stepAt = now
		if a.room ~= room.index then
			a.room, a.floorY = room.index, layout.floorY
			stand(a, if a.third then V3(layout.center.X + 24, 0, layout.center.Z) else you + V3(8, 0, 4), a.face)
			line(inst, a.id, if a.third then "alone" else "boss", if a.third then "danger" else nil)
		end
		if a.pinned or (a.downUntil or 0) > now then
			a.back = false
			return
		elseif a.downUntil and not a.back then
			a.back = true
			pcall(function()
				a.model:SetAttribute("KingDown", nil)
			end)
		end
		-- (never under it as it comes down)
		local far = flat(g.at, a.at)
		toward(a, g.at, 15, dt, unit(g.at - a.at, a.face))
		if a.third then
			if now >= a.nextAt then
				a.strikes += 1
				local _, move = streetMove(a.id, a.strikes, boss.phase >= 2)
				a.nextAt = now + Kings.THIRD.every
				motion(a.model, "slam", 1.2)
				if move then
					local C = context(inst, room, a.at, a.face, false, a.strikes, function(shape: string, at: Vector3, o: any, after: number, share: number)
						o.share, o.most, o.motion, o.own = share * Kings.THIRD.share, Kings.THIRD.most, "slam", "king_" .. a.id
						local D = X.D()
						D.telegraph(inst, shape, at, o, after, g.m.def.dmg, nil)
					end)
					C.dir = unit(g.at - a.at, a.face)
					pcall(move, C)
				end
				task.delay(1.4, function()
					if not inst.done and not a.pinned and X.hpOf(g.m) > 0 then
						show(inst, a, "blow", g.at, { radius = 14, big = true })
						hurtBy(g.m, boss.maxHp * Kings.THIRD.boss)
					end
				end)
			end
		elseif now >= a.nextAt and far < 24 then
			local fury = (a.furyUntil or 0) > now
			a.nextAt = now + Kings.ALLY.every * (if fury then 0.6 else 1)
			a.strikes += 1
			motion(a.model, "swing", 0.45)
			task.delay(0.45, function()
				if not inst.done and not a.pinned and X.hpOf(g.m) > 0 then
					show(inst, a, "blow", g.at, { radius = 12, big = fury })
					hurtBy(g.m, boss.maxHp * Kings.ALLY.boss * (if fury then 1.6 else 1))
				end
			end)
		end
	end
	function G.where(inst: any): Vector3?
		local a = inst.kingAlly
		return if a and not a.gone and not a.pinned and (a.downUntil or 0) <= os.clock() then a.at else nil
	end
	function G.pin(inst: any): Vector3?
		local a = inst.kingAlly
		if not a or a.gone then
			return nil
		end
		a.pinned = true
		pcall(function()
			a.model:SetAttribute("KingPinned", true)
		end)
		line(inst, a.id, "pinned", "danger")
		return a.at
	end
	function G.freed(inst: any, cut: boolean)
		local a = inst.kingAlly
		if not a or a.gone then
			return
		end
		a.pinned = nil
		pcall(function()
			a.model:SetAttribute("KingPinned", nil)
			a.model:SetAttribute("KingDown", if cut then nil else true)
		end)
		if cut then
			a.saved += 1
			a.furyUntil, a.nextAt = os.clock() + Kings.ALLY.fury, 0
			line(inst, a.id, "free", "good")
		elseif not inst.done then
			a.downUntil = os.clock() + Kings.ALLY.down
		end
	end
	-- the line has snapped: its one great blow, with yours
	function G.last(inst: any)
		local a = inst.kingAlly
		local boss = inst.boss
		if a and not a.gone and boss and boss.plumb and not a.third then
			a.downUntil, a.pinned = nil, nil
			line(inst, a.id, "low", "good")
			motion(a.model, "slam", 0.8)
			task.delay(0.9, function()
				if not inst.done and X.hpOf(boss.m) > 0 then
					show(inst, a, "blow", boss.plumb.at, { radius = 26, big = true })
					hurtBy(boss.m, boss.maxHp * 0.012)
				end
			end)
		end
	end
	function G.free(inst: any)
		local T = inst.rooms and inst.rooms[inst.at] and inst.rooms[inst.at].trial
		for _, r in inst.rooms or {} do
			for _, it in (r.trial and r.trial.left) or {} do
				it.by = nil
			end
		end
		local a = inst.kingAlly
		if a and not a.gone and inst.state == "won" and not a.bye then
			a.bye = true
			line(inst, a.id, "won", "good")
		end
		return T
	end

	-- ══ the halls ═══════════════════════════════════════════════════════════════════════════
	-- one thing that was left: white all over until it is home again. Built round (0, 0, 0), standing on it
	local THING: any = {}
	function THING.corrow(add: any)
		-- a hand bell: its skirt, its shoulder, the tongue, a wooden handle
		add("BellSkirt", V3(0.6, 3.6, 3.6), CFrame.new(0, 0.6, 0) * UPRIGHT, 1, "c", Enum.Material.Metal)
		add("BellBody", V3(1.5, 2.8, 2.8), CFrame.new(0, 1.5, 0) * UPRIGHT, 1, "c", Enum.Material.Metal)
		add("BellTop", V3(2.7, 2.7, 2.7), CFrame.new(0, 2.2, 0), 2, "c", Enum.Material.Metal)
		add("BellTongue", V3(0.8, 0.8, 0.8), CFrame.new(0, 0.3, 0), 2, "o", Enum.Material.Metal)
		add("BellHandle", V3(1.8, 0.6, 0.6), CFrame.new(0, 4.2, 0) * UPRIGHT, 1, "o", Enum.Material.Wood)
	end
	function THING.isaura(add: any)
		-- a pane out of a great window: round, leaded, standing in a brass foot
		add("PaneRim", V3(0.5, 4.8, 4.8), CFrame.new(0, 2.9, 0) * CFrame.Angles(0, math.rad(90), 0), 1, "o", Enum.Material.Metal)
		add("Pane", V3(0.62, 4.2, 4.2), CFrame.new(0, 2.9, 0) * CFrame.Angles(0, math.rad(90), 0), 1, "c", Enum.Material.Glass)
		for k = 0, 2 do
			add("PaneLead", V3(4.3, 0.2, 0.2), CFrame.new(0, 2.9, -0.35) * CFrame.Angles(0, 0, k * math.pi / 3), 1, "o", Enum.Material.Metal)
		end
		add("PaneFoot", V3(0.5, 2.2, 2.2), CFrame.new(0, 0.3, 0) * UPRIGHT, 1, "o", Enum.Material.Metal)
	end
	function THING.marrowen(add: any)
		-- a sheaf: stalks bound in the middle, spread at the head
		for k = 0, 6 do
			local a = k / 7 * math.pi * 2
			local lean = CFrame.Angles(math.sin(a) * 0.2, 0, math.cos(a) * -0.2)
			add("Stalk", V3(4.6, 0.55, 0.55), CFrame.new(math.cos(a) * 0.4, 2.3, math.sin(a) * 0.4) * lean * UPRIGHT, 1, "o", Enum.Material.Fabric)
			add("Ear", V3(1.5, 1.5, 1.5), CFrame.new(math.cos(a) * 1.35, 4.6 + (k % 2) * 0.5, math.sin(a) * 1.35), 2, "c", Enum.Material.Fabric)
		end
		add("SheafBand", V3(0.6, 2, 2), CFrame.new(0, 2.2, 0) * UPRIGHT, 1, "c", Enum.Material.Fabric)
	end
	function THING.saverne(add: any)
		-- a whelk as big as a barrel: its whorls, one smaller than the other, and the mouth
		for k = 0, 4 do
			local s = 3.4 - k * 0.62
			add("Whorl", V3(1.1, s, s), CFrame.new(k * 0.72 - 1.2, 1.7 + k * 0.32, 0) * CFrame.Angles(0, 0, 0.42), 1, if k % 2 == 0 then "c" else "o", Enum.Material.Pebble)
		end
		add("ShellMouth", V3(2.2, 2.2, 2.2), CFrame.new(-1.6, 1.2, 0.5), 2, "o", Enum.Material.Glass)
	end
	local function thing(room: any, id: string, at: Vector3): any
		local it: any = { at = at, parts = {}, id = id }
		THING[id](function(name: string, size: Vector3, off: CFrame, shape: number, slot: string, mat: Enum.Material)
			local p = part(room, name, size, CFrame.new(at) * off, WHITE, { Shape = if shape == 2 then Enum.PartType.Ball else Enum.PartType.Cylinder, CastShadow = true })
			table.insert(it.parts, { p = p, off = off, slot = slot, mat = mat })
		end)
		return it
	end
	local function lay(it: any, cf: CFrame)
		for _, q in it.parts do
			q.p.CFrame = cf * q.off
		end
	end
	-- (it is somebody's again: its colors, and a little of its world round it)
	local function wake(room: any, it: any, at: Vector3)
		local look = LOOK[it.id]
		it.home, it.at = true, at
		lay(it, CFrame.new(at) * CFrame.Angles(0, at.X, 0))
		for _, q in it.parts do
			q.p.Color, q.p.Material = if q.slot == "c" then look[1] else look[2], q.mat
		end
		for k = 1, 3 do
			local a = k * 2.1 + at.X
			local s = 9 - k * 2
			part(room, "ColorBack", V3(0.12, s, s), CFrame.new(at + V3(math.cos(a) * k, 0.1 + k * 0.02, math.sin(a) * k)) * UPRIGHT, look[1]:Lerp(look[2], (k - 1) / 2), { Shape = Enum.PartType.Cylinder, Material = if it.id == "saverne" then Enum.Material.Glass elseif it.id == "marrowen" then Enum.Material.Grass else Enum.Material.Slate, Transparency = 0.15 })
		end
		pcall(function()
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = look[1], 20, 1.6, false
			l.Parent = it.parts[1].p
		end)
	end
	-- a ring of short marks on the floor, this wide
	local function ring(room: any, at: Vector3, r: number, color: Color3): { BasePart }
		local out = {}
		for k = 1, 20 do
			local a = k / 20 * math.pi * 2
			table.insert(out, part(room, "HallRing", V3(if k % 5 == 0 then 3 else 1.6, 0.34, 0.34), CFrame.new(at + V3(math.cos(a), 0, math.sin(a)) * r + V3(0, 0.14, 0)) * CFrame.Angles(0, -a, 0), color, { Shape = Enum.PartType.Cylinder }))
		end
		return out
	end

	-- ── carry ──
	local C = Kings.CARRY
	G.carry = {
		fill = function(inst: any, room: any, stage: any, T: any)
			folder(inst, room)
			local L = room.layout
			T.fromT, T.sent, T.want, T.home, T.left = os.clock(), 0, stage.foes + (T.players - 1) * 2, 0, {}
			T.mid = V3(L.center.X, L.floorY, L.center.Z)
			T.king = inst.storyDef.world or inst.storyDef.king
			ring(room, T.mid, C.ring, BRASS)
			for _, at in spots(L, C.n, 13) do
				local it = thing(room, T.king, at)
				it.ring = ring(room, at, 4, PALE)
				table.insert(T.left, it)
			end
		end,
		step = function(inst: any, room: any, stage: any, T: any, now: number, _dt: number, left: number): boolean
			local here = X.playersAt(inst)
			for i, it in T.left do
				if it.by then
					local p = nil
					for _, q in here do
						p = if q.player == it.by then q else p
					end
					if not p then
						-- (they fell, or they left: it lies where they were)
						it.by = nil
						lay(it, CFrame.new(it.at))
						X.say(inst, string.format("The %s is on the floor. Pick it up again.", row(T.king).thing), "danger")
					else
						it.at = V3(p.at.X, room.layout.floorY, p.at.Z)
						lay(it, CFrame.new(it.at + V3(0, 6.2, 0)))
						if flat(it.at, T.mid) <= C.ring - 1 then
							it.by = nil
							T.home += 1
							local a = i / C.n * math.pi * 2 + 0.4
							wake(room, it, T.mid + V3(math.cos(a), 0, math.sin(a)) * 6)
							X.say(inst, row(T.king).back, "good")
						end
					end
				elseif not it.home then
					for _, q in here do
						local busy = false
						for _, other in T.left do
							busy = busy or other.by == q.player
						end
						if not busy and not it.by and flat(q.at, it.at) <= C.near then
							it.by = q.player
							for _, r in it.ring or {} do
								r.Transparency = 1
							end
							if not T.told then
								T.told = true
								X.say(inst, "You have it. Bring it to the ring in the middle.", nil)
							end
						end
					end
				end
			end
			keepUp(inst, room, stage, T, now, left, T.sent < T.want)
			return T.home >= C.n and T.sent >= math.min(T.want, stage.alive) and left == 0
		end,
		line = function(_stage: any, T: any): string
			return if T.home >= C.n then "All four are back. Clear the hall" else string.format("Carry the %s to the ring: %d of %d", row(T.king).things, T.home, C.n)
		end,
	}

	-- ── hang ──
	local N = Kings.HANG
	-- somebody of that world, on a line: a figure all in white with its head down. (Balls and rods: no face)
	local function hung(room: any, at: Vector3, high: number, i: number): any
		local h: any = { at = at, parts = {}, hits = 0 }
		local top = room.layout.floorY + high
		local y = 11 + (i % 3) * 2
		h.line = part(room, "HangLine", V3(high, 0.22, 0.22), CFrame.new(at.X, room.layout.floorY + high / 2, at.Z) * UPRIGHT, WHITE, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.15 })
		h.bob = part(room, "HangBob", V3(1.7, 1.7, 1.7), CFrame.new(at + V3(0, 1.5, 0)), BRASS, { Shape = Enum.PartType.Ball, Material = Enum.Material.Metal })
		table.insert(h.parts, h.bob)
		table.insert(h.parts, part(room, "HangFoot", V3(0.5, 3.4, 3.4), CFrame.new(at + V3(0, 0.3, 0)) * UPRIGHT, OLD, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal }))
		h.who = {}
		local function bit(name: string, size: Vector3, off: CFrame, ball: boolean?)
			local p = part(room, name, size, CFrame.new(at.X, room.layout.floorY + y, at.Z) * off, PALE, { Shape = if ball then Enum.PartType.Ball else Enum.PartType.Cylinder, Material = Enum.Material.Fabric })
			table.insert(h.who, { p = p, off = off })
		end
		bit("HungHead", V3(1.5, 1.5, 1.5), CFrame.new(0, 1.8, -0.4), true)
		bit("HungBody", V3(2.6, 1.7, 1.7), UPRIGHT)
		for s = -1, 1, 2 do
			bit("HungArm", V3(2.4, 0.7, 0.7), CFrame.new(s * 1.1, -0.2, 0) * CFrame.Angles(0, 0, s * 0.12) * UPRIGHT)
			bit("HungLeg", V3(2.6, 0.8, 0.8), CFrame.new(s * 0.45, -2.5, 0) * UPRIGHT)
		end
		h.y, h.top = y, top
		h.ring = ring(room, at, N.near - 1.5, WHITE)
		return h
	end
	G.hang = {
		fill = function(inst: any, room: any, stage: any, T: any)
			folder(inst, room)
			local L = room.layout
			T.fromT, T.sent, T.want, T.down, T.hung = os.clock(), 0, stage.foes + (T.players - 1) * 2, 0, {}
			T.king = inst.storyDef.world or inst.storyDef.king
			local high = math.min(L.height or L.H or 34, 40) - 1
			for i, at in spots(L, N.n, 12) do
				table.insert(T.hung, hung(room, at, high, i))
			end
		end,
		step = function(inst: any, room: any, stage: any, T: any, now: number, _dt: number, left: number): boolean
			for _, h in T.hung do
				if not h.cut then
					h.hits += G.blows(inst, h.at, N.near, h)
					if h.hits > 0 and h.hits ~= h.shown then
						h.shown = h.hits
						h.line.Color = WHITE:Lerp(BRASS, math.min(1, h.hits / N.blows))
						h.line.Transparency = 0.15 + 0.5 * math.min(1, h.hits / N.blows)
					end
					if h.hits >= N.blows then
						h.cut = true
						T.down += 1
						h.line.Transparency = 1
						h.bob.Transparency = 1
						for _, r in h.ring do
							r.Transparency = 1
						end
						-- (down gently, and sitting up: they have their own colors again)
						local look = LOOK[T.king]
						for k = 1, 8 do
							task.delay(k * 0.06, function()
								for i, q in h.who do
									if q.p.Parent then
										q.p.CFrame = CFrame.new(h.at.X, room.layout.floorY + math.max(3.4, h.y - (h.y - 3.4) * (k / 8) ^ 2), h.at.Z) * q.off
										q.p.Color = PALE:Lerp(if i % 2 == 0 then look[1] else look[2], k / 8)
									end
								end
							end)
						end
						show(inst, { id = T.king, face = V3(0, 0, -1) }, "blow", h.at, { radius = N.reach * 0.7 })
						for _, m in room.monsters do
							local r = rootOf(m)
							if r and X.hpOf(m) > 0 and flat(r.Position, h.at) <= N.reach then
								m.inertUntil = math.max(m.inertUntil or 0, now + N.stun)
								m.exposeMult, m.exposedUntil = 1.2, now + N.stun
							end
						end
						X.say(inst, if T.down >= #T.hung then "That's all of them. They're getting up." else "One is down, and breathing.", "good")
					end
				end
			end
			keepUp(inst, room, stage, T, now, left, T.sent < T.want)
			return T.down >= #T.hung and left == 0
		end,
		line = function(_stage: any, T: any): string
			return if T.down >= #T.hung then "They're all down. Clear the hall" else string.format("Strike each line at its foot: %d of %d cut", T.down, #T.hung)
		end,
	}

	-- ── cut ──
	local U = Kings.CUT
	-- which side of the line a place is on: -1, 1
	local function sideOf(T: any, p: Vector3): number
		return if (p - T.at):Dot(T.normal) >= 0 then 1 else -1
	end
	local function drawCut(room: any, T: any)
		local L = room.layout
		local long = if T.across then L.size.X - 2 else L.size.Y - 2
		local cf = CFrame.lookAt(V3(T.at.X, L.floorY, T.at.Z), V3(T.at.X, L.floorY, T.at.Z) + T.normal)
		T.lineParts = T.lineParts or { part(room, "CutLine", V3(1, 0.5, 0.5), cf, WHITE, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon }), part(room, "CutLineHigh", V3(1, 0.16, 0.16), cf, WHITE, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.45 }) }
		for i, p in T.lineParts do
			p.Size = V3(long, p.Size.Y, p.Size.Z)
			p.CFrame = cf * CFrame.new(0, if i == 1 then 0.25 else 9, 0)
		end
	end
	G.cut = {
		fill = function(inst: any, room: any, stage: any, T: any)
			folder(inst, room)
			local L = room.layout
			T.fromT, T.sent, T.fell, T.want, T.moves = os.clock(), 0, 0, stage.foes + (T.players - 1) * 2, 0
			T.across, T.normal, T.at = true, V3(0, 0, 1), V3(L.center.X, L.floorY, L.center.Z)
			T.moveAt = os.clock() + U.every
			drawCut(room, T)
		end,
		step = function(inst: any, room: any, stage: any, T: any, now: number, _dt: number, left: number): boolean
			local L = room.layout
			local m = keepUp(inst, room, stage, T, now, left, T.sent < T.want)
			if m then
				local under = m.guard or X.H.guardHit
				m.tkCut = true
				m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
					local r = rootOf(x)
					if life and r then
						for _, p in X.playersAt(inst) do
							local s = X.H.sessions[p.player]
							if s and X.L.lifeOf(s) == life and sideOf(T, p.at) ~= sideOf(T, r.Position) then
								amount *= U.over
								T.stopped = (T.stopped or 0) + 1
								if not T.told then
									T.told = true
									X.say(inst, "Your blow stops at the line. Cross it, or let them come to you.", "danger")
								end
							end
						end
					end
					return under(x, amount, crit, life)
				end
			end
			for _, x in room.monsters do
				if x.tkCut and not x.tkCounted and X.hpOf(x) <= 0 then
					x.tkCounted = true
					T.fell += 1
				end
			end
			if now >= T.moveAt and left > 0 then
				T.moveAt = now + U.every
				T.moves += 1
				local across = T.moves % 2 == 0
				local off = ((T.moves * 7 + (inst.id or 0)) % 5 - 2) * 0.09
				local at = V3(L.center.X + (if across then 0 else off * L.size.X), L.floorY, L.center.Z + (if across then off * L.size.Y else 0))
				local dir = if across then V3(1, 0, 0) else V3(0, 0, 1)
				local long = (if across then L.size.X else L.size.Y) - 4
				local D = X.D()
				D.telegraph(inst, "line", at - dir * (long / 2), { dir = dir, length = long, width = U.width, source = "hazard", most = U.most, own = "plumb" }, U.warn, D.floorDmg(inst) * 1.3, nil)
				task.delay(U.warn, function()
					if not inst.done and room.state == "active" then
						T.across, T.at = across, at
						T.normal = if across then V3(0, 0, 1) else V3(1, 0, 0)
						drawCut(room, T)
					end
				end)
			end
			local over = T.sent >= T.want and left == 0
			if over then
				for _, p in T.lineParts do
					p.Transparency = 1
				end
			end
			return over
		end,
		line = function(_stage: any, T: any): string
			return string.format("%d of %d. Fight on your own side of the line", T.fell or 0, T.want or 0)
		end,
	}

	-- ── king: sent away, and here it is ──
	local Q = Kings.KING
	G.king = {
		fill = function(inst: any, room: any, stage: any, T: any)
			folder(inst, room)
			T.fromT, T.king, T.count, T.wokeAt = os.clock(), inst.storyDef.king, 0, nil
			local L = room.layout
			local at = V3(L.center.X, L.floorY, L.center.Z)
			local m = X.send(inst, room, stage, 1, 1, "demon_noble")
			T.m = m
			if not m then
				return
			end
			-- (made for whoever stands there, like the one behind the next door: Dungeon's own sum for a story's boss)
			m.hum.MaxHealth *= 14 * Q.hp * (1 + 0.6 * (T.players - 1))
			m.hum.Health = m.hum.MaxHealth
			m.lastHp = m.hum.Health
			m.busyUntil, m.noTurn = math.huge, true
			local a: any = { m = m, model = m.model, id = T.king, floorY = L.floorY, up = 6, at = at, face = V3(0, 0, 1) }
			a.up = dress(m, T.king, 0.95, L.floorY, at)
			T.a = a
			pcall(function()
				m.model.PrimaryPart.Anchored = true
				m.model:SetAttribute("Ally", "foe")
			end)
			local you = hostAt(inst)
			stand(a, at, unit((you or at + V3(0, 0, 9)) - at, V3(0, 0, 1)))
			local under = m.guard or X.H.guardHit
			m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
				if T.yielded then
					return 0, true
				end
				local got, soaked = under(x, amount, crit, life)
				local hp, least = X.hpOf(x), x.hum.MaxHealth * Q.yield
				if hp - got <= least then
					got = math.max(0, hp - least)
					T.yielded = os.clock()
				end
				return got, soaked
			end
		end,
		step = function(inst: any, room: any, _stage: any, T: any, now: number, dt: number, _left: number): boolean
			local m, a = T.m, T.a
			if not m or X.hpOf(m) <= 0 then
				return true
			end
			m.busyUntil = math.huge
			if T.yielded then
				if not T.knelt then
					T.knelt = true
					pcall(function()
						m.model:SetAttribute("KingDown", true)
					end)
					line(inst, T.king, "kneel", "good")
				end
				-- (it goes, on its own feet: the hall counts what is left of it as done)
				if now - T.yielded > 3.2 then
					m.guard = nil
					return true
				end
				return false
			end
			local here = X.playersAt(inst)
			if #here == 0 or (m.inertUntil or 0) > now then
				return false
			end
			if not T.wokeAt then
				T.wokeAt = now
				T.nextAt = now + 1.6
				line(inst, T.king, "alone", "danger")
			end
			local near = here[1]
			for _, p in here do
				near = if flat(p.at, a.at) < flat(near.at, a.at) then p else near
			end
			if now < T.nextAt then
				if now > (T.stillUntil or 0) then
					toward(a, near.at, 14, dt)
				end
				return false
			end
			T.count += 1
			local second = X.hpOf(m) < m.hum.MaxHealth * 0.5
			if second and not T.second then
				T.second = true
				pcall(function()
					m.model:SetAttribute("Phase", 2)
				end)
				local L = Lords and Lords.byId[T.king]
				X.say(inst, if L then L.second.line else "It stands up straight.", "danger")
			end
			local name, move = streetMove(T.king, T.count, second)
			local took = 1.6
			if move then
				motion(m.model, "slam", 1.2)
				local ctx = context(inst, room, a.at, a.face, second, T.count, function(shape: string, at: Vector3, o: any, after: number, share: number)
					o.share, o.most, o.motion, o.own = share * Q.share, Q.most, "slam", "king_" .. T.king
					X.D().telegraph(inst, shape, at, o, after, m.def.dmg, m)
				end)
				local ok, t = pcall(move, ctx)
				took = if ok and type(t) == "number" then t else 1.6
				local L = Lords and Lords.byId[T.king]
				local tip = L and L.moves[name]
				if tip and not (T.tips or {})[name] then
					T.tips = T.tips or {}
					T.tips[name] = true
					X.say(inst, string.format("%s. %s", string.upper(string.sub(tip.name, 1, 1)) .. string.lower(string.sub(tip.name, 2)), tip.tip), nil)
				end
			end
			T.stillUntil = now + took
			-- (out of breath: your turn)
			T.nextAt = now + took + Q.gap[if second then 2 else 1]
			return false
		end,
		line = function(_stage: any, T: any): string
			local L = Lords and Lords.byId[T.king]
			local name = L and L.name or "The Monarch"
			return if T.yielded then name .. " yields" else string.format("%s: until %s yields", name, row(T.king).he)
		end,
	}

	-- ══ the scene on the way in ══════════════════════════════════════════════════════════════
	-- (the roof over the city, and three seconds of its world: client/KingScenes. Once in a life)
	function G.arrive(inst: any, life: any, w: any, entry: any, first: any): any?
		local def = inst.storyDef
		if not def or life.flags.tk_filmed or def.raidOf then
			return nil
		end
		life.flags.tk_filmed = true
		if w then
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + 17)
		end
		local c = first.center
		local L = Lords and Lords.byId[def.king]
		return {
			fx = "cine", kind = "measureRoof", at = { entry.X, entry.Y, entry.Z }, hall = { c.X, first.floorY or c.Y, c.Z },
			wide = first.size.X, deep = first.size.Y, high = first.height or first.H, title = inst.title, sub = row(def.king).world, rank = inst.rank,
			king = def.king, pact = def.pact, name = L and L.name or "", line = row(def.king).says.enter,
		}
	end
	return G
end

return Kings
