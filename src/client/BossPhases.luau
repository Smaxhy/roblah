--[[
	A BOSS CHANGES (BitLeveling, client): the two and a half seconds when it stops holding back. Same
	kit as its entrance (client/BossSet); client/Cinematics plays one when the server (HunterLive/
	Dungeon) says a new phase began, holding the fight and keeping everybody safe while it runs.
	shared/Games/BitLeveling/BossEntrances.phaseWay says which one a boss gets.

	What each does to it STAYS for the rest of the fight (the horns, the burning blade, the red lamps):
	small pieces on its body or the room's own lights, on this client, gone with the boss.
]]
local BossPhases = {}
local W: { [string]: (any) -> () } = {}
BossPhases.ways = W

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE = Color3.new(1, 1, 1)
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
local function with(a: any, b: any): any
	local o = table.clone(a)
	for k, v in b do
		o[k] = v
	end
	return o
end

local ROAR = require((script.Parent :: any).BossSet).ROAR
-- (shut in on itself, and its face still at you, from under its brow)
local SHUT = { Torso = rx(-30), Body = rx(-10), Head = rx(20), Jaw = rx(10), ArmR = rx(56) * rz(-24), ArmL = rx(56) * rz(24), WingR = rz(-40), WingL = rz(40) }

-- a piece that stays on its body till it falls
local function keep(C: any, joint: string, size: Vector3, off: CFrame, color: Color3, mat: any, class: string?): any
	local j = C:joint(joint) or C:joint("Torso") or C:joint("Body") or C:joint("Head")
	local host = j and j.Part1 or C.root
	local ok, p = pcall(function()
		local q = Instance.new(class or "Part") :: any
		q.Name = "PhaseMark"
		q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow, q.Massless = false, false, false, false, true
		q.Size, q.Color, q.Material = size, color, mat
		q.CFrame = host.CFrame * off
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = host, q, off
		w.Parent = q
		q.Parent = C.model
		return q
	end)
	return if ok then p else nil
end
-- the room's own lights, turned to its colour from now on
local function lamps(C: any, tint: Color3, k: number)
	C:lights(1)
	for i, e in C.lit or {} do
		if i % 2 == 0 or k >= 1 then
			pcall(function()
				e.l.Color = e.l.Color:Lerp(tint, k)
			end)
		end
	end
end
local function burst(C: any, t: number, f: (() -> ())?)
	C:at(t, function()
		C:roar(1)
		C:shake(0.7)
		C:fx("impactFrame", C:p(0, 0, 0.6), { C.model })
		C:fx("ring", C.foot, C.H * 1.3)
		C:fx("ring", C:p(0, 0, 0.5), C.H * 0.9, { up = true })
		C:fx("shafts", C.foot, C.H)
		if f then
			f()
		end
	end)
end
-- its face, shut in on itself, close, and the room going out round it; then the whole of it, thrown open,
-- with what it has become written beside it; and home
local LEN, HOME = 3.0, 0.7
local function film(C: any, turnAt: number, s: number?)
	local k = s or 1
	C:frame(turnAt, { what = "face", yaw = 20 * k, up = -0.2, fill = 0.5 }, { what = "face", up = -0.14, fill = 0.8 }, { ease = "smooth", fov = { 44, 36 }, roll = { -4 * k, 2 * k } })
	C:frame(LEN - HOME - turnAt, { what = "whole", yaw = -34 * k, up = -0.36, fill = 1.05, off = 0.3 }, { what = "whole", up = -0.3, fill = 0.8, off = 0.42 }, { ease = "outExpo", fov = { 46, 54 }, roll = { 5 * k, 0 } })
	C:finish(turnAt + 0.12, { plain = true, back = HOME })
	C:pose(LEN - HOME - 0.55, LEN - HOME - 0.2, require((script.Parent :: any).BossSet).GLARE, "inOut")
	C:pose(LEN - 0.55, LEN - 0.05, {}, "inOut")
	C:still(turnAt - 0.05, LEN - 0.4)
	C:at(turnAt, function()
		C.alive01, C.flare = true, 1
	end)
	C:at(LEN - 0.45, function()
		C.alive01 = nil
	end)
end
-- (its own light goes down with it, and comes up with it)
local function hush(C: any, turnAt: number)
	local prev = C.each
	C.each = function(t: number, dt: number)
		C:lights(if t < turnAt then math.max(0.12, 1 - t / 0.35) else 0.12 + 0.88 * clamp01((t - turnAt) / 0.25))
		if prev then
			prev(t, dt)
		end
	end
end
local function heat(C: any, t0: number, tint: Color3)
	C.P.grade = function(t: number)
		t /= (C.P.scaled or 1)
		local a = clamp01(t / 0.3)
		local b = clamp01((t - t0) / 0.6)
		return { bri = -0.05 * a * (1 - b), sat = -0.3 * a * (1 - b), con = 0.05 + 0.12 * a * (1 - b * 0.5), tint = WHITE:Lerp(tint, 0.25 * b * (1 - clamp01((t - LEN + HOME) / 0.6))) }
	end
end

-- ITS ARMOUR COMES OFF. It was wearing it for our sake
W.shed = function(C)
	local H, T = C.H, 0.95
	local color, mat = rgb(96, 96, 108), M.Metal
	pcall(function()
		local host = (C:joint("Torso") or C:joint("Body")).Part1
		color, mat = host.Color, host.Material
	end)
	C:pose(0, 0.3, SHUT, "out")
	C:pose(0.3, T - 0.06, { Torso = rx(-38), Body = rx(-12), Head = rx(28), Jaw = rx(16), ArmR = rx(66) * rz(-30), ArmL = rx(66) * rz(30), WingR = rz(-46), WingL = rz(46) }, "in")
	C:pose(T - 0.06, T + 0.1, ROAR, "out")
	film(C, T)
	hush(C, T)
	heat(C, T, C.hue)
	C:at(0.35, function()
		C:sound("earth.crack", C.foot)
		C:fx("sparks", C:p(0.1, 0, 0.6), H * 0.25)
	end)
	C:at(0.65, function()
		C:sound("metal.clang", C.foot)
		C:fx("sparks", C:p(0.1, 0.1, 0.5), H * 0.3)
	end)
	burst(C, T, function()
		for i = 1, if C.low then 6 else 16 do
			local a = i * 2.4
			local p = C:p(cos(a) * 0.24, sin(a) * 0.24, 0.3 + (i % 5) * 0.12)
			C:throw(C:block(V(H * 0.13, H * 0.16, H * 0.03), F(p) * A(0.3, a, 0.2), color:Lerp(rgb(60, 60, 70), (i % 3) * 0.2), mat, if i % 2 == 0 then "WedgePart" else "CornerWedgePart"), (p - C.foot) * V(1, 0, 1) * 4 + UP * C.rng:NextNumber(12, 30), 9, 3)
		end
		C:sound("boss.debris", C.foot)
		-- (what was under it: lit from inside)
		for i = -1, 1 do
			keep(C, "Torso", V(H * 0.012, H * (0.16 - math.abs(i) * 0.04), H * 0.012), F(i * H * 0.05, H * 0.02, -(C:joint("Torso") and C:joint("Torso").Part1.Size.Z or H * 0.2) * 0.5) * rz(i * 24 + 8), C.info.glow or C.hue, M.Neon)
		end
	end)
end

-- IT GROWS. Horns out of its back, one after another, as long as you are
W.horns = function(C)
	local H, T = C.H, 1.0
	C:pose(0, 0.35, with(SHUT, { Torso = rx(-46), Head = rx(30) }), "out")
	for i = 0, 2 do
		C:pose(0.35 + i * 0.2, 0.45 + i * 0.2, with(SHUT, { Torso = rx(-38) * ry(if i % 2 == 0 then 12 else -12), Head = rx(34) }), "out")
		C:pose(0.45 + i * 0.2, 0.55 + i * 0.2, with(SHUT, { Torso = rx(-46), Head = rx(30) }), "in")
	end
	C:pose(T - 0.06, T + 0.12, ROAR, "out")
	film(C, T, -1)
	hush(C, T)
	heat(C, T, C.hue)
	local host = (C:joint("Torso") or C:joint("Body") or C:joint("Head"))
	local size = host and host.Part1.Size or V(H * 0.3, H * 0.3, H * 0.2)
	local bone = C.hue:Lerp(rgb(38, 34, 40), 0.7)
	for i = 1, if C.low then 3 else 6 do
		C:at(0.35 + ((i - 1) % 3) * 0.2, function()
			local s = if i % 2 == 0 then 1 else -1
			local row = math.ceil(i / 2)
			keep(C, "Torso", V(H * 0.035, H * (0.3 - row * 0.05), H * 0.05), F(s * size.X * (0.12 + row * 0.1), size.Y * (0.5 - row * 0.16), size.Z * 0.45) * rz(-s * (14 + row * 16)) * rx(38) * F(0, H * 0.11, 0), bone, M.Slate, "WedgePart")
			C:sound("earth.crack", C.foot, { rank = 3, volume = 0.6 })
			C:shake(0.14)
			C:fx("sparks", C:p(-0.15, s * 0.1, 0.7), H * 0.2)
		end)
	end
	burst(C, T, function()
		C:fx("ground", C.foot, H * 0.6)
	end)
end

-- THE ROOM BURNS (or freezes, or rots): out from its fist, over the floor, up the lamps
W.blaze = function(C)
	local H, T = C.H, 0.9
	local cold = C.info.theme == "ice" or C.info.theme == "snowfield"
	C:pose(0, 0.4, { Torso = rx(8), Head = rx(10), ArmR = rx(172) * rz(8), ArmL = rx(150) * rz(-14), WingR = rz(40), WingL = rz(-40), Body = rx(14) }, "out")
	C:pose(T - 0.14, T, { Torso = rx(-46), Head = rx(-4), ArmR = rx(62), ArmL = rx(62), WingR = rz(-30), WingL = rz(30), Body = rx(-16) }, "in")
	C:pose(T + 0.35, T + 0.75, ROAR, "out")
	film(C, T)
	hush(C, T)
	heat(C, T, C.hue)
	C:at(0.05, function()
		C:fx("gather", C:p(0.15, 0, 1), 0.7, { R = H * 0.35 })
		C:sound("wind.suck", C.foot)
	end)
	C:at(T, function()
		C:shake(0.8)
		C:fx("impactFrame", C:p(0.2, 0, 0.3), { C.model })
		C:fx("blow", C:p(0.3, 0, 0), 5, { R = math.min(20, H * 0.8), spikes = if cold then "ice" else nil, quiet = true })
		C:sound(if cold then "frost.cracks" else "fire.explode", C.foot)
	end)
	-- lines of it running to the walls
	for i = 1, if C.low then 4 else 9 do
		local a = i / 9 * 2 * pi
		local d = C.front * cos(a) + C.side * sin(a)
		C:at(T + 0.04 + (i % 3) * 0.05, function()
			C:fx("stroke", C.foot + d * (C.R + 1) + UP * 0.12, C.foot + d * (C.R + H * 1.5) + UP * 0.12, 0.6, { draw = 0.35, hold = 0.7, fade = 0.5 })
		end)
	end
	C:at(T + 0.35, function()
		C:roar(1)
		lamps(C, C.hue, 0.75)
		C:fx("cool", C.foot, H * 0.9, 1.6)
	end)
end

-- ANOTHER WEAPON. It puts its hand into the floor, and there was a blade down there
W.blade = function(C)
	local H, T = C.H, 1.15
	C:pose(0, 0.3, { Torso = rx(-46), Head = rx(28), ArmR = rx(66) * rz(4), ArmL = rx(-10) * rz(-30), LegR = rx(10), LegL = rx(-10) }, "out")
	C:pose(0.35, T - 0.12, { Torso = rx(-34), Head = rx(24), ArmR = rx(84) * rz(4), ArmL = rx(-20) * rz(-40) }, "in")
	C:pose(T - 0.12, T + 0.1, { Torso = rx(10) * ry(-14), Head = rx(8), ArmR = rx(176) * rz(16), ArmL = rx(-16) * rz(-44) }, "out")
	film(C, T)
	hush(C, T)
	heat(C, T, C.hue)
	local arm = C:joint("ArmR")
	local size = arm and arm.Part1.Size or V(H * 0.12, H * 0.4, H * 0.12)
	local L = H * 0.72
	local parts = {}
	local base = F(0, -size.Y * 0.46, 0) * rx(-90)
	local dark = rgb(34, 32, 40)
	table.insert(parts, keep(C, "ArmR", V(H * 0.03, H * 0.2, H * 0.03), base, dark, M.Wood))
	table.insert(parts, keep(C, "ArmR", V(H * 0.16, H * 0.03, H * 0.045), base * F(0, H * 0.1, 0), dark, M.Metal))
	table.insert(parts, keep(C, "ArmR", V(H * 0.075, L, H * 0.02), base * F(0, H * 0.11 + L / 2, 0), dark:Lerp(C.hue, 0.25), M.Metal))
	table.insert(parts, keep(C, "ArmR", V(H * 0.02, L * 0.94, H * 0.026), base * F(0, H * 0.11 + L / 2, 0), C.info.glow or C.hue, M.Neon))
	table.insert(parts, keep(C, "ArmR", V(H * 0.02, H * 0.1, H * 0.075), base * F(0, H * 0.11 + L + H * 0.05, 0) * ry(90), dark:Lerp(C.hue, 0.25), M.Metal, "WedgePart"))
	for _, q in parts do
		q.LocalTransparencyModifier = 1
	end
	C:at(0.3, function()
		C:sound("earth.scrape", C.foot)
		C:fx("cool", C:p(0.3, 0.12, 0), H * 0.2, 1.4)
		C:shake(0.2)
	end)
	C:at(T - 0.12, function()
		for _, q in parts do
			q.LocalTransparencyModifier = 0
		end
		C:sound("heavy.whoosh", C.foot)
		C:fx("smear", C:p(0.3, 0.12, 0), C:p(0, 0.2, 1.3))
	end)
	-- (skipped before it was drawn: it is drawn)
	table.insert(C.P.cleanup, function()
		for _, q in parts do
			q.LocalTransparencyModifier = 0
		end
	end)
	burst(C, T, function()
		C:sound("metal.clang", C.foot)
	end)
end

-- THE LAST OF IT. Every light in the room but its eyes. Then all of them, red
W.dark = function(C)
	local H, T = C.H, 1.25
	C:pose(0, 0.4, { Torso = rx(-20), Head = rx(-34), ArmR = rx(6), ArmL = rx(6), Body = rx(-8) }, "out")
	C:still(0.4, T)
	C:pose(T - 0.3, T - 0.1, { Torso = rx(-8), Head = rx(4) }, "out")
	C:pose(T, T + 0.14, ROAR, "out")
	film(C, T)
	C.each = function(t: number)
		C:lights(if t < T then math.max(0, 1 - t / 0.25) else 1)
		C:eyes(if t < T - 0.35 and t > 0.3 then 0 else 1)
	end
	C.P.grade = function(t: number)
		t /= (C.P.scaled or 1)
		local k = clamp01(t / 0.3) * (1 - clamp01((t - T) / 0.4))
		return { bri = -0.14 * k, sat = -0.4 * k, con = 0.05 + 0.22 * k, tint = WHITE:Lerp(rgb(200, 206, 255), k) }
	end
	C:at(0.2, function()
		C:sound("wind.suck", C.foot)
	end)
	for i = 0, 1 do
		C:at(0.45 + i * 0.4, function()
			C:sound("boss.boom", C.foot, { rank = 2, volume = 0.4 })
			C:shake(0.08)
		end)
	end
	burst(C, T, function()
		lamps(C, rgb(255, 60, 46), 1)
		C:fx("ground", C.foot, H * 0.7)
	end)
end

-- (the Weigher's two are his own)
do
	local measure = (script.Parent :: any):FindFirstChild("MeasureScenes")
	if measure then
		(require(measure) :: any).phases(W, { film = film, hush = hush, heat = heat, burst = burst })
	end
	local debt = (script.Parent :: any):FindFirstChild("DebtScenes")
	if debt then
		(require(debt) :: any).phases(W, { film = film, hush = hush, heat = heat, burst = burst })
	end
	local kings = (script.Parent :: any):FindFirstChild("KingScenes") -- (and act 3's)
	if kings then
		(require(kings) :: any).phases(W, { film = film, hush = hush, heat = heat, burst = burst })
	end
	local climb = (script.Parent :: any):FindFirstChild("ClimbScenes") -- (and act 4's)
	if climb then
		(require(climb) :: any).phases(W, { film = film, hush = hush, heat = heat, burst = burst })
	end
	local last = (script.Parent :: any):FindFirstChild("EndScenes") -- (and act 5's)
	if last then
		(require(last) :: any).phases(W, { film = film, hush = hush, heat = heat, burst = burst })
	end
	local carnival = (script.Parent :: any):FindFirstChild("CarnivalScenes") -- (and the Night Carnival's host's)
	if carnival then
		(require(carnival) :: any).phases(W, { film = film, hush = hush, heat = heat, burst = burst })
	end
	local edge = (script.Parent :: any):FindFirstChild("SteppeEdgeScenes") -- (and the Hollow Steppe's last)
	if edge then
		(require(edge) :: any).phases(W, { film = film, hush = hush, heat = heat, burst = burst })
	end
	local beneath = (script.Parent :: any):FindFirstChild("Beneath") -- (and THE SYSTEM's)
	local own = beneath and beneath:FindFirstChild("PhaseScenes")
	if own then
		(require(own) :: any).phases(W, {})
	end
end
-- (a body without arms can't hold a blade)
function BossPhases.film(C: any, way: string)
	if way == "blade" and not C:joint("ArmR") then
		way = "horns"
	end
	(W[way] or W.shed)(C)
	return way
end

return BossPhases
