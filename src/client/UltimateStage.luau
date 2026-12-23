--[[
	THE ULTIMATES, STAGED (BitLeveling, client): each class's biggest move as a short scene of its
	own, in five beats on one clock (`delay` is when it lands):
	  hush     the floor under it marked by a closing ring, the light drawn in to it
	  blow     one white beat, then black: the class's own shape arriving
	  body     what it is made of, in the move's element (client/MoveBeats), growing after the flash
	  after    a second, bigger beat a breath later
	  rest     broken floor, embers, smoke: a second and a half, then nothing

	  Fighter   two great cuts, then the arena breaks upward in spires, the near ones first
	  Assassin  the light goes out; nine cuts from nowhere, one after another; then all of them open
	  Ranger    a flight of shafts, each landing on its own; a last one from straight above
	  Mage      a black sun, everything falling in to it; it closes to a point; it goes
	  Tanker    six walls of light stand up round you and slam the ground together
	  Healer    a lotus opening under everyone it reaches, light climbing out of it

	One connection for the solid pieces, everything else through client/CombatFx's pools. It all
	expires on its own, whatever interrupts it. Weak devices get the shapes and none of the haze.
]]
local V, A, F = Vector3.new, CFrame.Angles, CFrame.new
local pi, sin, cos, rad = math.pi, math.sin, math.cos, math.rad
local UP = V(0, 1, 0)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local WEDGE, CORNER = Enum.PartType.Wedge, Enum.PartType.CornerWedge
local run = game:GetService("RunService")

local function req(name: string): any
	return require((script.Parent :: any)[name])
end

return function(I: any, d: any, targets: { Vector3 }, delay: number, part: any, quality: number)
	local Fx, Bl, Beats, Forms = req("CombatFx"), req("BlowFx"), req("MoveBeats"), req("MoveForms")
	local class = d.casterClass or I.def.class
	local goal = targets[1]
	if class == "tanker" or class == "healer" then
		goal = I.at
	end
	local foot = I.ground(goal)
	local base = CFrame.lookAt(foot, foot + I.dir)
	local hot, core = I.pal.glow, I.pal.core
	local dark = core:Lerp(Color3.fromRGB(12, 14, 26), 0.8)
	local few = quality <= 1 or not I.me
	local count = if few then 6 else 12
	local r = math.clamp(I.radius * 0.75, 7, 19)
	local length = delay + 1.5
	local lowEnd = Fx.quality().low
	local S = Fx._sprites and Fx._sprites()
	local function can(name: string, kind: string?): boolean
		return S ~= nil and S.can(name, kind)
	end
	local M = { I = I, d = d, pal = I.pal, tier = 6, s = 1.5, q = if lowEnd then 0.4 elseif few then 0.65 else 1, floor = foot.Y, style = Forms.styleOf(I.def, d.element or I.def.element) }
	-- at t seconds from when it lands (before it: less than 0)
	local function at(t: number, f: () -> ())
		Fx.later(math.max(0, delay + t), function()
			local ok, err = pcall(f)
			if not ok then
				warn("[UltimateStage] " .. tostring(class) .. ": " .. tostring(err))
			end
		end)
	end

	-- ── hush ──
	local wait = math.max(0.12, delay)
	if can("ring", "plane") then
		S.plane("ring", { at = foot + V(0, 0.1, 0), normal = UP, life = wait, size = { { 0, r * 3.6 }, { 1, r * 0.7 } }, alpha = { { 0, 0 }, { 0.3, 0.22 }, { 1, 0.6 } }, color = core, bright = Fx.bright(1.2) })
		S.emit("speedlines", { at = foot + UP * 3, life = wait, size = { { 0, r * 2.6 }, { 1, r * 0.8 } }, alpha = { { 0, 0 }, { 0.6, 0.7 }, { 1, 1 } }, color = core, bright = Fx.bright(1.5), spin = 50 })
	else
		Fx.shockRing(foot + V(0, 0.1, 0), core, r, { dur = wait, width = 0.3, thick = 0.06 })
	end
	if I.me then
		pcall(Fx.vignette, BLACK, 0.5)
	end

	-- ── the solid pieces, on one clock ──
	local tracks: { any } = {}
	local function piece(name: string, size: Vector3, color: Color3, material: Enum.Material, shape: Enum.PartType?, pose: (number) -> (CFrame, number?))
		local p = part({ Name = name, Size = size, Color = color, Material = material, Shape = shape or Enum.PartType.Block, Transparency = 1, CFrame = base }, length + 0.2)
		table.insert(tracks, { p, pose })
	end
	local function up01(t: number, t0: number, dur: number): number
		local k = math.clamp((t - t0) / dur, 0, 1)
		return 1 - (1 - k) ^ 3
	end

	-- the blow every one of them shares: white, black, the element's body; then again, bigger
	local mid = foot + UP * 2.4
	local function blow(size: number, dir: Vector3?)
		at(0, function()
			Beats.hit(M, mid, { whole = true, R = r * 0.3 * size, dir = dir or UP })
			Fx.light(mid + UP * 2, core, 14, 10, 44, 0.6)
			if I.me then
				Fx.impactFrame("black")
				Fx.shake(0.55)
				Fx.punch(6)
				Fx.nudge(dir or -UP, 1.8)
			else
				Fx.shakeAt(mid, 0.4, 110)
			end
		end)
	end

	if class == "fighter" then
		-- two cuts taller than anyone, crossing where it lands
		at(-0.1, function()
			local eye = F(foot + UP * 3.4 - I.dir * r * 0.55)
			local turn = CFrame.fromMatrix(eye.Position, I.dir:Cross(UP), UP, -I.dir)
			Beats.arc(M, turn * A(0, 0, rad(62)), r * 0.95, { sweep = 0.1 })
			Beats.arc(M, turn * A(0, 0, rad(-58)), r * 0.95, { t0 = 0.07, sweep = 0.1, mirror = true })
		end)
		blow(1.15, I.dir)
		-- the arena breaks: spires of the floor's own stone, the near ones first
		local stone, material = Bl.surface(foot)
		local tone = stone:Lerp(BLACK, 0.35)
		for i = 1, count do
			local a = i * 2 * pi / count + (i % 3) * 0.14
			local ring2 = i % 2 == 0
			local h = (if ring2 then 10.5 else 6.5) * (0.8 + (i * 37 % 10) * 0.045)
			local dist = r * (if ring2 then 0.86 else 0.45)
			local stand = base * A(0, a, 0) * F(0, 0, -dist) * A(rad(if ring2 then -24 else -15), (i * 1.7) % 6, 0)
			local t0 = if ring2 then 0.09 else 0
			piece("Spire", V(2.6, h, 2.2), tone:Lerp(stone, (i % 3) * 0.2), material, CORNER, function(t)
				local k = up01(t, t0, 0.13)
				local sink = math.clamp((t - 0.95) / 0.45, 0, 1)
				return stand * F(0, -h * 0.55 + h * 0.95 * k - h * sink * sink, 0), 0
			end)
			if i % 2 == 1 then
				piece("Seam", V(0.22, h * 0.8, 0.22), hot, Enum.Material.Neon, nil, function(t)
					local k = up01(t, t0, 0.13)
					return stand * F(0.5, -h * 0.5 + h * 0.8 * k, 0.4), 0.15 + math.clamp((t - 0.2) * 1.8, 0, 0.85)
				end)
			end
		end
		at(0.12, function()
			Bl.ground(foot, { radius = r * 0.9, color = core, life = 2.4, rocks = if few then 5 else 9 })
		end)
	elseif class == "assassin" then
		-- (dark first: then the cuts, faster and faster, and all of them open at once)
		if I.me then
			at(-0.24, function()
				Fx.tint(Color3.fromRGB(96, 92, 130), 0.5)
			end)
		end
		local cuts = if few then 5 else 9
		for i = 1, cuts do
			at(-0.26 + 0.26 * (1 - (1 - i / cuts) ^ 1.6), function()
				local ang = i * 137.5
				local off = V(cos(i * 2.4), 0.2 + (i % 3) * 0.35, sin(i * 2.4)) * r * 0.24
				if can("cut") then
					S.emit("cut", { at = mid + off, life = 0.34, size = { { 0, r * 0.05 }, { 0.12, r * 0.14 }, { 0.6, r * 0.05 }, { 1, 0.03 } }, aspect = 10, alpha = { { 0, 1 }, { 0.7, 0.9 }, { 1, 0 } }, color = WHITE:Lerp(core, 0.2), color1 = core, bright = Fx.bright(2.8), rot = ang })
				else
					local w = V(cos(rad(ang)), sin(rad(ang)) * 0.8, 0) * r * 0.6
					Fx.streak(mid + off - w, mid + off + w, hot, 0.3, 0.24)
				end
				if i % 3 == 0 then
					Fx.afterimage(d.casterModel, core, 0.3, mid + off * 2)
				end
			end)
		end
		blow(1, I.right)
		at(0.02, function()
			local turn = CFrame.fromMatrix(mid - I.dir * r * 0.4, I.dir:Cross(UP), UP, -I.dir)
			for i = 0, 1 do
				Beats.arc(M, turn * A(0, 0, rad(if i == 0 then 34 else -34)), r * 0.9, { t0 = i * 0.03, sweep = 0.06, mirror = i == 1 })
			end
		end)
		for i = 1, count do
			local a = i / count * 2 * pi
			local tilt = 0.5 + (i % 3) * 0.3
			piece("Shard of night", V(0.12, r * 0.34, 0.5), if i % 3 == 0 then hot else dark, if i % 3 == 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic, WEDGE, function(t)
				local k = up01(t, 0.02, 0.5)
				return base * F(0, 3, 0) * A(tilt, a, 0) * F(0, r * (0.12 + k * 0.8), 0), if t < 0.02 then 1 else math.clamp(k * k * 1.1, 0, 1)
			end)
		end
	elseif class == "ranger" then
		local shafts = if few then 7 else 14
		for i = 1, shafts do
			local a = i * 2.4
			local hit = targets[(i - 1) % #targets + 1]
			local dst = I.ground(hit) + V(sin(a) * math.sqrt(i) * r * 0.16, 0.2, cos(a) * math.sqrt(i) * r * 0.16)
			local src = I.at + I.right * sin(a) * 5 + V(0, 5 + cos(a) * 2, 0)
			local t0, t1 = -delay + i * 0.012, i * 0.03 - 0.06
			local function shaft(t: number): (CFrame, number)
				local k = math.clamp((t - t0) / math.max(0.05, t1 - t0), 0, 1)
				local p = src:Lerp(dst, k) + V(0, 52 * k * (1 - k), 0)
				local way = (dst - src) + V(0, 52 - 104 * k, 0.01)
				return CFrame.lookAt(p, p + way), if k <= 0 then 1 else math.clamp((t - t1 - 0.5) * 2, 0, 1)
			end
			piece("Shaft", V(0.13, 0.13, 3.2), WHITE:Lerp(core, 0.35), Enum.Material.Neon, nil, shaft)
			piece("Head", V(0.3, 0.9, 0.7), core, Enum.Material.Neon, WEDGE, function(t)
				local cf, al = shaft(t)
				return cf * F(0, 0, -1.8) * A(-pi / 2, 0, 0), al
			end)
			at(t1, function()
				Beats.hit(M, dst + UP * 0.7, { small = true, noFloor = true, dir = -UP })
			end)
		end
		-- the last one, from straight above
		at(shafts * 0.03 - 0.02, function()
			Bl.lance(foot + UP * 34, foot + UP, { color = core, force = 3, width = 1.6, dur = 0.26 })
			Beats.hit(M, mid, { whole = true, R = r * 0.36, dir = -UP })
			Fx.light(mid, core, 14, 10, 44, 0.6)
			if I.me then
				Fx.impactFrame("black")
				Fx.shake(0.5)
				Fx.punch(6)
				Fx.nudge(-UP, 1.7)
			end
		end)
	elseif class == "tanker" then
		-- six walls of light, up out of the floor, held, slammed down together
		local face = if few then 4 else 6
		for i = 1, face do
			local a = i / face * 2 * pi
			local function wall(t: number): CFrame
				local rise = up01(t, -0.22, 0.16)
				local slam = math.clamp((t - 0.16) / 0.07, 0, 1)
				return base * A(0, a, 0) * F(0, -5 + rise * 9 - slam * slam * 4.4, -r * 0.62)
			end
			-- (low enough and thin enough to fight through: what stands behind one still shows)
			piece("Wall", V(r * 0.46, 5, 0.4), dark:Lerp(core, 0.25), Enum.Material.Glass, nil, function(t)
				return wall(t), if t > 0.3 then math.clamp(0.45 + (t - 0.3) * 1.4, 0, 1) else 0.45
			end)
			piece("Rim", V(r * 0.46, 0.18, 0.46), hot, Enum.Material.Neon, nil, function(t)
				return wall(t) * F(0, 2.55, 0), if t > 0.3 then math.clamp((t - 0.3) * 1.4, 0, 1) else 0.05
			end)
			at(-0.12, function()
				if can("hexplate", "plane") then
					local w = wall(-0.02)
					S.plane("hexplate", { at = w.Position + w.LookVector * 0.5 + UP * 0.4, normal = w.LookVector, faceCamera = true, life = 0.5, size = { { 0, 2 }, { 0.3, 4 }, { 1, 4.2 } }, alpha = { { 0, 1 }, { 0.6, 0.7 }, { 1, 0 } }, color = WHITE:Lerp(core, 0.45), bright = Fx.bright(2) })
				end
			end)
		end
		at(0.22, function()
			Beats.hit(M, foot + UP * 1.4, { whole = true, R = r * 0.34, dir = UP })
			Bl.ground(foot, { radius = r, color = core, life = 2.4, rocks = if few then 6 else 12 })
			Fx.light(mid, core, 14, 10, 44, 0.6)
			if I.me then
				Fx.impactFrame("black")
				Fx.shake(0.65)
				Fx.punch(6)
				Fx.nudge(-UP, 2)
			end
		end)
	elseif class == "healer" then
		if can("magic_circle", "plane") then
			S.plane("magic_circle", { at = foot + V(0, 0.08, 0), normal = UP, life = length, size = { { 0, r * 0.6 }, { 0.3, r * 2.2 }, { 1, r * 2.3 } }, alpha = { { 0, 0 }, { 0.2, 0.75 }, { 0.75, 0.6 }, { 1, 0 } }, color = core, bright = Fx.bright(1.5), spin = 16 })
		end
		-- petals: two rings, the outer opening first
		for i = 1, count do
			local a = i / count * 2 * pi
			local outer = i % 2 == 0
			local h = if outer then 8 else 6
			piece("Petal", V(0.4, h, 2.7), WHITE:Lerp(core, if outer then 0.45 else 0.2), Enum.Material.SmoothPlastic, WEDGE, function(t)
				local k = up01(t, if outer then -0.1 else 0.03, 0.4)
				local shut = math.clamp((t - 0.95) / 0.4, 0, 1)
				return base * A(0, a, 0) * F(0, 0.2, -1.4 - k) * A(rad(-12 - k * (if outer then 58 else 34)), 0, 0) * A(0, pi / 2, 0) * F(0, h * 0.5 * k * (1 - shut * 0.6), 0), math.clamp(0.12 + shut + (1 - k) * 0.6, 0, 1)
			end)
		end
		at(0, function()
			Beats.body(M, mid, r * 0.42, 0)
			Fx.light(mid + UP * 2, core, 9, 10, 40, 1)
			for i = 1, if few then 4 else 8 do
				local a = i / 8 * 2 * pi
				local p = foot + V(cos(a), 0, sin(a)) * r * 0.55
				Fx.later(i * 0.03, function()
					Fx.streak(p, p + UP * (9 + (i % 3) * 3), WHITE:Lerp(core, 0.35), 0.34, 0.5)
				end)
			end
			for _, t in d.healed or {} do
				if type(t) == "table" and type(t[1]) == "number" then
					local p = V(t[1], t[2], t[3])
					Fx.glowAt(p, core, 4, 0.6, { bright = 1.8 })
					Fx.motes(p, hot, 6, 1)
				end
			end
			if I.me then
				Fx.punch(4)
				Fx.shake(0.2)
			end
		end)
	elseif M.style == "crystal" then
		-- CRYSTAL, OUT OF THE SKY: pieces falling one after another round the edge, each standing where it
		-- struck; then the great one, straight down in the middle; then all of them break. A move that
		-- isn't a rain has it grow out of the ground instead, from the edge in to the middle.
		local falls = I.def.shape == "rain" or I.def.shape == "storm" or I.def.shape == "meteor"
		local solid = Fx.gems and Fx.gems()
		local holder = part({ Name = "CrystalRoot", Size = V(0.1, 0.1, 0.1), Transparency = 1, CFrame = base }, length + 0.2)
		local function gem(name: string, size: Vector3, color: Color3, pose: (number) -> (CFrame, number?))
			local tpl = if solid then require(script.Parent:WaitForChild("GemMesh")).template(name) else nil
			if tpl then
				local p = tpl:Clone()
				p.Name, p.Size, p.Color, p.Transparency, p.Reflectance, p.CFrame = "Crystal", size, color, 1, 0.14, base
				p.Parent = holder.Parent
				game:GetService("Debris"):AddItem(p, length + 0.2)
				table.insert(tracks, { p, pose })
			else
				piece("Crystal", size * V(0.7, 1, 0.7), color, Enum.Material.Glass, CORNER, pose)
			end
		end
		local rose = core:Lerp(Color3.fromRGB(255, 150, 210), 0.55)
		local pale = if falls then core:Lerp(Color3.fromRGB(255, 214, 120), 0.7) else WHITE:Lerp(core, 0.45)
		local n = if few then 6 else 11
		local breaks = 0.62
		for i = 1, n do
			local a = i * 2.4
			local dist = r * (0.42 + (i % 4) * 0.15)
			local h = 5 + (i % 3) * 2
			local dst = foot + V(cos(a) * dist, -h * 0.12, sin(a) * dist)
			local t1 = -wait * 0.75 + (wait * 0.75 - 0.03) * i / n
			local lean = A(rad((i * 53 % 26) - 13), a, rad((i * 31 % 26) - 13))
			gem(if falls then "double" else "spire", V(h * 0.46, h * 1.25, h * 0.46), if i % 3 == 0 then rose elseif i % 3 == 1 then pale else core, function(t)
				if not falls then
					local g = up01(t, t1, 0.16)
					return CFrame.new(dst + UP * h * (g * 1.1 - 0.6)) * lean, if t < t1 or t > breaks + 0.05 then 1 else 0.08
				end
				local k = math.clamp((t - (t1 - 0.3)) / 0.3, 0, 1)
				-- (it falls point down and stands where it struck, sunk a little and shivering)
				local y = (1 - k * k) * 42
				local shiver = if k >= 1 then math.exp(-(t - t1) * 14) * sin((t - t1) * 70) * 0.05 else 0
				return CFrame.new(dst + UP * (y + h * 0.5)) * lean * A(shiver, 0, 0), if k <= 0 or t > breaks + 0.05 then 1 else 0.08
			end)
			if i % 3 == 0 then
				-- (and more of it grows out of the ground round the foot of it)
				local wide = h * 0.95
				gem("cluster", V(wide, h * 0.6, wide), core, function(t)
					local k = up01(t, t1 + 0.03, 0.14)
					return CFrame.new(dst + UP * (h * 0.12 + h * 0.3 * k - h * 0.3)) * A(0, a, 0), if t < t1 + 0.03 or t > breaks + 0.05 then 1 else 0.08
				end)
			end
			at(t1, function()
				Beats.hit(M, dst + UP, { small = true, noFloor = i % 3 ~= 0, dir = UP })
			end)
			at(breaks + (i % 4) * 0.02, function()
				Beats.body(M, dst + UP * h * 0.45, h * 0.32, 0)
			end)
		end
		local H = math.clamp(r * 1.25, 12, 20)
		gem(if falls then "double" else "spire", V(H * 0.4, H, H * 0.4), WHITE:Lerp(core, 0.3), function(t)
			local k = math.clamp((t + 0.2) / 0.2, 0, 1)
			if not falls then
				return CFrame.new(foot + UP * H * (up01(t, -0.04, 0.2) * 0.95 - 0.5)) * A(rad(4), 0.4, rad(-3)), if t < -0.04 or t > breaks + 0.05 then 1 else 0.05
			end
			return CFrame.new(foot + UP * ((1 - k * k) * 46 + H * 0.4)) * A(rad(4), 0.4, rad(-3)), if k <= 0 or t > breaks + 0.05 then 1 else 0.05
		end)
		blow(1.1, UP)
		at(0.02, function()
			Bl.ground(foot, { radius = r * 0.85, color = core, life = 2.4, rocks = if few then 5 else 9 })
		end)
		at(breaks, function()
			Beats.body(M, foot + UP * H * 0.3, 4.4, 0)
			Beats.body(M, foot + UP * H * 0.6, 3.4, 0.03)
			Fx.light(mid, core, 12, 10, 40, 0.5)
			if I.me then
				Fx.impactFrame("white")
				Fx.shake(0.4)
			end
		end)
	else
		-- the black sun: it hangs, everything falls to it, it closes, it goes
		local sun = foot + UP * 6
		local function size(t: number): number
			local grow = up01(t, -wait, wait)
			local shut = math.clamp((t - 0.18) / 0.16, 0, 1)
			return (0.3 + 6.6 * grow) * (1 - shut * shut * 0.97)
		end
		piece("Black sun", V(1, 1, 1), Color3.fromRGB(10, 7, 18):Lerp(core, 0.05), Enum.Material.SmoothPlastic, Enum.PartType.Ball, function(t)
			local k = size(t)
			tracks[1][1].Size = V(k, k, k)
			return F(sun), if t > 0.34 then 1 else 0
		end)
		if S then
			at(-wait, function()
				if can("vortex") then
					S.emit("vortex", { at = sun, life = wait + 0.34, size = { { 0, 3 }, { 0.6, r * 1.5 }, { 1, 2 } }, alpha = { { 0, 0 }, { 0.3, 0.9 }, { 1, 1 } }, color = core, bright = Fx.bright(1.7), spin = 260 })
					S.emit("ring", { at = sun, life = wait + 0.34, size = { { 0, 1 }, { 0.6, 10.4 }, { 1, 1 } }, alpha = { { 0, 0.4 }, { 0.6, 1 }, { 1, 1 } }, color = WHITE:Lerp(core, 0.3), bright = Fx.bright(2.6) })
				end
			end)
		end
		for i = 1, count do
			local a = i / count * 2 * pi
			piece("Falling shard", V(0.5, 2.6, 0.5), if i % 3 == 0 then hot else dark, if i % 3 == 0 then Enum.Material.Neon else Enum.Material.Slate, CORNER, function(t)
				local k = math.clamp((t + wait) / (wait + 0.3), 0, 1)
				if t < 0.34 then
					local R = r * (1 - k * k * k)
					local ang = a + k * k * 5
					return CFrame.lookAt(sun + V(cos(ang) * R, sin(a * 3) * R * 0.4, sin(ang) * R), sun) * A(-pi / 2, 0, 0), 0.05
				end
				local out = up01(t, 0.34, 0.5)
				local ang = a * 1.7
				return F(sun + V(cos(ang), 0.5 + sin(a * 3) * 0.5, sin(ang)) * r * out) * A(t * 9, a, 0), math.clamp(out * out, 0, 1)
			end)
		end
		at(0.34, function()
			Beats.hit(M, sun - UP * 1.5, { whole = true, R = r * 0.42, dir = UP, noFloor = true })
			Bl.ground(foot, { radius = r * 0.95, color = core, life = 2.4, rocks = if few then 5 else 10 })
			Fx.light(sun, core, 16, 12, 48, 0.7)
			if I.me then
				Fx.impactFrame("white")
				Fx.shake(0.6)
				Fx.punch(7)
				Fx.nudge(UP, 1.6)
			end
		end)
	end

	-- ── what is left: embers of it, going up ──
	at(0.5, function()
		Fx.motes(foot + UP, core, if few then 5 else 12, 1.2)
	end)

	local age = 0
	local conn: any
	conn = run.RenderStepped:Connect(function(dt)
		age += dt
		if age >= length then
			conn:Disconnect()
			return
		end
		local t = age - delay
		local fade = math.clamp((t - 1.05) * 2.4, 0, 1)
		for _, track in tracks do
			local p = track[1]
			if p.Parent then
				local cf, alpha = track[2](t)
				p.CFrame = cf
				p.Transparency = math.max(alpha or 0.09, fade)
			end
		end
	end)
end
