--[[
	THE GROUND THAT BREATHES (BitLeveling, server; a part of IslandActs, for an island whose arc says `lava`:
	Kettlehorn). Every number and every height is Games/BitLeveling/LavaRules'; this says who is burned by it.

	  the breath    lava rises and falls on one clock, the same for everybody (the island's attribute LavaT0 and the
	                server's time). Who stands in it loses a part of their Health and is thrown up out of it
	  bombs         marked on the ground, near whoever is out in the open; never in the camp, never at the boats
	  crust         a plate of the Skillet cracks under the first step and goes a moment later; it skins over again
	  cold          frost and water moves freeze what they touch into rock you can stand on; so do the sea casks
	  jets          whistle, then throw whoever stands in their ring up a terrace
	  ash           clouds in the Glasswood that hide what is in them; wind blows them off
	  the eruption  once, when the operation's third part begins: the plug is blown out of the south face, the
	                bridge falls, new ways are open

		Lava.install(ctx, A, help) -> W
		W.hold(dt)                    a film runs: the mountain holds its breath
		W.cold(at, r, by?)            cold touches the ground there
		W.wind(at, r)                 wind does
		W.bomb(at, warn?, share?)     one more bomb (Thrum, Old Bellows)
		W.move(field, to, over)       lava of a field moved by hand (-1..1), nil: it follows the clock again
		W.drain(seconds)              the sea leaves the drowned town
		W.erupt()                     the eruption
		W.sleep()                     the mountain has gone to sleep: nothing here burns anybody any more
		W.view(player, v), W.clear()
	What the clients draw it from is written on the island's own model: LavaT0, Sooner, Erupted, Drained, Asleep,
	Moved_<field>, Cloud<k> (until when it is gone); on each plate State; and the parts named FrozenLava.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lava = {}
local V = Vector3.new
Lava.TICK = 0.2

function Lava.install(c: any, A: any, h: any): any
	local function nothing() end
	if not c.def.lava then
		return setmetatable({ off = true }, { __index = function()
			return nothing
		end })
	end
	local L, R, run, ops, def, rng = c.L, c.R, c.run, c.ops, c.def, c.rng
	local Kit, ashore = c.Kit, c.ashore
	local Rules = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("LavaRules")) :: any
	local I = require(script.Parent:WaitForChild(def.module)) :: any
	local root: any, origin = run.root, run.origin
	local W: any = { rules = Rules, ice = {}, own = {}, moved = {}, plates = {}, falling = {}, burnt = {}, clouds = {}, flying = {}, jets = {}, said = {}, casks = {}, n = 0 }

	local function now(): number
		return workspace:GetServerTimeNow()
	end
	W.now = now
	-- (a lake that lies there by itself until somebody moves it: the crater's)
	for _, f in Rules.FIELDS do
		W.own[f.id] = f.idle
	end
	local t0 = now() - Rules.BREATH.rest * 0.3
	root:SetAttribute("Origin", origin)
	root:SetAttribute("LavaT0", t0)
	-- (the breath's own clock)
	-- (pace: a quiet day's breath is slower. The same line is in Games/BitLeveling/LavaRules.time)
	local pace = if run.quiet then Rules.QUIET else 1
	root:SetAttribute("LavaPace", if pace ~= 1 then pace else nil)
	function W.time(): number
		return (now() - t0) * pace
	end
	local function part(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, solid: boolean): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, solid, false, solid
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat
		return p
	end
	local function toast(player: any, key: string, text: string)
		-- (each of these is said to each of them once)
		local k = key .. player.UserId
		if not W.said[k] then
			W.said[k] = true
			h.toast(player, text)
		end
	end

	-- ── what it does to somebody ──
	-- share of their Health, never past the last point by itself: then the medics have them, as after any other fall
	local function hurt(player: any, share: number, d: any?): boolean
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local w = L.walking[player]
		if not hum or hum.Health <= 0 or W.asleep or A.filming() or w and (w.invulnUntil or 0) > os.clock() then
			return false
		end
		local cut = hum.MaxHealth * share
		if hum.Health - cut <= 1 then
			R.fell(player, hum)
		else
			hum.Health -= cut
			if d then
				h.tell(player, d)
			end
		end
		return true
	end
	W.hurt = hurt

	-- ── cold ──
	local function level(f: any, x: number, z: number): number
		return Rules.level(f, W.time(), x, z, W.own[f.id])
	end
	W.level = level
	local function iceAt(x: number, z: number, more: number): any
		for _, q in W.ice do
			if (q.x - x) ^ 2 + (q.z - z) ^ 2 < (q.r + more) ^ 2 then
				return q
			end
		end
		return nil
	end
	W.iceAt = iceAt
	local group: any = nil
	local function patch(x: number, z: number, r: number, seconds: number)
		local f = Rules.field(x, z)
		if not f or f.own and W.own[f.id] == nil then
			return false
		end
		local same = iceAt(x, z, -r * 0.6)
		if same then
			same.untilT = math.max(same.untilT, now() + seconds)
			same.part:SetAttribute("Until", same.untilT)
			return true
		end
		if #W.ice >= Rules.COLD.patches then
			W.ice[1].part:Destroy()
			table.remove(W.ice, 1)
		end
		if not group or not group.Parent then
			group = Instance.new("Model")
			group.Name = "Frozen"
			group.Parent = root
		end
		local y = level(f, x, z)
		local p = part("FrozenLava", V(5, r * 2, r * 2), CFrame.new(origin + V(x, y - 1.8, z)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(62, 60, 70), Enum.Material.Basalt, true)
		p.Shape = Enum.PartType.Cylinder
		p:SetAttribute("Until", now() + seconds)
		p.Parent = group
		table.insert(W.ice, { x = x, z = z, r = r, f = f, part = p, y = y, untilT = now() + seconds })
		return true
	end
	-- (at: in the world. r: how far it reaches. Plates it touches hold; lava it touches is rock for a while)
	function W.cold(at: Vector3, r: number, by: any?): boolean
		local x, z = at.X - origin.X, at.Z - origin.Z
		local y = at.Y - origin.Y
		local f = Rules.field(x, z)
		if not f or W.asleep then
			return false
		end
		local lava = level(f, x, z)
		if y < lava - 14 or y > lava + 34 or lava < f.bed + 0.3 then
			return false
		end
		local reach = math.clamp(r, 6, Rules.COLD.most)
		if f.plates then
			for _, q in W.plates do
				if (q.x - x) ^ 2 + (q.z - z) ^ 2 < (reach + 9) ^ 2 then
					q.state, q.at = "frozen", now()
					q.part.CanCollide = true
					q.part.Transparency = 0
					q.part:SetAttribute("State", "frozen")
				end
			end
		end
		local ok = patch(x, z, reach, Rules.COLD.seconds)
		if ok and by then
			toast(by, "cold", "Your cold turns lava to rock. It holds for " .. Rules.COLD.seconds .. " seconds.")
		end
		return ok
	end
	function W.wind(at: Vector3, r: number)
		for k, q in Rules.CLOUDS do
			local d = Kit.flat(at, origin + V(q[1], 0, q[2]))
			if d < Rules.ASH.r + r then
				W.clouds[k] = now() + Rules.ASH.away
				root:SetAttribute("Cloud" .. k, W.clouds[k])
			end
		end
	end
	-- a move of a Hunter's touched the ground (init.luau tells of every one): its element decides
	local COLD = { frost = true, water = true, ice = true }
	function W.touched(player: any, d: any)
		local at = V(d.at[1], d.at[2], d.at[3])
		if R.on(at) ~= run.arc then
			return
		end
		local r = tonumber(d.radius) or 8
		if d.element == "wind" then
			W.wind(at, r)
		elseif COLD[d.element or ""] then
			local far = tonumber(d.range) or 0
			local dir = d.dir and V(d.dir[1], 0, d.dir[3]) or nil
			if far > 14 and dir and dir.Magnitude > 0.1 and d.shape ~= "circle" then
				-- (thrown forward: a way of it, stone by stone)
				for q = 0, 4 do
					local step = 8 + q * 12
					if step < far + 6 then
						W.cold(at + dir.Unit * step, 7.5, player)
					end
				end
			else
				W.cold(at, r, player)
			end
		end
	end
	L.S.HunterLive.touched = function(player: any, d: any)
		if R.live(run) and not W.cleared then
			W.touched(player, d)
		end
	end

	-- ── the casks ──
	local function cask(k: number, q: any)
		local at = run.at(q[1], q[2], 2.2)
		local o: any = { k = k, back = 0 }
		o.thing = c.thing({
			name = "SeaCask", at = at, size = V(3.6, 4.4, 3.6), color = Color3.fromRGB(74, 148, 176), mat = Enum.Material.WoodPlanks, verb = "Kick it in", object = "Sea cask", hold = 0.6, reach = 11,
			on = function(player, t)
				if o.back > os.clock() then
					return false
				end
				o.back = os.clock() + Rules.COLD.back
				t.prompt.Enabled = false
				t.part.Transparency = 1
				h.everyone({ fx = "isle", cask = { from = h.v3(at), to = h.v3(run.at(q[3][1], q[3][2], 0)) } })
				for i = 3, #q do
					task.delay(0.35 + (i - 3) * 0.3, function()
						if not W.cleared then
							patch(q[i][1], q[i][2], Rules.COLD.cask, Rules.COLD.seconds)
						end
					end)
				end
				toast(player, "cask", "Cold water. The lava under it is rock for " .. Rules.COLD.seconds .. " seconds.")
				return true
			end,
		})
		pcall(function()
			o.thing.part:SetAttribute("WorldRole", "barrel")
		end)
		table.insert(W.casks, o)
	end

	-- ── the plates ──
	local byPlace: { [string]: any } = {}
	local function readPlates()
		local g = root:FindFirstChild("Crust")
		local all = Rules.plates()
		for _, p in g and g:GetChildren() or {} do
			local n = p:GetAttribute("Plate")
			local q = n and all[n]
			if q then
				table.insert(W.plates, { n = n, x = q.x, z = q.z, part = p, state = "whole", at = 0, on = {} })
			end
		end
	end
	local function plateUnder(x: number, z: number): any
		local best, d = nil, Rules.CRUST.size * 0.56
		for _, q in W.plates do
			local far = math.max(math.abs(q.x - x), math.abs(q.z - z))
			if far < d then
				best, d = q, far
			end
		end
		return best
	end
	W.plateUnder = plateUnder
	local function setPlate(q: any, state: string)
		q.state, q.at = state, now()
		q.part.CanCollide = state ~= "gone"
		q.part.Transparency = if state == "gone" then 1 else 0
		q.part:SetAttribute("State", if state == "whole" then nil else state)
	end
	local function stepPlates(t: number)
		local C = Rules.CRUST
		for _, q in W.plates do
			if q.state == "cracks" and t >= q.goes then
				setPlate(q, "gone")
			elseif q.state == "gone" and t - q.at > C.back then
				setPlate(q, "whole")
			elseif q.state == "frozen" and t - q.at > C.frozen then
				setPlate(q, "whole")
			end
		end
	end

	-- ── bombs ──
	-- where one may fall: open ground, away from the camp, the boats and anybody's doorstep
	local function open(pos: Vector3): boolean
		return Kit.flat(pos, run.camp) > Rules.BOMBS.calm + 26 and Kit.flat(pos, run.entry) > Rules.BOMBS.calm
	end
	-- (up: it stands higher there than the land knows: a pillar of the crater)
	function W.bomb(at: Vector3, warn: number?, share: number?, r: number?, up: number?)
		local B = Rules.BOMBS
		local x, z = at.X - origin.X, at.Z - origin.Z
		local f = Rules.field(x, z)
		local y = run.land.floor(x, z)
		if f and not (f.own and W.own[f.id] == nil) then
			y = math.max(y, level(f, x, z))
		end
		y = math.max(y, up or y)
		local wait = (warn or B.warn) + (ops.effect("bombs", 0) or 0)
		W.n += 1
		local one = { at = origin + V(x, y + 0.4, z), r = r or B.r, lands = now() + wait, share = share or B.share, id = 9700000 + W.n }
		table.insert(W.falling, one)
		h.everyone({ fx = "telegraph", shape = "circle", at = h.v3(one.at), radius = one.r, time = wait, id = one.id, source = "hazard" })
		h.everyone({ fx = "isle", bomb = { at = h.v3(one.at), time = wait, r = one.r, n = W.n } })
	end
	local function volley(player: any, n: number)
		local B = Rules.BOMBS
		local r = Kit.rootOf(player)
		if not r then
			return
		end
		local used = {}
		for k = 1, n do
			task.delay((k - 1) * B.gap, function()
				local rr = Kit.rootOf(player)
				if W.cleared or W.asleep or not rr or R.on(rr.Position) ~= run.arc or A.filming() then
					return
				end
				-- (the first where they stand, the others round them: whoever walks on is through)
				for _ = 1, 8 do
					local a = rng:NextNumber() * math.pi * 2
					local d = if k == 1 then rng:NextNumber(0, 4) else rng:NextNumber(B.apart, B.spread)
					local pos = rr.Position + V(math.cos(a) * d, 0, math.sin(a) * d)
					local far = true
					for _, u in used do
						far = far and Kit.flat(u, pos) > B.apart
					end
					if far and open(pos) and run.land.isLand(pos.X - origin.X, pos.Z - origin.Z) then
						table.insert(used, pos)
						W.bomb(pos)
						break
					end
				end
			end)
		end
	end
	local function stepBombs(t: number)
		for i = #W.falling, 1, -1 do
			local b = W.falling[i]
			if t >= b.lands then
				table.remove(W.falling, i)
				h.everyone({ fx = "telegraphEnd", id = b.id, at = h.v3(b.at), shape = "circle", radius = b.r })
				for _, p in ashore() do
					local r = Kit.rootOf(p)
					if r and Kit.flat(r.Position, b.at) < b.r + 1 and math.abs(r.Position.Y - b.at.Y) < 14 then
						local out = V(r.Position.X - b.at.X, 0, r.Position.Z - b.at.Z)
						out = if out.Magnitude > 0.5 then out.Unit else V(0, 0, 1)
						hurt(p, b.share, { fx = "isle", thrown = { out.X * 46, 38, out.Z * 46 } })
					end
				end
				-- (a bomb takes the plates it lands on with it)
				for _, q in W.plates do
					if q.state ~= "gone" and q.state ~= "frozen" and Kit.flat(origin + V(q.x, 0, q.z), b.at) < b.r then
						setPlate(q, "gone")
					end
				end
			end
		end
		if W.calm or W.asleep or ops.stage < 2 or ops.stage > 3 or A.filming() then
			return
		end
		W.next = W.next or t + 18
		if t >= W.next then
			local B = Rules.BOMBS
			W.next = t + rng:NextNumber(B.every[1], B.every[2]) * (if W.rush then 0.5 else 1) -- (rush: the last drummer calls them)
			local out = {}
			for _, p in ashore() do
				local r = Kit.rootOf(p)
				if r and open(r.Position) then
					table.insert(out, p)
				end
			end
			-- (never more than three volleys in the air: a crowd shares them)
			for _ = 1, math.min(3, math.ceil(#out / 4)) do
				local i = rng:NextInteger(1, #out)
				volley(out[i], rng:NextInteger(B.volley[1], B.volley[2]))
				table.remove(out, i)
			end
		end
	end

	-- ── lava of a field, moved by hand ──
	function W.move(id: string, to: number?, over: number?)
		if to == nil then
			W.moved[id], W.own[id] = nil, Rules.BY[id].idle
			root:SetAttribute("Moved_" .. id, nil)
			return
		end
		local m = { from = W.own[id] or -1, to = to, at = now(), over = over or 1 }
		W.moved[id] = m
		W.own[id] = m.from
		root:SetAttribute("Moved_" .. id, string.format("%.3f %.3f %.3f %.2f", m.from, m.to, m.at, m.over))
	end

	-- ── each fifth of a second ──
	local function stepHunters(t: number)
		local B, J = Rules.BURN, Rules.JET
		local own = W.own
		local clock = W.time()
		for _, p in ashore() do
			local r = Kit.rootOf(p)
			local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if not r or not hum or hum.Health <= 0 then
				continue
			end
			local x, z = r.Position.X - origin.X, r.Position.Z - origin.Z
			local feet = r.Position.Y - origin.Y - 2.9
			-- the plate under them
			local f = Rules.field(x, z)
			local on = f and f.plates and feet > 15.6 and feet < 20.6 and plateUnder(x, z) or nil
			local b = W.burnt[p]
			if not b then
				b = { at = -99, plate = nil }
				W.burnt[p] = b
			end
			if on and on ~= b.plate then
				if on.state == "whole" then
					setPlate(on, "cracks")
					on.goes = t + Rules.CRUST.hold
				elseif on.state == "cracks" then
					on.goes = math.min(on.goes, t + Rules.CRUST.twice) -- (a second step)
				end
				toast(p, "crust", "The crust breaks behind you. Don't stop on it.")
			end
			b.plate = on
			-- lava, and the sea that boils over the drowned town
			local hot = Rules.burns(x, feet, z, clock, own)
			if hot and iceAt(x, z, 1.2) then
				hot = nil
			end
			local boils = false
			if not W.drained and I.basin and x > I.basin[1] and x < I.basin[3] and z > I.basin[2] and z < I.basin[4] and feet < 0.2 and (W.ebb or 0) < 0.6 then
				boils = true
			end
			if (hot or boils) and t - b.at > (if b.again then B.every else 0) then
				local first = t - b.at > 4
				b.at, b.again = t, true
				if hurt(p, if first then B.first else B.again, { fx = "isle", burn = { up = B.throw, boils = boils or nil } }) then
					toast(p, if boils then "boil" else "burn", if boils then "The water boils. Wait until the sea is gone." else "Lava. When the mountain draws in, it rises: get up high.")
				end
			elseif not hot and not boils and t - b.at > B.grace then
				b.again = false
			end
			-- a jet under them
			for k, j in Rules.JETS do
				local state = Rules.jet(k, t)
				if state == "blow" and (x - j[1]) ^ 2 + (z - j[2]) ^ 2 < J.r ^ 2 and feet < run.land.floor(j[1], j[2]) + 7 and t - (W.flying[p] or -9) > 3 then
					W.flying[p] = t
					local to = j[3]
					h.tell(p, { fx = "isle", jet = { to = h.v3(origin + V(to[1], to[3] + 3, to[2])) } })
				end
			end
		end
	end
	local function stepIce(t: number)
		for i = #W.ice, 1, -1 do
			local q = W.ice[i]
			if t >= q.untilT or W.asleep then
				q.part:Destroy()
				table.remove(W.ice, i)
			else
				local y = level(q.f, q.x, q.z)
				if math.abs(y - q.y) > 0.05 then
					q.y = y
					q.part.CFrame = q.part.CFrame.Rotation + (origin + V(q.x, y - 1.8, q.z))
				end
			end
		end
	end
	local last = "rest"
	function W.tick()
		local t = now()
		for id, m in W.moved do
			W.own[id] = Rules.moved(m, t)
		end
		if A.filming() then
			return
		end
		stepPlates(t)
		stepIce(t)
		stepBombs(t)
		if not W.asleep then
			stepHunters(t)
		end
		for _, o in W.casks do
			if not o.thing.prompt.Enabled and o.back <= os.clock() and ops.stage < 4 then
				o.thing.prompt.Enabled = true
				o.thing.part.Transparency = 0
			end
		end
		if W.draining then
			local k = math.clamp((t - W.draining.at) / W.draining.over, 0, 1)
			W.ebb = k
			I.drain(root, k)
			if k >= 1 then
				W.draining, W.drained = nil, true
				root:SetAttribute("Drained", true)
				ops.unseal("HarborSeal")
			end
		end
		-- (the first time it draws in with a crew ashore, everybody is told what that is)
		local phase = Rules.breath(W.time())
		if phase ~= last then
			last = phase
			if phase == "in" and ops.stage >= 1 and not W.asleep then
				W.breaths = (W.breaths or 0) + 1
				if W.breaths == 1 then
					h.note("The mountain draws in. In eight seconds the lava rises: get up high.")
				end
			end
		end
	end

	-- ── the great things ──
	function W.hold(dt: number)
		t0 += dt
		root:SetAttribute("LavaT0", t0)
		if W.next then
			W.next += dt
		end
		for _, q in W.ice do
			q.untilT += dt
			q.part:SetAttribute("Until", q.untilT)
		end
		for _, q in W.plates do
			if q.state == "cracks" then
				q.goes += dt
			elseif q.state ~= "whole" then
				q.at += dt
			end
		end
	end
	function W.drain(seconds: number)
		if not W.drained and not W.draining then
			W.draining = { at = now(), over = seconds }
			root:SetAttribute("Draining", string.format("%.3f %.2f", now(), seconds))
		end
	end
	function W.erupt()
		if W.erupted then
			return
		end
		W.erupted = true
		root:SetAttribute("Erupted", true)
		local Land = require(script.Parent:WaitForChild("IslandLand")) :: any
		local ok, err = pcall(function()
			I.change(root, Land.builder(root, origin))
		end)
		if not ok then
			warn("[IslandLava] the eruption: " .. tostring(err))
		end
		if not W.drained then
			W.draining, W.drained, W.ebb = nil, true, 1
			I.drain(root, 1)
			root:SetAttribute("Drained", true)
		end
	end
	function W.sleep()
		W.asleep = true
		for _, p in W.falling do
			h.everyone({ fx = "telegraphEnd", id = p.id, at = h.v3(p.at), shape = "circle", radius = p.r })
		end
		W.falling = {}
		for _, q in W.plates do
			setPlate(q, "frozen")
		end
		root:SetAttribute("Asleep", true)
	end
	-- (awake again: the drum was beaten, or it has slept long enough. IslandWild)
	function W.wake()
		if W.asleep then
			W.asleep = false
			for _, q in W.plates do
				setPlate(q, "whole")
			end
			root:SetAttribute("Asleep", nil)
		end
	end
	function W.view(_player: any, v: any): boolean
		local phase, _, left = Rules.breath(W.time())
		left /= pace
		v.breath = { phase = if W.asleep then "asleep" else phase, left = math.ceil(left) }
		return false
	end
	function W.clear()
		if W.cleared then
			return
		end
		W.cleared = true
		L.S.HunterLive.touched = nil
		if group then
			h.kill(group)
		end
	end

	readPlates()
	for k, q in Rules.CASKS do
		cask(k, q)
	end
	task.spawn(function()
		while not W.cleared and R.live(run) and root.Parent do
			local ok, err = pcall(W.tick)
			if not ok and not W.warned then
				W.warned = true
				warn("[IslandLava] " .. tostring(err))
			end
			task.wait(Lava.TICK)
		end
	end)
	return W
end

return Lava
