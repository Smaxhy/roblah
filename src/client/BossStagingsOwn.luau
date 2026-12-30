--[[
	THE WAYS IN THAT BELONG TO ONE BOSS ONLY (BitLeveling, client): the S-rank bosses and the three
	trials. Same kit and same rules as client/BossStagings, which adds these to its own list.
]]
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE = Color3.new(1, 1, 1)
local IDENT = CFrame.identity
local function rx(d: number): CFrame
	return A(rad(d), 0, 0)
end
local function ry(d: number): CFrame
	return A(0, rad(d), 0)
end
local function rz(d: number): CFrame
	return A(0, 0, rad(d))
end
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
local function ease(k: number): number
	k = clamp01(k)
	return k * k * (3 - 2 * k)
end

return function(S: any, help: any)
	local with, walk, grade, cold, show, remains, ROAR = help.with, help.walk, help.grade, help.cold, help.show, help.remains, help.ROAR

	-- ══ THE DRAGONKIN TYRANT: THE HOARD ══════════════════════════════════════════════════
	-- A hill of gold, taller than you. It breathes. One coin rolls all the way down to you, and it
	-- would like that back.
	S.hoard = function(C)
		local H, f = C.H, C.foot
		local gold, steel = rgb(196, 150, 62), rgb(150, 156, 170)
		local heap = {}
		local R = H * 0.62
		local n = if C.low then 22 else 64
		for i = 1, n do
			local u = i / n
			local a, r = i * 2.399, R * math.sqrt(1 - u) * 1.05
			local p = f + V(cos(a) * r, H * 0.62 * u * u ^ 0.2, sin(a) * r)
			local s = H * C.rng:NextNumber(0.1, 0.2)
			local b
			if i % 9 == 0 then
				-- (a blade: it comes to a point)
				b = C:block(V(H * 0.012, H * 0.03, H * 0.34), F(p) * A(C.rng:NextNumber(0.6, 1.5), a, 0), steel, M.Metal, "WedgePart")
			elseif i % 7 == 0 then
				b = C:round(V(s * 0.5, s * 0.5, s * 0.5), F(p), rgb(150, 44, 60), M.Glass)
			else
				b = C:round(V(s, s * 0.34, s), F(p) * A(C.rng:NextNumber(-0.3, 0.3), a, C.rng:NextNumber(-0.3, 0.3)), gold:Lerp(rgb(120, 84, 36), C.rng:NextNumber(0, 0.5)), M.Metal)
			end
			table.insert(heap, { b = b, cf = b and b.CFrame, d = V(cos(a), 0, sin(a)), u = u })
		end
		-- (the bulk of it: the coins lie on this, and it goes down under them when it breaks)
		local mound = C:round(V(R * 2.1, H * 1.15, R * 2.1), F(f), gold:Lerp(rgb(90, 62, 28), 0.3), M.Pebble)
		local curl = { Torso = rx(-64), Head = rx(-30), ArmR = rx(80), ArmL = rx(80), LegR = rx(70), LegL = rx(70) }
		-- (all of it under the gold: with half of it down, this long neck had its nose and its crown out of the hill)
		C:move(0, 0.01, C:feet(V(0, -H * 1.02, 0)))
		C:pose(0, 0.01, curl)
		C:still(0, 2.6)
		-- (the head first, out of the top of it, turning to find you)
		C:move(1.6, 2.2, C:feet(V(0, -H * 0.28, 0)), "smooth")
		C:pose(1.45, 1.95, with(curl, { Torso = rx(-30), Head = rx(14) * ry(40) }), "smooth")
		C:pose(2.35, 2.6, with(curl, { Torso = rx(-26), Head = rx(2) }), "out")
		C:move(2.9, 3.35, IDENT, "out")
		C:pose(2.9, 3.3, { Torso = rx(-14), Head = rx(-10), ArmR = rx(20) * rz(40), ArmL = rx(20) * rz(-40) }, "out")
		C:pose(3.75, 4.0, ROAR, "out")
		local coinTo = C:p(1.0, 0.12, 0)
		local coin = C:round(V(1.5, 1.5, 0.3), F(C:p(0.2, 0, 0.5)), gold, M.Metal)
		C:shot(1.65, coinTo + C.front * 4.4 + UP * 0.9 + C.side * 0.8, coinTo + C.front * 3.8 + UP * 0.9 + C.side * 0.6, C:p(0, 0, 0.34), coinTo + UP * 1.6 - C.front * 4, { ease = "inOut", fov = { 52, 46 } })
		C:shot(1.2, C:p(0.8, 0.42, 0.62), C:p(0.7, 0.32, 0.64), C:p(0, 0, 0.56), C:p(0, 0, 0.62), { ease = "smooth", fov = { 46, 40 } })
		C:shot(1.0, C:out(1.15, -0.4, 0.07), C:out(1.1, -0.34, 0.1), C:p(0, 0, 0.4), C:p(0, 0, 0.62), { ease = "out", fov = { 64, 58 } })
		C:shot(1.1, C:out(1.05, 0.18, 0.1), C:out(0.94, 0.12, 0.14), C:p(0, 0, 0.62), C:p(0, 0, 0.66), { ease = "out", fov = { 56, 52 } })
		C:finish(3.85)
		C.each = function(t: number)
			if not C.broke then
				local breath = 1 + 0.03 * sin(t * 3.4)
				if mound then
					mound.CFrame = F(f + UP * ((breath - 1) * H * 0.5))
				end
				for _, q in heap do
					if q.b then
						q.b.CFrame = q.cf + UP * ((breath - 1) * H * q.u)
					end
				end
			end
			if C.broke and mound then
				local k = clamp01((t - 2.9) / 0.45)
				mound.CFrame = F(f - UP * (H * 0.62 * k))
				mound.Transparency = clamp01(k * 2 - 1)
			end
			if coin then
				local k = clamp01((t - 0.45) / 1.1)
				local p = C:p(0.3, 0.02, 0.42):Lerp(coinTo, k ^ 1.4)
				local y = C.floor + math.max(0.75, (1 - k * 1.8) * H * 0.4)
				local tip = ease((t - 1.5) / 0.15)
				coin.CFrame = F(p.X, y - tip * 0.6, p.Z) * CFrame.fromMatrix(V(0, 0, 0), C.front, UP, C.front:Cross(UP)) * rz(-k * 900) * rx(84 * tip)
			end
			C:lights(if t < 2.8 then 0.4 else 0.4 + 0.6 * clamp01((t - 2.9) / 0.5))
			C:eyes(if t < 2.3 then 0 else clamp01((t - 2.3) / 0.12))
		end
		grade(C, { { 0, -0.04, -0.05, 0.16, rgb(255, 232, 200), 0.5 }, { 2.8, -0.04, -0.05, 0.18, rgb(255, 230, 198), 0.5 }, { 3.6, 0, 0, 0.13, WHITE, 0.2 } })
		C:at(0, function()
			C.key = C:lamp(C:p(0.5, 0.5, 1.0), rgb(255, 206, 130), H * 2.4, 1.6)
			C:sound("boss.growl", f, { rank = 2, volume = 0.4 })
		end)
		for i = 0, 3 do
			C:at(0.55 + i * 0.25, function()
				C:sound("chain.clink", coinTo)
			end)
		end
		C:at(2.9, function()
			C.broke = true
			for _, q in heap do
				if q.b then
					C:throw(q.b, q.d * C.rng:NextNumber(14, 34) + UP * C.rng:NextNumber(10, 34), 7, 3.5)
				end
			end
			C:sound("boss.debris", f)
			C:sound("metal.clang", f)
			C:shake(0.5)
			C:fx("sparks", C:p(0, 0, 0.3), H * 0.8)
			C:fx("impactFrame", C:p(0, 0, 0.6), { C.model })
		end)
		show(C, 3.85)
	end

	-- ══ THE LICH ARCHIVIST: THE BOOK ═════════════════════════════════════════════════════
	-- A book, open on a stand. The pages turn. They stop at one with room for one more name, and
	-- come off the stand, all of them, into the shape of whoever keeps it.
	S.book = function(C)
		local H, f = C.H, C.foot
		local paper, cover = rgb(226, 214, 186), rgb(60, 34, 40)
		local stand = C:p(0.42, 0, 0)
		local h = H * 0.24
		local cf = CFrame.lookAt(stand + UP * h, stand + UP * h - C.front) * rx(-24)
		-- (what it stands on: a turned post on a round foot)
		local wood = rgb(74, 56, 42)
		C:thing(F(stand), {
			{ "rod", V(H * 0.02, H * 0.15, H * 0.15), F(0, H * 0.01, 0) * rz(90), wood:Lerp(rgb(0, 0, 0), 0.2), M.Wood },
			{ "rod", V(H * 0.018, H * 0.11, H * 0.11), F(0, H * 0.028, 0) * rz(90), wood, M.Wood },
			{ "rod", V(h, H * 0.036, H * 0.036), F(0, h * 0.5, 0) * rz(90), wood, M.Wood },
			{ "ball", V(1, 1, 1) * H * 0.066, F(0, h * 0.5, 0), wood, M.Wood },
			{ "ball", V(1, 1, 1) * H * 0.05, F(0, h * 0.86, 0), wood, M.Wood, true },
			{ "rod", V(H * 0.012, H * 0.075, H * 0.075), F(0, h * 0.3, 0) * rz(90), rgb(136, 110, 66), M.Metal, true },
		})
		-- an open book: names, all of them struck out, and room for one more. It is yours
		local book = C:book(cf, H * 0.24, H * 0.18, { paper = paper, cover = cover, glow = C.info.glow or C.hue })
		local pages = {}
		local n = if C.low then 14 else 46
		for i = 1, n do
			pages[i] = { a = i * 2.4, u = i / n, b = C:page(V(H * 0.075, 0.05, H * 0.1), paper:Lerp(rgb(170, 150, 120), C.rng:NextNumber(0, 0.6))) }
			C:see(pages[i].b, 0)
		end
		C:hide(function()
			return 0
		end)
		C:pose(0, 0.01, { Torso = rx(-20), Head = rx(-30), ArmR = rx(70) * rz(-14), ArmL = rx(70) * rz(14) })
		C:pose(3.0, 3.5, { Torso = rx(-2), Head = rx(-14), ArmR = rx(96) * rz(20), ArmL = rx(30) * rz(-16) }, "inOut")
		C:pose(3.95, 4.2, with(ROAR, { ArmR = rx(60) * rz(50), ArmL = rx(60) * rz(-50) }), "out")
		C:shot(1.9, cf * V(H * 0.1, H * 0.3, H * 0.26), cf * V(H * 0.06, H * 0.18, H * 0.16), cf.Position, cf * V(H * 0.05, 0, 0), { ease = "smooth", fov = { 52, 40 } })
		C:shot(1.25, C:out(1.2, 0.45, 0.1), C:out(1.12, 0.36, 0.13), C:p(0.2, 0, 0.35), C:p(0, 0, 0.6), { ease = "out", fov = { 58, 54 } })
		C:shot(0.85, C:p(0.62, -0.18, 0.74), C:p(0.5, -0.14, 0.78), C:p(0, 0, 0.82), C:p(0, 0, 0.84), { ease = "out", fov = { 44, 38 } })
		C:shot(1.05, C:out(1.05, 0.16, 0.12), C:out(0.95, 0.1, 0.16), C:p(0, 0, 0.6), C:p(0, 0, 0.66), { ease = "out", fov = { 56, 52 } })
		C:finish(4.0)
		local on = false
		C.each = function(t: number)
			-- (the leaves go over, slower and slower; the last one lies down, and somebody writes)
			local turned = 3.4 * (1 - (1 - clamp01(t / 1.0)) ^ 1.6)
			book.leaf(if t < 1.0 and turned < 3 then turned % 1 else nil)
			book.write((t - 1.0) / 0.75)
			for _, p in pages do
				if p.b then
					local k = clamp01((t - 1.85 - p.u * 0.5) / 0.6)
					local gone = clamp01((t - 3.0 - p.u * 0.35) / 0.5)
					local a = p.a + t * 3.4
					local r = H * (0.2 + 0.1 * sin(p.a * 3)) * (1 + gone * 1.8)
					C:put(p.b, F(cf.Position:Lerp(f + V(cos(a) * r, H * (0.08 + p.u * 0.86), sin(a) * r), ease(k))) * A(p.a + t * 3, a, t * 2))
					C:see(p.b, if k <= 0 then 0 else 1 - gone)
				end
			end
			if not on and t >= 2.95 then
				on = true
				C:hide(nil)
			elseif not on then
				local k = clamp01((t - 2.3) / 0.6)
				C:hide(function(q)
					return clamp01(k * 1.6 - (q.CFrame.Position.Y - C.floor) / H * 0.6)
				end)
			end
			C:eyes(if t < 3.1 then 0 else clamp01((t - 3.1) / 0.1))
			C:lights(if t < 3.1 then 0.3 else 0.3 + 0.7 * clamp01((t - 3.2) / 0.6))
		end
		cold(C, 3.1, rgb(224, 220, 240))
		C:at(0, function()
			C.key = C:lamp(cf * V(0, H * 0.16, 0), rgb(255, 222, 170), H * 0.9, 2.2)
		end)
		for i = 0, 3 do
			C:at(0.1 + i * 0.24, function()
				C:sound("wind.burst", cf.Position, { rank = 1, volume = 0.25 })
			end)
		end
		C:at(1.05, function()
			C:sound("earth.scrape", cf.Position, { rank = 1, volume = 0.4 })
		end)
		C:at(1.85, function()
			C:sound("wind.big", f)
			C:sound("holy.swell", f)
		end)
		C:at(3.1, function()
			C:sound("frost.chill", f)
			C:shake(0.15)
		end)
		show(C, 4.0, { ground = false })
	end

	-- ══ THE DEMON NOBLE: HE BOWS ═════════════════════════════════════════════════════════
	-- One candle, and a gentleman behind it. He bows to you. He pinches it out. When the lights come
	-- back he is a good deal nearer, and not smiling.
	S.bow = function(C)
		local H, f, way = C.H, C.foot, -C.front
		local far = math.clamp(C:room(f + UP * (H * 0.4), way, H * 1.5) - C.R - 1, H * 0.3, H * 1.1)
		C:move(0, 0.01, C:stand(f + way * far, C.front))
		C:pose(0, 0.01, { ArmR = rx(10), ArmL = rx(10) })
		C:pose(0.7, 1.4, { Torso = rx(-50), Head = rx(-10), ArmR = rx(60) * rz(-46), ArmL = rx(-20) * rz(-36) }, "inOut")
		C:pose(1.6, 2.1, { Torso = rx(-6), Head = rx(-10), ArmR = rx(84) * rz(-8), ArmL = rx(6) }, "inOut")
		C:still(2.2, 3.0)
		C:move(2.5, 2.51, IDENT)
		C:pose(2.5, 2.51, { Torso = rx(-34), Head = rx(16), ArmR = rx(70) * rz(26), ArmL = rx(70) * rz(-26) })
		C:pose(3.6, 3.85, ROAR, "out")
		local at = f + way * far + C.front * (H * 0.42)
		local wax = C:round(V(H * 0.035, H * 0.16, H * 0.035), F(at + UP * (H * 0.42)), rgb(232, 224, 204), M.SmoothPlastic)
		local brass = rgb(150, 120, 66)
		C:thing(F(at), {
			{ "rod", V(H * 0.016, H * 0.15, H * 0.15), F(0, H * 0.008, 0) * rz(90), brass:Lerp(rgb(0, 0, 0), 0.2), M.Metal },
			{ "egg", V(H * 0.1, H * 0.05, H * 0.1), F(0, H * 0.016, 0), brass, M.Metal },
			{ "rod", V(H * 0.34, H * 0.018, H * 0.018), F(0, H * 0.18, 0) * rz(90), brass, M.Metal },
			{ "ball", V(1, 1, 1) * H * 0.036, F(0, H * 0.12, 0), brass, M.Metal, true },
			{ "ball", V(1, 1, 1) * H * 0.046, F(0, H * 0.24, 0), brass, M.Metal },
			{ "rod", V(H * 0.012, H * 0.13, H * 0.13), F(0, H * 0.35, 0) * rz(90), brass, M.Metal },
			{ "egg", V(H * 0.06, H * 0.03, H * 0.06), F(0, H * 0.362, 0), rgb(236, 228, 208), M.SmoothPlastic, true },
		})
		local flame = C:round(V(H * 0.018, H * 0.05, H * 0.018), F(at + UP * (H * 0.53)), rgb(255, 214, 140), M.Neon)
		local b = f + way * far
		C:shot(2.35, b + C.front * (H * 1.25) + C.side * (H * 0.3) + UP * (H * 0.4), b + C.front * (H * 0.98) + C.side * (H * 0.2) + UP * (H * 0.44), b + UP * (H * 0.55), b + UP * (H * 0.62), { ease = "smooth", fov = { 46, 40 } })
		C:shot(1.05, C:out(0.8, 0.14, 0.2), C:out(0.72, 0.1, 0.26), C:p(0, 0, 0.62), C:p(0.05, 0, 0.72), { ease = "out", fov = { 56, 50 } })
		C:shot(1.15, C:out(1.08, -0.22, 0.09), C:out(0.95, -0.16, 0.14), C:p(0, 0, 0.6), C:p(0, 0, 0.64), { ease = "out", fov = { 58, 53 } })
		C:finish(3.7)
		C.each = function(t: number)
			local lit = t < 2.15
			if flame then
				flame.Transparency = if lit then 0 else 1
				flame.Size = V(H * 0.018, H * (0.05 + 0.006 * sin(t * 23)), H * 0.018)
			end
			if C.key then
				C.key.Brightness = if lit then 2.6 + 0.3 * sin(t * 17) else 0
			end
			C:lights(if t < 2.75 then (if lit then 0.05 else 0) else clamp01((t - 2.75) / 0.25))
			C:eyes(if lit then 0.3 else 1)
		end
		grade(C, { { 0, -0.05, -0.12, 0.2, rgb(255, 230, 206), 0.6 }, { 2.7, -0.08, -0.2, 0.24, rgb(255, 214, 214), 0.6 }, { 3.0, 0, 0, 0.14, WHITE, 0.25 } })
		C:at(0, function()
			C.key = C:lamp(at + UP * (H * 0.55), rgb(255, 196, 120), H * 1.8, 2.6)
			C:sound("holy.chime", at)
		end)
		C:at(2.15, function()
			C:sound("fire.sizzle", at)
		end)
		C:at(2.75, function()
			C:sound("boss.boom", f)
			C:shake(0.25)
			C:sound("fire.whoosh", f)
		end)
		show(C, 3.7)
		local _ = wax
	end

	-- ══ THE LABYRINTH LORD: THE WALLS COME IN ════════════════════════════════════════════
	-- The room gets smaller. Two walls, grinding in from the sides, and only as the gap between
	-- them closes do you see there were hands on them.
	S.maze = function(C)
		local H, f = C.H, C.foot
		local stone = if C.info.theme == "ice" then rgb(150, 170, 190) else rgb(88, 80, 72)
		local slabs = {}
		local wide, tall, thick = H * 0.62, H * 1.25, H * 0.16
		for s = -1, 1, 2 do
			local list = {}
			for r = 0, if C.low then 3 else 6 do
				local rows = if C.low then 4 else 7
				for c = 0, 1 do
					table.insert(list, {
						o = V((c - 0.5) * wide * 0.5 + (if r % 2 == 0 then 0.06 else -0.06) * wide, (r + 0.5) * tall / rows, 0),
						b = C:rock(F(f), V(wide * 0.5, tall / rows * 0.97, thick), stone:Lerp(rgb(40, 38, 40), C.rng:NextNumber(0, 0.4))),
					})
				end
			end
			table.insert(slabs, { s = s, list = list })
		end
		local push = { ArmR = rx(24) * rz(84), ArmL = rx(24) * rz(-84), Torso = rx(-16), Head = rx(-22) }
		C:move(0, 0.01, C:feet(V(0, 0, 0) - C.front * (H * 0.2)))
		C:pose(0, 0.01, push)
		C:pose(0.2, 2.4, with(push, { Torso = rx(-30), ArmR = rx(76) * rz(40), ArmL = rx(76) * rz(-40) }), "linear")
		C:pose(2.55, 2.75, with(push, { Torso = rx(4), ArmR = rx(80) * rz(-6), ArmL = rx(80) * rz(6) }), "in")
		C:pose(2.85, 3.15, { ArmR = rx(10) * rz(96), ArmL = rx(10) * rz(-96), Torso = rx(10), Head = rx(6) }, "out")
		C:move(3.1, 3.55, IDENT, "smooth")
		walk(C, 3.1, 3.6, 1, 20)
		C:pose(3.85, 4.1, ROAR, "out")
		C:shot(1.5, C:out(1.3, 0.1, 0.24), C:out(1.16, 0.06, 0.24), C:p(0.2, 0, 0.42), C:p(0.2, 0, 0.46), { ease = "linear", fov = { 60, 54 } })
		C:shot(1.2, C:p(1.0, 0.03, 0.5), C:p(0.82, 0.02, 0.56), C:p(0.1, 0, 0.62), C:p(0, 0, 0.72), { ease = "smooth", fov = { 48, 42 } })
		C:shot(1.15, C:out(1.12, -0.42, 0.07), C:out(1.06, -0.36, 0.1), C:p(0.2, 0, 0.45), C:p(0, 0, 0.6), { ease = "out", fov = { 64, 58 }, roll = { -3, 0 } })
		C:shot(1.05, C:out(1.05, 0.2, 0.11), C:out(0.95, 0.14, 0.15), C:p(0, 0, 0.6), C:p(0, 0, 0.64), { ease = "out", fov = { 56, 52 } })
		C:finish(3.95)
		C.each = function(t: number)
			if not C.broke then
				local k = clamp01(t / 2.7)
				local gap = H * (0.95 - 0.76 * (0.75 * k + 0.25 * (math.floor(k * 4) / 4)))
				for _, w in slabs do
					local mid = C:p(0.3, 0, 0) + C.side * (w.s * (gap + wide * 0.35))
					local cf = CFrame.fromMatrix(mid, C.side, UP, C.side:Cross(UP)) * ry(w.s * -14)
					for _, q in w.list do
						C:put(q.b, cf * F(q.o))
					end
				end
			end
			C:lights(if t < 2.8 then 0.45 else 0.45 + 0.55 * clamp01((t - 2.9) / 0.5))
		end
		cold(C, 2.8, rgb(232, 224, 214))
		for i = 0, 3 do
			C:at(0.05 + i * 0.66, function()
				C:sound("earth.scrape", f)
				C:sound("earth.rumble", f)
				C:shake(0.12 + i * 0.04)
				C:fx("dust", C:p(0.3, if i % 2 == 0 then 0.5 else -0.5, 0), H * 0.3)
			end)
		end
		C:at(2.87, function()
			C.broke = true
			for _, w in slabs do
				for _, q in w.list do
					for _, half in q.b.halves do
						C:throw(half, C.side * (w.s * C.rng:NextNumber(26, 60)) + UP * C.rng:NextNumber(4, 24) + C.front * C.rng:NextNumber(-6, 8), 6, 3.5)
					end
				end
			end
			C:sound("boss.crash", f)
			C:sound("earth.burst", f)
			C:shake(0.75)
			C:fx("impactFrame", C:p(0, 0, 0.55), { C.model })
			C:fx("dust", f, H * 0.8)
		end)
		show(C, 3.95)
	end

	-- ══ HRIMGAR: BEHIND THE ICE ══════════════════════════════════════════════════════════
	-- A wall of ice, frosted white. A palm comes out of the dark behind it and wipes a clear place,
	-- the height of a house, to look at you through.
	S.pane = function(C)
		local H, f = C.H, C.foot
		local ice, frost = rgb(150, 196, 224), rgb(224, 236, 246)
		local at = C:p(0.42, 0, 0)
		local cf = CFrame.fromMatrix(at, C.front:Cross(UP), UP, -C.front)
		local cols, rows = if C.low then 4 else 7, if C.low then 4 else 7
		local w, h = H * 1.5 / cols, H * 1.25 / rows
		local tiles = {}
		for r = 0, rows - 1 do
			for c = 0, cols - 1 do
				local x, y = (c - (cols - 1) / 2) * w, (r + 0.5) * h
				-- (each square of it two splinters, back to back on their long side: whole it is one sheet of ice,
				-- broken it is points, not tiles)
				local at0 = cf * F(x, y, C.rng:NextNumber(-0.2, 0.2)) * ry(if (r + c) % 2 == 0 then 90 else -90)
				for s = 0, 1 do
					local b = C:block(V(H * 0.05, h * 1.01, w * 1.01), at0 * rx(180 * s), frost, M.Ice, "WedgePart", 0.06)
					if b then
						b.Name = "Pane"
					end
					table.insert(tiles, { b = b, x = x / H, y = y / H, clear = 0 })
				end
			end
		end
		C:pose(0, 0.01, { Torso = rx(-14), Head = rx(-14), ArmR = rx(120) * rz(-10) })
		C:pose(0.5, 0.9, { Torso = rx(-18), Head = rx(-12), ArmR = rx(132) * rz(20) }, "out")
		C:pose(1.0, 1.9, { Torso = rx(-18) * ry(18), Head = rx(-12), ArmR = rx(118) * rz(-40) }, "inOut")
		C:pose(2.1, 2.5, { Torso = rx(-30), Head = rx(-10), ArmR = rx(40), ArmL = rx(40) }, "inOut")
		C:pose(2.65, 2.95, { Torso = rx(12) * ry(-22), ArmR = rx(160) * rz(20), Head = rx(8) }, "out")
		C:pose(2.95, 3.12, { Torso = rx(-26) * ry(24), ArmR = rx(70) * rz(-10), Head = rx(4) }, "in")
		C:pose(3.75, 4.0, ROAR, "out")
		C:shot(1.95, C:out(1.05, 0.22, 0.2), C:out(0.98, 0.16, 0.24), C:p(0.3, 0, 0.6), C:p(0.3, 0, 0.7), { ease = "smooth", fov = { 56, 52 } })
		C:shot(0.75, C:p(0.86, 0.04, 0.8), C:p(0.8, 0.02, 0.8), C:p(0, 0, 0.8), C:p(0, 0, 0.8), { ease = "out", fov = { 42, 38 } })
		C:shot(1.0, C:out(1.15, -0.45, 0.07), C:out(1.12, -0.4, 0.1), C:p(0.2, 0, 0.45), C:p(0, 0, 0.6), { ease = "out", fov = { 66, 60 } })
		C:shot(1.15, C:out(1.12, 0.2, 0.1), C:out(1.02, 0.14, 0.14), C:p(0, 0, 0.6), C:p(0, 0, 0.64), { ease = "out", fov = { 58, 54 } })
		C:finish(3.85)
		C.each = function(t: number)
			if not C.broke then
				-- (where the palm is, on the pane)
				local k = clamp01((t - 0.95) / 0.95)
				local px, py = 0.34 - 0.68 * ease(k), 0.74 + 0.1 * sin(k * pi)
				for _, q in tiles do
					if q.b then
						if t > 0.9 and math.abs(q.x - px) < 0.17 and math.abs(q.y - py) < 0.2 then
							q.clear = math.min(1, q.clear + 0.25)
						end
						q.b.Transparency = 0.06 + 0.66 * q.clear
						q.b.Color = frost:Lerp(ice, q.clear)
					end
				end
			end
			C:lights(if t < 2.9 then 0.5 else 0.5 + 0.5 * clamp01((t - 3.0) / 0.5))
			C:eyes(1)
		end
		cold(C, 2.9, rgb(206, 224, 246))
		C:at(0, function()
			C:sound("wind.big", f)
			-- (a light behind it, so its shape falls on the ice)
			C.key = C:lamp(C:p(-0.5, 0.2, 0.7), rgb(170, 206, 255), H * 1.8, 3)
		end)
		C:at(0.85, function()
			C:sound("heavy.hit", at)
			C:shake(0.18)
		end)
		C:at(1.0, function()
			C:sound("earth.scrape", at)
		end)
		C:at(3.08, function()
			C.broke = true
			for _, q in tiles do
				if q.b then
					C:throw(q.b, C.front * C.rng:NextNumber(14, 44) + UP * C.rng:NextNumber(0, 22) + C.side * (q.x * -H * 1.4), 6, 3.5)
				end
			end
			C:sound("frost.shatter", at)
			C:sound("boss.crash", at)
			C:shake(0.75)
			C:fx("impactFrame", C:p(0.3, 0, 0.6), { C.model })
			C:fx("sparks", C:p(0.4, 0, 0.6), H)
		end)
		show(C, 3.85, { ground = false })
	end

	-- ══ THE WARDEN: ONE OF SEVEN ═════════════════════════════════════════════════════════
	-- Seven statues in a row. You count them as you walk by. There should be six.
	S.count = function(C)
		local H, f = C.H, C.foot
		local grey = rgb(112, 112, 120)
		C:stone(grey, M.Slate)
		local guard = { ArmR = rx(56) * rz(-16), ArmL = rx(56) * rz(16), Head = rx(-14), Torso = rx(-3) }
		C:pose(0, 0.01, guard)
		C:still(0, 2.7)
		-- the six: the same stance, the same stone
		-- (its own body copied once its pose is on it, each on a round stone foot; the nearest first, and fewer
		-- of a body of very many pieces)
		C:at(0.02, function()
			local most = math.clamp(math.floor((if C.low then 170 else 430) / math.max(1, #C:skin())), 2, if C.low then 4 else 6)
			for k, i in { 1, -1, 2, -2, 3, -3 } do
				if k > most then
					break
				end
				local p = f + C.side * (i * H * 0.52) - C.front * (H * 0.06)
				local g = grey:Lerp(rgb(70, 70, 78), C.rng:NextNumber(0, 0.4))
				local foot = C:statue(p, g, M.Slate) and C:round(V(H * 0.4, H * 0.07, H * 0.4), F(p), g:Lerp(rgb(40, 40, 46), 0.4), M.Slate)
				if foot then
					foot.Name = "Plinth"
				end
			end
		end)
		-- (the head follows you; then the stone lets go of it)
		C:pose(1.95, 2.35, with(guard, { Head = rx(-10) * ry(-34) }), "inOut")
		C:pose(2.7, 3.3, { ArmR = rx(20) * rz(26), ArmL = rx(20) * rz(-26), Torso = rx(6), Head = rx(-2) }, "inOut")
		C:pose(3.75, 4.0, ROAR, "out")
		C:shot(1.9, C:p(0.72, -1.7, 0.5), C:p(0.72, 0.9, 0.5), C:p(0, -1.1, 0.62), C:p(0, 0.3, 0.66), { ease = "linear", fov = { 50, 50 }, collide = true })
		C:frame(0.85, { what = "face", yaw = -20, up = 0.08, fill = 0.55 }, { what = "face", up = 0.05, fill = 0.75 }, { ease = "out", fov = { 42, 36 } })
		C:shot(0.95, C:out(1.0, -0.3, 0.1), C:out(0.98, -0.26, 0.12), C:p(0, 0, 0.5), C:p(0, 0, 0.6), { ease = "smooth", fov = { 60, 56 } })
		C:shot(1.05, C:out(1.05, 0.16, 0.1), C:out(0.94, 0.1, 0.14), C:p(0, 0, 0.6), C:p(0, 0, 0.64), { ease = "out", fov = { 58, 53 } })
		C:finish(3.85)
		local last = 0
		C.each = function(t: number)
			C:lights(if t < 2.7 then 0.45 else 0.45 + 0.55 * clamp01((t - 2.7) / 0.8))
			C:unstone(if t < 2.05 then 0 elseif t < 2.7 then 0.22 else 0.22 + 0.78 * clamp01((t - 2.7) / 0.7), function(at, size)
				if t - last > (if C.low then 0.14 else 0.04) then
					last = t
					C:shards(at + C.front * (C.R * 0.4), 2, math.clamp(size * 0.35, 0.3, H * 0.09), grey, M.Slate, C.front * 7 + UP * 4, size * 0.3)
				end
			end)
		end
		cold(C, 2.7, rgb(214, 218, 236))
		C:at(2.0, function()
			C:sound("earth.crack", C:p(0, 0, 0.8))
		end)
		C:at(2.7, function()
			C:sound("boss.debris", f)
			C:sound("earth.rumble", f)
			C:shake(0.35)
			C:fx("dust", f, H * 0.5)
		end)
		show(C, 3.85)
	end

	-- ══ THE LAST FURNACE: STILL WARM ═════════════════════════════════════════════════════
	-- It is out. It has been out for years: a black thing, bent over, one ember in its chest. You
	-- came in, and let the air in.
	S.ember = function(C)
		local H, f = C.H, C.foot
		local hot = rgb(255, 132, 48)
		C:stone(rgb(34, 32, 34), M.Basalt)
		local dead = { Torso = rx(-42), Head = rx(-34), ArmR = rx(34) * rz(6), ArmL = rx(34) * rz(-6), Body = rx(-10) }
		C:pose(0, 0.01, dead)
		C:still(0, 1.3)
		for i = 0, 2 do
			local t = 1.3 + i * 0.5
			C:pose(t, t + 0.22, with(dead, { Torso = rx(-42 + 12 * (i + 1)), Head = rx(-30 + 10 * i) }), "out")
			C:pose(t + 0.22, t + 0.46, with(dead, { Torso = rx(-44 + 10 * (i + 1)), Head = rx(-34 + 8 * i) }), "inOut")
		end
		C:pose(2.85, 3.15, { Torso = rx(8), Head = rx(12), ArmR = rx(-6) * rz(60), ArmL = rx(-6) * rz(-60), Body = rx(6) }, "out")
		C:pose(3.75, 4.0, ROAR, "out")
		local heart = C:p(0.16, 0, 0.5)
		local coal = C:round(V(1, 1, 1), F(heart), hot, M.Neon)
		local motes = {}
		for i = 1, if C.low then 6 else 18 do
			motes[i] = { a = i * 2.4, u = C.rng:NextNumber(), b = C:block(V(0.16, 0.16, 0.16), F(heart), hot, M.Neon) }
		end
		C:shot(1.35, C:out(0.8, 0.1, 0.4), C:out(0.62, 0.06, 0.44), heart, heart, { ease = "linear", fov = { 46, 40 } })
		C:shot(1.45, C:out(1.15, 0.45, 0.08), C:out(1.0, 0.36, 0.1), C:p(0, 0, 0.45), C:p(0, 0, 0.55), { ease = "smooth", fov = { 58, 54 } })
		C:shot(0.9, C:out(1.12, -0.25, 0.06), C:out(1.08, -0.2, 0.1), C:p(0, 0, 0.5), C:p(0, 0, 0.64), { ease = "out", fov = { 64, 60 } })
		C:shot(1.1, C:out(1.05, 0.12, 0.11), C:out(0.95, 0.08, 0.15), C:p(0, 0, 0.62), C:p(0, 0, 0.65), { ease = "out", fov = { 56, 52 } })
		C:finish(3.85)
		local breath = 0
		C.each = function(t: number, dt: number)
			breath = math.max(0, breath - dt * 2.2)
			local base = if t < 1.3 then 0.25 else 0.25 + 0.75 * clamp01((t - 1.3) / 1.6)
			local k = base * (0.55 + 0.7 * breath)
			if coal then
				local s = H * (0.03 + 0.1 * k)
				coal.Size = V(s, s, s)
				coal.CFrame = F(C:where("Torso") + C.front * (H * 0.1))
				coal.Color = rgb(130, 34, 18):Lerp(rgb(255, 206, 130), clamp01(k))
				coal.Transparency = if C.lit2 then 1 else 0
			end
			for _, q in motes do
				if q.b then
					-- (in toward it with each breath, then up and out when it catches)
					local u = (q.u + t * 0.8) % 1
					local r = if C.lit2 then H * (0.2 + 0.5 * u) else H * 0.7 * (1 - u)
					q.b.CFrame = F(heart + V(cos(q.a + t) * r, if C.lit2 then u * H * 0.9 else (q.u - 0.5) * H * 0.4 * (1 - u), sin(q.a + t) * r))
					q.b.Transparency = if t < 1.2 then 1 else (if C.lit2 then u else 1 - math.min(1, u * 1.5))
				end
			end
			if C.key then
				C.key.Brightness = 0.6 + 3.4 * k
			end
			if not C.lit2 and t >= 2.85 then
				C.lit2 = true
				C:unstone(9)
				C:sound("fire.explode", f)
				C:shake(0.6)
				C:fx("impactFrame", heart, { C.model })
				C:fx("core", heart, H * 0.55)
				C:fx("blow", f, 5, { R = math.min(20, H * 0.75), quiet = true })
			end
			C:lights(if t < 2.85 then 0.12 else 0.12 + 0.88 * clamp01((t - 2.9) / 0.5))
		end
		grade(C, { { 0, -0.08, -0.35, 0.22, rgb(226, 218, 224), 0.6 }, { 1.4, -0.08, -0.25, 0.22, rgb(255, 224, 206), 0.55 }, { 2.85, -0.04, -0.05, 0.2, rgb(255, 226, 204), 0.45 }, { 3.4, 0, 0, 0.12, WHITE, 0.2 } })
		C:at(0, function()
			C.key = C:lamp(heart + C.front * 2, hot, H * 1.5, 0.6)
			C:sound("wind.night", f)
		end)
		for i = 0, 2 do
			C:at(1.3 + i * 0.5, function()
				breath = 1
				C:sound(if i < 2 then "wind.suck" else "fire.whoosh", f)
				C:shake(0.05 + i * 0.06)
			end)
		end
		show(C, 3.85, { ground = false })
	end

	-- ══ THE FIRST TRIAL: THE RUNES ═══════════════════════════════════════════════════════
	-- A ring of runes in the floor. They light one after another, round behind you and back. The last
	-- one is the one it stands on.
	S.runes = function(C)
		local H, f = C.H, C.foot
		C:stone(rgb(74, 78, 90), M.Slate)
		C:pose(0, 0.01, { ArmR = rx(66) * rz(-14), ArmL = rx(66) * rz(14), Head = rx(-26), Torso = rx(-8) })
		C:still(0, 2.6)
		C:pose(2.7, 3.35, { ArmR = rx(16) * rz(34), ArmL = rx(16) * rz(-34), Head = rx(0), Torso = rx(6) }, "inOut")
		C:pose(4.05, 4.3, ROAR, "out")
		local marks = {}
		local n = if C.low then 8 else 12
		local R = H * 0.95
		local stone, light = rgb(52, 56, 68), C.info.glow or C.hue
		for i = 1, n do
			local a = i / n * 2 * pi
			local d = C.front * cos(a) + C.side * sin(a)
			local p = f + d * R
			local cf = CFrame.lookAt(p, p + d)
			C:disc(cf, H * 0.14, stone)
			local list = {}
			for k = 1, 3 do
				local x, z, turn = (k - 2) * H * 0.045, ((i * k) % 3 - 1) * H * 0.03, ((i + k * 2) % 4) * 45
				list[k] = C:block(V(H * 0.014, 0.12, H * (0.06 + 0.03 * ((i + k) % 3))), cf * F(x, 0.22, z) * ry(turn), light, M.Neon, nil, 1)
			end
			marks[i] = { list = list, t = 0.35 + (i - 1) / n * 1.85, p = p }
		end
		C:shot(2.3, C:p(1.5, -0.5, 0.95), C:p(1.25, 0.35, 0.7), C:p(0, 0, 0.1), C:p(0, 0, 0.3), { ease = "smooth", fov = { 62, 56 } })
		C:shot(0.95, C:p(0.6, 0.14, 0.72), C:p(0.5, 0.1, 0.76), C:p(0, 0, 0.82), C:p(0, 0, 0.84), { ease = "out", fov = { 44, 38 } })
		C:shot(1.9, C:out(1.15, -0.3, 0.07), C:out(1.0, -0.2, 0.14), C:p(0, 0, 0.5), C:p(0, 0, 0.64), { ease = "out", fov = { 62, 54 } })
		C:finish(4.15)
		local last = 0
		C.each = function(t: number)
			for _, m in marks do
				local k = clamp01((t - m.t) / 0.12)
				local wave = 0.25 * math.max(0, sin((t - m.t) * 4))
				for _, b in m.list do
					if b then
						b.Transparency = if k <= 0 then 1 else 0.1 + wave
					end
				end
			end
			C:unstone(if t < 2.5 then 0 else clamp01((t - 2.5) / 0.9), function(at, size)
				if t - last > (if C.low then 0.14 else 0.05) then
					last = t
					C:shards(at + C.front * (C.R * 0.4), 2, math.clamp(size * 0.3, 0.3, H * 0.07), rgb(74, 78, 90), M.Slate, C.front * 6 + UP * 5, size * 0.3)
				end
			end)
			C:eyes(if t < 2.4 then 0 else clamp01((t - 2.4) / 0.08))
			if C.key then
				C.key.Brightness = 3 * clamp01((t - 0.3) / 2)
			end
			C:lights(if t < 2.6 then 0.18 else 0.18 + 0.82 * clamp01((t - 2.7) / 0.8))
		end
		cold(C, 2.6, rgb(208, 214, 240))
		C:at(0.2, function()
			C.key = C:lamp(f + UP * 2, light, H * 1.8, 0)
		end)
		for i, m in marks do
			C:at(m.t, function()
				C:sound(if i == n then "holy.swell" else "holy.chime", m.p, { rank = 1, volume = 0.25 + i / n * 0.4 })
			end)
		end
		C:at(2.4, function()
			C:sound("earth.crack", C:p(0, 0, 0.8))
			C:shake(0.2)
		end)
		C:at(2.75, function()
			C:sound("boss.debris", f)
			C:sound("earth.rumble", f)
			C:shake(0.35)
		end)
		show(C, 4.15)
	end

	-- ══ THE SECOND TRIAL: IT PUTS ITSELF TOGETHER ════════════════════════════════════════
	-- Splinters of crystal, all over the floor, as if somebody had already won. They start to slide.
	S.shards = function(C)
		local H, f = C.H, C.foot
		C:hide(function()
			return 0
		end)
		C:pose(0, 0.01, { Torso = rx(-34), Head = rx(-30), ArmR = rx(40) * rz(-10), ArmL = rx(40) * rz(10) })
		C:pose(2.75, 3.3, { Torso = rx(4), Head = rx(-4), ArmR = rx(12) * rz(40), ArmL = rx(12) * rz(-40) }, "inOut")
		C:pose(3.95, 4.2, ROAR, "out")
		local tint = C.hue
		local bits = {}
		local n = if C.low then 20 else 70
		for i = 1, n do
			local a, r = i * 2.4, H * (0.35 + 1.0 * math.sqrt(i / n))
			local s = H * C.rng:NextNumber(0.05, 0.13)
			local p = f + V(cos(a) * r, s * 0.2, sin(a) * r)
			local b = C:block(V(s * 0.5, s * 0.5, s * 1.9), F(p) * A(C.rng:NextNumber(-0.2, 0.2), a * 3, 0), tint:Lerp(WHITE, C.rng:NextNumber(0.1, 0.6)), if i % 3 == 0 then M.Neon else M.Glass, "WedgePart", if i % 3 == 0 then 0.1 else 0.12)
			bits[i] = { b = b, from = p, spin = a * 3, u = i / n, to = V(sin(i * 1.7) * C.R * 0.45, H * (0.06 + (i * 0.618 % 1) * 0.86), cos(i * 2.3) * C.R * 0.4) }
		end
		C:shot(1.35, C:out(1.05, 0.2, 0.05), C:out(0.92, 0.16, 0.05), C:p(0, 0, 0.05), C:p(0, 0, 0.08), { ease = "linear", fov = { 52, 48 } })
		C:shot(1.35, C:out(1.2, 0.5, 0.12), C:out(1.12, 0.36, 0.16), C:p(0, 0, 0.25), C:p(0, 0, 0.58), { ease = "inOut", fov = { 62, 56 } })
		C:shot(0.95, C:p(0.66, -0.18, 0.66), C:p(0.55, -0.12, 0.72), C:p(0, 0, 0.76), C:p(0, 0, 0.8), { ease = "out", fov = { 46, 40 } })
		C:shot(1.15, C:out(1.1, 0.14, 0.1), C:out(1.0, 0.1, 0.14), C:p(0, 0, 0.6), C:p(0, 0, 0.64), { ease = "out", fov = { 58, 53 } })
		C:finish(4.05)
		local shown = -1
		C.each = function(t: number)
			local all = clamp01((t - 1.5) / 1.2)
			for _, q in bits do
				if q.b then
					-- (a shiver, a slide along the floor, then up to its own place in it)
					local slide = ease((t - 0.7 - q.u * 0.4) / 1.0)
					local rise = ease((t - 1.45 - (q.to.Y / H) * 0.7) / 0.5)
					local flatTo = f + V(q.to.X, 0.5, q.to.Z) * 1.4
					local p = q.from:Lerp(flatTo, slide * 0.9):Lerp(f + q.to, rise)
					local shake = if t < 1.2 then sin(t * 60 + q.spin) * 0.05 * clamp01(t * 2) else 0
					q.b.CFrame = F(p + V(shake, 0, shake)) * A(rise * 1.5, q.spin + slide * 3, 0)
					q.b.Transparency = if t > 2.75 then math.min(1, 0.12 + (t - 2.75) * 4) else 0.12
				end
			end
			if all ~= shown then
				shown = all
				if all >= 1 then
					C:hide(nil)
				else
					C:hide(function(p)
						return clamp01((all * 1.2 - 0.1 - (p.CFrame.Position.Y - C.floor) / H) * 5)
					end)
				end
			end
			C:eyes(if t < 2.8 then 0 else clamp01((t - 2.8) / 0.08))
			C:lights(if t < 2.7 then 0.3 else 0.3 + 0.7 * clamp01((t - 2.8) / 0.7))
			if C.key then
				C.key.Brightness = 0.8 + 2.4 * all
			end
		end
		cold(C, 2.7, rgb(208, 220, 246))
		C:at(0, function()
			C.key = C:lamp(C:p(0.1, 0, 0.3), tint, H * 1.7, 0.8)
		end)
		C:at(0.3, function()
			C:sound("holy.chime", f)
		end)
		C:at(0.8, function()
			C:sound("frost.cracks", f)
			C:sound("wind.suck", f)
		end)
		for i = 0, 4 do
			C:at(1.5 + i * 0.24, function()
				C:sound("frost.cracks", C:p(0, 0, i * 0.2), { rank = 2, volume = 0.4 + i * 0.1 })
				C:shake(0.06 + i * 0.03)
			end)
		end
		C:at(2.8, function()
			C:sound("boss.boom", f)
			C:shake(0.3)
			C:fx("sparks", C:p(0, 0, 0.55), H * 0.8)
			C:fx("ring", f, H)
		end)
		show(C, 4.05)
	end

	-- ══ THE THIRD TRIAL: OUT OF THE SKY ══════════════════════════════════════════════════
	-- Its shadow gets there first: small, then not. It comes down on one knee with its head bowed, and
	-- it takes its time about looking up.
	S.fall = function(C)
		local H, f = C.H, C.foot
		local top = math.clamp(C:room(f + UP * 3, UP, 220), H * 1.2, H * 3)
		local kneel = { LegR = rx(86), LegL = rx(-46), Torso = rx(-40), Head = rx(-30), ArmR = rx(70) * rz(10), ArmL = rx(-20) * rz(-26) }
		C:move(0, 0.01, C:feet(V(0, top + H, 0)))
		C:pose(0, 0.01, { LegR = rx(60), LegL = rx(-30), Torso = rx(-10), ArmR = rx(150), ArmL = rx(-30) * rz(-40), Head = rx(-20) })
		C:move(1.0, 1.55, C:feet(V(0, -H * 0.14, 0)), "in")
		C:pose(1.5, 1.6, kneel, "out")
		C:still(1.6, 2.7)
		C:pose(2.55, 2.95, with(kneel, { Head = rx(18) }), "inOut")
		C:pose(3.0, 3.7, { Torso = rx(-6), Head = rx(-10), ArmR = rx(12) * rz(16), ArmL = rx(12) * rz(-16) }, "inOut")
		C:move(3.0, 3.6, IDENT, "inOut")
		C:pose(4.05, 4.3, ROAR, "out")
		local shadow = C:round(V(1, 0.14, 1), F(f + UP * 0.05), rgb(8, 8, 12), M.SmoothPlastic, 0.3)
		C:shot(1.5, C:out(1.0, 0.4, 0.34), C:out(0.95, 0.36, 0.2), C:p(0, 0, 0), C:p(0, 0, 0.12), { ease = "smooth", fov = { 56, 54 } })
		C:shot(1.05, C:out(1.12, -0.3, 0.05), C:out(1.04, -0.26, 0.07), C:p(0, 0, 0.3), C:p(0, 0, 0.34), { ease = "out", fov = { 60, 54 } })
		C:frame(0.75, { what = "face", yaw = 22, up = 0.05, fill = 0.6 }, { what = "face", up = 0.02, fill = 0.78 }, { ease = "out", fov = { 46, 42 } })
		C:shot(1.95, C:out(1.15, 0.3, 0.06), C:out(1.02, 0.2, 0.13), C:p(0, 0, 0.4), C:p(0, 0, 0.64), { ease = "inOut", fov = { 64, 55 } })
		C:finish(4.2)
		C.each = function(t: number)
			if shadow then
				local k = clamp01(t / 1.5)
				local w = C.R * 2.6 * (0.15 + 0.85 * k * k)
				shadow.Size = V(w, 0.14, w)
				shadow.Transparency = if t > 1.55 then 1 else 0.75 - 0.5 * k
			end
			C:lights(if t < 1.5 then 0.8 - 0.3 * t / 1.5 elseif t < 2.9 then 0.45 else 0.45 + 0.55 * clamp01((t - 3.0) / 0.6))
			C:eyes(if t < 2.6 then 0 else clamp01((t - 2.6) / 0.15))
		end
		cold(C, 2.9, rgb(218, 218, 236))
		C:at(0.1, function()
			C:sound("wind.big", f)
		end)
		C:at(1.0, function()
			C:sound("heavy.whoosh", f)
		end)
		C:at(1.55, function()
			C:sound("boss.quake", f)
			C:sound("earth.burst", f)
			C:shake(1)
			C:fx("blow", f, 5, { R = math.min(24, H * 0.6), spikes = "stone", frame = { C.model } })
			C:shards(f + UP, 20, H * 0.05, rgb(92, 90, 100), M.Slate, UP * 40, H * 0.3)
		end)
		C:at(2.6, function()
			C:sound("boss.growl", f)
		end)
		show(C, 4.2, { ground = false })
	end

	-- ══ THE GLASSWING QUEEN (Saltwind): THE GLASS OVERHEAD ═══════════════════════════════
	-- You have been walking under her. A chrysalis of glass as big as a boat, hung from nothing you can
	-- see, with something folded up in it that turns to look down.
	S.chrysalis = function(C)
		local H, f = C.H, C.foot
		local glass, edge = rgb(170, 232, 226), C.hue:Lerp(WHITE, 0.5)
		local up = H * 0.85
		local fold = { WingR = rz(-64), WingL = rz(64), Head = rx(-40), Body = rx(-20), Torso = rx(-30), Tail = rx(-40), ArmR = rx(80) * rz(-20), ArmL = rx(80) * rz(20) }
		C:move(0, 0.01, C:feet(V(0, up, 0)))
		C:pose(0, 0.01, fold)
		C:still(0, 2.5)
		C:pose(1.75, 2.15, with(fold, { Head = rx(-8) * ry(24) }), "inOut")
		C:move(2.75, 3.15, C:feet(V(0, H * 0.02, 0)), "in")
		C:pose(2.75, 3.0, with(fold, { WingR = rz(-20), WingL = rz(20), LegR = rx(30), LegL = rx(30) }), "out")
		C:pose(3.15, 3.35, { Torso = rx(-24), Body = rx(-16), Head = rx(-10), WingR = rz(-20), WingL = rz(20) }, "out")
		C:move(3.3, 3.9, IDENT, "smooth")
		C:pose(3.6, 4.2, { WingR = rz(52), WingL = rz(-52), Head = rx(6), Torso = rx(6), Body = rx(8) }, "out")
		C:pose(4.35, 4.6, ROAR, "out")
		-- the shell: long panes round her, meeting above and below
		local panes = {}
		local n = if C.low then 6 else 10
		local mid = f + UP * (up + H * 0.5)
		for ring = 0, 1 do
			for i = 1, n do
				local a = (i + ring * 0.5) / n * 2 * pi
				local d = V(cos(a), 0, sin(a))
				local lean = if ring == 0 then 24 else -24
				local p = mid + d * (C.R * 0.62 + 1.5) + UP * (H * (if ring == 0 then 0.3 else -0.3))
				-- (each a facet that comes to a point, up above and down below: two wedges, their tall backs together)
				local cf = CFrame.lookAt(p, p + d) * rx(-lean) * rz(ring * 180)
				for s = -1, 1, 2 do
					table.insert(panes, { b = C:block(V(0.24, H * 0.66, H * 0.12), cf * F(s * H * 0.06, 0, 0) * ry(-s * 90), glass:Lerp(WHITE, (s + 1) * 0.09), M.Glass, "WedgePart", 0.36), d = d })
				end
			end
		end
		C:block(V(0.3, H * 2, 0.3), F(mid + UP * (H * 1.6)), edge, M.Neon, nil, 0.4)
		C:shot(1.5, C:out(1.1, 0.35, 0.08), C:out(1.0, 0.28, 0.08), C:p(0.2, 0, 0.3), mid, { ease = "inOut", fov = { 60, 54 } })
		C:shot(1.25, C:out(0.95, -0.3, 1.0), C:out(0.8, -0.2, 1.1), mid, mid + UP * (H * 0.2), { ease = "smooth", fov = { 50, 42 } })
		C:shot(0.85, C:out(1.3, 0.5, 0.06), C:out(1.25, 0.46, 0.08), mid - UP * (H * 0.2), C:p(0, 0, 0.4), { ease = "in", fov = { 68, 62 }, roll = { 4, 0 } })
		C:shot(1.45, C:out(1.2, -0.14, 0.07), C:out(1.05, -0.1, 0.14), C:p(0, 0, 0.5), C:p(0, 0, 0.62), { ease = "out", fov = { 64, 56 } })
		C:finish(4.45)
		C.each = function(t: number)
			C:lights(if t < 2.8 then 0.4 else 0.4 + 0.6 * clamp01((t - 3.0) / 0.8))
			C:eyes(if t < 1.8 then 0 else clamp01((t - 1.8) / 0.15))
		end
		cold(C, 2.8, rgb(206, 236, 232))
		C:at(0, function()
			C.key = C:lamp(mid + UP * (H * 0.5), glass, H * 1.8, 2.4)
			C:sound("holy.chime", mid)
		end)
		for i = 0, 2 do
			C:at(1.8 + i * 0.3, function()
				C:sound("frost.cracks", mid, { rank = 2, volume = 0.4 + i * 0.15 })
				C:shards(mid - UP * (H * 0.5), 5, H * 0.04, glass, M.Glass, UP * -4, H * 0.2)
			end)
		end
		C:at(2.75, function()
			C.broke = true
			for _, q in panes do
				C:throw(q.b, q.d * C.rng:NextNumber(14, 40) + UP * C.rng:NextNumber(-4, 16), 6, 3.6)
			end
			C:sound("frost.shatter", mid)
			C:shake(0.5)
			C:fx("impactFrame", mid, { C.model })
			C:fx("sparks", mid, H * 0.8)
		end)
		C:at(3.15, function()
			C:sound("boss.crash", f)
			C:shake(0.8)
			C:fx("blow", f, 5, { R = math.min(22, H * 0.7), quiet = true })
		end)
		show(C, 4.45, { ground = false })
	end

	-- ══ HAERYUN, THE CINDER DRAKE (Jeju): THE CRATER BREATHES ════════════════════════════
	-- The lake at the bottom of the crater has no fish in it and is warm to the hand. It begins to
	-- steam, then it glows, then two horns come up through the middle of it, a street apart.
	S.crater = function(C)
		local H, f = C.H, C.foot
		local hot, stone = rgb(255, 120, 44), rgb(46, 40, 42)
		local R = math.max(C.R * 1.35, H * 0.8)
		C:move(0, 0.01, C:feet(V(0, -H * 1.16, 0)))
		C:pose(0, 0.01, { Head = rx(-10), WingR = rz(-56), WingL = rz(56), ArmR = rx(20), ArmL = rx(20) })
		C:move(1.55, 2.35, C:feet(V(0, -H * 0.72, 0)), "smooth")
		C:still(0, 2.6)
		C:pose(2.35, 2.65, { Head = rx(12), WingR = rz(-56), WingL = rz(56), ArmR = rx(150) * rz(20), ArmL = rx(150) * rz(-20) }, "inOut")
		C:move(2.8, 3.7, IDENT, "inOut")
		C:pose(2.8, 3.3, { Torso = rx(-26), Head = rx(-10), WingR = rz(-40), WingL = rz(40), ArmR = rx(60) * rz(44), ArmL = rx(60) * rz(-44) }, "inOut")
		C:pose(3.6, 4.1, { Torso = rx(4), Head = rx(4), WingR = rz(50), WingL = rz(-50), ArmR = rx(10) * rz(40), ArmL = rx(10) * rz(-40) }, "out")
		C:pose(4.4, 4.65, with(ROAR, { WingR = rz(62), WingL = rz(-62) }), "out")
		local lake = C:round(V(1, 0.4, 1), F(f + UP * 0.06), rgb(24, 62, 74), M.Glass, 0.08, "pool") -- (its glass hides what is see-through behind it)
		local under = C:round(V(1, 0.3, 1), F(f + UP * 0.02), hot, M.Neon, nil, "pool")
		C:shot(1.55, C:out(1.35, 0.6, 0.5), C:out(1.2, 0.5, 0.36), C:p(0, 0, 0), C:p(0, 0, 0.05), { ease = "linear", fov = { 58, 52 } })
		C:shot(1.2, C:out(1.05, -0.14, 0.05), C:out(0.95, -0.1, 0.06), C:p(0, 0, 0.12), C:p(0, 0, 0.24), { ease = "smooth", fov = { 48, 42 } })
		C:shot(1.05, C:out(1.3, 0.5, 0.06), C:out(1.24, 0.42, 0.1), C:p(0, 0, 0.3), C:p(0, 0, 0.62), { ease = "out", fov = { 68, 62 }, roll = { -4, 0 } })
		C:shot(1.25, C:out(1.22, -0.12, 0.07), C:out(1.1, -0.06, 0.13), C:p(0, 0, 0.6), C:p(0, 0, 0.66), { ease = "out", fov = { 62, 56 } })
		C:finish(4.5)
		C.each = function(t: number)
			local boil = clamp01((t - 0.4) / 2)
			local gone = clamp01((t - 2.8) / 0.7)
			if lake then
				local w = R * 2 * (1 - gone * 0.25)
				lake.Size = V(w, 0.4 + 0.3 * boil * sin(t * 17), w)
				lake.Transparency = 0.08 + 0.5 * boil + 0.42 * gone
			end
			if under then
				local w = R * 1.9 * (0.3 + 0.7 * boil)
				under.Size = V(w, 0.3, w)
				under.Color = rgb(90, 22, 12):Lerp(hot, boil * (1 - 0.5 * clamp01((t - 3.9) / 1)))
			end
			C:lights(if t < 2.8 then 0.5 else 0.5 + 0.5 * clamp01((t - 2.9) / 0.7))
			C:eyes(if t < 2.3 then 0 else clamp01((t - 2.3) / 0.2))
			if C.key then
				C.key.Brightness = 4 * boil * (0.85 + 0.15 * sin(t * 11))
			end
		end
		grade(C, { { 0, -0.03, -0.2, 0.14, rgb(212, 224, 236), 0.4 }, { 1.6, -0.05, -0.1, 0.18, rgb(255, 226, 206), 0.45 }, { 3.0, -0.02, 0, 0.2, rgb(255, 220, 196), 0.4 }, { 4.2, 0, 0, 0.12, WHITE, 0.2 } })
		C:at(0, function()
			C.key = C:lamp(f + UP * (H * 0.18), hot, H * 2.2, 0)
			C:sound("wind.night", f)
		end)
		-- (steam: soft puffs off the water, more and higher as it heats)
		for i = 0, if C.low then 3 else 9 do
			C:at(0.5 + i * (if C.low then 0.6 else 0.24), function()
				local a = i * 2.4
				C:fx("dust", f + V(cos(a), 0, sin(a)) * (R * (0.25 + 0.06 * i)) + UP * 0.6, H * (0.12 + 0.02 * i), { n = 4, life = 1.1, alpha = 0.4 })
			end)
		end
		for i = 0, 4 do
			C:at(0.4 + i * 0.35, function()
				C:sound(if i < 3 then "water.bubble" else "fire.sizzle", f)
				C:shake(0.05 + i * 0.05)
			end)
		end
		C:at(2.7, function()
			for s = -1, 1, 2 do
				C:sound("heavy.hit", C:p(0.2, s * 0.4, 0))
				C:fx("ground", C:p(0.3, s * 0.42, 0), H * 0.2)
			end
			C:shake(0.4)
		end)
		C:at(2.95, function()
			C:sound("water.boom", f)
			C:sound("fire.explode", f)
			C:shake(0.8)
			C:fx("impactFrame", C:p(0, 0, 0.4), { C.model })
			C:fx("blow", f, 5, { R = math.min(24, H * 0.8), quiet = true })
			C:shards(f + UP * 2, 22, H * 0.05, stone:Lerp(hot, 0.3), M.CrackedLava, UP * 44, R * 0.6)
		end)
		show(C, 4.5, { ground = false })
	end

	-- ══ A WORLD BOSS: UP THROUGH THE STREET ═════════════════════════════════════════════
	-- The road heaves. Its head and shoulders come through all at once, and it stops there and looks at the
	-- city. Then it climbs out, and out, over the roofs. (The server lifts it by Entrances.rise; here it is
	-- lifted by the same rule every frame, so it never comes up in steps.)
	S.street = function(C)
		local H, f, model = C.H, C.foot, C.model
		local up = C.info.rise
		local hold, late, share = up.hold, up.late, up.share
		local when = up.marks
		local T1 = math.max(0.45, hold * when.burst - late)
		local T2 = math.max(T1 + 0.8, hold * when.climb - late)
		local T3 = math.max(T2 + 0.9, hold - late)
		local stone, tint = rgb(74, 72, 76), C.hue
		local W = math.max(C.R, H * 0.3)
		local full = f.Y + up.root
		local turn = C.root.CFrame.Rotation
		-- (built while it is still down there: everything is framed for where it is going to stand)
		C.lifted = UP * (full - C.root.CFrame.Position.Y)
		local glow = C:round(V(1, 0.3, 1), F(f + UP * 0.05), tint, M.Neon, 1, "glow")
		C:shot(T1, C:out(1.0, 0.52, 0.06), C:out(0.86, 0.46, 0.05), C:p(0, 0, 0.03), C:p(0, 0, 0.08), { ease = "smooth", fov = { 56, 46 }, roll = { -3, 0 } })
		C:shot(T2 - T1, C:out(0.82, -0.36, 0.05), C:out(1.12, -0.4, 0.1), C:p(0, 0, 0.2), C:p(0, 0, 0.34), { ease = "out", fov = { 74, 58 } })
		-- (over your shoulder, if you can see it from there: it is as big as it is because you're that small)
		local me = C.S.me
		local to = (f - me) * V(1, 0, 1)
		local far = to.Magnitude
		local eye, seen = nil, false
		if far > H * 0.8 and far < H * 4 + 60 then
			local w = to.Unit
			eye = me - w * 8 + w:Cross(UP) * 3.2 + UP * 1.4
			local aim = f + UP * (H * 0.6) - eye
			seen = C:room(eye, aim.Unit, aim.Magnitude) > aim.Magnitude * 0.8
		end
		if seen and eye then
			C:shot(T3 - T2, eye, eye + UP * 0.8, C:p(0, 0, 0.42), C:p(0, 0, 0.62), { ease = "inOut", fov = { 60, 66 } })
		else
			C:shot(T3 - T2, C:out(1.55, 0.6, 0.05), C:out(1.7, 0.5, 0.06), C:p(0, 0, 0.36), C:p(0, 0, 0.56), { ease = "inOut", fov = { 62, 66 }, roll = { 4, 0 } })
		end
		C:finish(T3, { face = 0.6, name = 1.0, back = 0.6 })
		C.lifted = nil
		C.each = function(t: number)
			local k = (t + late) / hold
			if k < 1 then
				pcall(function()
					(model :: any):PivotTo(F(f.X, full - (up.tall + 1) * (1 - share(k)), f.Z) * turn)
				end)
			end
			if glow then
				local w = W * 2.1 * (0.2 + 0.8 * clamp01(t / T1))
				glow.Size = V(w, 0.3, w)
				glow.Transparency = if t < T1 then 1 - 0.75 * ease(t / T1) * (0.8 + 0.2 * sin(t * 23)) else 0.25 + 0.75 * clamp01((t - T1) / 0.7)
			end
			if C.key then
				C.key.Brightness = if t < T1 then 5 * ease(t / T1) else 5 * (1 - 0.6 * clamp01((t - T1) / 1.5))
			end
			C:lights(if t < T1 then 0.35 else 0.35 + 0.65 * clamp01((t - T2) / 0.8))
		end
		grade(C, { { 0, -0.03, -0.15, 0.12, rgb(226, 226, 240), 0.4 }, { T1, -0.02, -0.05, 0.2, rgb(255, 232, 216), 0.35 }, { T3, 0, 0, 0.14, WHITE, 0.2 } })
		C:at(0, function()
			C.key = C:lamp(f + UP * (H * 0.12), tint, H * 1.6, 0)
			C:cracks(f, tint, W * 1.5, 12)
		end)
		for i = 0, 3 do
			C:at(T1 * i / 4, function()
				local a = i * 2.2
				C:sound("heavy.hit", f)
				C:shake(0.12 + i * 0.1)
				C:fx("dust", f + V(cos(a), 0, sin(a)) * (W * 0.6), H * 0.14)
				C:shards(f + V(cos(a), 0, sin(a)) * (W * 0.5) + UP, 4, H * 0.03, stone, M.Asphalt, UP * 26, W * 0.3)
			end)
		end
		-- its head and shoulders are through
		C:at(T1, function()
			C:sound("gate.break", f)
			C:sound("fire.explode", f)
			C:shake(1.1)
			C:fx("impactFrame", C:p(0, 0, 0.25), { model })
			C:fx("ring", f, H * 1.3)
			C:fx("ground", f, H * 0.8)
			C:fx("dust", f + UP * 2, H * 0.5)
			C:shards(f + UP * 2, 26, H * 0.06, stone, M.Asphalt, UP * (30 + H * 0.7), W * 0.8)
			C:cracks(f, tint, W * 2.6, 18)
		end)
		C:at(T1 + 0.45, function()
			C:sound("boss.growl", C:p(0, 0, 0.4))
		end)
		-- a hand on the road, the other, and the rest of it
		for i = 0, 1 do
			C:at(T2 + i * (T3 - T2) * 0.36, function()
				local at = C:p(0.16, if i == 0 then 0.34 else -0.34, 0)
				C:sound("heavy.hit", at)
				C:shake(0.5)
				C:fx("ground", at, H * 0.26)
				C:fx("dust", at, H * 0.3)
				C:shards(at + UP, 6, H * 0.035, stone, M.Asphalt, UP * 30, H * 0.1)
			end)
		end
		show(C, T3, { loud = 1.8, shake = 0.9 })
	end
end
