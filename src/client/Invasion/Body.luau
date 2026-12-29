--[[
	THE MONARCH ON YOUR SCREEN (the Monarch Invasion, client): how it falls out of the crack and lands, how it
	moves as it attacks (client/Invasion/Poses), the light it stands in, how it falls or leaves. What its
	attacks throw at the street is client/Invasion/Blows; its body and its walk are the game's own
	(Hunter/MonsterPack, client/MonsterAnim).

	THE FALL is drawn here, smoothly, from the crack as you see it down to the place, whatever the server's own
	copy of it does in between; it lands at the same moment on every screen.
	THE LIGHT: in its first form something glows off it and circles at its feet; in its second it burns, pieces
	of the armor it broke out of turn round it, and light jumps between them.

		it:pose(name | pose | nil, seconds?)     hold a pose (Duel uses it)      it:body() -> Model?
		it:hide(on)                              only its light away (Duel has its own)
]]
local RunService = game:GetService("RunService")
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local rad = math.rad

local Body = {}
local Poses = require(script.Parent:WaitForChild("Poses")) :: any

-- a pose, k of the way from another: joints (as MonsterAnim wants them) and where the whole of it stands
local function mix(a: any, b: any, k: number, tremble: number?): (any, CFrame)
	local out = {}
	local function at(p: any, n: string): (number, number, number)
		local r = p and p[n]
		if r then
			return r[1], r[2], r[3]
		end
		return 0, 0, 0
	end
	local names = {}
	for _, p in { a, b } do
		for n, r in p or {} do
			if type(r) == "table" then
				names[n] = true
			end
		end
	end
	local s = tremble or 0
	for n in names do
		local x0, y0, z0 = at(a, n)
		local x1, y1, z1 = at(b, n)
		local w = if s > 0 then math.sin(os.clock() * 34 + #n * 3) * s else 0
		out[n] = A(rad(x0 + (x1 - x0) * k + w), rad(y0 + (y1 - y0) * k), rad(z0 + (z1 - z0) * k))
	end
	local up = ((a and a.up) or 0) * (1 - k) + ((b and b.up) or 0) * k
	local fwd = ((a and a.fwd) or 0) * (1 - k) + ((b and b.fwd) or 0) * k
	return out, F(0, up, -fwd)
end
Body.mix = mix
local function smooth(k: number): number
	local c = math.clamp(k, 0, 1)
	return c * c * (3 - 2 * c)
end

function Body.new(env: any): any
	local kit, TEX = env.kit, env.kit.TEX
	local it: any = {}
	local model: any = nil
	local stage: any = nil -- what client/MonsterAnim reads: { joints, body, still }
	local act: any = nil -- the attack that is going on
	local held: any = nil -- one pose, held
	local aura: any = nil
	local fall: any = nil
	local frame: any = nil

	local function lord(): any
		local s = env.state()
		return s and s.lordRow or env.lords.LIST[1]
	end
	-- its body: the message has it, unless it stood too far away then; found by its name later on
	local lookAt = 0
	function it.body(_self: any): any
		if model and model.Parent then
			return model
		end
		local s = env.state()
		model = s and s.body
		if model and model.Parent then
			return model
		end
		model = nil
		if s and os.clock() >= lookAt then
			lookAt = os.clock() + 0.5
			for _, m in workspace:GetDescendants() do
				if m:IsA("Model") and m:GetAttribute("Monarch") == s.lord and m:FindFirstChildOfClass("Humanoid") then
					model = m
					break
				end
			end
		end
		return model
	end
	local function rootOf(m: any): any
		return m and (m.PrimaryPart or m:FindFirstChild("HumanoidRootPart"))
	end

	-- ════════════════════════════ ITS JOINTS ════════════════════════════
	local function put(joints: any, body: CFrame, still: number)
		local m = it:body()
		local D = kit.mod("BossDance")
		if not m or not D or not D.stage then
			return
		end
		if not stage or stage.model ~= m then
			stage = { model = m, joints = {}, body = CFrame.identity, still = 0 }
			D.stage(m, stage)
		end
		stage.joints, stage.body, stage.still = joints, body, still
	end
	local function let()
		if stage then
			local D = kit.mod("BossDance")
			local s = stage
			stage = nil
			if D and D.unstage and s.model.Parent then
				pcall(D.unstage, s.model, s)
			end
		end
	end
	function it.pose(_self: any, p: any, seconds: number?)
		local to = if type(p) == "string" then Poses.P[p] else p
		if not to then
			held = nil
			if not act then
				let()
			end
			return
		end
		held = { from = held and held.now or {}, to = to, t = 0, long = seconds or 0.3, now = to }
		act = nil
	end

	function it.on_attack(_self: any, a: any)
		local how = Poses.MOVES[a.key]
		if not how then
			return
		end
		-- (blows that come together are one strike of the body)
		local strikes = {}
		for _, s in a.strikes do
			if not strikes[1] or s - strikes[#strikes] > 0.34 then
				table.insert(strikes, s)
			end
		end
		if how.hold then
			strikes = { a.strikes[#a.strikes] or a.long }
		end
		act = { t0 = a.t0, key = a.key, how = how, strikes = strikes, long = a.long, great = a.great }
		held = nil
	end
	-- one more blow of the attack that is going on
	function it.on_strike(_self: any, when: number, d: any)
		if not act or act.key ~= d.move then
			return
		end
		local s = act.strikes
		if act.how.hold then
			s[1] = math.max(s[1], when)
		elseif when - s[#s] > 0.34 then
			table.insert(s, when)
		end
	end
	local function attack()
		local t = env.now() - act.t0
		local how, s = act.how, act.strikes
		local n = #s
		if t > s[n] + 0.85 then
			act = nil
			let()
			return
		end
		if how.hold then
			-- one long call: up into it, trembling, and let go as the last one lands
			local k = smooth(t / 0.45) * (1 - smooth((t - s[n]) / 0.6))
			local joints, body = mix(nil, how.hold, k, 1.6 * k)
			put(joints, body, 0.75 * k)
			return
		end
		local i = 1
		while i < n and t > s[i] + 0.24 do
			i += 1
		end
		local pair = how[(i - 1) % #how + 1]
		local before = if i > 1 then how[(i - 2) % #how + 1][2] else nil
		local from = if i > 1 then s[i - 1] + 0.24 else 0
		local snap = s[i] - 0.1
		local joints, body
		if t < snap then
			-- (slowly up, and it stands there a moment: that is when you get out)
			local k = smooth((t - from) / math.max(0.15, (snap - from) * 0.72))
			joints, body = mix(before, pair[1], k, if k > 0.97 then 1.2 else 0)
			if how.tall then
				body = F(0, how.tall * smooth((t - from) / math.max(0.2, snap - from)), 0) * body
			end
		elseif t < s[i] + 0.24 then
			local k = math.clamp((t - snap) / 0.1, 0, 1)
			joints, body = mix(pair[1], pair[2], k * k)
			if how.tall then
				body = F(0, how.tall * (1 - k * k), 0) * body
			end
		else
			joints, body = mix(pair[2], nil, smooth((t - s[i] - 0.24) / 0.6))
		end
		put(joints, body, 0.85 * smooth(t / 0.3) * (1 - smooth((t - s[n] - 0.24) / 0.6)))
	end

	-- ════════════════════════════ IT COMES DOWN ════════════════════════════
	function it.on_arrive(_self: any, d: any)
		local L = lord()
		local at = env.v3(d.at)
		local mouth = if env.SkyTear then env.SkyTear:mouth() else at + V(0, d.up, 0)
		fall = { at = at, from = d.from, lands = d.lands, yaw = d.yaw, tall = d.tall or 40, mouth = mouth, L = L, body = d.body, hip = tonumber(d.hip) }
		if d.body then
			model = d.body
		end
		local h = kit.hold(mouth, "Comet")
		fall.h = h
		fall.tails = {
			kit.beam(h, V(0, 12, 0), V(0, 150, 0), { color = L.color, tex = TEX.glow, alpha = { { 0, 0.05 }, { 0.5, 0.5 }, { 1, 1 } }, w0 = 46, w1 = 14, bright = 2.6 }),
			kit.beam(h, V(0, 6, 0), V(0, 110, 0), { color = L.glow, alpha = { { 0, 0.15 }, { 1, 1 } }, w0 = 12, w1 = 0, bright = 4 }),
		}
		if not kit.low() then
			fall.fire = kit.emit(h, { tex = TEX.fire, color = L.glow, color1 = L.color, size = { { 0, 16 }, { 1, 2 } }, alpha = { { 0, 0.3 }, { 1, 1 } }, life = { 0.5, 1 }, speed = { 2, 12 }, spread = 180, rate = 46 })
			fall.fire.Enabled = false
		end
		for _, b in fall.tails do
			b.Enabled = false
		end
		-- its shadow over the place, bigger and darker until it is there
		local m = kit.hold(at + V(0, 0.3, 0), "Shadow")
		fall.mark = m
		fall.shade = kit.beam(m, V(-1, 0, 0), V(1, 0, 0), { color = BLACK, glow = 0, face = false, tex = TEX.glow, w = 1, alpha = 0.3 })
		fall.ring = kit.ring(m, { color = L.color, w = 2, n = 12 })
		kit.sound(nil, "wind.suck", nil, 0.9, 0.6)
		-- (drawn just before each picture, so the server's own copy of its place never shows through)
		if frame then
			frame:Disconnect()
		end
		frame = RunService.RenderStepped:Connect(function()
			local ok, err = pcall(it.falling)
			if not ok then
				warn("[Invasion] the fall: " .. tostring(err))
				if frame then
					frame:Disconnect()
					frame = nil
				end
			end
		end)
	end
	function it.falling()
		if not fall then
			return
		end
		local t = env.now()
		local m = it:body()
		local k = math.clamp((t - fall.from) / math.max(0.1, fall.lands - fall.from), 0, 1)
		local wait = math.clamp(1 - (fall.from - t) / 3.4, 0, 1)
		local r = 10 + 26 * wait + 6 * k
		fall.shade.Attachment0.Position, fall.shade.Attachment1.Position = V(-r, 0, 0), V(r, 0, 0)
		fall.shade.Width0, fall.shade.Width1 = r * 2, r * 2
		fall.shade.Transparency = NumberSequence.new(0.75 - 0.55 * wait)
		fall.ring.set(r * (1.5 - 0.5 * k), 0.5 - 0.4 * k, nil, 1.5 + 2 * k)
		if m and not fall.hip then
			local root = rootOf(m)
			if root then
				-- (how high its middle is over its feet: what the server stood it at, less how high up that was)
				local y = root.CFrame.Position.Y - fall.at.Y
				fall.hip = if y > 150 then y - 210 else y
				if fall.hip < 4 or fall.hip > 60 then
					fall.hip = 19
				end
			end
		end
		if not fall.gone and t >= fall.from then
			fall.gone = true
			for _, b in fall.tails do
				b.Enabled = true
			end
			if fall.fire then
				fall.fire.Enabled = true
			end
			if env.SkyTear then
				env.SkyTear:tearOpen(1.7)
				env.SkyTear:glitch(0.5)
			end
			kit.sound(nil, "cine.meteor", nil, 1, 0.8)
			kit.sound(nil, "cine.roar", nil, 0.7, 0.7)
			kit.fx("flash", fall.mouth, fall.L.glow, 30)
			kit.fx("shake", 0.4)
			it:pose("dive", 0.1)
		end
		local e = k ^ 1.7
		local at = fall.mouth:Lerp(fall.at, e) + V(0, math.sin(k * math.pi) * 26, 0)
		local way = (fall.at - fall.mouth)
		local back = -(way.Unit * 0.86 + V(0, 0.14, 0)).Unit
		fall.h.CFrame = CFrame.fromMatrix(at + V(0, 16, 0), back:Cross(V(0.02, 0, 1)).Unit, back)
		if m and fall.hip then
			local up = if fall.gone then at else fall.mouth + V(0, 60, 0)
			m:PivotTo(F(up + V(0, fall.hip, 0)) * A(0, fall.yaw, 0))
		end
		if k >= 1 then
			local f = fall
			fall = nil
			if frame then
				frame:Disconnect()
				frame = nil
			end
			f.h:Destroy()
			f.mark:Destroy()
			it.lands(f, m)
		end
	end
	-- THE LANDING: white for an instant, then the street comes at you
	function it.lands(f: any, m: any)
		local L, at = f.L, f.at
		if m and f.hip then
			m:PivotTo(F(at + V(0, f.hip, 0)) * A(0, f.yaw, 0))
		end
		it:pose("land", 0.05)
		kit.sound("arrival", "cine.impact", nil, 1, 0.7)
		kit.sound(nil, "boss.quake", nil, 1, 0.7)
		kit.sound(nil, "boss.debris", nil, 0.9, 0.9)
		kit.fx("impactFrame", "white")
		kit.fx("shake", 1.2)
		kit.fx("punch", -10)
		if kit.far(at) < 420 then
			local h = kit.hold(at + V(0, 0.3, 0), "Landing")
			if not kit.own("landing", h) then
				kit.emit(h, { tex = TEX.smoke, color = Color3.fromRGB(150, 146, 140), size = { { 0, 14 }, { 1, 46 } }, alpha = { { 0, 0.35 }, { 0.5, 0.65 }, { 1, 1 } }, life = { 2, 3.6 }, speed = { 40, 90 }, spread = 86, drag = 3, glow = 0, lit = 1, burst = 34 }) -- art: the dust of a street
				kit.emit(h, { tex = TEX.star, color = L.glow, color1 = L.color, size = { { 0, 4 }, { 1, 0 } }, life = { 0.8, 1.6 }, speed = { 60, 130 }, spread = 70, accel = V(0, -90, 0), drag = 1, burst = 40, bright = 3 })
			end
			local walls = {}
			for i = 1, if kit.low() then 1 else 3 do
				walls[i] = kit.ring(h, { color = if i == 2 then L.glow else L.color, wall = 30, n = 14, bright = 2.4 })
			end
			local foot = kit.ring(h, { color = L.glow, w = 5, n = 14, bright = 3 })
			kit.run(function(age)
				for i, w in walls do
					local k = math.clamp((age - (i - 1) * 0.16) / 1.1, 0, 1)
					local e = 1 - (1 - k) ^ 2.4
					w.set(8 + 170 * e, if k <= 0 then 1 else 0.12 + 0.88 * k ^ 1.4, 34 * (1 - 0.8 * k))
				end
				local k = math.clamp(age / 0.8, 0, 1)
				foot.set(6 + 150 * (1 - (1 - k) ^ 2.4), k ^ 1.5, nil, 7 * (1 - k) + 1)
				if age > 4.2 then
					h:Destroy()
					return true
				end
				return nil
			end, "landing")
			-- slabs of the street thrown up, and down again
			for i = 1, if kit.low() then 6 else 18 do
				local a = i * 2.399
				local out = V(math.cos(a), 0, math.sin(a))
				local far, high, s = 16 + 46 * math.random(), 14 + 26 * math.random(), 2 + 4 * math.random()
				local p = kit.slab({ s = s * 1.25, color = Color3.fromRGB(78, 80, 86) }) -- art: broken street
				local spin = A(math.random() * 6, math.random() * 6, 0)
				local long = 1.1 + high / 34
				local lies = false
				kit.run(function(age)
					local k = math.clamp(age / long, 0, 1)
					if not lies then
						local spot = at + out * (8 + far * k)
						-- (as it comes down it falls flat, on whatever side is nearest)
						p.set(F(spot + V(0, high * 4 * k * (1 - k) + s * 0.16, 0)) * spin * A(k * long * 4, k * long * 3, 0))
						if k >= 1 then
							lies = true
							kit.fx("dust", spot, s * 0.4, 3)
						end
					elseif age > long + 1.2 + 0.05 * i then
						p.crumble({ floor = at.Y, push = 0.4 })
						return true
					end
					return nil
				end, "slab")
			end
		end
		-- it stands up, and says who it is
		kit.later(0.75, function()
			it:pose("roar", 0.7)
			kit.sound(nil, "boss.roar", at + V(0, 30, 0), 1, 0.75)
			kit.fx("shakeAt", at, 0.5, 300)
			if env.Hud then
				env.Hud:title(string.upper(L.title), string.upper(L.name), "\u{201C}" .. (game:GetService("Players").LocalPlayer:GetAttribute("KingGreets") or L.says.arrival) .. "\u{201D}", 2.5, L.glow)
			end
		end)
		kit.later(2.9, function()
			it:pose(nil)
		end)
		it.dress(1)
	end

	-- ════════════════════════════ THE LIGHT IT STANDS IN ════════════════════════════
	function it.dress(form: number)
		if aura and aura.form == form then
			return
		end
		it.undress()
		local m = it:body()
		local L = lord()
		aura = { form = form, h = kit.hold(V(0, -500, 0), "Aura"), feet = kit.hold(V(0, -500, 0), "Feet"), bits = {}, zapAt = 0 }
		local low = kit.low()
		local two = form >= 2
		aura.h.Size = V(16, 26, 12)
		if not kit.own(if two then "aura2" else "aura1", aura.h) then
			-- light that comes off it and goes up
			kit.emit(aura.h, { name = "Embers", tex = TEX.glow, color = L.glow, color1 = L.color, size = { { 0, if two then 1.9 else 1.1 }, { 1, 0 } }, alpha = { { 0, 0.4 }, { 0.6, 0.55 }, { 1, 1 } }, life = { 1.4, 2.8 }, speed = { 5, 13 }, spread = 24, rate = if two then 34 else 14, bright = 2.2, accel = V(0, 5, 0) })
			if two and not low then
				kit.emit(aura.h, { name = "Fire", tex = TEX.fire, color = L.color, color1 = L.deep, size = { { 0, 7 }, { 0.4, 10 }, { 1, 2 } }, alpha = { { 0, 1 }, { 0.2, 0.78 }, { 1, 1 } }, life = { 0.7, 1.3 }, speed = { 9, 18 }, spread = 18, rate = 26, z = -5 })
			end
		end
		if not low then
			kit.emit(aura.feet, { name = "Mist", tex = TEX.smoke, color = L.deep:Lerp(L.color, 0.3), color1 = L.deep, size = { { 0, 8 }, { 1, 20 } }, alpha = { { 0, 1 }, { 0.3, 0.76 }, { 1, 1 } }, life = { 1.8, 3 }, speed = { 5, 12 }, spread = 88, drag = 1.5, rate = if two then 9 else 5, glow = 0.3 })
		end
		aura.ring = kit.arc(aura.feet, { color = L.color, angle = 150, w = 1.4, up = 0.3 })
		aura.ring2 = kit.arc(aura.feet, { color = L.glow, angle = 80, w = 0.8, up = 0.35 })
		aura.lamp = kit.light(aura.h, L.color, 60, if two then 3.4 else 1.8)
		-- the pieces of its armor that go on turning round it, once it has broken out
		if two then
			for i = 1, if low then 3 else 8 do
				local s = 2.4 + 3 * kit.noise(i, 3)
				aura.bits[i] = { part = kit.piece({ name = "Shell", size = V(s * 0.7, s * 1.5, 0.5), cf = F(0, -500, 0), color = L.deep:Lerp(L.color, if i % 2 == 0 then 0.75 else 0.25), material = if L.id == "isaura" then Enum.Material.Glass else Enum.Material.Metal, corner = i % 3 == 0 }), a = i / 8 * math.pi * 2, r = 13 + 5 * kit.noise(i, 4), y = -7 + 22 * kit.noise(i, 5), turn = 6 * kit.noise(i, 6) }
			end
		end
		_ = m
	end
	function it.undress()
		if aura then
			aura.h:Destroy()
			aura.feet:Destroy()
			for _, b in aura.bits do
				b.part:Destroy()
			end
			aura = nil
		end
	end
	function it.hide(_self: any, on: boolean)
		it.dark = on
	end

	-- ════════════════════════════ OUT OF BREATH; THE END ════════════════════════════
	function it.on_tired(_self: any, seconds: number)
		it:pose("tired", 0.4)
		local m = it:body()
		local root = rootOf(m)
		if root then
			kit.fx("bossOpen", root.CFrame.Position - V(0, 10, 0), seconds, m)
			kit.sound(nil, "giant.voice", root.CFrame.Position, 0.8, 0.8)
		end
		kit.later(math.max(0.5, seconds - 0.4), function()
			if held and held.to == Poses.P.tired then
				it:pose(nil)
			end
		end)
	end

	function it.on_fall(_self: any, d: any)
		local L = lord()
		local at = env.v3(d.at)
		if d.body then
			model = d.body
		end
		act = nil
		if d.won then
			it.falls(at, L, d)
		else
			it.leaves(at, L, d)
		end
	end
	-- BEATEN: light breaks out of it, it goes down on its knees, and it is only light
	function it.falls(at: Vector3, L: any, d: any)
		local m = it:body()
		local tall = d.tall or 40
		local chest = at + V(0, tall * 0.52, 0)
		it:pose("struck", 0.12)
		kit.sound("fall", "cine.whomp", nil, 1, 0.7)
		kit.sound(nil, "boss.roar", chest, 1, 0.6)
		kit.fx("impactFrame", "white")
		kit.fx("shake", 0.9)
		kit.fx("slowmo", 0.5, 0.35)
		if kit.far(at) > 460 then
			return
		end
		local h = kit.hold(chest, "Breaking")
		local rays = {}
		for i = 1, if kit.low() then 5 else 13 do
			local a, b = i * 2.399, (kit.noise(i, 8) - 0.35) * 2.2
			local dir = V(math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b))
			rays[i] = { dir = dir, at = 0.25 + i * 0.17, beam = kit.beam(h, Vector3.zero, dir, { color = L.glow, color1 = L.color, tex = TEX.glow, alpha = { { 0, 0 }, { 1, 1 } }, w0 = 0, w1 = 0, bright = 4 }) }
		end
		local lamp = kit.light(h, L.glow, 60, 0)
		kit.run(function(age)
			for _, r in rays do
				local k = smooth((age - r.at) / 0.35)
				local out = 1 - smooth((age - 3.9) / 0.3)
				r.beam.Attachment1.Position = r.dir * (6 + 60 * k)
				r.beam.Width0, r.beam.Width1 = 3.2 * k * out, 13 * k * out
			end
			lamp.Brightness = math.min(8, age * 2)
			if age > 4.3 then
				h:Destroy()
				return true
			end
			return nil
		end, "breaking")
		kit.later(1.7, function()
			it:pose("kneel", 0.7)
			kit.sound(nil, "giant.step", at, 1, 0.7)
			kit.later(0.6, function()
				kit.fx("shakeAt", at, 0.7, 260)
				kit.fx("dust", at, 3.4, 12)
				kit.sound(nil, "boss.crash", at, 0.9, 0.8)
			end)
		end)
		kit.later(3.9, function()
			-- and it is gone: its light goes home, up, and the sky with it
			it.undress()
			kit.fx("impactFrame", "white")
			kit.fx("screenFlash", L.glow, 0.7, 0.8)
			kit.fx("shake", 1)
			kit.sound(nil, "cine.whiteout", nil, 1, 1)
			kit.sound(nil, "holy.choir", nil, 0.8, 1)
			local g = kit.hold(at + V(0, 0.4, 0), "Healing")
			local col = kit.beam(g, V(0, 0, 0), V(0, 330, 0), { color = L.glow, tex = TEX.glow, alpha = { { 0, 0.05 }, { 1, 0.6 } }, w0 = 34, w1 = 60, bright = 3 })
			local wall = kit.ring(g, { color = L.glow, wall = 40, n = 14, bright = 2.6 })
			local foot = kit.ring(g, { color = WHITE, w = 5, n = 14, bright = 3 })
			local up = kit.hold(at + V(0, tall * 0.4, 0), "Motes")
			up.Size = V(20, tall * 0.7, 20)
			kit.emit(up, { tex = TEX.star, color = L.glow, color1 = L.color, size = { { 0, 0 }, { 0.2, 3 }, { 1, 0 } }, alpha = { { 0, 0.1 }, { 1, 0.6 } }, life = { 2.4, 5 }, speed = { 10, 34 }, spread = 40, accel = V(0, 14, 0), burst = 90, bright = 3 })
			for _, p in m and m.Parent and m:GetDescendants() or {} do
				pcall(function()
					if p:IsA("BasePart") then
						p.LocalTransparencyModifier = 1
					end
				end)
			end
			it.faded = m
			kit.run(function(age)
				local k = math.clamp(age / 2.6, 0, 1)
				local e = 1 - (1 - k) ^ 2.2
				wall.set(8 + 330 * e, 0.15 + 0.85 * k ^ 1.3, 46 * (1 - 0.6 * k))
				foot.set(8 + 320 * e, k, nil, 6)
				col.Width0, col.Width1 = 34 * (1 - k), 60 * (1 - k)
				if age > 5.2 then
					g:Destroy()
					up:Destroy()
					return true
				end
				return nil
			end, "healing")
		end)
	end
	-- IT LEAVES: it has won. Slowly, back up into the crack
	function it.leaves(at: Vector3, L: any, d: any)
		it:pose("roar", 0.4)
		kit.sound(nil, "boss.roar", at + V(0, 30, 0), 1, 0.7)
		local m = it:body()
		local root = rootOf(m)
		if not root then
			return
		end
		local from = root.CFrame
		local h = kit.hold(at + V(0, 0.4, 0), "Leaving")
		local col = kit.beam(h, V(0, 0, 0), V(0, 260, 0), { color = L.color, tex = TEX.glow, alpha = { { 0, 0.2 }, { 1, 0.75 } }, w0 = 0, w1 = 0, bright = 2.4 })
		kit.emit(h, { tex = TEX.star, color = L.glow, color1 = L.color, size = { { 0, 2.4 }, { 1, 0 } }, life = { 1.4, 2.6 }, speed = { 30, 70 }, spread = 16, rate = 30, bright = 2.6 })
		kit.later(1.4, function()
			it:pose("leave", 0.6)
			kit.sound(nil, "wind.suck", at, 1, 0.6)
		end)
		local mouth = if env.SkyTear then env.SkyTear:mouth() else at + V(0, 220, 0)
		kit.run(function(age)
			local k = smooth(age / 1.2)
			col.Width0, col.Width1 = 40 * k, 60 * k
			local r = math.clamp((age - 1.6) / 4.2, 0, 1) ^ 2
			if m.Parent and r > 0 then
				m:PivotTo(F(from.Position:Lerp(mouth, r)) * from.Rotation * A(0, r * 2, 0))
			end
			if age > 6 then
				it.undress()
				h:Destroy()
				if m.Parent then
					m:PivotTo(F(0, -900, 0))
				end
				return true
			end
			return nil
		end, "leaving")
		_ = d
	end

	-- ════════════════════════════ EVERY FRAME ════════════════════════════
	function it.state(_self: any, d: any, was: any, late: any)
		if d.body then
			model = d.body
		end
		if d.name == "stage1" then
			it.dress(1)
		elseif d.name == "stage2" then
			it.dress(2)
		elseif d.name == "scene" then
			act, held = nil, nil
			let()
		elseif d.name == "warning" or d.name == "waves" or d.name == "hush" then
			it.undress()
		end
		_ = was
		_ = late
	end
	-- WHAT IS RIGHT BEFORE THE LENS IS SEEN THROUGH: his cloak as you stand between his feet, a leg, a blade of
	-- the red grass. (A scene has a lens of its own, and is left alone)
	local LENS, THIN = 6, 0.78
	local through: { [any]: boolean } = {}
	local lensAt = 0
	local function clearLens(all: boolean?)
		for p in through do
			through[p] = nil
			pcall(function()
				if p.LocalTransparencyModifier == THIN then
					p.LocalTransparencyModifier = 0
				end
			end)
		end
		kit.lens(if all then nil else kit.eye(), LENS, THIN)
	end
	local function lens()
		local t = os.clock()
		if t < lensAt then
			return
		end
		lensAt = t + 0.1
		local s = env.state()
		if s and s.name == "scene" then
			clearLens(true)
			return
		end
		clearLens()
		local m = it:body()
		local root = rootOf(m)
		local eye = kit.eye()
		if not root or (root.CFrame.Position - eye).Magnitude > 60 then
			return
		end
		pcall(function()
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 1 and p.LocalTransparencyModifier < 0.5 then
					local q, half = p.CFrame:PointToObjectSpace(eye), p.Size / 2
					local off = V(math.max(0, math.abs(q.X) - half.X), math.max(0, math.abs(q.Y) - half.Y), math.max(0, math.abs(q.Z) - half.Z))
					if off.Magnitude < LENS then
						p.LocalTransparencyModifier = THIN
						through[p] = true
					end
				end
			end
		end)
	end

	function it.step(_self: any, dt: number)
		lens()
		if held then
			held.t += dt
			local k = smooth(held.t / math.max(0.01, held.long))
			local joints, body = mix(held.from, held.to, k, if k > 0.98 then 0.7 else 0)
			put(joints, body, 0.9 * k)
		elseif act then
			attack()
		end
		if aura then
			local m = it:body()
			local root = rootOf(m)
			local on = root ~= nil and not it.dark and not fall
			local t = os.clock()
			if on then
				local cf = root.CFrame
				local D = stage and stage.body or CFrame.identity
				local at = cf.Position
				local tall = root.Size.Y
				aura.h.CFrame = F(at + V(0, tall * 0.4 + D.Position.Y, 0)) * cf.Rotation
				local s = env.state()
				local floor = s and s.floor or at.Y - 19
				aura.feet.CFrame = F(at.X, floor + 0.2, at.Z) * A(0, t * 0.7, 0)
				local beat = 0.5 + 0.5 * math.sin(t * 2.4)
				aura.ring.set(15 + beat, 0.35)
				aura.ring2.set(11.5, 0.45)
				for _, b in aura.bits do
					local a = b.a + t * 0.9
					b.part.CFrame = F(at + V(math.cos(a) * b.r, b.y + math.sin(t * 1.3 + b.turn) * 1.6, math.sin(a) * b.r)) * A(t * 0.8 + b.turn, a, b.turn)
				end
				if aura.form >= 2 and t > aura.zapAt and env.SkyTear and not kit.low() then
					aura.zapAt = t + 0.5 + math.random() * 1.6
					local b = aura.bits[math.random(1, #aura.bits)]
					if b then
						env.SkyTear.zap(at + V(0, 6, 0), b.part.CFrame.Position, lord().glow, 0.7, 0.2)
					end
				end
			end
			if aura.on ~= on then
				aura.on = on
				for _, x in { aura.h, aura.feet } do
					for _, e in x:GetChildren() do
						if e:IsA("ParticleEmitter") or e:IsA("Beam") or e:IsA("Light") then
							e.Enabled = on
						end
					end
				end
				if not on then
					for _, b in aura.bits do
						b.part.CFrame = F(0, -500, 0)
					end
				end
			end
		end
	end
	function it.clear(_self: any)
		if frame then
			frame:Disconnect()
			frame = nil
		end
		let()
		clearLens(true)
		it.undress()
		fall, act, held, model = nil, nil, nil, nil
	end
	return it
end

return Body
