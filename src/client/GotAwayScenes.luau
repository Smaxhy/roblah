--[[
	THE ONE THAT GOT AWAY ON CAMERA (BitLeveling, client). client/BossStagings takes these in; the same kit and
	rules as every other way in (docs/HANDOFF 20). The server names them (server/HunterLive/GotAway):

		ga_e     the boss is down, and something else comes in: each in its own way (WAY below)
		ga_d     it hits a hall you were fighting in: no time to look at it for long
		ga_c     it stands over somebody of yours, at the far end
		ga_b     its den, and it was waiting
		ga_watch it was there all the time: over your shoulder, in the dark, while you read what it left
		ga_ahead the chase: it goes through the far door, with who it has (d.carried, d.carry)
		ga_take  it has what it wanted, or it has had enough: it goes, and looks back once
		ga_end   its den, afterwards: d.fin (ended, freed, third)

	d.ga says which of the twelve (Games/BitLeveling/GotAwayWho).
]]
local Veil = require(script.Parent:WaitForChild("GotAwayFight")) :: any
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin = math.rad, math.sin
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local IDENT = CFrame.identity
local GOLD, RED = rgb(246, 204, 96), rgb(206, 52, 58) -- art: a locket and its ribbon
local COLD, WARM = rgb(196, 208, 238), rgb(255, 222, 178) -- art: the light in the hall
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

-- how each of them comes in, and what it does with its face to you
local WAY = {
	latchkey = { way = "stalk", side = 0.7, sounds = "chain.clink", tint = COLD, act = "tilt" },
	threecount = { way = "march", sounds = "heavy.hit", tint = rgb(204, 214, 246), act = "stand" },
	thankyou = { way = "stroll", sounds = "heavy.hit", tint = WARM, act = "bow", face = { down = 0.1, wide = 1.25 } },
	shears = { way = "hang", sounds = "metal.clang", tint = rgb(214, 226, 214), act = "tilt", face = { down = 0.02, wide = 2 } },
	sayagain = { way = "swoop", sounds = "flier.flap", tint = COLD, act = "peck" },
	doorstep = { way = "wall", sounds = "boss.debris", tint = WARM, act = "slow" },
	sevenlights = { way = "stalk", side = -0.5, sounds = "bell.ring", tint = rgb(255, 226, 186), act = "bow" },
	raincoat = { way = "drop", sounds = "water.boom", tint = rgb(186, 214, 236), act = "chuckle" },
	nobody = { way = "march", sounds = "metal.clang", tint = rgb(200, 224, 246), act = "salute" },
	tumbledown = { way = "drop", limp = true, sounds = "plant.creak", tint = rgb(246, 222, 206), act = "jerk" },
	nib = { way = "run", sounds = "goblin.stutter", tint = WARM, act = "boast" },
	sunday = { way = "wall", sounds = "heavy.hit", tint = rgb(222, 226, 246), act = "yawn" },
}
local function wayOf(C: any): any
	local w = WAY[(C.d and C.d.ga) or ""] or WAY.latchkey
	C.faceAt = w.face
	return w
end

-- its legs, whatever it has: two, four or six
local function step(swing: number, extra: any?): any
	local o = { LegR = rx(swing), LegL = rx(-swing), LegR1 = rx(swing), LegL1 = rx(-swing), LegR2 = rx(-swing), LegL2 = rx(swing), LegR3 = rx(swing), LegL3 = rx(-swing), Body = rz(swing * 0.12) }
	for k, v in extra or {} do
		o[k] = v
	end
	return o
end
local function walks(C: any, t0: number, t1: number, steps: number, swing: number, extra: any?, sound: string?, loud: number?)
	local d = (t1 - t0) / steps
	for i = 1, steps do
		C:pose(t0 + (i - 1) * d, t0 + i * d, step(if i % 2 == 0 then swing else -swing, extra))
		if sound then
			C:at(t0 + i * d, function()
				C:sound(sound, C.foot, { volume = loud or 0.9, pitch = 0.9 + (i % 3) * 0.06 })
			end)
		end
	end
	C:pose(t1, t1 + 0.22, {})
end
-- a piece of the hall that comes between the lens and its head is seen through as long as it is there (a paper crane, a
-- beam: what doesn't stop a camera, so no shot goes round it)
local function clearWay(C: any)
	local was = C.each
	local gone: { [any]: number } = {}
	local ignore = { C.model }
	pcall(function()
		for _, p in game:GetService("Players"):GetPlayers() do
			table.insert(ignore, p.Character)
		end
	end)
	C.each = function(t: number, dt: number)
		if was then
			was(t, dt)
		end
		pcall(function()
			local eye, head = workspace.CurrentCamera.CFrame.Position, C.lookOn or C:where("Head")
			local list = table.clone(ignore)
			for _ = 1, 4 do
				local p = RaycastParams.new()
				p.FilterType = Enum.RaycastFilterType.Exclude
				p.FilterDescendantsInstances = list
				local hit = workspace:Raycast(eye, head - eye, p)
				if not hit then
					break
				end
				table.insert(list, hit.Instance)
				local size = hit.Instance.Size
				if math.max(size.X, size.Y, size.Z) < 60 then
					gone[hit.Instance] = t + 0.3
					Veil.veil(hit.Instance, 0.88)
				end
			end
		end)
		for q, till in gone do
			if t > till then
				gone[q] = nil
				Veil.unveil(q)
			end
		end
	end
	table.insert(C.P.cleanup, function()
		for q in gone do
			Veil.unveil(q)
		end
	end)
end
local function lands(C: any, t: number, hard: number, water: boolean?)
	C:at(t, function()
		C:sound("heavy.hit", C.foot)
		C:fx("ring", C.foot + UP * 0.2, C.H * (0.7 + hard * 0.5))
		C:shake(0.35 + hard * 0.35)
		for i = 0, if C.low then 3 else 7 do
			local a = i * 0.9
			C:fx("dust", C.foot + V(math.cos(a), 0, sin(a)) * (C.H * 0.42) + UP * 0.8, C.H * 0.14, { n = 4, life = 0.9, alpha = 0.5, color = if water then rgb(196, 222, 240) else nil })
		end
	end)
end

-- what it does as you look it in the face, from t to about t + 1.1
local ACT: { [string]: (any, number) -> () } = {
	tilt = function(C, t)
		C:pose(t, t + 0.4, { Head = rz(20) * rx(-4) }, "out")
		C:pose(t + 0.75, t + 1.05, { Head = rz(-12) }, "inOut")
	end,
	stand = function(C, t)
		C:pose(t, t + 0.3, { Torso = rx(6), Head = rx(8), ArmR = rx(38) * rz(20), ArmL = rx(-10) }, "out")
		C:pose(t + 0.6, t + 0.85, { Torso = rx(-10), Head = rx(-4), Jaw = rx(16), ArmR = rx(14) }, "in")
	end,
	bow = function(C, t)
		C:pose(t, t + 0.45, { Torso = rx(-26), Body = rx(-8), Head = rx(-24), ArmR = rx(46) * rz(-24), ArmL = rx(-24) * rz(-26), LegR1 = rx(24), ShinR1 = rx(-20) }, "inOut")
		C:pose(t + 0.75, t + 1.1, { Torso = rx(0), Head = rx(4) }, "inOut")
	end,
	peck = function(C, t)
		C:pose(t, t + 0.1, { Head = rz(26) * ry(14) }, "out")
		C:pose(t + 0.42, t + 0.5, { Head = rz(-24) * ry(-18), Jaw = rx(14) }, "out")
		C:pose(t + 0.8, t + 0.88, { Head = rz(6), Jaw = rx(30) }, "out")
	end,
	slow = function(C, t)
		C:pose(t, t + 0.9, { Head = rx(14), Jaw = rx(10) }, "inOut")
	end,
	chuckle = function(C, t)
		for i = 0, 3 do
			C:pose(t + i * 0.24, t + i * 0.24 + 0.1, { Body = rx(5), Head = rx(9), Jaw = rx(24), ArmR = rz(16), ArmL = rz(-16) }, "out")
			C:pose(t + i * 0.24 + 0.1, t + i * 0.24 + 0.22, { Body = rx(-3), Head = rx(-3), Jaw = rx(6) }, "in")
		end
	end,
	salute = function(C, t)
		C:pose(t, t + 0.28, { Torso = rx(4), Head = rx(2), ArmR = rx(118) * rz(-18), ArmL = rx(0) }, "out")
		C:pose(t + 0.8, t + 1.05, { ArmR = rx(20) * rz(16) }, "in")
		C:at(t + 0.28, function()
			C:sound("metal.clang", C:where("Head"), { volume = 0.8, pitch = 1.25 })
		end)
	end,
	jerk = function(C, t)
		-- (a joint at a time, and not on the beat)
		C:pose(t, t + 0.06, { Head = rz(30), Torso = rx(-20) })
		C:pose(t + 0.3, t + 0.36, { Head = rz(-34) * rx(10), Torso = rx(-8), ArmR = rx(80) * rz(30) })
		C:pose(t + 0.44, t + 0.5, { Head = rz(12), Torso = rx(4) * rz(8), ArmR = rx(80) * rz(30), ArmL = rx(70) * rz(-40) })
		C:pose(t + 0.9, t + 0.96, { Head = rz(-6), Torso = rx(6), ArmR = rx(120) * rz(40), ArmL = rx(120) * rz(-40), Jaw = rx(20) })
	end,
	boast = function(C, t)
		C:pose(t, t + 0.18, { Torso = rx(10), Head = rx(14), Jaw = rx(26), ArmR = rx(150) * rz(16), ArmL = rx(-14) * rz(-34) }, "out")
		C:pose(t + 0.5, t + 0.62, { Torso = rx(-6), Head = rx(-6), Jaw = rx(10), ArmR = rx(60), ArmL = rz(-40) }, "out")
		C:pose(t + 0.8, t + 0.94, { Torso = rx(12), Head = rx(16), Jaw = rx(30), ArmR = rx(160) * rz(20), ArmL = rx(160) * rz(-20) }, "out")
	end,
	yawn = function(C, t)
		C:pose(t, t + 0.7, { Torso = rx(8), Head = rx(26), Jaw = rx(44), LegR1 = rx(18) }, "inOut")
		C:pose(t + 0.85, t + 1.1, { Head = rx(-8), Jaw = rx(4) }, "inOut")
	end,
}

return function(S: any, help: any)
	local grade, show = help.grade, help.show

	-- ── the ways in: each is a road for the body and one shot of it. They all end at `over` ──
	local COME: { [string]: (any, any, number) -> () } = {
		-- out of the dark: its eyes first
		stalk = function(C, w, over)
			local H = C.H
			local s = w.side or 0.6
			C:move(0, 0.01, C:stand(C:p(-2.6, s * 1.5, 0), C.front - C.side * s * 0.4))
			C:move(0.15, over, C:stand(C.foot, C.front), "smooth")
			walks(C, 0.15, over, 5, 22, { Head = rx(-16) }, w.sounds, 0.9)
			C:hide(function()
				return 0
			end)
			C.each = function(t: number)
				C:hide(if t > over - 0.15 then nil else function()
					return clamp01((t - 0.5) / 0.8)
				end)
				C:eyes(clamp01(t / 0.25))
				C:lights(1 - 0.75 * clamp01(t / 0.3) + 0.6 * clamp01((t - over) / 0.4))
			end
			C:shot(over, C:out(1.7, -s * 0.8, 0.16), C:out(1.25, -s * 0.5, 0.2), C:p(-1.6, s * 0.9, 0.45), C:p(0, 0, 0.5), { ease = "smooth", fov = { 44, 50 }, roll = { -3, 0 } })
			C:at(over - 0.05, function()
				C:hide(nil)
				C.key = C:lamp(C:p(0.7, -s * 0.5, 0.9), w.tint, H * 2.6, 2.4)
			end)
		end,
		-- three steps, each of them heard
		march = function(C, w, over)
			local n = 3
			for i = 0, n - 1 do
				local t0 = over * i / n
				local k0, k1 = 1 - i / n, 1 - (i + 1) / n
				C:move(t0, t0 + 0.02, C:stand(C:p(-2.5 * k0, 0, 0), C.front))
				C:move(t0 + over / n * 0.35, t0 + over / n * 0.92, C:stand(C:p(-2.5 * k1, 0, 0), C.front), "in")
				C:pose(t0 + over / n * 0.2, t0 + over / n * 0.9, step(if i % 2 == 0 then 30 else -30, { Torso = rx(-6) * rz(if i % 2 == 0 then 5 else -5) }), "in")
				C:at(t0 + over / n * 0.95, function()
					C:sound(w.sounds, C.foot, { volume = 1.3, pitch = 0.8 + i * 0.1 })
					C:sound("heavy.hit", C.foot, { volume = 0.9 })
					C:shake(0.3 + i * 0.14)
					C:fx("ring", C:p(-2.5 * k1, 0, 0) + UP * 0.2, C.H * (0.5 + i * 0.2))
				end)
			end
			C:pose(over, over + 0.2, {})
			C:shot(over, C:out(0.95, 0.42, 0.06), C:out(0.86, 0.36, 0.09), C:p(-2.2, 0, 0.4), C:p(0, 0, 0.62), { ease = "smooth", fov = { 58, 62 } })
		end,
		-- no hurry at all
		stroll = function(C, w, over)
			C:move(0, 0.01, C:stand(C:p(-1.5, 1.7, 0), C.front * 0.4 - C.side))
			C:move(0.05, over, C:stand(C.foot, C.front), "smooth")
			walks(C, 0.05, over, 5, 20, { Torso = rx(3), Head = ry(8) }, w.sounds, 0.5)
			C:shot(over, C:out(1.8, -0.5, 0.42), C:out(1.45, -0.36, 0.5), C:p(-0.9, 0.9, 0.5), C:p(0, 0, 0.55), { ease = "smooth", fov = { 46, 44 } })
		end,
		-- head down, on a thread
		hang = function(C, w, over)
			local H = C.H
			C:move(0, 0.01, C:feet(V(0, H * 2.3, 0), rz(180)))
			C:move(0.1, over * 0.66, C:feet(V(0, H * 1.32, 0), rz(180)), "out")
			C:pose(0, 0.3, { LegR1 = rx(-40), LegL1 = rx(-40), ArmR = rx(40), ArmL = rx(40) })
			C:move(over * 0.74, over, IDENT, "in")
			C:pose(over * 0.74, over, {}, "in")
			local a, b = C:p(0, 0, 2.6), C:p(0, 0, 1.2)
			local line = C:round(V(0.12, (a - b).Magnitude, 0.12), F((a + b) / 2), WHITE, Enum.Material.SmoothPlastic, 0.25)
			C.each = function(t: number)
				if line and t > over * 0.76 then
					line.Transparency = 1
				end
			end
			C:at(0.05, function()
				C:sound("metal.clang", C:p(0, 0, 1), { volume = 0.6, pitch = 1.7 })
			end)
			C:at(over * 0.6, function()
				C:sound("metal.clang", C:p(0, 0, 1), { volume = 0.9, pitch = 1.5 })
			end)
			lands(C, over, 0.4)
			C:shot(over, C:out(0.95, 0.2, 0.5), C:out(0.9, 0.14, 0.52), C:p(0, 0, 1.25), C:p(0, 0, 0.6), { ease = "smooth", fov = { 54, 58 }, roll = { 0, 4 } })
		end,
		-- down out of the roof, over your head
		swoop = function(C, w, over)
			C:move(0, 0.01, C:stand(C:p(2.8, -0.8, 1.9), C.front * -1))
			C:move(0.02, over * 0.55, C:stand(C:p(-1.4, 0.4, 1.1), C.front * -1), "in")
			C:move(over * 0.56, over * 0.58, C:stand(C:p(-1.4, 0.4, 1.1), C.front))
			C:move(over * 0.58, over, IDENT, "out")
			for i = 0, 5 do
				local t = i * over / 6
				C:pose(t, t + over / 12, { WingR = rz(46), WingL = rz(-46), WingR1 = rz(46), WingL1 = rz(-46), LegR = rx(40), LegL = rx(40) })
				C:pose(t + over / 12, t + over / 6, { WingR = rz(-30), WingL = rz(30), WingR1 = rz(-30), WingL1 = rz(30), LegR = rx(20), LegL = rx(20) })
				C:at(t, function()
					C:sound("flier.flap", C.foot, { volume = 1.1, pitch = 0.7 })
				end)
			end
			C:pose(over, over + 0.2, {})
			lands(C, over, 0.1)
			C:shot(over * 0.55, C:out(1.9, 0.3, 0.1), C:out(1.8, 0.3, 0.1), C:p(2, -0.6, 1.8), C:p(-1.2, 0.3, 1.2), { ease = "linear", fov = { 66, 60 }, roll = { 10, -4 } })
			C:shot(over * 0.45, C:out(1.2, 0.4, 0.3), C:out(1.1, 0.34, 0.34), C:p(-0.8, 0.2, 0.9), C:p(0, 0, 0.55), { ease = "out", fov = { 56, 52 } })
		end,
		-- through the wall, slowly, as if it weren't there
		wall = function(C, w, over)
			local H = C.H
			local from = C:p(-2.3, 0.3, 0)
			C:move(0, 0.01, C:stand(from, C.front))
			C:move(0.25, over, C:stand(C.foot, C.front), "smooth")
			walks(C, 0.25, over, 3, 16, { Torso = rx(-4) }, nil)
			for i = 1, 3 do
				C:at(0.25 + (over - 0.25) * i / 3, function()
					C:sound("heavy.hit", C.foot, { volume = 1.2, pitch = 0.7 })
					C:shake(0.4)
					C:fx("ring", C:p(-2.3 * (1 - i / 3), 0, 0) + UP * 0.2, H * 0.6)
				end)
			end
			C:at(0.05, function()
				C:sound("boss.debris", from)
				C:shake(0.6)
				C:shards(from + UP * H * 0.5, 26, H * 0.06, rgb(112, 108, 104), Enum.Material.Slate, C.front * 34 + UP * 14, H * 0.5)
				for i = 0, if C.low then 3 else 8 do
					C:fx("dust", from + C.side * ((i - 4) * H * 0.16) + UP * (H * 0.2 * (i % 3)), H * 0.2, { n = 5, life = 1.3, alpha = 0.6 })
				end
			end)
			C:shot(over, C:out(1.5, -0.55, 0.1), C:out(1.25, -0.4, 0.12), C:p(-1.7, 0.2, 0.55), C:p(0, 0, 0.62), { ease = "smooth", fov = { 60, 58 }, roll = { 3, 0 } })
		end,
		-- from very high up
		drop = function(C, w, over)
			local H = C.H
			local hit = over * 0.62
			local limp = w.limp == true
			C:move(0, 0.01, C:feet(V(0, H * 3.4, 0), if limp then rz(38) else IDENT))
			C:move(hit * 0.45, hit, C:feet(V(0, 0, 0), if limp then rz(-14) else IDENT), "in")
			C:move(over * 0.86, over, IDENT, "out")
			C:pose(0, 0.02, if limp then { ArmR = rx(150), ArmL = rx(130), LegR = rx(30), LegL = rx(-24), Head = rz(34) } else { LegR = rx(-40), LegL = rx(-40), LegR2 = rx(-40), LegL2 = rx(-40) })
			C:pose(hit - 0.02, hit + 0.08, if limp then { Torso = rx(-50), Head = rx(-40) * rz(20), ArmR = rx(20) * rz(40), ArmL = rx(10) * rz(-50) } else { Torso = rx(-20), Body = rx(-6), Head = rx(-10) }, "out")
			C:pose(over * 0.86, over, {}, "out")
			lands(C, hit, 0.8, not limp)
			C:at(hit, function()
				C:sound(w.sounds, C.foot, { volume = 1.2 })
			end)
			C:shot(hit, C:out(1.4, 0.3, 0.08), C:out(1.34, 0.26, 0.08), C:p(0, 0, 0.2), C:p(0, 0, 0.9), { ease = "linear", fov = { 60, 62 } })
			C:shot(over - hit, C:out(1.25, 0.2, 0.2), C:out(1.12, 0.14, 0.3), C:p(0, 0, 0.3), C:p(0, 0, 0.55), { ease = "out", fov = { 56, 50 } })
		end,
		-- a very small thing, a long way off, running
		run = function(C, w, over)
			C:move(0, 0.01, C:stand(C:p(-9, 1.8, 0), C.front - C.side * 0.2))
			C:move(0.05, over * 0.86, C:stand(C:p(0.12, 0, 0), C.front), "linear")
			C:move(over * 0.88, over, IDENT, "out")
			walks(C, 0.05, over * 0.86, 9, 46, { Torso = rx(-16), ArmR = rx(120), ArmL = rx(-40) }, nil)
			C:at(0.1, function()
				C:sound("goblin.stutter", C.foot, { volume = 1 })
			end)
			C:at(over * 0.86, function()
				C:fx("dust", C.foot + UP * 0.5, C.H * 0.4, { n = 6, life = 0.8, alpha = 0.5 })
				C:sound("goblin.growl", C.foot, { volume = 1.1, pitch = 1.3 })
			end)
			C:shot(over, C:out(1.6, 0.4, 0.3), C:out(1.35, 0.28, 0.36), C:p(-6, 1.1, 0.5), C:p(0, 0, 0.6), { ease = "in", fov = { 40, 52 } })
		end,
	}

	-- its face, as it does its own thing. A bow is seen whole: close to, it is only the top of a hat
	local function greets(C: any, w: any, over: number)
		if w.act == "bow" then
			C:frame(over, { what = "whole", yaw = 26, up = -0.2, fill = 0.94 }, { what = "chest", yaw = 16, up = -0.08, fill = 0.8 }, { ease = "out", fov = { 46, 42 } })
		else
			C:frame(over, { what = "face", yaw = 24, up = -0.03, fill = 0.72 }, { what = "face", yaw = 16, up = 0, fill = 0.86 }, { ease = "out", fov = { 42, 38 } })
		end
	end

	S.ga_e = function(C)
		local w = wayOf(C)
		local over, act = 1.75, 3.05
		COME[w.way](C, w, over)
		ACT[w.act](C, over + 0.1)
		greets(C, w, act - over)
		C:at(over + 0.15, function()
			C:sound(w.sounds, C:where("Head"), { volume = 0.8, pitch = 1.1 })
		end)
		C:finish(act)
		grade(C, { { 0, -0.08, -0.4, 0.16, w.tint, 0.55 }, { over, -0.03, -0.22, 0.14, w.tint, 0.4 }, { act, 0, -0.08, 0.14, w.tint, 0.3 }, { act + 1.2, 0, 0, 0.1, WHITE, 0.15 } })
		show(C, act + 0.02, { ground = w.act ~= "bow" })
	end
	-- it is on you already
	S.ga_d = function(C)
		local w = wayOf(C)
		COME[if w.way == "stalk" or w.way == "stroll" or w.way == "march" then "drop" else w.way](C, w, 0.95)
		C:finish(0.95, { back = 0.7, name = 1.1, face = 0.4 })
		grade(C, { { 0, -0.05, -0.3, 0.16, w.tint, 0.5 }, { 1.2, 0, 0, 0.12, WHITE, 0.2 } })
		show(C, 0.97)
	end
	-- it stands over somebody
	S.ga_c = function(C)
		local w = wayOf(C)
		C:pose(0, 0.02, { Torso = rx(-34), Head = rx(-20) })
		C:pose(0.75, 1.15, {}, "inOut")
		C:shot(1.15, C:out(1.9, 0.6, 0.12), C:out(1.5, 0.44, 0.16), C:p(0.2, 0, 0.16), C:p(0, 0, 0.6), { ease = "smooth", fov = { 48, 52 } })
		C:finish(1.15, { back = 0.7, name = 1.15, face = 0.4 })
		grade(C, { { 0, -0.06, -0.3, 0.16, w.tint, 0.5 }, { 1.4, 0, 0, 0.12, WHITE, 0.2 } })
		show(C, 1.17)
	end
	-- its own place. It was waiting
	S.ga_b = function(C)
		local w = wayOf(C)
		local H = C.H
		-- (its back to you, busy with its things; then it hears you)
		C:move(0, 0.01, C:stand(C.foot, C.front * -1))
		C:pose(0, 0.02, { Torso = rx(-24), Head = rx(-18) })
		C:move(1.75, 2.5, IDENT, "smooth")
		C:pose(1.2, 1.6, { Head = rx(6) }, "out")
		C:pose(1.75, 2.5, step(18), "inOut")
		C:pose(2.5, 2.7, {})
		C:shot(1.6, C:out(2.3, 0.7, 0.7), C:out(1.7, 0.42, 0.42), C:p(0, 0, 0.3), C:p(0, 0, 0.5), { ease = "smooth", fov = { 54, 48 } })
		C:shot(1, C:out(1.1, -0.4, 0.1), C:out(1, -0.3, 0.14), C:p(0, 0, 0.45), C:p(0, 0, 0.62), { ease = "out", fov = { 60, 56 }, roll = { -4, 0 } })
		C:at(1.2, function()
			C:sound(w.sounds, C.foot, { volume = 0.9, pitch = 0.9 })
		end)
		greets(C, w, 1)
		ACT[w.act](C, 2.62)
		C:at(2.5, function()
			C:shake(0.35)
			C:sound("heavy.hit", C.foot)
			C.key = C:lamp(C:p(0.8, 0.5, 1), w.tint, H * 2.8, 2.2)
		end)
		C:finish(3.7)
		grade(C, { { 0, -0.1, -0.3, 0.16, w.tint, 0.55 }, { 2.5, -0.03, -0.14, 0.14, w.tint, 0.4 }, { 3.8, 0, 0, 0.12, WHITE, 0.2 } })
		show(C, 3.72)
	end

	-- you, looking at what it left. Then what is behind you
	S.ga_watch = function(C)
		local w = wayOf(C)
		C.leaves = true
		local H, you = C.H, C.S.me
		local hold = (tonumber(C.d.hold) or 3.9) - 0.2
		local back, lit, shape = 0.5, 0.55, 1.15
		local cut = hold - back
		local toward = V(you.X - C.foot.X, 0, you.Z - C.foot.Z)
		toward = if toward.Magnitude > 1 then toward.Unit else C.front
		local side = V(-toward.Z, 0, toward.X)
		-- (from in front of you, low, on the side with room: you are near and at the edge, it is far and in the middle)
		local s = if C:room(you + UP, (toward + side * 0.4).Unit, 12) >= C:room(you + UP, (toward - side * 0.4).Unit, 12) then 1 else -1
		local slim = C.aspect < 1
		-- (a phone held upright has no edge to stand at: there it is seen over your head)
		local eye = you + toward * 8 + (if slim then UP * 3.4 + side * (s * 0.8) else side * (s * 5.3) - UP * 0.4)
		local far = (C.foot - you).Magnitude + 8
		local off = if slim then UP * (far * -0.08) else side * (s * far * -0.07)
		C:shot(cut, eye, eye - toward * 0.8, C:p(0, 0, 0.5) + off, C:p(0, 0, 0.54) + off, { ease = "inOut", fov = if slim then { 58, 48 } else { 46, 37 } })
		C:hide(function()
			return 0
		end)
		C:at(lit, function()
			C:sound(w.sounds, C.foot, { volume = 1, pitch = 0.85 })
		end)
		C:at(shape, function()
			C.key = C:lamp(C:p(-0.7, 0.5, 1.1), w.tint, H * 2.4, 2.6)
		end)
		ACT[w.act](C, shape + 0.5)
		C.each = function(t: number)
			-- (its eyes, then the shape round them; and then not even that)
			local gone = clamp01((t - cut + 0.25) / 0.3)
			C:hide(function()
				return clamp01((t - shape) / 0.6) * (1 - gone)
			end)
			C:eyes(clamp01((t - lit) / 0.2) * (1 - clamp01((t - cut) / 0.25)))
			C:lights(1 - 0.8 * clamp01(t / 0.4) + 0.8 * clamp01((t - cut) / 0.4))
			if C.key then
				C.key.Brightness = 2.6 * (1 - gone)
			end
		end
		C:finish(shape + 0.45, { plain = true, back = back })
		grade(C, { { 0, 0, -0.1, 0.12, w.tint, 0.3 }, { lit, -0.07, -0.35, 0.16, w.tint, 0.55 }, { cut, -0.05, -0.3, 0.16, w.tint, 0.5 }, { hold, 0, 0, 0.1, WHITE, 0.15 } })
		clearWay(C)
	end

	-- whoever it has, for as long as it can be seen: on its back, over its shoulder, under an arm, over its head, by its side
	local function carries(C: any, who: any, how: string, facing: (number) -> Vector3, seen: (number) -> number)
		local parts = {}
		for _, p in who:GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(parts, p)
			end
		end
		local was = C.each
		C.each = function(t: number, dt: number)
			if was then
				was(t, dt)
			end
			if not who.Parent then
				return
			end
			local f = facing(t)
			local right = f:Cross(UP).Unit
			local j = C:joint("Torso") or C:joint("Body")
			local at, size = C:where("Torso"), if j and j.Part1 then j.Part1.Size else V(4, 4, 4)
			local cf
			if how == "back" then
				local p = at + UP * (size.Y * 0.2 + 0.9) - f * (size.Z * 0.24)
				cf = CFrame.lookAt(p, p + f)
			elseif how == "shoulder" then
				-- (sitting on it)
				local p = at + UP * (size.Y * 0.5 + 1.5) - right * (C.H * 0.24) + f * 0.8
				cf = CFrame.lookAt(p, p + f) * rz(8 + sin(t * 7) * 4)
			elseif how == "arm" then
				local p = at + right * (size.X * 0.5 + 0.9) - UP * (size.Y * 0.12) + f * 0.6
				cf = CFrame.lookAt(p, p - UP, f)
			elseif how == "head" then
				local p = C:where("Head") + UP * (C:skull().Y * 0.5 + 2.6)
				cf = CFrame.lookAt(p, p + UP, right)
			else
				local p = V(at.X, C.foot.Y + 3, at.Z) + right * (math.min(C.R, C.H * 0.45) + 2)
				cf = CFrame.lookAt(p, p + f) * rz(sin(t * 9) * 3)
			end
			pcall(function()
				who:PivotTo(cf * who.PrimaryPart.CFrame:Inverse() * who:GetPivot())
				local k = 1 - seen(t)
				for _, p in parts do
					p.LocalTransparencyModifier = k
				end
			end)
		end
	end
	-- down the hall, then close to it: it looks back at you, and takes them through the door
	S.ga_ahead = function(C)
		local w = wayOf(C)
		C.leaves = true
		local H, you = C.H, C.S.me
		local hold = (tonumber(C.d.hold) or 3.6) - 0.2
		local first = C.d.turn ~= 2
		local back = 0.5
		local cut, zoom = hold - back, if first then 0.8 else 0.6
		local toYou = V(you.X - C.foot.X, 0, you.Z - C.foot.Z)
		toYou = if toYou.Magnitude > 1 then toYou.Unit else C.front
		local turn = zoom + (if first then 1.15 else 0.45)
		local eye = you - toYou * 2 + UP * 2
		C:shot(zoom, eye, eye - toYou * 3, C:p(0, 0, 0.45), C:p(0, 0, 0.5), { ease = "in", fov = { 54, 24 } })
		local s = if C:room(C:p(0, 0, 0.4), (C.front + C.side * 0.5).Unit, H * 2) >= C:room(C:p(0, 0, 0.4), (C.front - C.side * 0.5).Unit, H * 2) then 1 else -1
		-- (somebody up on top of it: both of them in the picture, from a little more to the side)
		local over = ({ back = 0.14, shoulder = 0.1, head = 0.22 })[tostring(C.d.carry)] or 0
		local wide, side = 1 + over, s * (if over > 0 then 0.78 else 0.62)
		C:shot(turn - zoom, C:out(1.35 * wide, side, 0.16), C:out(1.25 * wide, side * 0.9, 0.2), C:p(0, 0, 0.52 + over), C:p(0, 0, 0.55 + over), { ease = "out", fov = { 54, 50 } })
		C:shot(cut - turn, C:out(1.3 * wide, side * 0.95, 0.24), C:out(1.6 * wide, s * 0.45, 0.4), C:p(-0.1, 0, 0.55 + over), C:p(-1.6, 0, 0.5 + over), { ease = "smooth", fov = { 50, 44 } })
		if first then
			ACT[w.act](C, zoom + 0.05)
		end
		C:at(zoom, function()
			C:sound(w.sounds, C.foot, { volume = 1, pitch = 0.9 })
			C.key = C:lamp(C:p(0.7, s * 0.6, 1), w.tint, H * 2.6, 2.4)
		end)
		C:move(turn, turn + 0.35, C:stand(C.foot, C.front * -1), "smooth")
		C:move(turn + 0.35, cut + 0.3, C:stand(C:p(-2.3, 0, 0), C.front * -1), "in")
		walks(C, turn + 0.2, cut + 0.1, 3, 26, nil, w.sounds, 0.7)
		local function seen(t: number): number
			return 1 - clamp01((t - cut + 0.3) / 0.35)
		end
		C.each = function(t: number)
			local k = seen(t)
			C:hide(if k < 1 then function()
				return k
			end else nil)
			C:lights(1 - 0.45 * clamp01(t / zoom) + 0.45 * clamp01((t - cut) / 0.4))
		end
		if typeof(C.d.carried) == "Instance" then
			carries(C, C.d.carried, tostring(C.d.carry), function(t: number): Vector3
				return ry(180 * clamp01((t - turn) / 0.35)):VectorToWorldSpace(C.front)
			end, seen)
		end
		C:finish(zoom + 0.35, { plain = true, back = back })
		grade(C, { { 0, 0, -0.1, 0.12, w.tint, 0.3 }, { zoom, -0.04, -0.26, 0.16, w.tint, 0.5 }, { hold, 0, 0, 0.1, WHITE, 0.15 } })
		clearWay(C)
	end

	-- a locket on a ribbon, going from you to it
	local function charm(C: any, t0: number, t1: number)
		local s = math.clamp(C.H * 0.05, 0.5, 1.1)
		local bits = {
			{ C:round(V(1.5, 1.5, 0.5) * s, F(0, -400, 0), GOLD, Enum.Material.Metal), IDENT },
			{ C:round(V(0.6, 0.6, 0.6) * s, F(0, -400, 0), RED, Enum.Material.SmoothPlastic), F(0, 0.05 * s, 0.28 * s) },
			{ C:round(V(0.34, 1.9, 0.18) * s, F(0, -400, 0), RED, Enum.Material.Fabric), F(-0.36 * s, 1.5 * s, 0) * rz(18) },
			{ C:round(V(0.34, 1.9, 0.18) * s, F(0, -400, 0), RED, Enum.Material.Fabric), F(0.36 * s, 1.5 * s, 0) * rz(-18) },
		}
		local lamp = C:lamp(C.S.me, GOLD, 16, 1.6)
		local from = C.S.me + UP * 0.6
		local was = C.each
		C.each = function(t: number)
			if was then
				was(t)
			end
			local k = clamp01((t - t0) / (t1 - t0))
			local soft = k * k * (3 - 2 * k)
			-- (its two ends in the mouth, the locket under it)
			local to = C:where("Head") - UP * (C.H * 0.07 + s * 1.7) + (if C.mouth then C.mouth(t) else C.front) * math.max(C.H * 0.14, C:skull().Z * 0.5)
			local at = from:Lerp(to, soft) + UP * (sin(k * math.pi) * C.H * 0.22)
			local cf = F(at) * ry(t * 260) * rz(sin(t * 7) * 12)
			for _, b in bits do
				if b[1] then
					b[1].CFrame = if t < t0 - 0.02 or (C.goneAt and t > C.goneAt) then F(0, -400, 0) else cf * b[2]
				end
			end
			if lamp and lamp.Parent then
				lamp.Parent.CFrame = F(at)
			end
		end
	end
	S.ga_take = function(C)
		local w = wayOf(C)
		C.leaves = true
		-- (near: who it let go of. The last look is at them)
		local near = if type(C.d.near) == "table" then V(C.d.near[1], C.d.near[2], C.d.near[3]) else nil
		local tail = if near then 1.9 else 0
		local H, hold = C.H, (tonumber(C.d.hold) or 4.6) - 0.3 - tail
		local took = C.d.took == true -- (the first meeting: it takes something)
		local lean = if took then 1.7 else 0.9
		local back = 0.8
		local gone = hold - back
		if took then
			C:pose(0.1, 0.6, { Torso = rx(-22), Head = rx(-10), ArmR = rx(70) }, "out")
			charm(C, 0.25, 1.3)
			C:at(0.25, function()
				C:sound("wind.suck", C.S.me)
			end)
			C:at(1.3, function()
				C:sound("chain.clink", C:where("Head"), { volume = 1, pitch = 1.3 })
				C:fx("ring", C:where("Head"), H * 0.35)
			end)
			C:pose(1.3, 1.6, { Torso = rx(4), Head = rx(8) }, "out")
			C:shot(lean, C:out(1.5, 0.55, 0.5), C:out(1.1, 0.4, 0.56), C:p(0.7, 0.1, 0.4), C:p(0, 0, 0.72), { ease = "smooth", fov = { 54, 46 } })
		else
			-- (hurt: it gives a step, and looks at where)
			C:move(0.05, 0.35, C:stand(C:p(-0.25, 0, 0), C.front), "out")
			C:pose(0.05, 0.3, { Torso = rx(10), Head = rx(16), Jaw = rx(20) }, "out")
			C:pose(0.5, 0.85, { Head = rx(-14) * ry(16) }, "inOut")
			C:at(0.08, function()
				C:shake(0.4)
				C:sound(w.sounds, C.foot, { volume = 1.1, pitch = 0.8 })
			end)
			C:frame(lean, { what = "face", yaw = 26, up = 0, fill = 0.6 }, { what = "face", yaw = 20, up = 0.02, fill = 0.74 }, { ease = "out", fov = { 46, 42 } })
		end
		-- it goes a few steps, stops, and looks back once, with what it took. Then the dark has it
		local turned, stop, away = lean + 0.35, C:p(if took then -1.15 else -0.95, 0.25, 0), hold - back - 0.45
		local look = turned + (if took then 0.95 else 0.6)
		local hf, hy = (C:where("Head") - C.foot):Dot(C.front), C:where("Head").Y - C.foot.Y
		local there = stop - C.front * (hf * 0.85) + UP * hy
		-- (over whichever shoulder has the clearer view)
		local function dir(deg: number): Vector3
			return ry(180 + deg):VectorToWorldSpace(C.front)
		end
		local tall = math.max(H * 0.36, C:skull().Y * 1.4)
		-- (an upright phone sees half as wide: from farther off, and its head in the middle)
		local slim = C.aspect < 1
		local far = tall * (if slim then 3.4 else 2.3)
		local sideOf = if C:room(there, dir(104), far + 4) >= C:room(there, dir(-104), far + 4) then 1 else -1
		C:move(lean, turned, C:stand(if took then C.foot else C:p(-0.25, 0, 0), C.front * -1), "smooth")
		C:move(turned, look, C:stand(stop, C.front * -1), "smooth")
		walks(C, lean + 0.2, look, if took then 4 else 3, 24, nil, w.sounds, 0.7)
		C:pose(look + 0.1, look + 0.5, { Head = ry(sideOf * 92), Torso = ry(sideOf * 20) }, "inOut")
		C:shot(look - lean, C:out(1.2, sideOf * -0.55, 0.16), C:out(0.75, sideOf * -0.5, 0.2), C:p(-0.1, 0, 0.6), C:p(-1, 0.25, 0.56), { ease = "smooth", fov = { 54, 50 } })
		local eye = there + dir(sideOf * 104) * far
		C:shot(hold - back - look, eye + UP * (H * 0.02), there + dir(sideOf * 98) * (far * 0.8) + UP * (H * 0.05), there - UP * (H * 0.05), there - UP * (H * 0.03), { ease = "out", fov = { 46, 42 } })
		if slim then
			local shot = C.P.shots[#C.P.shots]
			local was = shot.move
			shot.move = function(k: number)
				local from, at = was(k)
				local head = C:where("Head")
				return from, V(head.X, at.Y, head.Z)
			end
		end
		C.goneAt = away + 0.2
		if took then
			C.mouth = function(t: number): Vector3
				local body = 180 * clamp01((t - lean) / 0.35)
				local head = sideOf * 96 * clamp01((t - look - 0.1) / 0.4)
				return ry(body + head):VectorToWorldSpace(C.front)
			end
		end
		C:at(look + 0.45, function()
			C:sound(w.sounds, C:where("Head"), { volume = 0.9, pitch = 1.15 })
		end)
		local before = C.each
		C.each = function(t: number)
			if before then
				before(t)
			end
			-- (into the dark it came from)
			local k = clamp01((t - away) / 0.5)
			if k > 0 then
				C:hide(function()
					return 1 - k
				end)
			end
			C:lights(1 - 0.5 * clamp01((t - lean) / 0.5) + 0.5 * clamp01((t - away - 0.3) / 0.5))
		end
		C.key = C:lamp(there + dir(sideOf * 80) * (tall * 1.4) + UP * (H * 0.3), w.tint, H * 2, 1.8)
		if near then
			local to = V(C.S.me.X - near.X, 0, C.S.me.Z - near.Z)
			to = if to.Magnitude > 1 then to.Unit else C.front
			local side = V(-to.Z, 0, to.X)
			-- (from the side with room; near enough that a face is a face)
			local s = if C:room(near + UP, (to + side * 0.45).Unit, 14) >= C:room(near + UP, (to - side * 0.45).Unit, 14) then 1 else -1
			local way = (to + side * (s * 0.45)).Unit
			local cut = hold - back
			C:shot(tail, near + way * 9.5 + UP * 1.6, near + way * 7.2 + UP * 1.5, near + UP * 0.7, near + UP * 0.9, { ease = "out", fov = { 42, 38 } })
			C:at(cut, function()
				C.lookOn = near + way * 1.6 + UP * 0.9
				C:lamp(near + way * 5 + UP * 3.5, WARM, 20, 1.8)
			end)
			C:finish(cut + 0.1, { plain = true, back = back })
		else
			C:finish(look + 0.2, { plain = true, back = back })
		end
		grade(C, { { 0, 0, -0.12, 0.12, w.tint, 0.3 }, { lean, -0.05, -0.3, 0.14, w.tint, 0.5 }, { hold, 0, 0, 0.1, WHITE, 0.15 } })
		clearWay(C)
	end
	-- how it ends, the way you said (d.fin: ended, freed, third)
	S.ga_end = function(C)
		local w = wayOf(C)
		C.leaves = true
		local H, hold = C.H, (tonumber(C.d.hold) or 4.8) - 0.3
		local fin = C.d.fin or "freed"
		local low = { Torso = rx(-30), Body = rx(-6), Head = rx(-26), ArmR = rx(20), ArmL = rx(20), LegR = rx(-20), LegL = rx(-20) }
		C.key = C:lamp(C:p(0.8, 0.6, 1.1), WARM, H * 3, if fin == "ended" then 1.6 else 2.4)
		if fin == "ended" then
			-- it looks at you once. Then it is only lights, going up
			C:pose(0, 0.02, low)
			C:pose(0.5, 0.95, { Torso = rx(-12), Head = rx(8) }, "inOut")
			C:pose(1.7, 2.6, low, "inOut")
			C:frame(0.8, { what = "whole", yaw = 30, up = -0.1, fill = 0.8 }, { what = "whole", yaw = 26, up = -0.12, fill = 0.88 }, { ease = "out", fov = { 48, 46 } })
			C:frame(0.9, { what = "face", yaw = 22, up = -0.1, fill = 0.62 }, { what = "face", yaw = 16, up = -0.06, fill = 0.72 }, { ease = "out", fov = { 44, 40 } })
			C:shot(hold - 1.7 - 0.8, C:out(1.3, 0.5, 0.2), C:out(1.9, 0.4, 0.7), C:p(0, 0, 0.35), C:p(0, 0, 0.9), { ease = "smooth", fov = { 48, 54 } })
			for i = 0, if C.low then 5 else 11 do
				C:at(2.1 + i * 0.12, function()
					local a = i * 2.4
					C:fx("dust", C.foot + V(math.cos(a), 0, sin(a)) * (H * 0.24) + UP * (H * (0.15 + 0.06 * i)), H * 0.05, { n = 4, life = 1.6, alpha = 0.9, color = w.tint })
				end)
			end
			C:at(2, function()
				C:sound("bell.ring", C.foot, { volume = 0.9, pitch = 0.8 })
			end)
			C.each = function(t: number)
				local k = clamp01((t - 2) / 1.3)
				C:hide(if k > 0 then function()
					return 1 - k
				end else nil)
				C:lights(1 - 0.4 * clamp01(t / 0.6) + 0.5 * clamp01((t - 3) / 0.8))
			end
		else
			-- it gets up. The third way: it does what it always does, one last time, and means it
			local up, turn = 1, if fin == "third" then 2.35 else 1.5
			C:pose(0, 0.02, low)
			C:pose(0.35, up, {}, "inOut")
			-- (it was down: seen whole as it gets up, and whatever it does then)
			C:frame(turn, { what = "whole", yaw = 28, up = -0.14, fill = 0.84 }, { what = if w.act == "bow" then "whole" else "chest", yaw = 16, up = -0.1, fill = if w.act == "bow" then 0.94 else 0.8 }, { ease = "smooth", fov = { 48, 44 } })
			if fin == "third" then
				ACT[w.act](C, up + 0.05)
				C:at(up + 0.1, function()
					C:sound(w.sounds, C:where("Head"), { volume = 0.8, pitch = 1.15 })
				end)
			end
			local gone = hold - 0.8
			C:move(turn, turn + 0.4, C:stand(C.foot, C.front * -1), "smooth")
			C:move(turn + 0.4, gone + 0.2, C:stand(C:p(-2.4, -0.5, 0), C.front * -1), "smooth")
			walks(C, turn + 0.2, gone, 4, 20, nil, nil)
			if fin == "third" then
				C:pose(gone - 0.6, gone - 0.3, { Head = ry(-66) }, "inOut")
			end
			C:shot(gone - turn, C:out(1.5, 0.4, 0.2), C:out(1.7, 0.3, 0.34), C:p(-0.3, 0, 0.5), C:p(-1.9, -0.4, 0.45), { ease = "smooth", fov = { 50, 46 } })
			local lamp = C:lamp(C:p(-3, -0.5, 0.6), WARM, H * 4, 0)
			C.each = function(t: number)
				if lamp then
					lamp.Brightness = 3 * clamp01((t - turn) / 0.8)
				end
				local k = clamp01((t - gone + 0.35) / 0.4)
				if k > 0 then
					C:hide(function()
						return 1 - k
					end)
				end
			end
		end
		C:finish(hold - 0.8 - 0.75, { plain = true, back = 0.8 })
		grade(C, { { 0, 0, -0.1, 0.12, WARM, 0.3 }, { 2, 0.02, -0.12, 0.14, WARM, 0.4 }, { hold, 0, 0, 0.1, WHITE, 0.15 } })
		clearWay(C)
	end
end
