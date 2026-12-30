--[[
	THE LAST DROVER'S SCENES (BitLeveling, client): he comes, he changes twice, he falls. The same kit and rules as every
	other boss (client/BossSet, docs/HANDOFF 20); server/HunterLive/SteppeDrover says when.

		Scenes.stagings(S, help)   S.drover: the bell; a herd made of light runs by; three of them stay, and he stands up out of their backs
		Scenes.phases(W, help)     W.team: the three horses catch fire and rear. He rides now
		                           W.breaks: he drives the crook into the rock, and the rock gives
		Scenes.falls(D)            D.herd: the team goes down, he bows over it, and what he drove runs free
]]
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos = math.rad, math.sin, math.cos
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local IDENT = CFrame.identity
local GHOST, AMBER, DUST, ROCK, GRASS = rgb(130, 192, 255), rgb(255, 190, 100), rgb(214, 190, 160), rgb(120, 112, 124), rgb(170, 176, 120) -- art: the lost herd's light, the bell's, dust, rock and dry grass at dusk
local LEN, HOME = 3.0, 0.7 -- (client/BossPhases' own)
local Scenes = {}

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
-- the herd (client/SteppeDroverView draws it; nothing where its shapes are not there)
local function herd(o: any)
	pcall(function()
		local View = require((script.Parent :: any):FindFirstChild("SteppeDroverView")) :: any
		View.herd(o)
	end)
end
local function hooves(C: any, t0: number, t1: number, at: Vector3, loud: number)
	local n = math.floor((t1 - t0) / 0.13)
	for i = 0, n do
		C:at(t0 + i * 0.13, function()
			C:sound("step.giant", at + C.side * ((i % 3 - 1) * 8), { rank = 2, volume = loud * (0.6 + 0.4 * i / math.max(1, n)), pitch = 1.3 + 0.1 * (i % 3) })
		end)
	end
end
-- up on their hind legs, all three; and down again
local REAR = { LegR1 = rx(54), LegL1 = rx(38), ShinR1 = rx(-62), ShinL1 = rx(-46), HeadM = rx(-26) }

-- ══ HE COMES ═════════════════════════════════════════════════════════════════════════════
function Scenes.stagings(S: any, help: any)
	local grade, show = help.grade, help.show
	S.drover = function(C)
		local H, f = C.H, C.foot
		local COME, STAND, STRIKE = 1.95, 2.45, 3.35
		-- (his crook stands in the rock before him, where you rang it)
		local bell = f + C.front * 40 + UP * 21
		C:hide(function()
			return 0
		end)
		C:pose(0, 0.01, { Torso = rx(-74), Head = rx(-34), HeadM = rx(30), ArmR = rx(40), ArmL = rx(36) })
		C:still(0, 3.0)
		C:pose(STAND, STAND + 0.75, { Torso = rx(8), Head = rx(4), HeadM = rx(-14), ArmR = rx(76) * rz(14), ArmL = rx(-14) * rz(-26) }, "out")
		C:pose(STRIKE - 0.2, STRIKE, { Torso = rx(-12), Head = rx(-2), HeadM = rx(8), ArmR = rx(8) * rz(8), ArmL = rx(6) * rz(-20) }, "in")
		-- 1: right under the bell as it swings out; behind it there is only sky
		C:shot(0.95, bell + C.front * 9 + C.side * 7 - UP * 6, bell + C.front * 7 + C.side * 4.4 - UP * 7, bell + UP * 1.5, bell - UP * 1 - C.front * 6, { ease = "linear", fov = { 50, 44 }, roll = { -4, -1 }, keep = true })
		-- 2: down on the ground, and they come over the rim, straight at you and past on both sides
		C:shot(1.15, f + C.front * (H * 0.95) + C.side * (H * 0.1) + UP * 3.2, f + C.front * (H * 1.1) + UP * 2.6, f - C.front * (H * 2.4) + UP * 7, f + UP * (H * 0.16), { ease = "in", fov = { 60, 68 }, keep = true })
		-- 3: three stay. A heap of dry grass on their backs, and it stands up
		C:shot(0.85, C:out(1.2, -0.62, 0.06), C:out(1.12, -0.46, 0.14), C:p(0, 0, 0.3), C:p(0, 0, 0.66), { ease = "out", fov = { 62, 58 }, roll = { 5, 1 }, keep = true })
		-- 4: the crook comes down
		C:shot(0.75, C:out(0.85, 0.52, 0.5), C:out(0.98, 0.4, 0.3), C:p(0.1, 0, 0.72), C:p(0.1, 0, 0.5), { ease = "in", fov = { 54, 58 }, roll = { -3, 0 }, keep = true })
		C:finish(3.7)
		grade(C, { { 0, -0.02, -0.12, 0.12, rgb(255, 224, 196), 0.35 }, { 0.95, -0.06, -0.24, 0.16, rgb(190, 206, 255), 0.5 }, { 2.1, 0.02, -0.1, 0.16, rgb(214, 226, 255), 0.35 }, { 3.35, 0.02, 0, 0.14, rgb(255, 232, 204), 0.25 }, { 3.9, 0, 0, 0.12, WHITE, 0.15 } })
		C:at(0, function()
			C:sound("bell.ring", bell, { volume = 1.5, pitch = 0.6 })
			C:sound("wind.night", f)
			C:hush()
			C:fx("ring", V(bell.X, f.Y + 0.3, bell.Z), H * 0.7)
		end)
		C:at(0.55, function()
			herd({ mid = f + C.front * 20, dir = C.front, lanes = { { -36, 30 }, { 36, 30 }, { -66, 26 }, { 66, 26 } }, length = 250, after = 0.45, run = 150, rows = 2 })
			C:sound("steps.march", f - C.front * 60, { volume = 1.4, pitch = 1.4 })
			C:sound("earth.rumble", f, { volume = 1 })
		end)
		hooves(C, 1.0, COME, f - C.front * 20, 1.1)
		C:at(1.55, function()
			C:shake(0.35)
		end)
		C:at(COME, function()
			C:hide(nil)
			C:sound("move.whoosh", f, { volume = 1.3, pitch = 0.6 })
			C:sound("boss.quake", f, { volume = 1 })
			C:shake(0.5)
			C.key = C:lamp(f + UP * (H * 0.5) + C.front * (H * 0.3), GHOST, H * 2.4, 3)
			for i = 0, if C.low then 4 else 11 do
				local a = i * 2.4
				C:fx("dust", f + V(cos(a), 0, sin(a)) * (H * 0.3) + UP * (1 + i % 3 * 3), H * 0.16, { n = 5, life = 1, alpha = 0.55 })
			end
		end)
		C:at(STAND, function()
			C:sound("plant.creak", C:p(0, 0, 0.5), { volume = 1.4, pitch = 0.6 })
			C:sound("plant.rustle", C:p(0, 0, 0.5), { volume = 1.5, pitch = 0.7 })
			C:shards(C:p(0, 0, 0.55), if C.low then 8 else 22, H * 0.03, GRASS, Enum.Material.Grass, UP * 16, H * 0.3)
		end)
		C.each = function(t: number)
			C:eyes(if t < STAND + 0.35 then 0 else clamp01((t - STAND - 0.35) / 0.2))
			if C.key and t > 3.4 then
				C.key.Brightness = 3 * (1 - clamp01((t - 3.4) / 0.6))
			end
		end
		C:at(STAND + 0.38, function()
			C:sound("ghost.exhale", C:p(0.2, 0, 0.85), { volume = 1.4 })
		end)
		C:at(STRIKE, function()
			local at = C:p(0.18, -0.16, 0)
			C:sound("bell.ring", at, { volume = 2, pitch = 0.5 })
			C:sound("heavy.hit", at, { volume = 1.2 })
			C:sound("earth.crack", at)
			C:shake(0.7)
			C:fx("ring", V(at.X, f.Y + 0.3, at.Z), H * 1.3)
			C:cracks(V(at.X, f.Y + 0.1, at.Z), AMBER, H * 0.6, if C.low then 4 else 8)
			C:shards(at + UP, 14, H * 0.035, ROCK, Enum.Material.Slate, UP * 34, H * 0.2)
		end)
		show(C, 3.75, { ground = false })
	end
end

-- ══ HE CHANGES ═══════════════════════════════════════════════════════════════════════════
function Scenes.phases(W: any, help: any)
	local hush, heat, burst = help.hush, help.heat, help.burst
	-- THE TEAM. Close on a horse's head, down between its knees; its mane catches; and all three go up
	W.team = function(C)
		local H, T, f = C.H, 1.2, C.foot
		C:pose(0, 0.35, { HeadM = rx(34), Torso = rx(-26), Head = rx(-12), ArmR = rx(24), ArmL = rx(20) }, "out")
		local up: any = { Torso = rx(10), Head = rx(2), ArmR = rx(84) * rz(16), ArmL = rx(-20) * rz(-34) }
		for k, v in REAR do
			up[k] = v
		end
		C:pose(T - 0.08, T + 0.3, up, "out")
		C:move(T - 0.08, T + 0.3, C:feet(V(0, H * 0.05, 0), rx(15)), "out")
		C:move(T + 0.72, T + 0.94, IDENT, "in")
		C:pose(T + 0.7, T + 0.96, { Torso = rx(-14), Head = rx(3), HeadM = rx(10), ArmR = rx(24) * rz(20), ArmL = rx(6) * rz(-22), LegR1 = IDENT, LegL1 = IDENT, ShinR1 = IDENT, ShinL1 = IDENT }, "in")
		C:pose(LEN - 0.55, LEN - 0.05, {}, "inOut")
		-- the head; then low in front of three pairs of hooves
		C:shot(T, C:out(0.95, 0.42, 0.3), C:out(0.78, 0.3, 0.26), C:p(0.34, 0, 0.32), C:p(0.34, 0, 0.36), { ease = "smooth", fov = { 46, 38 }, roll = { -4, 1 } })
		C:shot(0.62, C:out(1.15, -0.34, 0.03), C:out(1.25, -0.42, 0.05), C:p(0.1, 0, 0.42), C:p(0.05, 0, 0.6), { ease = "outExpo", fov = { 64, 70 }, roll = { 6, 3 } })
		C:frame(LEN - HOME - T - 0.62, { what = "whole", yaw = -26, up = -0.3, fill = 0.8, off = 0.3 }, { what = "whole", yaw = -20, up = -0.28, fill = 0.72, off = 0.4 }, { ease = "out", fov = { 54, 56 }, roll = { 2, 0 } })
		C:finish(T + 0.7, { plain = true, back = HOME })
		C:still(T - 0.1, LEN - 0.4)
		hush(C, T)
		heat(C, T, GHOST)
		C:at(0, function()
			C:sound("beast.growl", C:p(0.3, 0, 0.35), { volume = 1, pitch = 0.75 })
		end)
		hooves(C, 0.35, T - 0.2, f, 0.5)
		-- (blue fire along three manes)
		local flames = {}
		for i = 1, if C.low then 6 else 18 do
			local s = (i % 3 - 1) * 0.15
			flames[i] = { s = s, u = 0.27 + (i / 18) * 0.13, d = 0.12 + (i / 18) * 0.16, b = C:thing(F(f), { { "egg", V(H * 0.016, H * 0.06, H * 0.016), IDENT, GHOST, Enum.Material.Neon } }) }
			C:see(flames[i].b, 0)
		end
		local prev = C.each
		C.each = function(t: number, dt: number)
			if prev then
				prev(t, dt)
			end
			for i, q in flames do
				if q.b then
					local k = clamp01((t - T + 0.5 - q.d) / 0.3) * (1 - clamp01((t - LEN + 0.6) / 0.4))
					local up_ = (t * 1.6 + i * 0.37) % 1
					C:put(q.b, F(C:p(q.d, q.s, q.u + 0.11 * up_)) * A(0.3 * sin(t * 9 + i), i, 0.3 * cos(t * 7 + i)))
					C:see(q.b, k * (1 - up_))
				end
			end
		end
		burst(C, T + 0.12, function()
			C:sound("beast.attack", f, { volume = 1.6, pitch = 0.7 })
			C:sound("bell.hit", C:p(0, -0.2, 0.9), { volume = 1.3, pitch = 0.7 })
		end)
		C:at(T + 0.94, function()
			C:sound("boss.quake", f)
			C:shake(0.6)
			C:fx("ring", f + UP * 0.3, H * 1.2)
			C:fx("dust", C:p(0.35, 0, 0.02), H * 0.3)
		end)
	end
	-- THE ROCK. The crook goes up, right over you; it comes down, and the rock under everybody answers
	W.breaks = function(C)
		local H, T, f = C.H, 1.3, C.foot
		C:pose(0, 0.55, { Torso = rx(14), Head = rx(8), ArmR = rx(112) * rz(8), ArmL = rx(96) * rz(-10), HeadM = rx(-12) }, "out")
		C:pose(T - 0.16, T + 0.04, { Torso = rx(-34), Head = rx(-10), ArmR = rx(26) * rz(4), ArmL = rx(34) * rz(-4), HeadM = rx(22) }, "in")
		C:pose(T + 0.8, T + 1.2, { Torso = rx(-10), Head = rx(3), ArmR = rx(16) * rz(20), ArmL = rx(14) * rz(-20) }, "inOut")
		C:pose(LEN - 0.55, LEN - 0.05, {}, "inOut")
		C:shot(T - 0.05, C:out(0.92, -0.3, 0.16), C:out(0.82, -0.2, 0.12), C:p(0.05, -0.05, 0.75), C:p(0.05, -0.05, 0.98), { ease = "smooth", fov = { 58, 52 }, roll = { 4, -2 } })
		-- (from high up: the cracks run out under all of you)
		C:shot(0.75, C:out(1.35, 0.7, 1.2), C:out(1.5, 0.8, 1.42), C:p(0.2, 0, 0), C:p(0.3, 0, 0.05), { ease = "outExpo", fov = { 62, 70 }, roll = { -6, -2 } })
		C:frame(LEN - HOME - T - 0.7, { what = "whole", yaw = 24, up = -0.32, fill = 0.8, off = -0.3 }, { what = "whole", yaw = 18, up = -0.28, fill = 0.74, off = -0.38 }, { ease = "out", fov = { 54, 56 }, roll = { -2, 0 } })
		C:finish(T + 0.8, { plain = true, back = HOME })
		C:still(T - 0.1, LEN - 0.4)
		hush(C, T)
		heat(C, T, AMBER)
		C:at(0.1, function()
			C:sound("wind.suck", f, { volume = 1.2 })
			C:sound("plant.creak", C:p(0, -0.2, 0.9), { volume = 1.1, pitch = 0.6 })
		end)
		C:at(T, function()
			local at = C:p(0.3, 0, 0)
			local g = V(at.X, f.Y + 0.1, at.Z)
			C:cracks(g, AMBER, H * 1.9, if C.low then 6 else 13)
			C:cracks(g + V(0, 0.05, 0), rgb(255, 240, 210), H * 0.9, if C.low then 3 else 7)
			for i = 0, if C.low then 4 else 12 do
				local a = i * 2.4
				local far = H * (0.4 + 0.1 * i)
				C:fx("dust", g + V(cos(a), 0, sin(a)) * far + UP, H * 0.12, { n = 4, life = 1, alpha = 0.5 })
			end
			C:shards(g + UP, 20, H * 0.05, ROCK, Enum.Material.Slate, UP * 44, H * 0.35)
			C:sound("earth.burst", g, { volume = 1.5 })
			C:sound("bell.ring", g, { volume = 1.8, pitch = 0.42 })
		end)
		for i = 1, 4 do
			C:at(T + 0.12 + i * 0.17, function()
				C:sound("earth.crack", f + V(sin(i * 1.6), 0, cos(i * 1.6)) * (H * 2), { rank = 2, volume = 0.9, pitch = 0.8 + i * 0.06 })
				C:shake(0.22)
			end)
		end
		burst(C, T + 0.02)
	end
end

-- ══ HE FALLS ═════════════════════════════════════════════════════════════════════════════
function Scenes.falls(D: any)
	D.herd = function(C, _K, t)
		local H, f = C.H, C.foot
		C:pose(t, t + 0.16, { Torso = rx(16), Head = rx(12), HeadM = rx(-30), ArmR = rx(20) * rz(34), ArmL = rx(20) * rz(-34) }, "out")
		-- the horses go down on their knees, and he bows over them till the grass covers all of it
		C:pose(t + 0.24, t + 0.8, { LegR1 = rx(64), LegL1 = rx(70), ShinR1 = rx(-118), ShinL1 = rx(-124), LegR2 = rx(-44), LegL2 = rx(-48), ShinR2 = rx(76), ShinL2 = rx(80), HeadM = rx(26), Torso = rx(-20), Head = rx(-16), ArmR = rx(30) * rz(16), ArmL = rx(30) * rz(-12) }, "inOut")
		C:move(t + 0.24, t + 0.8, C:feet(V(0, -H * 0.13, 0)), "inOut")
		C:pose(t + 0.9, t + 1.5, { Torso = rx(-78), Head = rx(-36), ArmR = rx(58) * ry(-20), ArmL = rx(56) * ry(20), HeadM = rx(44) }, "inOut")
		C:at(t + 0.78, function()
			C:sound("boss.crash", f)
			C:shake(0.5)
			C:fx("dust", f, H * 0.45)
			C:fx("ring", f + UP * 0.3, H)
		end)
		C:at(t + 1.05, function()
			C:sound("plant.rustle", f, { volume = 1.6, pitch = 0.6 })
			C:sound("bell.ring", f, { volume = 1.6, pitch = 0.9 })
		end)
		-- (and what he drove goes: out of him, over the rim, and nobody rings for it any more)
		C:at(t + 1.15, function()
			herd({ mid = f + C.side * 105, dir = C.side, lanes = { { 0, 40 } }, length = 210, after = 0.2, run = 70, rows = 3 })
			herd({ mid = f - C.side * 105, dir = -C.side, lanes = { { 0, 40 } }, length = 210, after = 0.2, run = 70, rows = 3 })
			C:sound("steps.march", f, { volume = 1.3, pitch = 1.45 })
			C:sound("wind.big", f, { volume = 1 })
		end)
		local motes = {}
		for i = 1, if C.low then 8 else 26 do
			motes[i] = { a = i * 2.4, u = i / 26, b = C:thing(F(f), { { "egg", V(H * 0.012, H * 0.012, H * 0.055), IDENT, if i % 3 == 0 then AMBER else GHOST, Enum.Material.Neon } }) }
			C:see(motes[i].b, 0)
		end
		local prev = C.each
		C.each = function(q: number, dt: number)
			if prev then
				prev(q, dt)
			end
			for _, g in motes do
				local u = clamp01((q - t - 1.05 - g.u * 0.35) / 1.3)
				if g.b then
					local far = H * (0.12 + 0.95 * u ^ 1.3)
					local way = V(cos(g.a), 0, sin(g.a))
					local at = f + way * far + UP * (H * (0.18 + 0.5 * g.u * u + 0.2 * sin(u * 5 + g.a)))
					C:put(g.b, CFrame.lookAt(at, at + way + UP * 0.3))
					C:see(g.b, if u <= 0 then 0 else clamp01(u * 6) * (1 - clamp01((u - 0.7) / 0.3)))
				end
			end
			C:eyes(1 - clamp01((q - t - 0.9) / 0.4))
		end
		C:burn(t + 1.1, t + 1.75, { tone = GHOST, most = 0.4 })
	end
end
local _ = DUST
return Scenes
