--[[
	HOW A BUILDING FALLS, WHAT HANGS OVER IT AFTER, AND HOW IT COMES BACK (the Monarch Invasion, client).

	The server only swaps a building for its ruin (server/HunterLive/Invasion/Ruin, Hunter/Invasion/RuinKit).
	Here it leans away from the blow, breaks and sinks into its own dust, pieces of it fly, and when the dust is
	thickest the ruin stands there. Then smoke, for as long as it lies there, also for whoever comes later. At
	the end light runs up where its walls were, and it stands again as if nothing had happened.

		ruin = { model, far, at, w, d, h, color, from, t0, falls }     it falls
		back = { at, w, d, h }                                         it is whole again
	Your own smoke: Hunter/Invasion/Hooks.particles.smoke.
]]
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles

local RuinView = {}

function RuinView.new(env: any): any
	local kit, TEX = env.kit, env.kit.TEX
	local it: any = {}
	local leaning: { any } = {}
	local world: any = nil
	local seen: { [string]: any } = {}
	local seekAt, serial = 0, 0

	local function lord(): any
		local s = env.state()
		return s and s.lordRow or env.lords.LIST[1]
	end

	-- a great cloud of dust in the colour of what it was
	local function plume(at: Vector3, wide: number, high: number, color: Color3, n: number, name: string): any
		local h = kit.hold(at + V(0, 1, 0), name)
		h.Size = V(wide, 1, wide)
		local dusty = color:Lerp(Color3.fromRGB(168, 160, 148), 0.6) -- art: brick and plaster in the air
		kit.emit(h, { tex = TEX.smoke, color = dusty, size = { { 0, wide * 0.22 }, { 1, wide * 0.75 } }, alpha = { { 0, 0.25 }, { 0.5, 0.55 }, { 1, 1 } }, life = { 2.2, 4.2 }, speed = { high * 0.12, high * 0.5 }, spread = 55, drag = 1.4, glow = 0, lit = 1, spin = 24, burst = n })
		kit.emit(h, { tex = TEX.smoke, color = dusty, size = { { 0, wide * 0.2 }, { 1, wide * 0.62 } }, alpha = { { 0, 0.3 }, { 0.6, 0.65 }, { 1, 1 } }, life = { 1.8, 3 }, speed = { wide * 0.7, wide * 1.7 }, spread = 88, drag = 2.6, glow = 0, lit = 1, spin = 24, burst = math.ceil(n * 0.8) })
		return h
	end

	-- A PIECE OF ITS WALL, torn out: two halves of a slab that don't quite meet, the plaster of the room on its
	-- inside, a corner broken off and the iron sticking out of it. set(cf) puts all of it there at once
	local function chunk(s: number, color: Color3): any
		local dark = color:Lerp(Color3.new(0, 0, 0), 0.12 + 0.22 * math.random())
		local inner = color:Lerp(Color3.fromRGB(196, 188, 176), 0.55) -- art: plaster
		local thick, tall, long = s * 0.26 + 0.3, s * (0.85 + 0.35 * math.random()), s * (0.8 + 0.4 * math.random())
		local slip = s * (0.1 + 0.16 * math.random())
		local parts = {}
		local function add(size: Vector3, off: CFrame, c: Color3, material: any, corner: boolean?)
			table.insert(parts, { p = kit.piece({ name = "Fallen", size = size, cf = F(0, -400, 0), color = c, material = material, corner = corner }), off = off })
		end
		local over = A(math.pi, 0, 0)
		add(V(thick, tall, long), F(0, 0, slip / 2), dark, Enum.Material.Concrete)
		add(V(thick * 0.94, tall * 0.9, long), F(0, tall * 0.07, -slip / 2) * over, dark:Lerp(color, 0.4), Enum.Material.Concrete)
		if not kit.low() then
			add(V(0.22, tall * 0.8, long * 0.84), F(thick / 2 + 0.06, -tall * 0.04, slip / 2 + long * 0.04), inner, Enum.Material.SmoothPlastic)
			add(V(thick * 1.25, tall * 0.36, long * 0.4), F(0, tall * 0.42, long * 0.34) * A(0.5, 0.3, 0), dark, Enum.Material.Concrete, true)
			for i = -1, 1, 2 do
				-- (a splinter so thin that it is a rod)
				add(V(0.2, 0.2, s * 0.5), F(0, i * tall * 0.2, -long * 0.62) * A(0.25 * i, 0.12 * i, 0), Color3.fromRGB(74, 66, 62), Enum.Material.Metal) -- art: rusty iron
			end
		end
		local c: any = {}
		function c.set(cf: CFrame)
			for _, q in parts do
				q.p.CFrame = cf * q.off
			end
		end
		function c.gone()
			for _, q in parts do
				q.p:Destroy()
			end
		end
		return c
	end

	function it.on_ruin(_self: any, d: any)
		local at, from = env.v3(d.at), env.v3(d.from)
		local far = kit.far(at)
		if far > 900 then
			return
		end
		local color = Color3.new(d.color[1], d.color[2], d.color[3])
		local wide = math.max(d.w, d.d)
		local away = V(at.X - from.X, 0, at.Z - from.Z)
		away = if away.Magnitude > 1 then away.Unit else V(1, 0, 0)
		local model = d.model
		local first = nil
		if model and model.Parent and not kit.low() and far < 480 then
			pcall(function()
				first = model:GetPivot()
			end)
		end
		local long = math.max(0.2, d.falls - d.t0)
		local row = { model = model, first = first }
		table.insert(leaning, row)
		local feet = nil
		-- (it tips over the edge away from the blow, and goes down into the ground as it does)
		local edge = F(at + away * wide * 0.3)
		local axis = V(0, 1, 0):Cross(away)
		local shook = false
		kit.run(function()
			local t = env.now()
			local k = math.clamp((t - d.t0) / long, 0, 1)
			if t >= d.t0 and not shook then
				shook = true
				feet = plume(at, wide * 1.1, d.h * 0.4, color, 8, "FootDust")
				kit.sound(nil, "golem.crumble", at, 1, 0.7)
				kit.sound(nil, "boss.debris", at, 0.8, 0.8)
				kit.fx("shakeAt", at, 0.5, 260)
			end
			if first and model.Parent and t >= d.t0 then
				local lean = math.rad(11) * k ^ 1.6
				local jitter = V(math.random() - 0.5, 0, math.random() - 0.5) * 0.7 * (1 - k * 0.4)
				local down = V(0, -d.h * 0.62 * k ^ 2.2, 0)
				model:PivotTo(F(jitter + down) * edge * CFrame.fromAxisAngle(axis, lean) * edge:Inverse() * first)
			end
			if t < d.falls then
				return nil
			end
			-- the dust is thickest now
			local cloud = plume(at, wide * 1.15, d.h, color, if kit.low() then 12 else 26, "Plume")
			kit.sound(nil, "boss.avalanche", at, 1, 0.8)
			kit.sound(nil, "boss.boom", at, 0.6, 0.8)
			kit.fx("shakeAt", at, 0.75, 280)
			for i = 1, if kit.low() then 4 else 9 do
				local a = i * 2.399
				local out = (V(math.cos(a), 0, math.sin(a)) + away * 0.6).Unit
				local s = 2.4 + 5 * math.random()
				local p = chunk(s, color)
				local r0, r1 = wide * 0.35, wide * (0.75 + 0.6 * math.random())
				local top = d.h * (0.2 + 0.4 * math.random())
				local spin = A(math.random() * 6, math.random() * 6, 0)
				local fly = 0.9 + 0.5 * math.random()
				local down = false
				kit.run(function(age)
					local q = math.clamp(age / fly, 0, 1)
					if not down then
						-- (then it lies there, and goes under with the dust)
						local spot = at + out * (r0 + (r1 - r0) * q)
						p.set(F(spot + V(0, top * (1 - q * q) + s * 0.18, 0)) * spin * A(q * 7, q * 5, 0))
						if q >= 1 then
							down = true
							kit.fx("dust", spot, 1.4, 3)
						end
					end
					if age > fly + 3 then
						p.gone()
						return true
					end
					return nil
				end, "fallen")
			end
			kit.gone_in(cloud, 5)
			if feet then
				kit.gone_in(feet, 4)
			end
			-- (somebody ran in, and the server left it standing: it stands straight again)
			kit.later(1.1, function()
				if first and model.Parent then
					pcall(model.PivotTo, model, first)
				end
				local i = table.find(leaning, row)
				if i then
					table.remove(leaning, i)
				end
			end)
			return true
		end, "tower")
	end

	-- what lies there smokes
	local function dress(m: any)
		if m:GetAttribute("Smokes") then
			return
		end
		m:SetAttribute("Smokes", true)
		serial += 1
		local L = lord()
		if m.Name == "Ruin" then
			local at = V(m:GetAttribute("X") or 0, m:GetAttribute("Y") or 0, m:GetAttribute("Z") or 0)
			local w, d = m:GetAttribute("W") or 30, m:GetAttribute("D") or 30
			for i = 1, if kit.low() then 1 else 3 do
				local h = kit.hold(at + V((kit.noise(i, serial) - 0.5) * w * 0.6, 3 + 5 * i, (kit.noise(i, serial + 5) - 0.5) * d * 0.6), "Smoke")
				if not kit.own("smoke", h) then
					kit.emit(h, { tex = TEX.smoke, color = Color3.fromRGB(74, 72, 76), color1 = Color3.fromRGB(120, 118, 120), size = { { 0, 5 }, { 1, 24 } }, alpha = { { 0, 1 }, { 0.12, 0.45 }, { 0.6, 0.7 }, { 1, 1 } }, life = { 5, 8 }, speed = { 7, 12 }, spread = 12, rate = 2.6, glow = 0, lit = 1, spin = 14, accel = V(1.6, 0.6, 0.8) }) -- art: smoke
				end
				if i == 1 and not kit.low() then
					kit.emit(h, { tex = TEX.fire, color = Color3.fromRGB(255, 190, 110), color1 = Color3.fromRGB(230, 90, 40), size = { { 0, 3.4 }, { 1, 0.6 } }, alpha = { { 0, 0.3 }, { 1, 1 } }, life = { 0.5, 1 }, speed = { 4, 9 }, spread = 16, rate = 11 }) -- art: fire
					kit.light(h, Color3.fromRGB(255, 150, 80), 34, 1.6) -- art: fire
				end
				table.insert(seen, h)
			end
		elseif m.Name == "Crater" then
			-- (the cracks go on glowing for a while, with whatever fell on them)
			local p = m:FindFirstChildWhichIsA("BasePart")
			if p then
				local h = kit.hold(p.CFrame.Position + V(0, 0.4, 0), "Glow")
				local r = math.max(p.Size.Y, p.Size.Z) * 0.7
				local g = kit.beam(h, V(-r, 0, 0), V(r, 0, 0), { color = L.color, tex = TEX.glow, face = false, w = r * 2, alpha = 0.3, bright = 2 })
				local lamp = kit.light(h, L.color, 40, 3)
				kit.run(function(age)
					local k = math.clamp(age / 9, 0, 1)
					g.Transparency = NumberSequence.new(0.3 + 0.7 * k)
					lamp.Brightness = 3 * (1 - k)
					if k >= 1 then
						h:Destroy()
						return true
					end
					return nil
				end, "crater")
			end
		end
	end

	-- IT IS WHOLE AGAIN: light up its four walls, and there it stands
	function it.on_back(_self: any, d: any)
		local at = env.v3(d.at)
		if kit.far(at) > 800 then
			return
		end
		local L = lord()
		local x, z = d.w / 2 + 0.6, d.d / 2 + 0.6
		local h = kit.hold(at + V(0, 0.3, 0), "Whole")
		local walls = {
			kit.curtain(h, V(-x, 0, -z), V(x, 0, -z), { color = L.glow, bright = 2.6 }), kit.curtain(h, V(x, 0, -z), V(x, 0, z), { color = L.glow, bright = 2.6 }),
			kit.curtain(h, V(x, 0, z), V(-x, 0, z), { color = L.glow, bright = 2.6 }), kit.curtain(h, V(-x, 0, z), V(-x, 0, -z), { color = L.glow, bright = 2.6 }),
		}
		h.Size = V(d.w, 1, d.d)
		kit.emit(h, { tex = TEX.star, color = L.glow, size = { { 0, 0 }, { 0.2, 1.8 }, { 1, 0 } }, life = { 1, 2 }, speed = { d.h * 0.3, d.h * 0.7 }, burst = 26, bright = 3 })
		kit.sound(nil, "cine.shimmer", at, 0.8, 1)
		kit.sound(nil, "ab.heal", at, 0.5, 0.8)
		kit.run(function(age)
			local k = math.clamp(age / 1.1, 0, 1)
			for _, w in walls do
				w.set((d.h + 6) * (1 - (1 - k) ^ 3), k ^ 2.2)
			end
			if age > 2.2 then
				h:Destroy()
				return true
			end
			return nil
		end, "whole")
	end

	function it.step(_self: any, _dt: number)
		local t = os.clock()
		if t < seekAt then
			return
		end
		seekAt = t + 0.4
		if not world or not world.Parent then
			world = nil
			for _, holder in { workspace, workspace:FindFirstChild("HunterCity") or workspace:FindFirstChild("BitLevelingCity") } do
				local f = holder:FindFirstChild("MonarchInvasion")
				world = world or f
			end
			world = world or workspace:FindFirstChild("MonarchInvasion", true)
		end
		if world then
			for _, m in world:GetChildren() do
				dress(m)
			end
		end
	end
	function it.clear(_self: any)
		-- (a tower that was still leaning when it was all called off stands straight again)
		for _, row in leaning do
			if row.first and row.model and row.model.Parent then
				pcall(row.model.PivotTo, row.model, row.first)
			end
		end
		table.clear(leaning)
		table.clear(seen)
		world = nil
	end
	return it
end

return RuinView
