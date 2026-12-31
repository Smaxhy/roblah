--[[
	THE LAST TWO FILMS OF THE SHATTERED SKY (BitLeveling, client; beside SkyFilm, which plays them), both on the Loadcourt:

		order    THE ORDER STILL STANDS (13 s): dust runs uphill and twelve bolts roll to the middle; from high up, the bed of
		         an old river shows in the dark stone; over your shoulder something as high as a house lifts its head; on the
		         dial behind it the needle jumps at a shadow; and past two empty holes in the floor, you
		breath   THE UNSPENT BREATH (12 s): the latch in its chest; both pins turn to the same side for the first time; its
		         fists open and its sails come down; the white air over the islands stands still; an empty sheet and a pencil
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local End: any = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local sin, cos, pi = math.sin, math.cos, math.pi
local rgb = Color3.fromRGB
local NOON, GOLD, RED, RIVER, DUST, PAPER, WHITE = rgb(255, 226, 150), rgb(241, 182, 75), rgb(220, 58, 76), rgb(120, 206, 255), rgb(214, 190, 176), rgb(252, 246, 230), rgb(255, 255, 255) -- art: noon light, brass, a needle, old water, dust, paper

function End.install(Film: any, tool: any)
	local client, clamp01, smooth = tool.client, tool.clamp01, tool.smooth
	local function shared(name: string): any
		return require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild(name)) :: any
	end
	local GONE = F(0, -900, 0)
	-- the court, whoever stands on it, and which way they look at it
	local function set(P: any, S: any, d: any, api: any): any
		local X = client("SaltwindFilm")
		local K = X and X.tools.stage(P, S, api, NOON)
		local body = d.body
		local root = body and body.PrimaryPart
		if not (K and S.char and S.root and root) then
			return nil
		end
		local Land, Rules = shared("SkyLand"), shared("SkyRules")
		local I = Land.BY.I60
		local q: any = { K = K, body = body, D = Rules.GUARDS.loadbearer }
		q.mid = Land.world(I.x, I.y, I.z)
		q.it = V(root.Position.X, q.mid.Y, root.Position.Z)
		q.here = S.me
		local ahead = (q.it - q.here) * V(1, 0, 1)
		q.ahead = if ahead.Magnitude > 1 then ahead.Unit else V(0, 0, -1)
		q.right = q.ahead:Cross(UP).Unit
		q.tall = 62
		pcall(function()
			local _, size = body:GetBoundingBox()
			q.tall = math.clamp(size.Y, 40, 74)
		end)
		K.look(q.it, q.mid.Y)
		P.cleanup = P.cleanup or {}
		return q
	end
	local function part(q: any, name: string, high: number): Vector3
		local p = q.body:FindFirstChild(name, true)
		return if p and p:IsA("BasePart") then p.Position else q.it + UP * q.tall * high
	end

	Film.ORDER = 13
	function Film.order(P: any, S: any, d: any, api: any): boolean
		local q = set(P, S, d, api)
		if not q then
			return false
		end
		local K, body, it, mid, here, ahead, right, tall = q.K, q.body, q.it, q.mid, q.here, q.ahead, q.right, q.tall
		local C1, C2, C3, C4 = 2.5, 5.3, 8.4, 10.4
		local function rise(k: number)
			pcall(function()
				body:SetAttribute("SkyRise", k)
			end)
		end
		rise(0)
		table.insert(P.cleanup, function()
			pcall(function()
				body:SetAttribute("SkyRise", nil)
			end)
		end)
		K.every(function(t: number)
			rise(if t < C2 + 0.5 then 0 elseif t < C3 then smooth(clamp01((t - C2 - 0.5) / 2.3)) else 1)
		end)

		-- 1. along the floor: dust runs uphill, and twelve bolts roll to the middle, click, click
		local line = right -- (a gold line of the court, to one side of you)
		local over = line:Cross(UP).Unit
		local bolts, dust = {}, {}
		for i = 1, 12 do
			bolts[i] = { a = K.egg(V(1.5, 0.8, 1.5), GONE, GOLD), b = K.egg(V(0.6, 1.5, 0.6), GONE, GOLD), at = (((i * 0.618) % 1) - 0.5) * 9, from = 44 + i * 3.4 }
		end
		for i = 1, K.many(18, 8) do
			local s = 0.35 + 0.5 * ((i * 0.37) % 1)
			dust[i] = K.egg(V(s * 2.4, s * 0.6, s), GONE, DUST, nil, 0.25)
		end
		K.every(function(t: number)
			for i, b in bolts do
				local far = math.max(26 + i * 0.6, b.from - 19 * math.max(0, t - 0.14 * i) ^ 1.15)
				local at = mid + line * far + over * b.at * (far / 60) + UP * 0.7
				local cf = if t < C1 then CFrame.fromMatrix(at, line, UP, line:Cross(UP)) * A(0, 0, -far * 1.3) else GONE
				b.a.CFrame, b.b.CFrame = cf, cf
			end
			for i, p in dust do
				local k = (t * 0.6 + i * 0.29) % 1
				p.CFrame = if t < C1 then CFrame.fromMatrix(mid + line * (74 - 52 * k) + over * ((((i * 0.77) % 1) - 0.5) * 16) + UP * (0.4 + 2.4 * k * k), line, UP, line:Cross(UP)) else GONE
			end
		end)
		P:shot(C1, function(k: number)
			local u = smooth(k)
			return mid + line * (66 - 15 * u) + over * (4 - 2 * u) + UP * (1.6 + 1.2 * u), mid + UP * (7 + 6 * u)
		end, { ease = "linear", fov = { 60, 52 }, collide = false })
		for i = 1, 12 do
			P:at(0.2 + i * 0.16, function()
				api.sound("metal.clang", mid, { volume = 0.22, pitch = 1.7 + i * 0.05 })
			end)
		end

		-- 2. from high up: the bed of an old river comes up in the dark stone, round what sleeps in the middle
		local bed = {}
		for i = 1, K.many(26, 16) do
			local k = (i - 0.5) / K.many(26, 16)
			local x = (k - 0.5) * 250
			local at = mid + right * x + ahead * (34 * sin(k * 7.4) + 22)
			local n = 34 * 7.4 / 250 * cos(k * 7.4)
			local dir = (right + ahead * n).Unit
			bed[i] = { p = K.egg(V(17, 0.5, 9 + 5 * sin(k * 19) ^ 2), GONE, RIVER, Enum.Material.Neon, 1), cf = CFrame.fromMatrix(at + UP * 0.9, dir, UP, dir:Cross(UP)), k = k }
		end
		K.every(function(t: number)
			for _, b in bed do
				local on = clamp01((t - C1 - 0.3 - b.k * 1.5) / 0.5)
				b.p.CFrame = if t >= C1 and t < C2 and on > 0 then b.cf else GONE
				b.p.Transparency = 1 - 0.62 * on
			end
		end)
		P:shot(C2 - C1, function(k: number)
			local u = smooth(k)
			return mid - ahead * (52 - 24 * u) + UP * (172 - 26 * u), mid + ahead * 6
		end, { ease = "linear", fov = { 56, 54 }, roll = { -5, 5 }, collide = false })
		P:at(C1 + 0.1, function()
			api.sound("water.flow", mid, { volume = 0.9, pitch = 0.7 })
			api.sound("earth.rumble", mid, { volume = 1.2, pitch = 0.6 })
		end)

		-- 3. over your shoulder: it lifts its head, and there is more and more of it
		P:shot(C3 - C2, function(k: number)
			local u = smooth(k)
			local eye = here - ahead * (13 + 3 * u) + right * (4.6 - 1 * u) + UP * (3.4 + 1.4 * u)
			return eye, it + UP * tall * (0.3 + 0.36 * u)
		end, { ease = "linear", fov = { 58, 68 }, collide = false })
		P:at(C2 + 0.45, function()
			api.sound("golem.grind", it, { volume = 1.5, pitch = 0.5 })
			api.sound("earth.quake", it, { volume = 1.2, pitch = 0.7 })
			api.call("CombatFx", "shake", 0.5)
		end)
		P:at(C2 + 1.5, function()
			api.sound("wind.big", it, { volume = 1.3, pitch = 0.6 })
			api.card(P.words)
		end)
		P:at(C2 + 2.6, function()
			api.sound("golem.smash", it, { volume = 1.5, pitch = 0.5 })
			api.call("CombatFx", "shake", 0.9)
		end)

		-- 4. behind its head: a dial as big as a room. A shadow goes over it, and the needle jumps
		local needle, knob = K.egg(V(0.7, 10.5, 0.5), GONE, RED), K.egg(V(2.2, 2.2, 1.4), GONE, GOLD)
		K.every(function(t: number)
			if t < C3 or t >= C4 then
				needle.CFrame, knob.CFrame = GONE, GONE
				return
			end
			local u = t - C3
			local crown = part(q, "Crown", 0.86)
			local back = (crown - part(q, "Head", 0.82)) * V(1, 0, 1)
			back = if back.Magnitude > 0.4 then back.Unit else ahead
			local jump = clamp01((u - 0.75) / 0.16)
			local turn = -0.9 + 1.7 * jump + 0.12 * sin(u * 31) * (if u > 0.9 then math.exp(-(u - 0.9) * 3) else 0.15)
			local face_ = CFrame.fromMatrix(crown + back * 1.6, back:Cross(UP), UP, back:Cross(UP):Cross(UP))
			knob.CFrame = face_
			needle.CFrame = face_ * A(0, 0, turn) * F(0, 4.6, 0)
		end)
		P:shot(C4 - C3, function(k: number)
			local u = smooth(k)
			local crown = part(q, "Crown", 0.86)
			local back = (crown - part(q, "Head", 0.82)) * V(1, 0, 1)
			back = if back.Magnitude > 0.4 then back.Unit else ahead
			return crown + back * (31 - 5 * u) + back:Cross(UP) * (7 - 9 * u) + UP * (3 - 3 * u), crown + UP * 1
		end, { ease = "linear", fov = { 50, 44 }, collide = false })
		P:at(C3 + 0.75, function()
			api.sound("bell.ring", it + UP * tall, { volume = 1.1, pitch = 0.45 })
			api.sound("metal.clang", it + UP * tall, { volume = 1, pitch = 0.8 })
		end)

		-- 5. over the two empty holes, back to you: and it waits
		local pins = {}
		pcall(function()
			local World, Look = client("SkyWorld"), shared("SkyLook")
			for i, shape in { Look.drypin(), Look.windpin() } do
				local p = World.solid(shape)
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.CFrame = GONE
				p.Parent = S.folder
				pins[i] = p
			end
		end)
		K.every(function(t: number)
			for i, p in pins do
				local s = if i == 1 then -1 else 1
				local shake = 0.05 * sin(t * 37 + i)
				p.CFrame = if t >= C4 then CFrame.fromMatrix(here + ahead * 3 + right * (s * 1.3 + shake) + UP * (3.6 + 0.2 * sin(t * 2.6 + i)), right, UP, right:Cross(UP)) * A(0, t * 1.4, -pi / 2) else GONE
			end
		end)
		P:shot(Film.ORDER - C4, function(k: number)
			local u = smooth(k)
			local eye = here:Lerp(it, 0.42 * (1 - u)) - ahead * (14 * u) + right * (9 - 5.4 * u) + UP * (2.6 + 4.4 * u)
			return eye, (here + UP * 3):Lerp(it + UP * tall * 0.52, clamp01((u - 0.35) / 0.55))
		end, { ease = "linear", fov = { 54, 68 }, collide = false })
		P:at(C4 + 0.7, function()
			api.sound("metal.clang", here, { volume = 0.7, pitch = 2 })
		end)
		P:at(C4 + 1.7, function()
			api.sound("golem.roar", it, { volume = 1.4, pitch = 0.6 })
			api.call("CombatFx", "shake", 0.6)
		end)
		P.handBack = { face = it }
		P.grade = function(t: number)
			local k = clamp01(t / 0.5) * (1 - clamp01((t - C4 - 1.6) / 0.9))
			return { sat = 0.06 * k, con = 0.14 * k, tint = WHITE:Lerp(rgb(255, 236, 206), k) } -- art: noon
		end
		return true
	end

	Film.BREATH = 12
	function Film.breath(P: any, S: any, d: any, api: any): boolean
		local q = set(P, S, d, api)
		if not q then
			return false
		end
		local K, body, it, mid, here, ahead, right, tall = q.K, q.body, q.it, q.mid, q.here, q.ahead, q.right, q.tall
		local C1, C2, C3, C4 = 1.7, 4, 7.2, 10
		local function rest(on: boolean?)
			pcall(function()
				body:SetAttribute("SkyRest", on)
			end)
		end
		rest(nil)
		table.insert(P.cleanup, function()
			rest(true)
		end)
		local front = -ahead -- (it looks at you)

		-- 1. right under its chest: one dry knock, and light
		local spark = {}
		for i = 1, 9 do
			spark[i] = K.egg(V(0.5, 0.5, 2.6), GONE, NOON, Enum.Material.Neon)
		end
		K.every(function(t: number)
			local u = t - 0.7
			local at = part(q, "Core", 0.62) + front * 5
			for i, p in spark do
				if u > 0 and u < 0.8 and t < C1 then
					local a = i / 9 * pi * 2
					local out = (right * cos(a) + UP * sin(a) + front * 0.5).Unit
					p.CFrame = CFrame.lookAt(at + out * (3 + 34 * u), at + out * 60)
					p.Transparency = clamp01(u / 0.8)
				else
					p.CFrame = GONE
				end
			end
		end)
		P:shot(C1, function(k: number)
			local u = smooth(k)
			local core = part(q, "Core", 0.62)
			return core + front * (30 - 7 * u) + right * (8 - 5 * u) - UP * (15 - 4 * u), core
		end, { ease = "linear", fov = { 54, 40 }, roll = { 5, 0 }, collide = false })
		P:at(0.7, function()
			api.sound("metal.clang", it, { volume = 1.6, pitch = 0.9 })
			api.call("CombatFx", "shake", 0.7)
			api.flash(NOON, 0.5, 0.35)
		end)

		-- 2. the two pins in the floor turn, and for the first time they point the same way; water runs out over the stone
		local a0 = mid + V(q.D.pins[1][1], 0, q.D.pins[1][2])
		if ((mid + V(q.D.pins[2][1], 0, q.D.pins[2][2])) - here).Magnitude < (a0 - here).Magnitude then
			a0 = mid + V(q.D.pins[2][1], 0, q.D.pins[2][2])
		end
		local out = ((a0 - mid) * V(1, 0, 1)).Unit
		local along = out:Cross(UP).Unit
		local pins = {}
		pcall(function()
			local World, Look = client("SkyWorld"), shared("SkyLook")
			for i, shape in { Look.drypin(), Look.windpin() } do
				local p = World.solid(shape)
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.Size *= 1.7
				p.CFrame = GONE
				p.Parent = S.folder
				pins[i] = p
			end
		end)
		local water = {}
		for i = 1, K.many(16, 9) do
			water[i] = K.egg(V(2.2 + (i * 0.37) % 1 * 2, 0.24, 1.3), GONE, RIVER, nil, 0.15)
		end
		K.every(function(t: number)
			local on = t >= C1 - 0.05 and t < C2
			local u = t - C1
			for i, p in pins do
				local s = if i == 1 then -1 else 1
				local turn = s * 1.1 * (1 - smooth(clamp01((u - 0.5) / 0.8)))
				p.CFrame = if on then CFrame.fromMatrix(a0 + along * s * 2.6 + UP * 3.1, along, UP, along:Cross(UP)) * A(0, 0, turn) else GONE
			end
			for i, p in water do
				local k = clamp01((u - 1.1) * 0.9 - i * 0.03)
				p.CFrame = if on and k > 0 then CFrame.fromMatrix(a0 + out * (2 + 16 * k * (0.5 + (i * 0.618) % 1)) + along * ((((i * 0.77) % 1) - 0.5) * 9) + UP * 0.55, out, UP, out:Cross(UP)) else GONE
			end
		end)
		P:shot(C2 - C1, function(k: number)
			local u = smooth(k)
			return a0 + out * (12 - 1.6 * u) + along * (4.4 - 6 * u) + UP * (3.4 - 0.4 * u), a0 + UP * (2.8 - 0.6 * u)
		end, { ease = "linear", fov = { 48, 44 }, collide = false })
		P:at(C1 + 1.2, function()
			api.sound("holy.ding", a0, { volume = 1.2, pitch = 1 })
		end)
		P:at(C1 + 1.4, function()
			api.sound("water.flow", a0, { volume = 1, pitch = 1 })
		end)

		-- 3. from the side: its fists open, its sails come down, it sits
		P:at(C2 + 0.35, function()
			rest(true)
			api.sound("golem.grind", it, { volume = 1.3, pitch = 0.45 })
			api.sound("wind.burst", it, { volume = 1, pitch = 0.5 })
		end)
		P:at(C2 + 1.7, function()
			api.sound("earth.rumble", it, { volume = 1.3, pitch = 0.6 })
			api.call("CombatFx", "shake", 0.35)
			api.card(P.words)
		end)
		P:shot(C3 - C2, function(k: number)
			local u = smooth(k)
			local a = 0.9 - 0.5 * u
			return it + (front * cos(a) + right * sin(a)) * (tall * (1.5 + 0.1 * u)) + UP * tall * (0.26 - 0.08 * u), it + UP * tall * (0.48 - 0.14 * u)
		end, { ease = "linear", fov = { 58, 54 }, collide = false })

		-- 4. from outside the islands: the white air over the court goes slower and slower, and stands
		local air = {}
		pcall(function()
			local World, Look = client("SkyWorld"), shared("SkyLook")
			for i = 1, K.many(20, 10) do
				local p = World.sign(Look.gust(WHITE))
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.Size = V(5, 0.6, 46)
				p.CFrame = GONE
				p.Parent = S.folder
				air[i] = p
			end
		end)
		K.every(function(t: number)
			local u = math.max(0, t - C3)
			local gone = 0.9 * (1 - math.exp(-u * 1.1)) -- (how far it still goes)
			for i, p in air do
				if t < C3 or t >= C4 then
					p.CFrame = GONE
				else
					local k = ((i * 0.618) % 1 + gone * 0.5) % 1
					local a = i * 2.4 + gone * 2 + k * 2.6
					local r = 16 + 46 * k
					p.Transparency = 0.25 + 0.55 * k
					p.CFrame = F(mid + V(cos(a) * r, 20 + 210 * k, sin(a) * r)) * A(0, -a, 0) * A(pi / 2 - 0.3, 0, 0)
				end
			end
		end)
		P:shot(C4 - C3, function(k: number)
			local u = smooth(k)
			return mid - ahead * (470 - 30 * u) + right * (150 - 60 * u) + UP * (74 + 18 * u), mid + UP * (88 - 16 * u)
		end, { ease = "linear", fov = { 52, 48 }, collide = false })
		P:at(C3 + 0.2, function()
			api.sound("aquatic.whale", nil, { volume = 1, pitch = 0.8 })
		end)

		-- 5. by your feet: an empty sheet, and a pencil that rolls to a stop. Behind it the big one, at rest
		local at = here + ahead * 5 - right * 1.2
		local lies = CFrame.fromMatrix(at + UP * 0.32, right, UP, right:Cross(UP)) * A(0, 0.3, 0)
		local sheet, edge = K.part(V(2.6, 0.05, 3.4), GONE, PAPER, Enum.Material.SmoothPlastic), K.part(V(2.9, 0.04, 3.7), GONE, GOLD, Enum.Material.SmoothPlastic)
		local pencil, tip = K.egg(V(1.9, 0.2, 0.2), GONE, RED), K.egg(V(0.34, 0.14, 0.14), GONE, GOLD)
		K.every(function(t: number)
			local on = t >= C4
			local u = clamp01((t - C4) / 1.1)
			local roll = (1 - u) ^ 2 * 2.6
			sheet.CFrame, edge.CFrame = if on then lies else GONE, if on then lies * F(0, -0.04, 0) else GONE
			local p = lies * F(0.2, 0.14, 0.5 + roll) * A(0, 0.4, 0) * A(-roll * 8, 0, 0)
			pencil.CFrame, tip.CFrame = if on then p else GONE, if on then p * F(1.02, 0, 0) else GONE
		end)
		P:shot(Film.BREATH - C4, function(k: number)
			local u = smooth(k)
			return at - ahead * (5.4 + 5 * u) + right * (1.8 + 1 * u) + UP * (3.2 + 2.6 * u), at:Lerp(it, 0.55 * u) + UP * (0.4 + tall * 0.3 * u)
		end, { ease = "linear", fov = { 46, 62 }, collide = false })
		P:at(C4 + 0.1, function()
			api.sound("wood.smack", at, { volume = 0.7, pitch = 1.4 })
		end)
		P.handBack = { face = it }
		P.grade = function(t: number)
			local k = clamp01(t / 0.4) * (1 - clamp01((t - Film.BREATH + 0.8) / 0.8))
			return { sat = 0.04 * k, con = 0.08 * k, tint = WHITE:Lerp(rgb(255, 242, 220), k) } -- art: late noon
		end
		return true
	end
end

return End
