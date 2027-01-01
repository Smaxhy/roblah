--[[
	PLAIN THINGS IN PLACE OF THE PARTS THAT AREN'T HERE YET (client/Films/Bridge): blocks where the bridge, the hand and the
	tear will be, with the same calls, so that the Hunter and the lens can be worked on. Goes when the last of them has come.
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Plan = require(script.Parent:WaitForChild("Plan"))
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local A = CFrame.Angles
local K, C = Plan.T, Plan.C
local h, hs = F.h, F.hs
local Stand: any = {}

Stand.Place = { new = function(_: any, X: any): any
	local box = X.pile({ shape = "block", n = 420, mat = "Concrete", fixed = true })
	local R = Plan.ROAD
	return { at = function(_: number, T: number)
		if T >= K.inside then
			return
		end
		box.add(CF(0, -1.5, (R.near + R.far) / 2), V(R.half * 2 + 6, 3, R.near - R.far), C.road)
		for i = -14, 3 do
			for _, x in { -10, 10 } do
				box.add(CF(x, 0.02, i * 26 + 8), V(0.5, 0.05, 11), C.line)
			end
		end
		for _, s in { -1, 1 } do
			box.add(CF(s * R.rail, 4.2, (R.near + R.far) / 2), V(0.7, 0.6, R.near - R.far), C.steel)
			for i = 0, 40 do
				box.add(CF(s * R.rail, 2, R.near - i * 13), V(0.6, 4.4, 0.6), C.steel)
			end
			for _, z in Plan.TOWER.z do
				box.add(CF(s * Plan.TOWER.x, Plan.TOWER.high / 2 - 40, z), V(11, Plan.TOWER.high + 80, 14), C.steel)
			end
			local z0, z1 = Plan.TOWER.z[1], Plan.TOWER.z[2]
			local was
			for i = 0, 16 do
				local k = i / 16
				local p = V(s * Plan.TOWER.x, 24 + (Plan.TOWER.high - 24) * (k * 2 - 1) ^ 2, z0 + (z1 - z0) * k)
				if was then
					box.add(CFrame.lookAt((p + was) / 2, p), V(2.4, 2.4, (p - was).Magnitude), C.steel)
				end
				box.add(CF(p.X, p.Y / 2, p.Z), V(0.35, p.Y, 0.35), C.steel)
				was = p
			end
		end
		for _, z in Plan.TOWER.z do
			box.add(CF(0, Plan.TOWER.high - 12, z), V(80, 12, 10), C.steel)
		end
		box.add(CF(-300, R.water, -600), V(2000, 1, 2000), C.water)
		for i = 1, 150 do
			local a = -2.3 + 2.9 * h(i, 1)
			local far = 520 + 460 * h(i, 2)
			local tall = 90 + 320 * h(i, 3) ^ 2
			box.add(CF(math.sin(a) * far, R.water + tall / 2, -math.cos(a) * far), V(34 + 40 * h(i, 4), tall, 34 + 40 * h(i, 5)), F.mix(rgb(110, 100, 124), C.haze, 0.25 + 0.4 * h(i, 6)))
		end
		local function car(p: Vector3, yaw: number, c: Color3)
			box.add(CF(p) * A(0, yaw, 0) * CF(0, 1.9, 0), V(6.2, 2.2, 14.5), c)
			box.add(CF(p) * A(0, yaw, 0) * CF(0, 3.9, 0.8), V(5.4, 2, 7.5), rgb(40, 44, 54))
		end
		car(Plan.CAR, 0.1, rgb(150, 152, 158))
		for i = 1, 9 do
			car(V(26 * hs(i, 7), 0, -80 - 34 * i), h(i, 8) * 6, F.mix(rgb(120, 60, 50), rgb(160, 160, 166), h(i, 9)))
		end
	end }
end }

Stand.Beyond = { new = function(_: any, X: any): any
	local rock = X.pile({ mesh = "rock1", n = 120, mat = "Slate", fixed = true })
	return { at = function(t: number, _: number, k: number)
		if k <= 0 or k >= 1 then
			return
		end
		for i = 1, 110 do
			local a, r = h(i, 1) * 6.28, 26 + 50 * h(i, 2)
			local s = 5 + 22 * h(i, 3)
			rock.add(CF(Plan.BEYOND + V(math.sin(a) * r, math.cos(a) * r, 20 - i * 3.2)) * A(i, i * 2 + t, 0), V(s, s * 0.6, s), F.mix(rgb(50, 44, 90), C.rim, 0.3 * h(i, 4)))
		end
	end }
end }

-- (the middle of its palm)
local PALM = F.at({
	{ K.burst - 0.06, V(2, 44, -84) }, { K.burst + 0.1, V(5, 50, -48) }, { K.slam - 0.06, V(9, 22, -36), V(0, -240, 20) }, { K.slam, V(9, 5, -33) }, { K.push, V(9, 5, -33) }, { K.push + 0.12, V(9, 5.4, -29) }, { K.lift, V(9, 6, -30) },
	{ K.sweep, V(20, 19, -28) }, { 2.66, V(20, 12, -20), V(-60, -30, 20) }, { K.dodge, V(-2, 8.5, -12), V(-120, 0, 0) }, { 3.05, V(-20, 13, -18) }, { 3.4, V(0, 18, -28) }, { K.turn + 0.1, V(8, 17, -26) }, { K.hit, V(8.5, 15, -28) },
	{ K.blast, V(9, 16, -29) }, { K.thrown, V(8, 30, -36) }, { K.gone, V(3, 58, -84) },
})
Stand.Beast = { new = function(_: any, X: any): any
	local box = X.pile({ shape = "block", n = 40, mat = "Slate", fixed = true })
	local Q: any = {}
	local function wrist(t: number): CFrame
		local p = PALM(t)
		local root = V(2, 48, -80)
		return CFrame.lookAt(p:Lerp(root, 0.3) + V(0, 6, 0), p)
	end
	Q.wrist = wrist
	function Q.claws(t: number): { Vector3 }
		local list = {}
		for i = 1, 4 do
			list[i] = (CF(PALM(t)) * CF(-20 + i * 8, -4, 30)).Position
		end
		return list
	end
	function Q.hurt(t: number): number
		return F.span(K.hit, K.blast, t)
	end
	function Q.at(t: number, T: number)
		if T < K.burst - 0.06 or T > K.gone then
			return
		end
		local palm = CF(PALM(t))
		box.add(palm, V(33, 8, 24), C.hide)
		for i = 1, 4 do
			local f = palm * CF(-20 + i * 8, 1, 12) * A(0, 0.08 * (i - 2.5), 0)
			box.add(f * CF(0, 1, 6), V(6.4, 6, 13), C.scale)
			box.add(f * A(0.5, 0, 0) * CF(0, 2, 17), V(5.6, 5, 11), C.scale)
			box.add(f * A(0.9, 0, 0) * CF(0, 6, 26), V(2.6, 2.6, 14), C.claw)
		end
		local w = wrist(t).Position
		local root = V(2, 48, -84)
		box.add(CFrame.lookAt((w + root) / 2, root), V(24, 24, (root - w).Magnitude), C.hide)
		if T > K.eyes - 0.1 and T < K.lift + 0.4 then
			for i = 1, 5 do
				box.add(CF(2 + 14 * hs(i, 3), 66 + 18 * hs(i, 4), -72), V(4, 1.6, 1), C.eye)
			end
		end
	end
	return Q
end }

Stand.Tear = { new = function(_: any, X: any): any
	local box = X.pile({ shape = "block", n = 60, mat = "Neon", cast = false, fixed = true })
	local gate = Plan.GATE
	local Q: any = {}
	function Q.inside(p: Vector3): boolean
		return p.Z < gate.at.Z
	end
	function Q.glow(_: number): (Color3, number)
		return C.rim, 1
	end
	function Q.at(t: number, T: number)
		if T < K.crack or T >= K.inside then
			return
		end
		local k = F.ease.out3(F.span(K.tear, K.open, t))
		local wide = 0.6 + gate.wide * k
		for i = 0, 19 do
			local y = -1 + (i + 0.5) / 10
			local w = wide * math.sqrt(math.max(0, 1 - y * y)) + 0.4
			local at = CF(gate.at + V(3 * hs(i, 2), y * gate.high / 2, 0)) * A(0, gate.yaw, 0)
			box.add(at, V(w, gate.high / 20, 0.6), C.dark)
			box.add(at * CF(0, 0, -0.4), V(w + 2, gate.high / 20, 0.5), C.rim)
		end
	end
	return Q
end }
return Stand
