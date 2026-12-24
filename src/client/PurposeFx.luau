--[[
	WHAT A STRING'S END IS FOR, SEEN (BitLeveling, client): each ending of a weapon string does one
	thing (Hunter/ComboStrings), and each has one picture of its own on top of the weapon's own mark,
	so you know a launcher from a guard breaker without reading a word:

	  launch     a rip going straight up from the floor
	  gather     lines and a ring closing in on one point
	  area       a ring over the floor, as wide as the blow truly reaches
	  break      the guard broken as its weapon breaks it: a split, a shatter, a burst
	  close      a long low line from where you were to where you stand
	  flurry     small cuts, each at its own slant, the last one long
	  push       a cone of air going away from you
	  pin        spikes of light standing round its feet
	  mend       green rings going out, leaves going up
	  slam       the floor broken under it
	  counter    one white ring, very fast
	  dash, air  a thin crossing cut

		PurposeFx.contact(model, info)       the frame a blow lands, hit or miss (what belongs to the
		                                     floor and to you); info of client/PlayerAnim
		PurposeFx.hit(spot, move, o)         on what it struck: o = { dir, color, foe, floor, beat, last, mine }
		PurposeFx.shot(model, a, b, d) -> boolean    a fired ending (fx "rangedShot", d.string): true: drawn
		PurposeFx.answer(d)                  fx "answers", "guarded", "guardSmash": a foe that had enough

	Everything goes through client/CombatFx's pools and budget and client/BlowFx's pictures; each piece
	is gone in under half a second (a broken floor cools in one), and nothing lies above the marks a
	monster's blow leaves on the floor.
]]
local PurposeFx = {}
local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any

local V = Vector3.new
local UP = V(0, 1, 0)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GOLD, GREEN, STEEL = Color3.fromRGB(255, 208, 98), Color3.fromRGB(118, 255, 178), Color3.fromRGB(176, 214, 255)
local GUARD = Color3.fromRGB(255, 176, 84)
PurposeFx.COLOR = { mend = GREEN, counter = Color3.fromRGB(236, 246, 255) }

local mods: { [string]: any } = {}
local function mod(name: string): any
	if mods[name] == nil then
		mods[name] = false
		pcall(function()
			mods[name] = require((script.Parent :: any):FindFirstChild(name) :: any)
		end)
	end
	return mods[name] or nil
end
local function shared(name: string): any
	if mods[name] == nil then
		mods[name] = false
		pcall(function()
			mods[name] = require((game:GetService("ReplicatedStorage") :: any).LifeSim.Hunter:FindFirstChild(name) :: any)
		end)
	end
	return mods[name] or nil
end
function PurposeFx.use(t: any)
	for k, v in t do
		mods[k] = v
	end
end
local function sprites(tex: string, kind: string?): any
	local F = mod("CombatFx")
	local S = F and F._sprites and F._sprites()
	return if S and S.can and S.can(tex, kind) then S else nil
end
local function v3(t: any): Vector3
	if typeof(t) == "Vector3" then
		return t
	end
	return if type(t) == "table" then V(tonumber(t[1]) or 0, tonumber(t[2]) or 0, tonumber(t[3]) or 0) else Vector3.zero
end
local function flat(v: Vector3, other: Vector3?): Vector3
	local f = V(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else other or V(0, 0, -1)
end
local FADE = { { 0, 0.95 }, { 0.5, 0.75 }, { 1, 0 } }

-- a ring lying on the floor, going from r0 to r1
local function floorRing(at: Vector3, r0: number, r1: number, life: number, color: Color3, alpha: number?, delay: number?)
	local F = mod("CombatFx")
	local S = sprites("shockring", "plane")
	if S then
		local a = alpha or 0.8
		S.plane("shockring", { at = at + V(0, 0.09, 0), normal = UP, delay = delay, life = life, size = { { 0, r0 * 2 }, { 0.5, (r0 + (r1 - r0) * 0.86) * 2 }, { 1, r1 * 2 } }, alpha = { { 0, a }, { 0.5, a * 0.7 }, { 1, 0 } }, color = color, bright = F.bright(1.5), rot = math.random() * 360 })
	elseif r1 >= r0 then
		F.groundRing(at + V(0, 0.09, 0), color, r1, { life = life })
	end
end
-- straight lines thrown up out of the floor
local function rip(floor: Vector3, tall: number, color: Color3, wide: number)
	local F = mod("CombatFx")
	F.streak(floor, floor + UP * tall, WHITE:Lerp(color, 0.35), 0.34 * wide, 0.2)
	local n = if F.quality().low then 2 else 4
	for i = 1, n do
		local a = i / n * 6.283 + math.random()
		local off = V(math.cos(a), 0, math.sin(a)) * (0.7 + math.random() * 0.8) * wide
		F.streak(floor + off, floor + off * 0.5 + UP * tall * (0.45 + math.random() * 0.4), color, 0.12 * wide, 0.16 + i * 0.02)
	end
	local S = sprites("smear")
	if S then
		local B = mod("BlowFx")
		S.emit("smear", { at = floor + UP * tall * 0.45, vel = UP * tall * 1.6, drag = 5, life = 0.2, size = { { 0, tall * 0.1 }, { 0.25, tall * 0.2 }, { 1, tall * 0.05 } }, aspect = 5, alpha = FADE, color = WHITE:Lerp(color, 0.25), color1 = color, bright = F.bright(2.4), rot = B and B.angle(UP) or 90 })
	end
	F.dust(floor, 0.8, 3)
end
-- lines running in to one point over the floor
local function pull(center: Vector3, r: number, color: Color3)
	local F = mod("CombatFx")
	local n = if F.quality().low then 4 else 8
	for i = 1, n do
		local a = i / n * 6.283 + math.random() * 0.4
		local out = V(math.cos(a), 0, math.sin(a))
		local from = center + out * r * (0.8 + math.random() * 0.25) + V(0, 0.4 + math.random() * 1.6, 0)
		F.later((i % 3) * 0.03, function()
			F.streak(from, from:Lerp(center + V(0, 1.2, 0), 0.72), color, 0.13, 0.16)
		end)
	end
	floorRing(center, r, 1, 0.28, color, 0.75)
	local S = sprites("vortex", "plane")
	if S then
		S.plane("vortex", { at = center + V(0, 0.1, 0), normal = UP, life = 0.36, size = { { 0, r * 1.9 }, { 1, r * 0.5 } }, alpha = { { 0, 0 }, { 0.2, 0.7 }, { 1, 0 } }, color = color, bright = F.bright(1.4), spin = 520 })
	end
end
local function cone(at: Vector3, dir: Vector3, r: number, color: Color3)
	local F = mod("CombatFx")
	local S = sprites("shockring", "plane")
	for i = 1, if F.quality().low then 1 else 3 do
		if S then
			S.plane("shockring", { at = at + dir * (1.5 + i * r * 0.2), normal = dir, faceCamera = true, delay = i * 0.035, life = 0.2, size = { { 0, 1.5 + i }, { 1, 3 + i * r * 0.34 } }, alpha = { { 0, 0.85 - i * 0.12 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.2 + i * 0.2), bright = F.bright(1.5), rot = math.random() * 360 })
		end
		local side = dir:Cross(UP) * (i - 2) * 0.32
		F.streak(at + dir * 1.5, at + (dir + side).Unit * r * 0.9, color, 0.18, 0.15)
	end
	local P = sprites("puff")
	if P then
		P.burst("puff", at + dir * 2, if F.quality().low then 2 else 5, { dir = dir, spread = 0.4, speed = { r * 2, r * 3.4 }, drag = 4, size = { { 0, 0.8 }, { 1, 2.8 } }, lifeRange = { 0.25, 0.45 }, alpha = { { 0, 0.6 }, { 1, 0 } }, color = Color3.fromRGB(196, 206, 216):Lerp(color, 0.2), rot = "random", dark = true })
	end
end

local lastAt: { [any]: Vector3 } = setmetatable({}, { __mode = "k" }) :: any
-- where a rush began (client/PlayerAnim's strike)
function PurposeFx.begin(model: any, info: any)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if root and (info.does == "close" or info.does == "dash" or info.does == "stagger" or info.does == "counter") then
		lastAt[model] = root.Position
	end
end

function PurposeFx.contact(model: any, info: any)
	local F, SM = mod("CombatFx"), shared("ComboStrings")
	local move = info.move and SM and SM.MOVES[info.move]
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not F or not move or not root or F.share(root.Position) <= 0 then
		return
	end
	local look = root.CFrame.LookVector
	look = flat(look)
	local floor = root.Position - UP * 3
	local pal = F.palette(model:GetAttribute("WeaponElement"))
	local color = PurposeFx.COLOR[move.does] or (if (model:GetAttribute("WeaponElement") or "none") == "none" then STEEL else pal.core)
	local G = shared("WeaponGrips")
	local reach = move.reach or ((if G then G.hitbox(model:GetAttribute("WeaponFamily"), false) else 8) + (move.more or 0))
	if move.id == "areaWheel" or move.id == "counterTurn" or move.id == "mendTide" or move.id == "mendBloom" then
		floorRing(floor, reach * 0.35, reach + 1, 0.26, color, 0.75)
		if move.heal then
			local S = sprites("leaf")
			if S then
				S.burst("leaf", floor + UP, if F.quality().low then 4 else 9, { dir = UP, spread = 0.9, speed = { 5, 11 }, drag = 2.4, size = 0.7, lifeRange = { 0.4, 0.8 }, rot = "random", spin = { -260, 260 }, alpha = { { 0, 1 }, { 0.6, 0.8 }, { 1, 0 } }, color = GREEN, bright = F.bright(1.4) })
			end
			floorRing(floor, 1, reach * 0.7, 0.4, GREEN, 0.6, 0.08)
		end
	elseif move.id == "areaQuake" then
		floorRing(floor, 2, reach, 0.3, color, 0.8, 0.02)
	elseif move.does == "gather" and not move.splash then
		pull(floor + look * 5, reach * 0.62, color)
	elseif move.does == "push" then
		cone(root.Position, look, reach, color)
	elseif move.does == "launch" and not move.splash then
		F.dust(floor + look * 3, 0.9, 4)
	end
	if move.does == "close" or move.does == "dash" or move.does == "stagger" or move.does == "counter" then
		local from = lastAt[model]
		if from and (from - root.Position).Magnitude > 3 and not move.splash then
			F.streak(from - UP * 1.4, root.Position - UP * 1.4, color, 0.3, 0.2)
			F.streak(from + UP * 0.6, root.Position + UP * 0.6, WHITE:Lerp(color, 0.5), 0.14, 0.15)
			F.dust(from - UP * 3, 0.7, 3)
		end
		lastAt[model] = nil
	end
	if move.floor then
		local B, H = mod("BlowFx"), mod("HitFeel")
		local tip = H and H.tipOf(model)
		local at = if tip then V(tip.X, floor.Y, tip.Z) else floor + look * 5
		if (at - floor).Magnitude > 14 then
			at = floor + look * 5
		end
		if B then
			local k = if move.id == "areaQuake" then 1.5 elseif move.id == "airSlam" then 1.1 elseif move.id == "verdict" then 1.25 else 0.85
			B.ground(at, { radius = 4.2 * k, color = color, dir = look })
			local W = mod("WorldSfx")
			if W and W.play then
				Watch.try("PurposeFx: play", W.play, "earth.crack", at, { volume = 0.45 * k, pitch = 0.9 })
			end
		end
	end
end

function PurposeFx.hit(spot: Vector3, move: any, o: any)
	local F, B = mod("CombatFx"), mod("BlowFx")
	if not F or not B or not move or F.share(spot) <= 0 then
		return
	end
	local dir = flat(o.dir or V(0, 0, -1))
	local color = PurposeFx.COLOR[move.does] or o.color or STEEL
	local foe = o.foe or spot
	local floor = V(foe.X, o.floor or foe.Y - 3, foe.Z)
	local side = dir:Cross(UP)
	local does = move.does
	if does == "launch" then
		rip(floor, 10, color, 1)
	elseif does == "gather" then
		F.streak(spot, spot - dir * 4, color, 0.2, 0.16)
	elseif does == "break" then
		B.broken(spot, -dir, { kind = o.breaks, color = o.color or STEEL, k = if o.mine == false then 0.8 else 1 })
	elseif does == "close" or does == "stagger" then
		F.streak(spot - dir * 2.6, spot + dir * 4.4, WHITE:Lerp(color, 0.3), 0.3, 0.17)
	elseif does == "dash" or does == "air" then
		local up = UP * (if o.beat == 2 then -1.1 else 1.1)
		F.streak(spot + side * 2.4 + up, spot - side * 2.4 - up, WHITE:Lerp(color, 0.35), 0.18, 0.14)
	elseif does == "flurry" then
		local a = (o.beat or 1) * 2.4
		local s = side * math.cos(a) + UP * math.sin(a)
		local L = if o.last then 3.4 else 1.7
		F.streak(spot + s * L, spot - s * L, if o.last then WHITE else WHITE:Lerp(color, 0.4), if o.last then 0.32 else 0.15, if o.last then 0.2 else 0.12)
	elseif does == "push" then
		F.streak(spot, spot + dir * 6, color, 0.24, 0.17)
	elseif does == "pin" then
		for i = 0, 3 do
			local a = i * 1.571 + 0.5
			local out = V(math.cos(a), 0, math.sin(a)) * 1.9
			F.later(i * 0.025, function()
				F.streak(floor + out * 1.3 + UP * 5, floor + out * 0.7, WHITE:Lerp(color, 0.4), 0.26, 0.42)
			end)
		end
		floorRing(floor, 3.4, 1.8, 0.5, color, 0.8)
	elseif does == "slam" then
		F.streak(foe + UP * 9, floor, WHITE:Lerp(color, 0.3), 0.42, 0.18)
		B.ground(floor, { radius = 4, color = color, light = true })
	elseif does == "counter" then
		local S = sprites("shockring", "plane")
		if S then
			S.plane("shockring", { at = spot, normal = dir, faceCamera = true, life = 0.16, size = { { 0, 1 }, { 0.5, 8 }, { 1, 9.5 } }, alpha = { { 0, 1 }, { 0.5, 0.7 }, { 1, 0 } }, color = WHITE, bright = F.bright(2.4), rot = math.random() * 360 })
		end
		F.streak(spot - side * 4, spot + side * 4, WHITE, 0.2, 0.13)
	end
end

-- ── what is fired ────────────────────────────────────────────────────────────────────────
-- a bright shaft that travels
local function dart(a: Vector3, b: Vector3, color: Color3, k: number, speed: number)
	local F = mod("CombatFx")
	local d = b - a
	if d.Magnitude < 0.5 then
		return 0
	end
	local T = math.clamp(d.Magnitude / speed, 0.05, 0.24)
	local L = math.min(5 * k, d.Magnitude)
	local cf = CFrame.lookAt(a, b)
	for i, spec in { { 0.16, WHITE:Lerp(color, 0.25), 1 }, { 0.34, color, 0.72 } } do
		F.livePart(nil, { Size = V(spec[1] * k, spec[1] * k, L * spec[3] :: number), Color = spec[2], Material = Enum.Material.Neon, CFrame = cf, Transparency = if i == 1 then 0 else 0.45 }, T, function(p: BasePart, t: number)
			p.CFrame = cf + d * t
		end)
	end
	return T
end
PurposeFx.dart = dart
function PurposeFx.shot(model: any, a: Vector3, b: Vector3, d: any): boolean
	local F, B, SM = mod("CombatFx"), mod("BlowFx"), shared("ComboStrings")
	local move = SM and SM.MOVES[d.string or ""]
	if not F or not B or not move then
		return false
	end
	local pal = F.palette(if type(d.element) == "string" and d.element ~= "none" then d.element else nil)
	local color = if d.heal then GREEN elseif d.element == nil or d.element == "none" or d.element == "physical" then (if d.arrow then STEEL else Color3.fromRGB(170, 150, 255)) else pal.core
	local how = "burst"
	local H = mod("HitFeel")
	if H and H.breaks and not d.heal then
		-- (the weapon's own colour, as its blows are)
		color, how = H.breaks(model, d.element)
	end
	local _, _, y = B.surface(b)
	local floor = V(b.X, y, b.Z)
	local beat = tonumber(d.beat) or 1
	local muzzle = function(k: number)
		F.coreFlash(a, color, 0.6 * k, 0.08)
	end
	if move.id == "pierceShot" then
		-- (one line clean through all of it, its air opening behind it)
		local dir = (b - a).Magnitude > 0.1 and (b - a).Unit or V(0, 0, -1)
		local over = b + dir * 5
		muzzle(1.6)
		F.streak(a, over, WHITE:Lerp(color, 0.55), 0.3, 0.18)
		B.lance(a, over, { color = color, force = 1.7, dur = 0.18 })
		return true
	elseif move.id == "pillarShot" then
		muzzle(1)
		dart(a, floor + UP * 0.6, color, 0.9, 280)
		F.later(math.clamp((b - a).Magnitude / 280, 0.05, 0.22), function()
			rip(floor, 13, color, 1.5)
			floorRing(floor, 1, move.splash or 5, 0.26, color, 0.8)
		end)
		return true
	elseif move.id == "gatherShot" then
		muzzle(1)
		dart(a, b, color, 0.8, 280)
		pull(floor, (move.splash or 13) * 0.8, color)
		return true
	elseif move.id == "burstShot" then
		muzzle(1.7)
		local T = dart(a, b, color, 2.1, 240)
		F.later(T, function()
			F.coreFlash(b, color, 1.7, 0.14)
			floorRing(floor, 2, move.splash or 9, 0.3, color, 0.85)
			F.elementBurst(b, d.element, 0.8, { color = color })
		end)
		return true
	elseif move.id == "rainShot" then
		if beat == 1 then
			muzzle(1)
			floorRing(floor, move.splash or 9, (move.splash or 9) + 0.6, 0.6, color, 0.4)
		end
		for i = 1, if F.quality().low then 2 else 4 do
			local r, t = math.sqrt(math.random()) * (move.splash or 9) * 0.85, math.random() * 6.283
			local at = floor + V(math.cos(t) * r, 0, math.sin(t) * r)
			if i == 1 then
				at = V(b.X, y, b.Z)
			end
			F.later((i - 1) * 0.025, function()
				local top = at + V(-3.5, 17, -2)
				F.streak(top:Lerp(at, 0.35), at, WHITE:Lerp(color, 0.4), 0.17, 0.15)
				F.dust(at, 0.45, 1)
			end)
		end
		return true
	elseif move.id == "volleyShot" then
		muzzle(0.8)
		local side = flat(b - a):Cross(UP) * (if beat == 2 then 1.3 elseif beat == 1 then -1.3 else 0)
		dart(a + side + UP * (if beat == 3 then 1 else 0.2), b, color, if beat == 3 then 1.5 else 1, 300)
		if beat < 3 then
			dart(a - side * 0.5 + UP * 0.9, b + side * 0.5, color, 0.7, 300)
		end
		return true
	elseif move.id == "pinShot" then
		muzzle(1)
		dart(a, b, color, 1.2, 300)
		return true
	elseif move.does == "air" or move.does == "dash" or move.does == "counter" then
		muzzle(0.9)
		dart(a, b, if move.does == "counter" then WHITE else color, if move.does == "counter" then 1.7 else 1, 330)
		return true
	end
	return false
end

-- ── the foe's answer ────────────────────────────────────────────────────────────────────
function PurposeFx.answer(d: any)
	local F, B = mod("CombatFx"), mod("BlowFx")
	if not F or not B then
		return
	end
	local at = v3(d.at)
	if F.share(at) <= 0 then
		return
	end
	if d.fx == "guarded" then
		-- (your blow glances off its guard)
		local toward = if d.from then flat(v3(d.from) - at) else nil
		B.guard(at + (toward or V(0, 0, 1)) * 2, toward, GUARD, false)
	elseif d.fx == "guardSmash" then
		-- (its guard really was up: the same break again, a size over the blow's own)
		local who = d.model
		pcall(function()
			who = who or (game:GetService("Players") :: any):GetPlayerByUserId(d.player).Character
		end)
		local H = mod("HitFeel")
		local tint, how = GOLD, "split"
		if H and H.breaks then
			tint, how = H.breaks(who)
		end
		local root = who and who:FindFirstChild("HumanoidRootPart")
		B.broken(at + UP * 0.6, if root then flat(root.Position - at) else nil, { kind = how, color = tint, k = 1.35 })
		F.light(at, tint, 7, 5, 16, 0.22)
	elseif d.fx == "answers" then
		if d.what == "guard" or d.what == "hard" then
			local tint = if d.what == "hard" then Color3.fromRGB(255, 120, 92) else GUARD
			floorRing(at - UP * 3, 5, 2.4, 0.3, tint, 0.8)
			local S = sprites("shockring", "plane")
			if S then
				S.plane("shockring", { at = at, normal = V(0, 0, 1), faceCamera = true, life = 0.24, size = { { 0, 9 }, { 1, 4.5 } }, alpha = { { 0, 0 }, { 0.3, 0.9 }, { 1, 0 } }, color = tint, bright = F.bright(1.7), rot = 0 })
			end
		else
			F.coreFlash(at + UP * 1.5, Color3.fromRGB(255, 84, 72), 1.5, 0.12)
		end
	end
	local W, HS = mod("WorldSfx"), mod("HitSfx")
	if d.fx == "guardSmash" and HS then
		Watch.try("PurposeFx: moment", HS.moment, "guardBreak", at, d.player == nil or d.player == ((game:GetService("Players") :: any).LocalPlayer or {}).UserId)
	elseif W and W.play then
		Watch.try("PurposeFx: play", W.play, "metal.clang", at, { volume = 0.34, pitch = if d.what == "hard" then 0.7 else 1 })
	end
end

return PurposeFx
