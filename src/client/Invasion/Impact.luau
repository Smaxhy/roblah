--[[
	WHAT YOUR BLOW ON A MONARCH FEELS LIKE (the Monarch Invasion, client). The game draws every blow already
	(client/HitFeel); on something forty studs tall that is not enough. The server says how much each of your
	blows took, and by that, measured against your own ordinary blow (so it feels right alone and in a crowd
	of sixteen), the world stops for a few hundredths of a second, the view jolts, sparks and splinters of its
	armor fly off where you struck it, and a heavy one cracks it: light shows through, and it reels.
	Numbers: Hunter/Invasion/Config.feel. Your own: Hooks.sounds.hit, bigHit, Hooks.particles.impact, Hooks.on.hit.

		blow = { n, share }          your blow landed on it
		thrown = { from, power }     it threw YOU
]]
local V, F = Vector3.new, CFrame.new
local WHITE = Color3.new(1, 1, 1)

local Impact = {}

function Impact.new(env: any): any
	local kit, TEX, feel = env.kit, env.kit.TEX, env.cfg.feel
	local it: any = {}
	local usual: number? = nil -- your ordinary blow
	local mineAt, lastHp = 0, nil
	local broke = false

	local function lord(): any
		local s = env.state()
		return s and s.lordRow or env.lords.LIST[1]
	end
	-- where on it: what of it is in front of you, as high as you reach (from far away: its chest)
	local function spot(reach: number?): (Vector3?, Vector3, any)
		local body = env.Body and env.Body:body()
		local root = body and (body.PrimaryPart or body:FindFirstChild("HumanoidRootPart"))
		local me = kit.me()
		if not root then
			return nil, V(0, 0, -1), nil
		end
		local at = root.CFrame.Position
		local from = if me then me.CFrame.Position else kit.eye()
		local d = V(from.X - at.X, 0, from.Z - at.Z)
		local far = d.Magnitude
		local out = if far > 0.5 then d.Unit else V(0, 0, 1)
		local side = V(-out.Z, 0, out.X)
		local high = if far > 30 then at.Y + 4 + math.random() * 9 else math.min(at.Y + 2, from.Y + 1.5 + math.random() * 6)
		return V(at.X, high, at.Z) + out * (reach or 4.6) + side * (math.random() - 0.5) * 5, out, body
	end

	-- sparks as long as you are, splinters of what it wears, a ring across the blow
	local function sparks(at: Vector3, out: Vector3, k: number, L: any)
		local h = kit.hold(CFrame.lookAt(at, at + out), "Struck")
		if not kit.own("impact", h) then
			kit.emit(h, { tex = TEX.star, color = WHITE, color1 = L.glow, size = { { 0, 3 + 7 * k }, { 1, 0 } }, alpha = 0, life = { 0.09, 0.16 }, burst = 1, bright = 4 })
			kit.emit(h, { tex = TEX.glow, color = L.glow, color1 = L.color, size = { { 0, 3 + 9 * k }, { 1, 1 } }, alpha = { { 0, 0.25 }, { 1, 1 } }, life = { 0.16, 0.26 }, burst = 1, bright = 2.4 })
			kit.emit(h, { tex = TEX.star, color = L.glow, color1 = L.color, size = { { 0, 0.7 + 0.8 * k }, { 1, 0 } }, alpha = 0, life = { 0.3, 0.7 }, speed = { 20 + 20 * k, 46 + 50 * k }, spread = 62, dir = Enum.NormalId.Front, accel = V(0, -90, 0), burst = 6 + 16 * k, along = true, squash = -0.6, bright = 3 })
		end
		local side = V(-out.Z, 0, out.X)
		local lines = {}
		for i = 1, math.floor(3 + 5 * k) do
			local a = math.random() * math.pi * 2
			local dir = (side * math.cos(a) + V(0, 1, 0) * math.sin(a) + out * (0.4 + 0.5 * math.random())).Unit
			lines[i] = { dir = CFrame.lookAt(at, at + out):VectorToObjectSpace(dir), long = (5 + 9 * math.random()) * (0.5 + k), beam = kit.beam(h, Vector3.zero, Vector3.zero, { color = WHITE, color1 = L.color, w0 = 0.2 + 0.5 * k, w1 = 0, bright = 4 }) }
		end
		kit.run(function(age)
			local t = math.clamp(age / 0.2, 0, 1)
			for _, l in lines do
				l.beam.Attachment0.Position = l.dir * l.long * (0.15 + 0.85 * t)
				l.beam.Attachment1.Position = l.dir * l.long * math.min(1, 0.4 + 1.2 * t)
				l.beam.Transparency = NumberSequence.new(t * t)
			end
			if age > 0.9 then
				h:Destroy()
				return true
			end
			return nil
		end, "sparks")
		kit.fx("chips", at, 2 + 5 * k, L.deep:Lerp(L.color, 0.3), { dir = out, size = 0.4 + 0.5 * k, long = 2, material = Enum.Material.Metal })
		kit.fx("light", at, L.glow, 5 + 5 * k, 10, 20 + 22 * k, 0.14 + 0.1 * k)
	end
	-- a heavy one: it cracks, and light shows through
	local function crack(at: Vector3, out: Vector3, L: any, body: any)
		kit.fx("shockRing", at + out * 0.6, L.glow, 13, { dur = 0.3, width = 1.2, normal = out })
		kit.fx("impactFrame", "black")
		if env.SkyTear then
			local side = V(-out.Z, 0, out.X)
			for i = 1, if kit.low() then 2 else 4 do
				local a = i * 1.7 + math.random()
				env.SkyTear.zap(at + out * 0.4, at + (side * math.cos(a) + V(0, math.sin(a), 0)) * (6 + 5 * math.random()) + out * 0.3, L.glow, 0.8, 0.45)
			end
		end
		kit.sound("bigHit", "boss.metal", at, 0.9, 1)
		_ = body
	end

	function it.on_blow(_self: any, b: any)
		local n = tonumber(b.n) or 0
		if n <= 0 then
			return
		end
		local share = tonumber(b.share) or 0
		-- how heavy it was for you: your ordinary blow is about a third, three of them at once is all of it
		local before = usual or n
		usual = before + (n - before) * 0.16
		local k = math.clamp(0.12 + 0.26 * n / math.max(1, before), 0.2, 1)
		if share >= feel.big then
			k = 1
		end
		mineAt = os.clock()
		local at, out, body = spot()
		kit.fx("hitstop", feel.stop[1] + (feel.stop[2] - feel.stop[1]) * k, body)
		kit.fx("shake", (feel.shake[1] + (feel.shake[2] - feel.shake[1]) * k ^ 1.4) * 0.6)
		kit.fx("nudge", -out, 0.35 + 1.1 * k)
		if k > 0.62 then
			kit.fx("punch", 1 + 3.4 * k)
		end
		if at then
			local L = lord()
			sparks(at, out, k, L)
			if k >= 0.8 then
				crack(at, out, L, body)
			else
				kit.sound("hit", nil, at, 0.7, 1)
			end
			local MA = kit.mod("MonsterAnim")
			if MA and MA.struck and body then
				pcall(MA.struck, body, -out, 0.5 + 1.7 * k, nil, { quiet = true, last = k >= 0.8, bend = k > 0.45 })
			end
		end
		local own = env.hooks.on and env.hooks.on.hit
		if type(own) == "function" and not broke then
			local ok, err = pcall(own, at, share, true)
			if not ok then
				broke = true
				warn("[Invasion] your function on.hit in Hooks.luau broke: " .. tostring(err))
			end
		end
	end

	-- everybody else's blows: small lights on it, so you see a crowd at work
	function it.on_hp(_self: any, hp: number)
		local was = lastHp
		lastHp = hp
		if was and hp < was and os.clock() - mineAt > 0.3 and not kit.low() then
			local at = spot(5)
			if at and kit.far(at) < 260 then
				local a = math.random() * math.pi * 2
				kit.fx("flash", at + V(math.cos(a) * 3, math.random() * 8, math.sin(a) * 3), lord().glow, 1.4)
			end
		end
	end

	-- IT THREW YOU: off your feet, away from where it struck
	function it.on_thrown(_self: any, t: any)
		local root = kit.me()
		if not root then
			return
		end
		local from = env.v3(t.from)
		local d = V(root.CFrame.Position.X - from.X, 0, root.CFrame.Position.Z - from.Z)
		local out = if d.Magnitude > 0.5 then d.Unit else V(0, 0, 1)
		local power = math.clamp(tonumber(t.power) or 40, 10, 90)
		pcall(function()
			root.AssemblyLinearVelocity = out * power + V(0, 16 + power * 0.32, 0)
		end)
		kit.fx("shake", 0.25 + power / 110)
		kit.fx("punch", -(2 + power / 14))
		kit.fx("dust", root.CFrame.Position - V(0, 2.6, 0), 1.6, 6)
	end
	function it.state(_self: any, d: any)
		if d.name ~= "stage1" and d.name ~= "stage2" then
			lastHp = nil
		end
	end
	function it.clear() end
	_ = F
	return it
end

return Impact
