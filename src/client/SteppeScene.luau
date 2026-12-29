--[[
	THE HOLLOW RIDER STEPS UP OUT OF THE SALT MIRROR (BitLeveling, client): how the lake's boss comes in
	(client/BossStagings takes it in as `hollow`; the same kit and rules as every other way in, docs/HANDOFF 20).

	The lake is empty. Hoof marks open on the water, one after the other, and come straight at you: nobody makes them.
	From above: a rider, but only in the water, and nothing on it. It stops. It looks up. Then the water lets him
	through, horse and all, and for a moment you see the sky through the ring where his head should be.
]]
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos = math.rad, math.sin, math.cos
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local IDENT = CFrame.identity
local LIGHT, SALT = rgb(130, 196, 255), rgb(240, 247, 255) -- art: light under water, salt
local function rx(d: number): CFrame
	return A(rad(d), 0, 0)
end
local function rz(d: number): CFrame
	return A(0, 0, rad(d))
end
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

return function(S: any, help: any)
	local grade, show = help.grade, help.show
	S.hollow = function(C)
		local H, f = C.H, C.foot
		local View: any = nil
		pcall(function()
			View = require((script.Parent :: any):FindFirstChild("SteppeRiderView"))
		end)
		-- (it comes from behind where he will stand, out of the middle of the lake)
		local from = f - C.front * (H * 7) + C.side * (H * 2.6)
		local way = (f - from) * V(1, 0, 1)
		local dir = way.Unit
		local ARRIVE, STAND, RISE = 1.35, 1.95, 2.0
		C:hide(function()
			return 0
		end)
		C:move(0, 0.01, C:feet(V(0, -H * 1.1, 0)))
		C:pose(0, 0.01, { Torso = rx(-8), Head = rx(-14), HeadM = rx(20) })
		C:still(0, 2.5)
		-- (up on its hind legs as it comes through, and down)
		C:move(RISE, 2.55, C:feet(V(0, H * 0.06, 0), rx(15)), "out")
		C:pose(RISE, 2.4, { Torso = rx(-10), Head = rx(-6), HeadM = rx(-26), LegR1 = rx(52), LegL1 = rx(38), ShinR1 = rx(-58), ShinL1 = rx(-46), ArmR = rx(64) * rz(22), ArmL = rx(-16), Cape = rx(-32) }, "out")
		C:move(2.62, 2.86, IDENT, "in")
		C:pose(2.62, 2.9, { Torso = rx(-4), HeadM = rx(6), ArmR = rx(10) }, "in")
		-- 1: a finger over the water, the marks coming at you
		C:shot(1.3, f + C.front * (H * 1.55) + C.side * (H * 0.42) + UP * 1.5, f + C.front * (H * 1.25) + C.side * (H * 0.2) + UP * 1.3, from + UP * (H * 0.1), f - C.front * (H * 1.2) + UP * (H * 0.05), { ease = "linear", fov = { 52, 46 }, keep = true })
		-- 2: from right above: a rider in the water, and nobody on it
		C:shot(0.7, f + C.front * (H * 0.62) + UP * (H * 1.7), f + C.front * (H * 0.4) + UP * (H * 1.38), f, f - C.front * (H * 0.05), { ease = "smooth", fov = { 56, 50 }, roll = { -7, -3 }, keep = true })
		-- 3: low in front of him as the water lets him through
		C:shot(0.75, C:out(1.5, -0.42, 0.05), C:out(1.32, -0.34, 0.09), C:p(0, 0, 0.1), C:p(0, 0, 0.66), { ease = "out", fov = { 62, 56 }, roll = { 4, 0 }, keep = true })
		-- 4: down on his hooves; the ring, with the sky in it
		C:shot(0.45, C:out(1.02, 0.36, 0.42), C:out(0.98, 0.3, 0.46), C:p(0, 0, 0.6), C:p(0, 0, 0.7), { ease = "out", fov = { 54, 50 }, keep = true })
		C:finish(3.2)
		local marked = -1
		C.each = function(t: number)
			local k = clamp01(t / ARRIVE)
			k = k * (2 - k) * 0.5 + k * 0.5
			local at = from + way * k
			if View and t < 3.1 then
				View.hold(at, if t < ARRIVE then dir else C.front, if t < ARRIVE then 60 else 0)
			elseif View then
				View.hold(nil)
			end
			local n = math.floor(t / 0.12)
			if t < ARRIVE and n ~= marked then
				marked = n
				local s = if n % 2 == 0 then 1 else -1
				local p = at + V(-dir.Z, 0, dir.X) * (s * H * 0.07)
				C:fx("ring", V(p.X, f.Y + 0.2, p.Z), H * 0.24)
				C:sound("step.water", p, { volume = 1.2, pitch = 0.75 })
			end
			C:eyes(if t < RISE then 0 else clamp01((t - 2.5) / 0.2))
		end
		grade(C, { { 0, 0, -0.32, 0.1, rgb(206, 224, 250), 0.3 }, { 1.35, -0.05, -0.3, 0.16, rgb(190, 214, 255), 0.45 }, { 2.1, 0.03, -0.1, 0.16, rgb(220, 236, 255), 0.3 }, { 3.0, 0, 0, 0.12, WHITE, 0.15 } })
		C:at(0, function()
			C:sound("wind.night", f)
			C:hush()
		end)
		C:at(ARRIVE, function()
			-- (it stops: the water goes still. One bell, far down)
			C:sound("bell.ring", f, { volume = 1.1, pitch = 0.55 })
			C:fx("ring", f + UP * 0.2, H * 0.7)
		end)
		C:at(STAND, function()
			C:sound("water.bubble", f)
			C:sound("wind.suck", f)
			C.key = C:lamp(f + UP * (H * 0.4), LIGHT, H * 2.6, 3)
		end)
		C:at(RISE, function()
			C:hide(nil)
			C:sound("water.boom", f)
			C:shake(0.6)
			C:fx("ring", f + UP * 0.2, H * 1.3)
			C:shards(f + UP * 1.5, 24, H * 0.045, SALT, Enum.Material.Glacier, UP * 40, H * 0.4)
			for i = 0, if C.low then 3 else 8 do
				local a = i * 2.4
				C:fx("dust", f + V(cos(a), 0, sin(a)) * (H * 0.42) + UP * 0.8, H * 0.13, { n = 4, life = 0.9, alpha = 0.5 })
			end
		end)
		C:at(2.86, function()
			for s = -1, 1, 2 do
				C:sound("heavy.hit", C:p(0.3, s * 0.1, 0))
				C:fx("ring", C:p(0.3, s * 0.1, 0.01), H * 0.5)
			end
			C:sound("frost.cracks", f)
			C:shake(0.55)
		end)
		show(C, 3.25, { ground = false })
	end
end
