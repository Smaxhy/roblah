--[[
	HOW THE STREET BREAKS (the Monarch Invasion, client). The server says what a blow has gone through
	(server/HunterLive/Invasion/Smash); here it is drawn: a car is thrown end over end and burns, a lamp falls
	over with a shower of sparks, a tree goes down, a wall bursts and its windows with it, the road opens, the
	top of a tower slides off. A moment later the server has put what is left of it there, for everybody.

		smash = { row, ... }      row.k: "car" "lamp" "tree" "wall" "rift" "top" "whole"
	What lies there burns and smokes until it is put back: Config.smash and FIRES below are the most of it.
	Your own smoke: Hunter/Invasion/Hooks.particles.smoke.
]]
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)

local SmashView = {}
SmashView.FIRES = { 7, 2 } -- fires at once: a computer, a weak device
SmashView.SMOKES = { 11, 4 }

function SmashView.new(env: any): any
	local kit, TEX = env.kit, env.kit.TEX
	local it: any = {}
	local FIRE, EMBER = Color3.fromRGB(255, 190, 110), Color3.fromRGB(230, 90, 40) -- art: fire
	local SMOKE, SMOKE2 = Color3.fromRGB(62, 60, 64), Color3.fromRGB(116, 114, 116) -- art: smoke
	local DUST = Color3.fromRGB(168, 160, 148) -- art: brick and plaster in the air
	local GLASS = Color3.fromRGB(214, 236, 248) -- art: window glass
	local moved: { any } = {}
	local lit: { any } = {} -- { model, holds, fire, smoke }
	local world: any = nil
	local seekAt, serial = 0, 0

	local function pick(t: { number }): number
		return if kit.low() then t[2] else t[1]
	end
	local function say(cue: string, at: Vector3, vol: number, pitch: number?)
		kit.sound(nil, cue, at, vol, pitch or 1)
	end
	-- dust thrown up from one place
	local function dust(at: Vector3, wide: number, n: number, color: Color3?, out: number?)
		local h = kit.hold(at, "Dust")
		h.Size = V(wide, 0.6, wide)
		kit.emit(h, { tex = TEX.smoke, color = color or DUST, size = { { 0, wide * 0.3 }, { 1, wide * 1.1 } }, alpha = { { 0, 0.35 }, { 0.5, 0.6 }, { 1, 1 } }, life = { 1.2, 2.6 }, speed = { (out or 1) * wide * 0.4, (out or 1) * wide * 1.2 }, spread = 70, drag = 2.2, glow = 0, lit = 1, spin = 26, burst = n })
		kit.gone_in(h, 3)
		return h
	end
	-- a piece of street or wall that flies, lies there a moment and goes to pieces
	local function lump(at: Vector3, out: Vector3, color: Color3, s: number, material: any, far: number, high: number, floor: number)
		local p = kit.slab({ s = s, color = color, wall = true, material = material })
		local fly, spin = 0.7 + 0.4 * math.random(), A(math.random() * 6, math.random() * 6, 0)
		local down = false
		kit.run(function(age)
			local q = math.clamp(age / fly, 0, 1)
			if not down then
				local y = at.Y + (floor + s * 0.2 - at.Y) * q * q + high * 4 * q * (1 - q)
				p.set(F(V(at.X + out.X * far * q, y, at.Z + out.Z * far * q)) * spin * A(q * 8, q * 5, 0))
				if q >= 1 then
					down = true
					kit.fx("dust", V(at.X + out.X * far, floor, at.Z + out.Z * far), 1.2, 2)
				end
			elseif age > fly + 2 then
				p.crumble({ floor = floor, push = 0.4 })
				return true
			end
			return nil
		end, "lump")
	end
	-- each thing where it was, once: if it is called off in the middle, it is put there again
	local function pivots(things: { any }): { any }
		local list = {}
		for _, t in things or {} do
			if typeof(t) == "Instance" and t.Parent then
				local ok, cf = pcall(t.GetPivot, t)
				if ok then
					table.insert(list, { thing = t, first = cf })
				end
			end
		end
		table.insert(moved, list)
		return list
	end
	-- (it was put back into the city: it stands as it always did)
	local function restore(list: { any })
		for _, m in list do
			pcall(m.thing.PivotTo, m.thing, m.first)
		end
	end

	-- ── A CAR ──
	local K: { [string]: (any, Vector3) -> () } = {}
	function K.car(d: any, at: Vector3)
		local list = pivots(d.things)
		local rest = CFrame.new(unpack(d.rest))
		local to = rest.Position
		local long = math.max(0.3, d.lands - d.t0)
		local axis = UP:Cross(env.v3(d.way))
		local first = list[1] and list[1].first
		dust(at, 8, 6)
		say("boss.debris", at, 0.7, 1.1)
		local trail = if kit.low() then nil else kit.hold(at, "Trail")
		if trail then
			kit.emit(trail, { tex = TEX.smoke, color = SMOKE, size = { { 0, 3 }, { 1, 8 } }, alpha = { { 0, 0.4 }, { 1, 1 } }, life = { 0.6, 1.1 }, rate = 26, glow = 0, lit = 1, spin = 40 })
		end
		kit.run(function()
			local k = math.clamp((env.now() - d.t0) / long, 0, 1)
			local spot = at:Lerp(to, k) + V(0, (d.high or 12) * 4 * k * (1 - k), 0)
			if first and list[1].thing.Parent then
				local turn = CFrame.fromAxisAngle(axis, k * math.pi * 2) * first.Rotation
				local body = turn:Lerp(rest.Rotation, k ^ 3)
				list[1].thing:PivotTo(F(spot + V(0, first.Position.Y - at.Y, 0)) * body)
			end
			if trail then
				trail.CFrame = F(spot + V(0, 2, 0))
			end
			if k < 1 then
				return nil
			end
			-- it comes down, and its tank goes up
			local h = kit.hold(to + V(0, 2, 0), "Tank")
			kit.emit(h, { tex = TEX.fire, color = FIRE, color1 = EMBER, size = { { 0, 4 }, { 0.4, 11 }, { 1, 3 } }, alpha = { { 0, 0.1 }, { 1, 1 } }, life = { 0.35, 0.8 }, speed = { 8, 26 }, spread = 180, drag = 3, burst = 22, bright = 2 })
			kit.emit(h, { tex = TEX.sparks, color = FIRE, size = { { 0, 1.2 }, { 1, 0 } }, life = { 0.6, 1.3 }, speed = { 24, 52 }, spread = 80, accel = V(0, -60, 0), burst = 16, bright = 3 })
			kit.emit(h, { tex = TEX.star, color = GLASS, size = { { 0, 0.7 }, { 1, 0.2 } }, life = { 0.5, 1 }, speed = { 14, 34 }, spread = 120, accel = V(0, -70, 0), burst = 14 })
			local l = kit.light(h, FIRE, 44, 5)
			kit.tween(l, 0.7, { Brightness = 0 })
			kit.gone_in(h, 1.6)
			dust(to, 9, 7)
			say("boss.boom", to, 0.9, 1.15)
			kit.fx("shakeAt", to, 0.45, 110)
			if trail then
				kit.gone_in(trail, 1.2)
				trail:FindFirstChildWhichIsA("ParticleEmitter").Enabled = false
			end
			kit.later(0.6, function()
				restore(list)
			end)
			return true
		end, "car")
	end

	-- ── A LAMP, A TREE ──
	local function topple(d: any, at: Vector3, tree: boolean)
		local list = pivots(d.things)
		local long = math.max(0.3, d.lands - d.t0)
		local axis = UP:Cross(env.v3(d.way))
		local foot = F(at)
		say(if tree then "golem.crumble" else "boss.debris", at, 0.5, if tree then 1.3 else 1.5)
		if not tree then
			-- (its wires)
			local h = kit.hold(at + V(0, (d.tall or 14) * 0.9, 0), "Wires")
			kit.emit(h, { tex = TEX.sparks, color = Color3.fromRGB(255, 240, 200), size = { { 0, 0.9 }, { 1, 0 } }, life = { 0.4, 1 }, speed = { 8, 26 }, spread = 90, accel = V(0, -60, 0), burst = 18, bright = 3 }) -- art: sparks
			kit.gone_in(h, 1.4)
		end
		kit.run(function()
			local k = math.clamp((env.now() - d.t0) / long, 0, 1)
			local go = foot * CFrame.fromAxisAngle(axis, math.rad(86) * k ^ 2.3) * foot:Inverse()
			for _, m in list do
				if m.thing.Parent then
					m.thing:PivotTo(go * m.first)
				end
			end
			if k < 1 then
				return nil
			end
			local mid = at + env.v3(d.way) * math.min(12, (d.tall or 14) * 0.5)
			dust(mid, if tree then 9 else 6, 5, if tree then Color3.fromRGB(120, 132, 92) else nil) -- art: leaves and earth
			say("boss.debris", mid, 0.6, if tree then 0.8 else 1.2)
			kit.fx("shakeAt", mid, 0.18, 60)
			kit.later(0.6, function()
				restore(list)
			end)
			return true
		end, "topple")
	end
	function K.lamp(d: any, at: Vector3)
		topple(d, at, false)
	end
	function K.tree(d: any, at: Vector3)
		topple(d, at, true)
	end
	function K.signal(d: any, at: Vector3)
		topple(d, at, false)
	end
	function K.hydrant(_d: any, at: Vector3)
		say("boss.debris", at, 0.5, 1.7)
		dust(at, 4, 3)
	end

	-- ── A WALL ──
	function K.wall(d: any, at: Vector3)
		local out = env.v3(d.out)
		local side = V(-out.Z, 0, out.X)
		local color = Color3.new(d.color[1], d.color[2], d.color[3])
		dust(at + out * 2, math.max(d.w, d.h) * 0.8, 12, color:Lerp(DUST, 0.6), 0.8)
		say("boss.boom", at, 0.8, 1)
		say("golem.crumble", at, 0.8, 0.9)
		kit.fx("shakeAt", at, 0.4, 130)
		for i = 1, if kit.low() then 2 else 6 do
			local from = at + side * (math.random() - 0.5) * d.w + V(0, (math.random() - 0.5) * d.h, 0) + out * 1.5
			local way = (out + side * (math.random() - 0.5) * 1.2).Unit
			lump(from, way, color:Lerp(Color3.new(0, 0, 0), 0.12 * math.random()), 1.8 + 2.4 * math.random(), nil, 10 + 18 * math.random(), 2 + 3 * math.random(), d.foot)
		end
		-- every window along the street goes, one after the other away from the blow
		local n = if kit.low() then 3 else 8
		local long, tall = d.long or 30, math.min(60, d.tall or 30)
		for i = 1, n do
			local s = (if i % 2 == 0 then 1 else -1) * (0.2 + 0.8 * (i / n)) * long * 0.48
			local y = d.foot + 5 + ((i * 0.382) % 1) * math.max(4, tall - 8)
			local base = if d.base then env.v3(d.base) else at
			local wall = if math.abs(out.X) > 0.5 then V(at.X, y, base.Z + s) else V(base.X + s, y, at.Z)
			kit.later(0.05 * i, function()
				local h = kit.hold(CFrame.lookAt(wall + out * 0.6, wall + out * 6), "Window")
				h.Size = V(7, 5, 0.4)
				kit.emit(h, { tex = TEX.star, color = GLASS, size = { { 0, 1.1 }, { 0.3, 0.8 }, { 1, 0.3 } }, alpha = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } }, life = { 0.7, 1.5 }, speed = { 8, 24 }, spread = 40, dir = Enum.NormalId.Front, accel = V(0, -52, 0), burst = 13, spin = 300, glow = 0.7 })
				kit.gone_in(h, 1.7)
				if i % 2 == 1 then
					say("frost.shatter", wall, 0.55, 1.1 + 0.2 * math.random())
				end
			end)
		end
	end

	-- ── THE ROAD ──
	function K.rift(d: any, at: Vector3)
		local to = env.v3(d.to)
		local s = env.state()
		local L = s and s.lordRow or env.lords.LIST[1]
		local flat = V(to.X - at.X, 0, to.Z - at.Z)
		local dir = flat.Unit
		local side = V(-dir.Z, 0, dir.X)
		say("boss.quake", at, 1, 0.9)
		say("golem.crumble", at:Lerp(to, 0.5), 0.9, 0.7)
		kit.fx("shakeAt", at:Lerp(to, 0.5), 0.7, 170)
		-- (what is under the street lights the crack for a while)
		local h = kit.hold(CFrame.lookAt(at:Lerp(to, 0.5) + V(0, 0.32, 0), to + V(0, 0.32, 0)), "RiftLight")
		local half = flat.Magnitude / 2
		local glow = kit.beam(h, V(0, 0, half) * 1, V(0, 0, -half), { color = L.color, face = false, w0 = 2, w1 = 1, bright = 2.4, alpha = 0.25, tex = TEX.glow })
		glow.Attachment0.CFrame = CFrame.fromMatrix(V(0, 0, half), V(0, 0, -1), UP)
		glow.Attachment1.CFrame = CFrame.fromMatrix(V(0, 0, -half), V(0, 0, -1), UP)
		glow.Width0, glow.Width1 = d.w * 1.4, d.w * 0.5
		local lamp = kit.light(h, L.color, 46, 2.6)
		kit.run(function(age)
			local k = math.clamp(age / 7, 0, 1)
			glow.Transparency = NumberSequence.new(0.25 + 0.75 * k)
			lamp.Brightness = 2.6 * (1 - k)
			if k >= 1 then
				h:Destroy()
				return true
			end
			return nil
		end, "rift")
		local n = math.clamp(math.floor(flat.Magnitude / 11), 3, if kit.low() then 4 else 9)
		for i = 1, n do
			local p = at + dir * flat.Magnitude * (i - 0.5) / n
			kit.later(0.035 * i, function()
				dust(p, d.w * 1.3, 4, nil, 1.3)
				for _, s2 in { -1, 1 } do
					if (i + s2) % 3 ~= 0 and not (kit.low() and i % 2 == 0) then
						lump(p + V(0, 0.5, 0), (side * s2 + dir * 0.5).Unit, Color3.fromRGB(84, 86, 92), 1.6 + 2 * math.random(), Enum.Material.Asphalt, 6 + 12 * math.random(), 3 + 4 * math.random(), at.Y) -- art: asphalt
					end
				end
			end)
		end
	end

	-- ── THE TOP OF A TOWER ──
	function K.top(d: any, at: Vector3)
		local list = pivots({ d.thing })
		local way = env.v3(d.way)
		local long = math.max(0.5, d.lands - d.t0)
		local axis = UP:Cross(way)
		local color = Color3.new(d.color[1], d.color[2], d.color[3])
		local wide = math.max(d.w, d.d)
		say("boss.avalanche", at, 1, 0.7)
		say("boss.boom", at, 1, 0.7)
		kit.fx("shakeAt", at, 0.6, 420)
		dust(at, wide * 0.9, 16, color:Lerp(DUST, 0.6))
		for i = 1, if kit.low() then 3 else 8 do
			local a = i * 0.785
			lump(at + V(math.cos(a) * d.w / 2, 0, math.sin(a) * d.d / 2), V(math.cos(a), 0, math.sin(a)), color, 3 + 3 * math.random(), nil, 8 + 14 * math.random(), 2, d.floor)
		end
		-- it leans over the edge, lets go, and turns as it falls
		local edge = at + way * (if math.abs(way.X) > 0.5 then d.w else d.d) * 0.34
		local pivot = F(edge)
		local drop = at.Y - d.floor
		local puffs = 0
		kit.run(function()
			local k = math.clamp((env.now() - d.t0) / long, 0, 1)
			local lean = math.rad(13) * math.min(1, k / 0.42) ^ 2
			local q = math.clamp((k - 0.42) / 0.58, 0, 1)
			lean += math.rad(58) * q ^ 1.4
			local go = F(way * d.reach * 0.62 * q + V(0, -drop * q * q, 0)) * pivot * CFrame.fromAxisAngle(axis, lean) * pivot:Inverse()
			if list[1] and list[1].thing.Parent then
				list[1].thing:PivotTo(go * list[1].first)
			end
			if q * 5 > puffs then
				puffs += 1
				dust((go * F(at)).Position, wide * 0.7, 6, color:Lerp(DUST, 0.6))
			end
			if k < 1 then
				return nil
			end
			local spot = V(at.X, d.floor, at.Z) + way * d.reach
			for i = 1, 3 do
				dust(spot + V(0, i * 4 - 3, 0), wide * (1 + 0.3 * i), 14, color:Lerp(DUST, 0.6), 1.2)
			end
			say("boss.avalanche", spot, 1, 0.9)
			say("boss.quake", spot, 1, 0.8)
			kit.fx("shakeAt", spot, 1, 460)
			for i = 1, if kit.low() then 3 else 9 do
				local a = i * 2.399
				lump(spot + V(0, 4, 0), V(math.cos(a), 0, math.sin(a)), color, 3 + 4 * math.random(), nil, wide * (0.5 + 0.7 * math.random()), 8 + 8 * math.random(), d.floor)
			end
			return true
		end, "top")
	end

	-- ── AND WHOLE AGAIN ──
	function K.whole(_d: any, at: Vector3)
		local h = kit.hold(at + V(0, 2, 0), "Mended")
		h.Size = V(6, 3, 6)
		kit.emit(h, { tex = TEX.star, color = Color3.fromRGB(255, 236, 190), size = { { 0, 0 }, { 0.2, 1.4 }, { 1, 0 } }, life = { 0.6, 1.2 }, speed = { 4, 13 }, spread = 40, burst = 12, bright = 3 }) -- art: warm light
		kit.gone_in(h, 1.5)
		serial += 1
		if serial % 3 == 0 then
			say("ab.heal", at, 0.3, 1.2)
		end
	end

	function it.on_smash(_self: any, rows: any)
		for _, d in rows do
			local f = K[d.k]
			local at = env.v3(d.at)
			local far = kit.far(at)
			if f and far < (if d.k == "top" then 1100 else 480) then
				f(d, at)
			end
		end
	end

	-- ── WHAT LIES THERE BURNS ──
	local WHAT: { [string]: any } = { Wreck = { fire = 2.6, smoke = 6, up = 3 }, Heap = { smoke = 11, up = 3 }, Crown = { fire = 5, smoke = 12, up = 2 }, Wound = { smoke = 5, up = 0 }, Spout = { water = true, up = 0.5 } }
	local function dress(m: any, fires: number, smokes: number): (number, number)
		local w = WHAT[m.Name]
		if not w or m:GetAttribute("Smokes") then
			return fires, smokes
		end
		local at = if m:GetAttribute("X") then V(m:GetAttribute("X"), m:GetAttribute("Y"), m:GetAttribute("Z")) else m:GetPivot().Position
		if w.water then
			-- (a hydrant's pipe: as high as a house, until it is put back)
			m:SetAttribute("Smokes", true)
			local h = kit.hold(at + V(0, w.up, 0), "Water")
			kit.emit(h, { tex = TEX.star, color = Color3.fromRGB(214, 238, 255), size = { { 0, 1.2 }, { 0.5, 2 }, { 1, 1 } }, alpha = { { 0, 0.35 }, { 0.8, 0.6 }, { 1, 1 } }, life = { 1.1, 1.6 }, speed = { 30, 42 }, spread = 7, rate = 46, accel = V(0, -48, 0), glow = 0.4 }) -- art: water
			kit.emit(h, { tex = TEX.smoke, color = Color3.fromRGB(226, 240, 250), size = { { 0, 2 }, { 1, 9 } }, alpha = { { 0, 0.7 }, { 1, 1 } }, life = { 0.8, 1.4 }, speed = { 16, 26 }, spread = 14, rate = 8, accel = V(0, -26, 0), glow = 0, lit = 1 }) -- art: spray
			table.insert(lit, { model = m, h = h })
			return fires, smokes
		end
		local burn, smoke = w.fire and fires < pick(SmashView.FIRES), smokes < pick(SmashView.SMOKES)
		if not burn and not smoke then
			return fires, smokes
		end
		m:SetAttribute("Smokes", true)
		local h = kit.hold(at + V(0, w.up, 0), "Burning")
		if smoke and not kit.own("smoke", h) then
			kit.emit(h, { tex = TEX.smoke, color = SMOKE, color1 = SMOKE2, size = { { 0, w.smoke * 0.4 }, { 1, w.smoke * 2.4 } }, alpha = { { 0, 1 }, { 0.12, 0.45 }, { 0.6, 0.7 }, { 1, 1 } }, life = { 3.5, 6 }, speed = { 6, 11 }, spread = 10, rate = 2.4, glow = 0, lit = 1, spin = 14, accel = V(1.4, 0.4, 0.7) })
		end
		if burn then
			h.Size = V(w.fire * 1.6, 0.4, w.fire * 1.6)
			kit.emit(h, { tex = TEX.fire, color = FIRE, color1 = EMBER, size = { { 0, w.fire }, { 1, w.fire * 0.2 } }, alpha = { { 0, 0.25 }, { 1, 1 } }, life = { 0.45, 0.95 }, speed = { 4, 9 }, spread = 14, rate = 15, bright = 1.6 })
			if not kit.low() then
				kit.light(h, Color3.fromRGB(255, 150, 80), 26, 1.5) -- art: fire
			end
		end
		table.insert(lit, { model = m, h = h, fire = burn, smoke = smoke })
		return fires + (if burn then 1 else 0), smokes + (if smoke then 1 else 0)
	end
	function it.step(_self: any, _dt: number)
		local t = os.clock()
		if t < seekAt then
			return
		end
		seekAt = t + 0.35
		if not world or not world.Parent then
			world = workspace:FindFirstChild("MonarchInvasion", true)
		end
		local fires, smokes = 0, 0
		for i = #lit, 1, -1 do
			local row = lit[i]
			if row.model.Parent then
				fires += if row.fire then 1 else 0
				smokes += if row.smoke then 1 else 0
			else
				row.h:Destroy()
				table.remove(lit, i)
			end
		end
		if world then
			for _, m in world:GetChildren() do
				fires, smokes = dress(m, fires, smokes)
			end
		end
	end
	function it.fires(): number
		return #lit
	end
	function it.clear(_self: any)
		for _, list in moved do
			restore(list)
		end
		table.clear(moved)
		table.clear(lit)
		world = nil
	end
	return it
end

return SmashView
