--[[
	THE NIGHT CARNIVAL'S 56 ATTACKS, SEEN AND HEARD (BitLeveling, client). server/HunterLive/CarnivalMoves tells
	of each: cv_tele (its mark on the floor: exactly the shape that hits, Hunter/CarnivalAttacks), cv_lock (a mark
	that went after you stands still now), cv_hit (it lands), cv_off (it never will), cv_pull (you are dragged).
	And of the bow of the last show's host (DO NOT APPLAUD, near the end): cv_bow, cv_dark, cv_clap, cv_still.
	client/MonsterAnim.fx hands them on: CarnivalFx.fx(d, H), H: { home, effect, shot, cfx }.

	The marks are client/FloorMarks', in the attack's own first color. What lands is one of LOOK (by the attack's
	`look`), drawn with client/CombatFx's pooled light, dust and chips in its two colors, and sounds from
	client/WorldSfx's own set. A mark is never left out, however much is being drawn.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Attacks = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("CarnivalAttacks")) :: any
local FloorMarks = require(script.Parent:WaitForChild("FloorMarks")) :: any

local Fx = {}
local V = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local rad, sin, cos, pi, max, min = math.rad, math.sin, math.cos, math.pi, math.max, math.min
local function v3(a: any): Vector3
	return if typeof(a) == "Vector3" then a else V(a[1], a[2], a[3])
end
local function tone(c: any): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end
local Sfx: any = nil
local function sound(name: string?, at: any, volume: number?, pitch: number?)
	if not name then
		return
	end
	if Sfx == nil then
		local ok, mod = pcall(function()
			return require(script.Parent:FindFirstChild("WorldSfx") :: any)
		end)
		Sfx = if ok and mod then mod else false
	end
	if Sfx then
		pcall(Sfx.play, name, at, { volume = volume or 1, pitch = pitch or 1 })
	end
end

-- ── where things are in its shape. p: its start or its middle, on the floor ───────
local function side(dir: Vector3): Vector3
	return V(-dir.Z, 0, dir.X)
end
-- n places down a line (off: so far to its right)
local function down(q: any, n: number, fn: (Vector3, number) -> (), off: number?)
	for i = 1, n do
		local u = (i - 0.5) / n
		fn(q.p + q.dir * (q.a.len * u) + side(q.dir) * (off or 0), u)
	end
end
-- n ways out over a cone (each a flat way, one long)
local function fan(q: any, n: number, fn: (Vector3, number) -> ())
	local all = rad(q.a.angle)
	for i = 1, n do
		local t = if n == 1 then 0 else ((i - 1) / (n - 1) - 0.5) * all * 0.92
		fn(V(q.dir.X * cos(t) - q.dir.Z * sin(t), 0, q.dir.X * sin(t) + q.dir.Z * cos(t)), t)
	end
end
-- n places round it, r out
local function round(q: any, n: number, r: number, fn: (Vector3, Vector3, number) -> ())
	local a0 = math.random() * 6
	for i = 1, n do
		local t = a0 + i / n * pi * 2
		local out = V(cos(t), 0, sin(t))
		fn(q.p + out * r, out, i)
	end
end
local function facing(p: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(p, p + dir)
end
local UP = V(0, 1, 0)

-- ── WHAT EACH ONE LOOKS LIKE AS IT LANDS ──────────────────────────────────────────
-- q: { a (the attack), p (on the floor), dir, c1, c2, n (which of its hits), big (its body's size), by (where it stands) }
-- F: client/CombatFx. wind, hit: { sound, volume, pitch }
local LOOK: { [string]: any } = {}
Fx.LOOK = LOOK
local function L(name: string, wind: any?, hit: any, draw: (any, any) -> ())
	LOOK[name] = { wind = wind, hit = hit, draw = draw }
end
local function boom(F: any, q: any, r: number, shake: number?)
	F.shockRing(q.p + UP * 0.3, q.c1, r)
	F.groundRing(q.p, q.c2, r * 0.7, { dust = true })
	if shake then
		F.shakeAt(q.p, shake, r + 45)
	end
end

-- E: tickets, a lamp, a moth's draft
L("punch", { "air.flick", 0.8, 1.2 }, { "blunt.hit", 1, 1.2 }, function(F, q)
	for _, s in { -1, 1 } do
		local at = q.p + side(q.dir) * s * 1.1
		F.emitAt("star", at + UP * 0.5, 1, q.c2, 0.6)
		F.chips(at + UP * 0.4, 4, q.c2, { long = 2.4, size = 0.26 })
	end
	F.groundRing(q.p, q.c1, q.a.r, { dust = true })
end)
L("tear", { "air.flick", 0.7, 1.5 }, { "whip.crack", 0.6, 1.5 }, function(F, q)
	F.streak(q.p + UP * 0.8, q.p + q.dir * q.a.len + UP * 0.8, q.c2, 0.35, 0.3)
	down(q, 4, function(at)
		F.chips(at + UP * 0.7, 3, q.c2, { long = 2.6, size = 0.24, dir = UP })
		F.dust(at, 0.8, 2)
	end)
end)
L("clip", { "air.flick", 0.8, 1 }, { "blade.hit", 0.7, 1.5 }, function(F, q)
	local tilt = if q.n % 2 == 1 then 28 else -28
	F.slashArc(facing(q.p + q.dir * 0.8 + UP * 1.6, q.dir) * CFrame.Angles(0, 0, rad(tilt)), { radius = q.a.len * 0.85, span = q.a.angle, width = 0.55, color = q.c1, dur = 0.24 })
	F.emitAt("flare", q.p + q.dir * 3 + UP * 1.6, 1, q.c2, 0.6)
end)
L("thread", { "fire.sizzle", 0.7, 1.4 }, { "volt.zap", 0.6, 1.2 }, function(F, q)
	local a, b = q.p + UP * 1.5, q.p + q.dir * q.a.len + UP * 0.6
	F.streak(a, b, q.c1, 0.4, 0.34)
	F.streak(a, b, WHITE, 0.14, 0.24)
	F.sparks(b, q.c1, 10)
	down(q, 3, function(at)
		F.puff("embers", at + UP * 0.8, 3, q.c1, 0.7)
	end)
end)
L("wax", { "fire.sizzle", 0.7, 0.9 }, { "slime.splat", 0.9, 1.1 }, function(F, q)
	F.puff("drips", q.p + UP * 2.4, 12, q.c1, 1.2)
	F.puff("bubbles", q.p + UP * 0.3, 8, q.c1, 1)
	F.groundRing(q.p, q.c1, q.a.r)
	F.light(q.p + UP * 1.5, q.c1, 3, 9, 0, 0.6)
end)
L("draft", { "wind.suck", 0.7, 1.3 }, { "wind.burst", 0.9, 1.2 }, function(F, q)
	F.shockRing(q.p + UP * 0.8, q.c2, q.a.r, { r0 = q.a.inner })
	round(q, 7, q.a.inner + 1, function(at, out)
		F.puff("jet", facing(at + UP * 0.9, out), 3, q.c1, 0.6)
		F.dust(at + out * 2, 1, 2)
	end)
end)
-- D: boards, a tail, a dusty moth
L("planks", { "plant.creak", 1, 0.8 }, { "plant.splinter", 1.1, 0.9 }, function(F, q)
	for row = 1, 3 do
		fan(q, row + 1, function(d)
			local at = q.p + d * (q.a.len * row / 3.2)
			F.chips(at + UP * 0.3, 3, if row % 2 == 0 then q.c2 else q.c1, { long = 5, size = 0.3, dir = UP })
			F.dust(at, 1.1, 3)
		end)
	end
	F.shakeAt(q.p, 0.25, 40)
end)
L("tail", { "reptile.hiss", 0.8, 0.9 }, { "heavy.whoosh", 1, 0.8 }, function(F, q)
	F.slashArc(facing(q.p + UP * 1.2, -q.dir), { radius = q.a.r * 0.86, span = 290, width = 1.5, color = q.c1, dur = 0.4, sweep = 0.22 })
	round(q, 8, (q.a.inner + q.a.r) / 2, function(at, out)
		F.puff("dust", facing(at + UP * 0.3, out), 2, Color3.fromRGB(150, 140, 128), 1.2)
	end)
end)
L("rails", { "metal.clang", 0.5, 1.3 }, { "city.brake", 0.6, 1.2 }, function(F, q)
	for _, s in { -1, 1 } do
		local off = s * q.a.wide * 0.32
		F.streak(q.p + side(q.dir) * off + UP * 0.3, q.p + q.dir * q.a.len + side(q.dir) * off + UP * 0.3, q.c1, 0.4, 0.5)
		down(q, 5, function(at, u)
			F.later(u * 0.35, function()
				F.sparks(at + UP * 0.3, q.c2, 3, UP - q.dir * 0.6)
			end)
		end, off)
	end
	F.later(Attacks.runFor(q.a), function()
		F.dust(q.p + q.dir * q.a.len, 2, 7)
	end)
end)
L("silk", { "flier.flap", 0.8, 1.2 }, { "arcane.shimmer", 0.9, 1 }, function(F, q)
	F.puff("mist", q.p + UP * 2, 7, q.c1, 1.3)
	F.puff("motes", q.p + UP * 1, 14, q.c2, 1.1)
	F.groundRing(q.p, q.c2, q.a.r)
end)
L("scales", { "arcane.shimmer", 0.8, 1.4 }, { "holy.ding", 0.9, 0.9 }, function(F, q)
	F.emitAt("flare", q.p + UP * 3, 1, q.c2, 2.2)
	fan(q, 7, function(d)
		F.streak(q.p + UP * 2.6, q.p + d * q.a.len + UP * 0.8, q.c1, 0.3, 0.32)
		F.puff("flakes", q.p + d * q.a.len * 0.65 + UP * 1.6, 3, q.c2, 1)
	end)
	F.light(q.p + UP * 3, q.c2, 4, 14, 0, 0.3)
end)
L("seam", { "flier.screech", 0.5, 1.3 }, { "thrust.swish", 1, 0.9 }, function(F, q)
	-- (stitches across the line it comes down)
	down(q, 8, function(at, u)
		F.later(u * 0.32, function()
			local s = side(q.dir) * (q.a.wide * 0.45)
			F.streak(at - s + UP * 0.4 - q.dir * 0.6, at + s + UP * 0.4 + q.dir * 0.6, q.c2, 0.26, 0.4)
		end)
	end)
	F.streak(q.p + UP * 0.6, q.p + q.dir * q.a.len + UP * 0.6, q.c1, 0.4, 0.45)
end)
-- C: a drum, a string, needles
L("drum", { "steps.march", 0.7, 1 }, { "air.pound", 1.1, 0.9 }, function(F, q)
	for i, r in { q.a.inner, (q.a.inner + q.a.r) / 2, q.a.r } do
		F.shockRing(q.p + UP * 0.3, if i == 2 then q.c2 else q.c1, r, { r0 = max(1, r - 4), delay = (i - 1) * 0.07 })
	end
	F.groundRing(q.p, q.c1, q.a.r, { dust = true })
	F.shakeAt(q.p, 0.35, 45)
end)
L("beaters", { "wood.smack", 0.7, 1.2 }, { "blunt.hit", 1.1, 0.9 }, function(F, q)
	F.impact(q.p + UP * 0.8, { color = q.c1, weight = 1.2 })
	F.groundRing(q.p, if q.n == 1 then q.c1 else q.c2, q.a.r, { dust = true })
	F.puff("rays", q.p + UP * 1, 1, q.c2, 1)
end)
L("carpet", { "steps.march", 0.9, 1.1 }, { "step.giant", 0.9, 1.2 }, function(F, q)
	for _, s in { -0.5, 0.5 } do
		F.streak(q.p + side(q.dir) * (q.a.wide * s) + UP * 0.25, q.p + q.dir * q.a.len + side(q.dir) * (q.a.wide * s) + UP * 0.25, q.c1, 0.5, 0.6)
	end
	down(q, 7, function(at, u)
		F.later(u * Attacks.runFor(q.a), function()
			F.puff("dust", at + side(q.dir) * (if math.random() < 0.5 then 1.4 else -1.4) + UP * 0.3, 3, q.c2, 1.3)
		end)
	end)
end)
L("string", { "bow.draw", 1, 1.2 }, { "whip.crack", 0.9, 0.9 }, function(F, q)
	for i = -1, 1 do
		F.streak(q.p + q.dir * q.a.len + side(q.dir) * i * 1.1 + UP * 0.5, q.p + UP * 3, if i == 0 then q.c1 else q.c2, 0.2, 0.45)
	end
	F.puff("inward", q.p + q.dir * 3 + UP * 1.6, 8, q.c1, 0.9)
end)
L("stitch", { "heal.sparkle", 0.7, 0.9 }, { "heal.sparkle", 1, 1.1 }, function(F, q)
	F.puff("plus", q.p + UP * 1.5, 12, q.c2, 1.1)
	F.groundRing(q.p, q.c1, q.a.r)
	round(q, 6, q.a.r * 0.6, function(at, out)
		F.streak(at + UP * 0.4 - side(out) * 0.8, at + UP * 1.6 + side(out) * 0.8, q.c1, 0.2, 0.4)
	end)
end)
L("needles", { "blade.draw", 0.7, 1.5 }, { "knife.hit", 1, 1.3 }, function(F, q)
	fan(q, 9, function(d)
		F.streak(q.p + d * 2 + UP * 1.9, q.p + d * q.a.len + UP * 0.5, q.c2, 0.2, 0.3)
		F.sparks(q.p + d * q.a.len + UP * 0.3, q.c1, 2, UP - d)
	end)
end)
-- B: pipes, a hart, a toll keeper
L("cork", { "gate.whomp", 0.5, 1.5 }, { "earth.burst", 0.9, 1.3 }, function(F, q)
	F.coreFlash(q.p + UP * 1, q.c1, 2)
	boom(F, q, q.a.r, 0.4)
	F.chips(q.p + UP * 0.6, 9, q.c1, { long = 1.6, size = 0.36, dir = UP })
	F.puff("smoke", q.p + UP * 1, 5, Color3.fromRGB(120, 112, 110), 1.3)
end)
L("pipe", { "wind.suck", 1, 0.8 }, { "ab.beam.energy", 1, 0.8 }, function(F, q)
	for i = -2, 2 do
		local s = side(q.dir) * (i / 2 * q.a.wide * 0.42)
		F.streak(q.p + s + UP * 2.3, q.p + s + q.dir * q.a.len + UP * 1.8, if i % 2 == 0 then q.c1 else q.c2, 0.8, 0.5)
	end
	down(q, 6, function(at)
		F.puff("mist", at + UP * 1.8, 2, q.c2, 1.2)
	end)
	F.coreFlash(q.p + q.dir * 3 + UP * 2.3, q.c1, 1.6)
	F.shakeAt(q.p, 0.3, 60)
end)
L("steam", { "water.bubble", 0.9, 0.7 }, { "wind.big", 0.8, 1.2 }, function(F, q)
	round(q, 12, (q.a.inner + q.a.r) / 2, function(at, out)
		F.puff("jet", CFrame.lookAt(at, at + UP * 4 + out), 3, WHITE:Lerp(q.c1, 0.3), 0.8)
		F.puff("mist", at + UP * 1.2, 2, WHITE:Lerp(q.c1, 0.35), 1.4)
	end)
	F.shockRing(q.p + UP * 0.5, q.c2, q.a.r, { r0 = q.a.inner })
end)
L("antlers", { "beast.growl", 0.7, 1.2 }, { "blade.hit", 1, 0.8 }, function(F, q)
	for i, r in { 1, 0.78, 0.56 } do
		F.later((i - 1) * 0.05, function()
			F.slashArc(facing(q.p + UP * (1 + i * 0.5), q.dir) * CFrame.Angles(0, 0, rad(-10 + i * 8)), { radius = q.a.len * r, span = q.a.angle, width = 1.1, color = if i == 2 then q.c2 else q.c1, dur = 0.34 })
		end)
	end
	F.dust(q.p + q.dir * q.a.len * 0.6, 1.4, 6)
end)
L("hooves", { "beast.growl", 0.6, 1.4 }, { "step.giant", 1.1, 1.1 }, function(F, q)
	boom(F, q, q.a.r, 0.35)
	for _, s in { -1, 1 } do
		F.emitAt("star", q.p + side(q.dir) * s * 1.5 + UP * 0.6, 1, q.c1, 1)
	end
	F.puff("motes", q.p + UP * 0.5, 12, q.c1, 1)
end)
L("tags", { "chain.rattle", 1, 0.9 }, { "wind.suck", 1.1, 0.7 }, function(F, q)
	-- (everything with a number on it goes in)
	fan(q, 8, function(d)
		F.streak(q.p + d * q.a.len + UP * 0.7, q.p + q.dir * 3 + UP * 2.4, q.c1, 0.3, 0.5)
		F.chips(q.p + d * q.a.len * (0.5 + math.random() * 0.4) + UP * 1, 2, q.c2, { long = 2, size = 0.4, dir = -d })
	end)
	F.puff("vortex", q.p + q.dir * 4 + UP * 2.4, 2, q.c2, 1.6)
end)
L("pad", { "monster.growl", 0.9, 0.6 }, { "earth.quake", 1, 1.1 }, function(F, q)
	boom(F, q, q.a.r * 1.1, 0.8)
	F.debris(q.p, 10, Color3.fromRGB(120, 104, 92), q.a.r * 0.9, 0.9)
	F.decal(q.p, "earth", q.a.r * 0.7, 6)
	round(q, 10, q.a.r * 0.8, function(at)
		F.dust(at, 2, 3)
	end)
end)
L("bell", { "bell.ring", 0.8, 0.7 }, { "cine.gong", 0.9, 1.1 }, function(F, q)
	for i, r in { q.a.inner, (q.a.inner + q.a.r) / 2, q.a.r } do
		F.shockRing(q.p + UP * (0.4 + i * 0.3), if i == 2 then q.c2 else q.c1, r, { r0 = max(1, r - 7), delay = (i - 1) * 0.09 })
	end
	round(q, 9, (q.a.inner + q.a.r) / 2, function(at)
		F.streak(at + UP * 0.2, at + UP * 5, q.c1, 0.3, 0.4)
	end)
	F.shakeAt(q.p, 0.45, 70)
end)
L("keys", { "chain.clink", 1, 0.9 }, { "metal.clang", 1, 1.2 }, function(F, q)
	for i = -2, 2 do
		local s = side(q.dir) * (i * q.a.wide * 0.2)
		F.streak(q.p + s * 0.4 + UP * 2.2, q.p + s + q.dir * q.a.len + UP * 0.6, q.c2, 0.35, 0.34)
		F.sparks(q.p + s + q.dir * q.a.len * (0.8 + math.random() * 0.2) + UP * 0.4, q.c2, 4, UP - q.dir)
	end
	F.chips(q.p + q.dir * q.a.len * 0.9 + UP * 0.5, 7, q.c2, { long = 2.6, size = 0.34, material = Enum.Material.Metal })
end)
-- A: a wheel off its axle, a bird on stilts, a choir
L("wheel", { "city.brake", 0.7, 0.8 }, { "ab.debris", 1, 0.9 }, function(F, q)
	for _, s in { -1, 1 } do
		F.streak(q.p + side(q.dir) * s * q.a.wide * 0.2 + UP * 0.3, q.p + q.dir * q.a.len + side(q.dir) * s * q.a.wide * 0.2 + UP * 0.3, q.c1, 0.7, 0.7)
	end
	down(q, 9, function(at, u)
		F.later(u * Attacks.runFor(q.a), function()
			F.puff("embers", at + UP * 0.4, 4, q.c2, 1)
			F.dust(at, 1.8, 3)
			F.sparks(at + UP * 0.3, q.c1, 3, UP - q.dir)
		end)
	end)
	F.shakeAt(q.p + q.dir * q.a.len * 0.5, 0.5, 60)
end)
L("spokes", { "holy.rise", 0.7, 0.8 }, { "fire.burst", 0.9, 1.1 }, function(F, q)
	for i = 0, 11 do
		F.later(i * 0.018, function()
			local t = i / 12 * pi * 2
			local out = V(cos(t), 0, sin(t))
			local at = q.p + out * ((q.a.inner + q.a.r) / 2)
			F.streak(at + UP * 11, at + UP * 0.3, q.c2, 0.6, 0.36)
			F.puff("embers", at + UP * 0.5, 3, q.c1, 0.8)
		end)
	end
	F.shockRing(q.p + UP * 0.4, q.c2, q.a.r, { r0 = q.a.inner })
end)
L("hands", { "heavy.whoosh", 0.7, 0.7 }, { "shield.bang", 0.9, 0.8 }, function(F, q)
	for _, s in { -1, 1 } do
		F.slashArc(facing(q.p + UP * 1.8, q.dir) * CFrame.Angles(0, rad(-s * 22), rad(s * 14)), { radius = q.a.len * 0.86, span = q.a.angle * 0.62, width = 1.4, color = if s > 0 then q.c1 else q.c2, dur = 0.36 })
	end
	F.impact(q.p + q.dir * q.a.len * 0.6 + UP * 1.6, { color = q.c1, weight = 1.4 })
end)
L("shears", { "blade.draw", 0.9, 1.2 }, { "blade.hit", 1.1, 0.9 }, function(F, q)
	local s = side(q.dir) * (q.a.wide * 0.4)
	local b = q.p + q.dir * q.a.len
	F.streak(q.p - s + UP * 2.2, b + s + UP * 0.7, q.c1, 0.5, 0.36)
	F.streak(q.p + s + UP * 1.4, b - s + UP * 0.7, q.c2, 0.5, 0.36)
	F.sparks(b + UP * 0.6, q.c2, 14, -q.dir + UP)
	F.emitAt("flare", b + UP * 0.8, 1, q.c1, 1.4)
end)
L("feathers", { "flier.flap", 1, 0.8 }, { "ab.whoosh", 0.9, 1.2 }, function(F, q)
	fan(q, 9, function(d, t)
		F.later(math.abs(t) * 0.12, function()
			F.streak(q.p + d * 2.5 + UP * 2.4, q.p + d * q.a.len + UP * 0.8, if math.random() < 0.6 then q.c1 else q.c2, 0.4, 0.3)
		end)
	end)
	F.puff("leaves", q.p + q.dir * q.a.len * 0.55 + UP * 1.5, 10, q.c2, 1.1)
end)
L("stilt", { "insect.click", 1, 0.6 }, { "earth.crack", 1.1, 0.9 }, function(F, q)
	F.streak(q.p + UP * 10, q.p + UP * 0.2, q.c2, 0.7, 0.34)
	boom(F, q, q.a.r, 0.4)
	F.debris(q.p, 6, Color3.fromRGB(120, 104, 92), q.a.r * 0.8, 0.6)
	F.decal(q.p, "earth", q.a.r * 0.6, 5)
end)
L("chalk", { "holy.rise", 0.8, 0.7 }, { "holy.choir", 0.8, 0.8 }, function(F, q)
	for i = -1, 1 do
		local s = side(q.dir) * (i * q.a.wide * 0.36)
		F.streak(q.p + s + UP * 0.4, q.p + s + q.dir * q.a.len + UP * 0.4, if i == 0 then WHITE else q.c1, 0.85, 0.55)
	end
	down(q, 6, function(at, u)
		F.later(u * 0.12, function()
			F.streak(at + UP * 0.2, at + UP * 5.5, q.c1, 0.6, 0.45)
			F.puff("mist", at + UP * 0.8, 2, q.c2, 1.1)
		end)
	end)
end)
L("ripples", { "void.whisper", 0.9, 1 }, { "bell.hit", 1, 0.7 }, function(F, q)
	for i = 1, 4 do
		F.later((i - 1) * 0.08, function()
			F.slashArc(facing(q.p + UP * 1, q.dir), { radius = q.a.len * i / 4, span = q.a.angle, width = 0.9, color = if i % 2 == 0 then q.c2 else q.c1, dur = 0.42 })
		end)
	end
end)
L("seal", { "holy.swell", 0.8, 0.9 }, { "ab.shield", 1, 0.9 }, function(F, q)
	F.puff("hex", q.p + UP * 3, 1, q.c2, 1.8)
	F.puff("runes", q.p + UP * 0.3, 1, q.c1, q.a.r * 0.5)
	F.groundRing(q.p, q.c1, q.a.r)
	F.puff("drips", q.p + UP * 5, 9, q.c1, 1.2)
end)
L("gutter", { "wind.suck", 0.9, 0.6 }, { "void.reverse", 1, 0.9 }, function(F, q)
	-- (every candle round it goes out, and the air with it)
	round(q, 12, (q.a.inner + q.a.r) / 2, function(at, out)
		F.puff("flame", at + UP * 0.8, 2, q.c1, 0.9)
		F.later(0.22, function()
			F.puff("smoke", at + UP * 1.2, 2, q.c2, 1)
			F.streak(at + UP * 0.8, at - out * (q.a.r * 0.4) + UP * 2, q.c2, 0.3, 0.4)
		end)
	end)
	F.shockRing(q.p + UP * 0.5, q.c2, q.a.r, { r0 = q.a.inner })
end)
L("singers", { "ghost.exhale", 0.9, 1 }, { "ghost.exhale", 1.1, 0.7 }, function(F, q)
	round(q, 7, q.a.r * 0.66, function(at)
		F.streak(at + UP * 0.2, at + UP * 6.5, if q.n == 1 then q.c1 else q.c2, 0.8, 0.5)
		F.puff("motes", at + UP * 1, 2, q.c1, 1)
	end)
	F.shockRing(q.p + UP * 0.5, if q.n == 1 then q.c2 else q.c1, q.a.r)
end)
-- S: a tent that walks, a lion of brass
L("stakes", { "wood.smack", 1, 0.8 }, { "plant.splinter", 1.1, 0.7 }, function(F, q)
	round(q, 14, (q.a.inner + q.a.r) / 2, function(at, out)
		F.streak(at - UP * 0.5, at + UP * 4.5 + out * 1.4, q.c1, 0.7, 0.5)
		F.chips(at + UP * 0.4, 2, q.c1, { long = 4, size = 0.3, dir = UP + out })
		F.dust(at, 1.6, 2)
	end)
	F.shakeAt(q.p, 0.5, 60)
end)
L("canvas", { "plant.rustle", 1, 0.7 }, { "wind.big", 1, 0.9 }, function(F, q)
	fan(q, 7, function(d)
		F.streak(q.p + d * q.a.len + UP * 0.3, q.p + d * 3 + UP * 0.6, if math.random() < 0.5 then q.c1 else q.c2, 0.9, 0.5)
		F.dust(q.p + d * q.a.len * 0.7, 1.7, 3, q.c1)
	end)
end)
L("roof", { "magic.poof", 0.8, 0.8 }, { "magic.poof", 1.1, 0.9 }, function(F, q)
	F.puff("smoke", q.p + UP * 1, 7, q.c1, 1.6)
	F.chips(q.p + UP * 1.5, 8, q.c2, { long = 1.8, size = 0.28, dir = UP })
	F.chips(q.p + UP * 1.5, 8, q.c1, { long = 1.8, size = 0.28, dir = UP })
	F.shockRing(q.p + UP * 0.4, q.c2, q.a.r)
end)
L("whip", { "bow.draw", 1, 0.7 }, { "whip.crack", 1.2, 0.7 }, function(F, q)
	local s = side(q.dir) * (q.a.wide * 0.3)
	local b = q.p + q.dir * q.a.len
	for k, m in { -1, 1 } do
		F.bolt(q.p + s * m + UP * 3, b + s * m * 0.3 + UP * 0.6, { color = if k == 1 then q.c1 else q.c2, width = 0.7, jitter = 0.05, life = 0.42 })
	end
	down(q, 6, function(at)
		F.dust(at, 1.6, 3)
	end)
	F.shakeAt(b, 0.4, 50)
end)
L("hoop", { "fire.whoosh", 0.9, 0.9 }, { "fire.explode", 0.9, 1.1 }, function(F, q)
	round(q, 14, q.a.r * 0.92, function(at)
		F.puff("flame", at + UP * 0.8, 3, q.c2, 1.3)
	end)
	boom(F, q, q.a.r, 0.6)
	F.puff("embers", q.p + UP * 0.8, 14, q.c1, 1.2)
	F.light(q.p + UP * 3, q.c2, 5, 18, 0, 0.5)
end)
L("leaf", { "beast.growl", 1, 0.6 }, { "boss.roar", 0.6, 1.2 }, function(F, q)
	for i = 1, 3 do
		F.later((i - 1) * 0.09, function()
			F.slashArc(facing(q.p + UP * 1.8, q.dir), { radius = q.a.len * i / 3, span = q.a.angle, width = 1.2, color = if i == 2 then q.c1 else q.c2, dur = 0.46 })
		end)
	end
	fan(q, 6, function(d)
		F.puff("leaves", q.p + d * q.a.len * (0.35 + math.random() * 0.5) + UP * 1.4, 4, q.c2, 1.3)
	end)
	F.shakeAt(q.p, 0.5, 60)
end)
L("streak", { "beast.growl", 0.8, 1 }, { "ab.dash", 1.1, 0.8 }, function(F, q)
	for i = -1, 1 do
		local s = side(q.dir) * (i * q.a.wide * 0.3)
		F.streak(q.p + s + UP * 1.4, q.p + s + q.dir * q.a.len + UP * 1.4, if i == 0 then q.c2 else q.c1, 0.8, 0.5)
	end
	down(q, 7, function(at, u)
		F.later(u * Attacks.runFor(q.a), function()
			F.puff("embers", at + UP * 1, 4, q.c1, 1.1)
			F.dust(at, 1.7, 2)
		end)
	end)
end)
L("embers", { "chain.rattle", 0.8, 0.7 }, { "fire.burst", 1, 0.9 }, function(F, q)
	for ring = 1, 2 do
		round(q, 7 + ring * 2, q.a.inner + (q.a.r - q.a.inner) * (ring * 0.42), function(at)
			F.later(math.random() * 0.2, function()
				F.streak(at + UP * 6, at + UP * 0.3, q.c1, 0.35, 0.3)
				F.puff("embers", at + UP * 0.4, 4, q.c1, 1)
			end)
		end)
	end
	F.shockRing(q.p + UP * 0.4, q.c1, q.a.r, { r0 = q.a.inner })
end)
-- the last act
L("stars", { "cine.shimmer", 0.8, 0.8 }, { "thrust.hit", 1.2, 0.6 }, function(F, q)
	F.streak(q.p + UP * 3, q.p + q.dir * q.a.len + UP * 2.4, q.c1, 0.95, 0.5)
	F.streak(q.p + UP * 3, q.p + q.dir * q.a.len + UP * 2.4, WHITE, 0.4, 0.36)
	down(q, 8, function(at, u)
		F.later(u * 0.12, function()
			F.emitAt("star", at + UP * 1.2, 1, q.c2, 1.2)
			F.groundRing(at, q.c2, q.a.wide * 0.5, { glow = false })
		end)
	end)
	F.impact(q.p + q.dir * q.a.len * 0.96 + UP * 2, { color = q.c1, weight = 2.4 })
	F.shakeAt(q.p + q.dir * q.a.len * 0.6, 0.7, 70)
end)
L("glove", { "wind.suck", 0.9, 0.7 }, { "ab.whoosh.big", 1.1, 0.8 }, function(F, q)
	for i, r in { 1, 0.82, 0.64, 0.46 } do
		F.later((i - 1) * 0.03, function()
			F.slashArc(facing(q.p + UP * (1.2 + i * 0.7), q.dir), { radius = q.a.len * r, span = q.a.angle, width = 1.9, color = if i % 2 == 0 then q.c2 else q.c1, dur = 0.42, sweep = 0.14 })
		end)
	end
	fan(q, 5, function(d)
		F.dust(q.p + d * q.a.len * 0.8, 2.2, 4)
	end)
	F.shakeAt(q.p, 0.6, 70)
end)
L("stool", { "wood.smack", 0.9, 0.7 }, { "boss.crash", 0.8, 1.2 }, function(F, q)
	F.streak(q.p + UP * 16, q.p + UP * 0.3, q.c2, 0.95, 0.42)
	boom(F, q, q.a.r, 0.7)
	F.chips(q.p + UP * 0.8, 12, q.c1, { long = 5, size = 0.36, dir = UP })
	F.decal(q.p, "earth", q.a.r * 0.6, 5)
end)
L("rope", { "chain.rattle", 1, 0.7 }, { "whip.crack", 1.1, 0.6 }, function(F, q)
	round(q, 12, q.a.r - 1, function(at)
		F.streak(at + UP * 0.2, at + UP * 5, q.c2, 0.5, 0.5)
	end)
	for _, r in { q.a.inner + 1, (q.a.inner + q.a.r) / 2, q.a.r } do
		F.shockRing(q.p + UP * 1.4, q.c1, r, { r0 = r * 0.7 })
	end
	F.shakeAt(q.p, 0.5, 70)
end)
L("programs", { "plant.rustle", 1.1, 1 }, { "wind.big", 1.1, 1 }, function(F, q)
	fan(q, 11, function(d)
		F.streak(q.p + d * 3 + UP * (1.5 + math.random() * 3), q.p + d * q.a.len + UP * (0.6 + math.random() * 2), if math.random() < 0.5 then q.c1 else q.c2, 0.6, 0.36)
		F.chips(q.p + d * q.a.len * (0.3 + math.random() * 0.6) + UP * 2, 2, q.c2, { long = 1.4, size = 0.5, dir = d })
	end)
	F.shakeAt(q.p, 0.5, 70)
end)
L("fans", { "blade.draw", 1, 0.8 }, { "blade.hit", 1.1, 0.7 }, function(F, q)
	for k, off in Attacks.lanes(q.a) do
		local c = if k == 1 then q.c1 else q.c2
		for i = -1, 1 do
			down({ p = q.p, dir = q.dir, a = q.a }, 5, function(at, u)
				F.later(u * 0.16, function()
					F.streak(at - q.dir * 4 + UP * 0.6, at + q.dir * 4 + UP * 3.2, c, 0.55, 0.34)
				end)
			end, off + i * q.a.wide * 0.3)
		end
	end
	F.shakeAt(q.p + q.dir * q.a.len * 0.5, 0.6, 80)
end)
L("clap", { "void.suck", 1, 0.8 }, { "air.pound", 1.2, 0.6 }, function(F, q)
	F.coreFlash(q.p + UP * 4, q.c2, 3)
	for _, s in { -1, 1 } do
		F.slashArc(CFrame.lookAt(q.p + UP * 4 + side(q.dir) * s * 1.5, q.p + UP * 9 + side(q.dir) * s * 1.5, side(q.dir)), { radius = 6, span = 170, width = 1.8, color = q.c2, dur = 0.36 })
	end
	boom(F, q, q.a.r, 0.8)
end)
L("teeth", { "monster.growl", 1, 0.5 }, { "boss.roar.storm", 0.7, 1.1 }, function(F, q)
	for ring = 1, 2 do
		local r = if ring == 1 then q.a.r else (q.a.inner + q.a.r) / 2
		F.later((ring - 1) * 0.1, function()
			round(q, 12, r, function(at, out)
				F.streak(at + UP * 5, at - out * 6 + UP * 0.3, if ring == 1 then q.c1 else q.c2, 0.9, 0.44)
			end)
		end)
	end
	F.shockRing(q.p + UP * 0.6, q.c1, q.a.r, { r0 = q.a.inner })
	F.shakeAt(q.p, 1, 90)
end)
L("train", { "car.approach", 1, 0.7 }, { "cine.tunnel", 1, 1 }, function(F, q)
	for i = -2, 2 do
		for h = 0, 1 do
			local s = side(q.dir) * (i / 2 * q.a.wide * 0.42) + UP * (0.8 + h * 3.4)
			F.streak(q.p + s, q.p + s + q.dir * q.a.len, if (i + h) % 2 == 0 then q.c1 else q.c2, 0.95, 0.7)
		end
	end
	F.coreFlash(q.p + q.dir * 4 + UP * 3, WHITE, 4)
	down(q, 8, function(at, u)
		F.later(u * 0.1, function()
			F.puff("smoke", at + UP * 1.5, 2, q.c2, 1.8)
			F.light(at + UP * 3, q.c1, 4, 16, 0, 0.5)
		end)
	end)
	F.shakeAt(q.p + q.dir * q.a.len * 0.5, 1.1, 90)
end)

-- whatever it is: all of the ground it hit lights up in its color, and dust jumps off it
local function wash(F: any, q: any)
	local a = q.a
	local function lit(at: Vector3, r: number)
		F.emitAt("groundGlow", at + UP * 0.1, 1, q.c1, r)
		F.puff("motes", at + UP * 0.3, 3, q.c2, 0.8)
	end
	if a.shape == "circle" then
		lit(q.p, a.r * 0.95)
	elseif a.shape == "ring" then
		local band = (a.r - a.inner) / 2
		round(q, max(6, math.floor(pi * (a.r + a.inner) / band / 2.2)), a.inner + band, function(at)
			lit(at, band * 1.1)
		end)
	elseif a.shape == "cone" then
		fan(q, 3, function(d, t)
			lit(q.p + d * a.len * (if t == 0 then 0.72 else 0.6), a.len * 0.3)
		end)
		lit(q.p + q.dir * a.len * 0.3, a.len * 0.2)
	else
		for _, off in Attacks.lanes(a) do
			down(q, max(2, math.floor(a.len / a.wide / 1.3)), function(at)
				lit(at, a.wide * 0.6)
			end, off)
		end
	end
end

-- ── the marks ─────────────────────────────────────────────────────────────────────
local marks: { [number]: any } = {}
Fx.marks = marks
-- (a warning has a color that says so. Rock, ash, bone and steam are gray or almost white: a blow of those warns in its
-- second color, or in plain orange. White rings all over Old Bellows' floor said nothing)
local PLAIN = Color3.fromRGB(255, 104, 48) -- art: a warning that has no color of its own
function Fx.warns(a: any): Color3
	for _, c in a.c do
		local top = max(c[1], c[2], c[3])
		if top > 0 and (top - math.min(c[1], c[2], c[3])) / top > 0.42 then
			return tone(c)
		end
	end
	return PLAIN
end
local function layShape(a: any, at: Vector3, dir: Vector3, home: any, big: boolean): any
	local o = { color = Fx.warns(a), heavy = big, name = "CarnivalMark" }
	local list = {}
	local function seat(p: Vector3, d: Vector3): any
		if a.shape == "circle" then
			return "circle", { at = p, radius = a.r }
		elseif a.shape == "ring" then
			return "ring", { at = p, radius = a.r, inner = a.inner }
		elseif a.shape == "cone" then
			return "cone", { at = p, dir = d, length = a.len, angle = a.angle }
		end
		return "lane", { at = p, dir = d, length = a.len, width = a.wide }
	end
	local up = at + V(0, 0.18, 0)
	for _, lane in (if a.shape == "line" then Attacks.lanes(a) else { 0 }) do
		local kind, spec = seat(up + side(dir) * lane, dir)
		table.insert(list, { m = FloorMarks.new(kind, spec, home, o), off = lane })
	end
	return {
		each = function(fn: (any) -> ())
			for _, l in list do
				fn(l.m)
			end
		end,
		-- (it goes after you)
		move = function(p: Vector3, d: Vector3)
			for _, l in list do
				local c = p + V(0, 0.18, 0) + side(d) * l.off
				l.m.anchor.CFrame = CFrame.new(c) * CFrame.Angles(0, math.atan2(-d.X, -d.Z), 0)
			end
		end,
	}
end
local function rootOf(uid: any): BasePart?
	local who = nil
	for _, p in Players:GetPlayers() do
		if p.UserId == uid then
			who = p
		end
	end
	local ch = who and who.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local CUE: { [string]: (any, any) -> () } = {}
function CUE.cv_tele(d, H)
	local a = Attacks.find(d.id)
	if not a then
		return
	end
	local at, dir = v3(d.at), v3(d.dir)
	local lay = layShape(a, at, dir, H.home(), (d.size or 1) >= 3)
	local e = { lay = lay, at = at, dir = dir, follow = d.follow, uid = d.uid }
	marks[d.key] = e
	local by = v3(d.by or d.at)
	local look = LOOK[a.look]
	local F = H.cfx()
	if look and look.wind then
		sound(look.wind[1], by + V(0, 2, 0), look.wind[2] * 0.8, look.wind[3])
	end
	if F and F.charge and not a.go then
		pcall(F.charge, by + V(0, 1.2 + (d.size or 1) * 1.6, 0) + dir * (d.size or 1), tone(a.c[1]), a.t * 0.8, min(3, 0.6 + (d.size or 1) * 0.35))
	end
	if a.look == "cork" and H.shot then
		-- (it goes up out of its pipes, and comes down on you)
		task.delay(a.t * 0.35, function()
			if marks[d.key] == e and not e.gone then
				pcall(H.shot, { at = { by.X, by.Y + 9, by.Z }, to = { at.X, at.Y + 0.6, at.Z }, t = a.t * 0.65, kind = "ball", size = 1.5, c = a.c[1], lob = true })
			end
		end)
	end
	local landed = false
	-- (it stays a moment longer than the warning: the server's word that it landed is on its way)
	local LATE = 0.85
	H.effect(a.t + LATE, {}, function(k: number)
		if e.gone then
			return
		end
		local t = k * (a.t + LATE)
		if e.hit then
			-- (it has landed: its shape flashes, whole, and is gone)
			e.hitT = e.hitT or t
			local u = min(1, (t - e.hitT) / 0.26)
			lay.each(function(m: any)
				if u == 0 then
					m.land(true)
				end
				m.beat(1, 1 - u)
				m.fade(u)
			end)
			e.gone = u >= 1
			return
		end
		if e.follow and t < e.follow and e.uid then
			local r = rootOf(e.uid)
			if r then
				local p = r.CFrame.Position
				if a.shape == "circle" then
					e.at = V(p.X, at.Y, p.Z)
				else
					local w = V(p.X - e.at.X, 0, p.Z - e.at.Z)
					if w.Magnitude > 0.5 then
						e.dir = w.Unit
					end
				end
				lay.move(e.at, e.dir)
			end
		end
		local u = min(1, t / a.t)
		lay.each(function(m: any)
			m.grow(max(0.03, u * u * (3 - 2 * u)))
			local beat = 0.5 + 0.5 * sin(u * u * 60)
			m.beat(1 - beat * 0.3 * (1 - u * 0.6), 0.2 + 0.5 * u * beat)
			if u > 0.94 and not landed then
				m.land(true)
			end
			if t > a.t + 0.35 then
				m.fade((t - a.t - 0.35) / (LATE - 0.36))
			end
		end)
		landed = landed or u > 0.94
	end, function()
		lay.each(function(m: any)
			m.destroy()
		end)
		if marks[d.key] == e then
			marks[d.key] = nil
		end
	end)
end
function CUE.cv_lock(d, _H)
	local e = marks[d.key]
	if e and not e.gone then
		e.follow = nil
		e.at, e.dir = v3(d.at), v3(d.dir)
		e.lay.move(e.at, e.dir)
	end
end
function CUE.cv_off(d, _H)
	local e = marks[d.key]
	if e then
		e.gone = true
		e.lay.each(function(m: any)
			m.fade(1)
		end)
	end
end
function CUE.cv_hit(d, H)
	local a = Attacks.find(d.id)
	local look = a and LOOK[a.look]
	local F = H.cfx()
	if not look then
		return
	end
	local at, dir = v3(d.at), v3(d.dir)
	local e = marks[d.key]
	if e then
		e.hit = true
	end
	sound(look.hit[1], at + V(0, 1, 0) + (if a.len then dir * a.len * 0.4 else V(0, 0, 0)), look.hit[2], look.hit[3])
	if F then
		local q = { a = a, p = at + V(0, 0.15, 0), dir = dir, c1 = tone(a.c[1]), c2 = tone(a.c[2]), n = d.n or 1, big = d.size or 1, by = v3(d.by or d.at) }
		pcall(wash, F, q)
		local ok, err = pcall(look.draw, F, q)
		if not ok then
			warn("[CarnivalFx] " .. a.look .. ": " .. tostring(err))
		end
	end
	if d.again or a.pool then
		-- (the same place again in a moment; or it lies there and burns: the mark stays, fainter)
		local life = if a.pool then a.pool[1] * a.pool[2] + 0.2 else d.again
		local lay = layShape(a, at, dir, H.home(), (d.size or 1) >= 3)
		local bubbles = 0
		H.effect(life, {}, function(k: number)
			lay.each(function(m: any)
				if a.pool then
					m.grow(1)
					m.fade(0.35 + 0.65 * max(0, k - 0.85) / 0.15)
				else
					m.grow(k)
					m.beat(0.7 + 0.3 * k, 0.3 + 0.5 * k)
				end
			end)
			if a.pool and F and k * life >= bubbles then
				bubbles += 0.45
				pcall(F.puff, "bubbles", at + V((math.random() - 0.5) * a.r, 0.3, (math.random() - 0.5) * a.r), 3, tone(a.c[1]), 0.9)
			end
		end, function()
			lay.each(function(m: any)
				m.destroy()
			end)
		end)
	end
end
-- dragged along the floor, a few studs, toward whoever did it
function CUE.cv_pull(d, H)
	local at, to = v3(d.at), v3(d.to)
	local F = H.cfx()
	if F then
		pcall(F.streak, at + V(0, 0.5, 0), to + V(0, 2, 0), tone(d.c), 0.35, 0.4)
	end
	local me = Players.LocalPlayer
	if not me or me.UserId ~= d.player or not me.Character then
		return
	end
	local root = me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = me.Character:FindFirstChildOfClass("Humanoid")
	local w = V(to.X - at.X, 0, to.Z - at.Z)
	if not root or not hum or hum.Health <= 0 or w.Magnitude < 1 then
		return
	end
	-- (never past whoever pulls)
	local by = min(d.by or 10, max(0, w.Magnitude - 3))
	local secs = 0.3
	local way = w.Unit
	H.effect(secs, {}, function()
		if root.Parent and hum.Health > 0 then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = V(way.X * by / secs, v.Y, way.Z * by / secs)
		end
	end)
end


-- ── DO NOT APPLAUD (server/HunterLive/CarnivalGuest): the host's bow ──────────────────────
-- What everybody has to see, wherever they stand: three lamps over its crown, going out one a second, and a white
-- glove over each of you, open. The glove of whoever strikes turns red and shuts.
--		cv_bow { at, down, light, tall }   cv_dark { n }   cv_clap { player }   cv_still { at, secs, core? }
local GLOVE, SHAME, LAMP, OUT = Color3.fromRGB(250, 244, 234), Color3.fromRGB(216, 56, 80), Color3.fromRGB(255, 206, 128), Color3.fromRGB(58, 48, 56)
local function egg(size: Vector3, color: Color3, material: any, home: any, name: string): any
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.Color, p.Material = size, color, material
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	p.Parent = home
	return p
end
-- (light is drawn as light, never as a bare glowing piece: client/FxShipped has it)
local function lit(p: any): any
	pcall(function()
		(require(script.Parent:WaitForChild("FxShipped")) :: any).wear(p)
	end)
	return p
end
-- a glove, its fingers up: palm, cuff, four fingers and a thumb, each finger two pieces so that it can shut
local FINGERS = { { -0.62, 1.0, 1.0, -9 }, { -0.21, 1.14, 1.12, -3 }, { 0.21, 1.1, 1.06, 3 }, { 0.6, 0.94, 0.86, 10 } }
local function glove(home: any): any
	local G: any = { parts = {} }
	local function add(size: Vector3, name: string): any
		local p = egg(size, GLOVE, Enum.Material.SmoothPlastic, home, name)
		table.insert(G.parts, p)
		return p
	end
	local palm, cuff = add(V(1.7, 1.75, 0.8), "GlovePalm"), add(V(1.5, 0.6, 1), "GloveCuff")
	local fingers = {}
	for i, f in FINGERS do
		fingers[i] = { a = add(V(0.46, 0.92 * f[3], 0.46), "GloveFinger"), b = add(V(0.42, 0.84 * f[3], 0.42), "GloveFinger"), f = f }
	end
	local t1, t2 = add(V(0.5, 0.95, 0.5), "GloveThumb"), add(V(0.44, 0.75, 0.44), "GloveThumb")
	-- cf: its middle, its palm toward -Z; shut 0..1; seen 0..1
	function G.set(cf: CFrame, shut: number, seen: number, k: number)
		local function put(p: any, at: CFrame)
			p.CFrame = cf * CFrame.new(at.Position * k) * at.Rotation
			p.Transparency = 1 - seen
		end
		put(palm, CFrame.new(0, 0, 0))
		put(cuff, CFrame.new(0, -0.95, 0))
		for _, q in fingers do
			local f = q.f
			local root = CFrame.new(f[1], f[2] * 0.62, 0) * CFrame.Angles(0, 0, rad(-f[4] * (1 - shut))) * CFrame.Angles(rad(-86 * shut), 0, 0)
			put(q.a, root * CFrame.new(0, 0.4 * f[3], 0))
			put(q.b, root * CFrame.new(0, 0.74 * f[3], 0) * CFrame.Angles(rad(-96 * shut), 0, 0) * CFrame.new(0, 0.34 * f[3], 0))
		end
		local thumb = CFrame.new(0.72, -0.2, -0.1) * CFrame.Angles(rad(-50 * shut), 0, rad(-52 + 74 * shut))
		put(t1, thumb * CFrame.new(0, 0.4, 0))
		put(t2, thumb * CFrame.new(0, 0.78, 0) * CFrame.Angles(0, 0, rad(18 + 20 * shut)) * CFrame.new(0, 0.28, 0))
	end
	return G
end
local bowing: any = nil
Fx.bow = function(): any
	return bowing
end
function CUE.cv_bow(d, H)
	if bowing then
		bowing.over = true
	end
	local at, home, F = v3(d.at), H.home(), H.cfx()
	local B: any = { dark = 0, clapped = {}, t = 0 }
	bowing = B
	local all: { any } = {}
	local lamps, hands = {}, {}
	for i = 1, 3 do
		-- (a pale bulb with its light standing round it; dark glass once it is out)
		local bulb = egg(V(1.18, 1.7, 1.18), LAMP:Lerp(Color3.new(1, 1, 1), 0.45), Enum.Material.SmoothPlastic, home, "ShowLamp")
		local shine = lit(egg(V(3.6, 3.6, 3.6), LAMP, Enum.Material.Neon, home, "ShowLampLight"))
		local cap = egg(V(2.3, 0.9, 2.3), Color3.fromRGB(150, 112, 60), Enum.Material.Metal, home, "ShowLampCap")
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = LAMP, 22, 2.2, false
		light.Parent = bulb
		lamps[i] = { bulb = bulb, cap = cap, light = light, shine = shine }
		table.insert(all, shine)
		table.insert(all, bulb)
		table.insert(all, cap)
	end
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		if r and (r.CFrame.Position - at).Magnitude < 140 then
			local g = glove(home)
			table.insert(hands, { g = g, r = r, id = p.UserId, shut = 0 })
			for _, q in g.parts do
				table.insert(all, q)
			end
		end
	end
	sound("holy.swell", at + UP * 6, 0.7, 0.8)
	local tall = d.tall or 20
	local secs = (d.down or 1) + (d.light or 1) * 3 + 0.9
	local was = 0
	H.effect(secs, all, function(k: number)
		local t = k * secs
		local dt = max(0, t - was)
		was = t
		local come = min(1, t / 0.4)
		come = 1 - (1 - come) ^ 3
		local gone = if B.over then 1 else max(0, (t - secs + 0.4) / 0.4)
		local cam = workspace.CurrentCamera
		local eye = if cam then cam.CFrame.Position else at + V(0, 10, 40)
		local toEye = V(eye.X - at.X, 0, eye.Z - at.Z)
		toEye = if toEye.Magnitude > 0.1 then toEye.Unit else V(0, 0, -1)
		local across = side(toEye)
		for i, q in lamps do
			-- (in a row over it, whichever side you look from; from your left to your right)
			local p = at + UP * (tall * 0.9 + 5 + 0.3 * sin(t * 2 + i)) + across * ((2 - i) * 5.4) + UP * (if i == 2 then 1.4 else 0)
			local on = B.dark < i
			q.bulb.CFrame = CFrame.new(p)
			q.shine.CFrame = CFrame.new(p)
			q.shine.Transparency = if on then max(1 - come, gone) else 1
			q.cap.CFrame = CFrame.new(p + UP * 0.85)
			q.bulb.Transparency = max(1 - come, gone)
			q.cap.Transparency = max(1 - come, gone)
			if not on and not q.out then
				q.out = true
				q.bulb.Material, q.bulb.Color = Enum.Material.Glass, OUT
				q.light.Enabled = false
				if F then
					pcall(F.puff, "smoke", p + UP * 0.8, 5, Color3.fromRGB(150, 140, 146), 1.1)
				end
			end
		end
		for _, h in hands do
			if h.r.Parent then
				if B.clapped[h.id] then
					if h.shut == 0 then
						for _, q in h.g.parts do
							q.Color = SHAME
						end
					end
					h.shut = min(1, h.shut + dt / 0.18)
				end
				local p = h.r.CFrame.Position + UP * (5.4 + 0.12 * sin(t * 2.4))
				local look = V(eye.X, p.Y, eye.Z)
				local cf = if (look - p).Magnitude > 0.1 then CFrame.lookAt(p, look) else CFrame.new(p)
				-- (it says no: a small shake of the hand while it is open)
				h.g.set(cf * CFrame.Angles(0, 0, rad(7 * sin(t * 5) * (1 - h.shut))), h.shut, come * (1 - gone), 1)
			end
		end
	end, function()
		for _, q in all do
			pcall(function()
				q:Destroy()
			end)
		end
		if bowing == B then
			bowing = nil
		end
	end)
end
function CUE.cv_dark(d, _H)
	if bowing then
		bowing.dark = max(bowing.dark, d.n or 1)
	end
	sound("wood.smack", nil, 0.5, 0.7)
	sound("bell.chime", nil, 0.45, 1.25 - 0.18 * (d.n or 1))
end
function CUE.cv_clap(d, _H)
	if bowing and not bowing.clapped[d.player] then
		bowing.clapped[d.player] = true
	end
	sound("wood.smack", nil, 0.9, 1.35)
	task.delay(0.16, sound, "wood.smack", nil, 0.7, 1.2)
end
-- a quiet house: what sits in its chest is lit, and all of it shows
function CUE.cv_still(d, H)
	local F = H.cfx()
	local at = v3(d.at) + UP * 13
	local color = if d.core then Color3.fromRGB(90, 255, 242) else Color3.fromRGB(255, 196, 110)
	sound(if d.core then "cine.shimmer" else "holy.choir", at, 0.8, 1)
	if not F then
		return
	end
	F.shockRing(v3(d.at) + UP * 0.4, color, 18)
	F.groundRing(v3(d.at), color, 12)
	local every, last = 0.35, -1
	H.effect(d.secs or 5, {}, function(k: number)
		local t = k * (d.secs or 5)
		if t - last > every then
			last = t
			pcall(F.emitAt, "flare", at, 1, color, 3.2)
			pcall(F.puff, "motes", at, if d.core then 9 else 6, color, 1.6)
			pcall(F.light, at, color, 4, 30, 0, 0.5)
		end
	end)
end

function Fx.fx(d: any, H: any): boolean
	local cue = CUE[d.what]
	if cue then
		cue(d, H)
	end
	return cue ~= nil
end

-- (the kettlekin's looks: client/LavaFx, Hunter/LavaAttacks)
do
	local ok, err = pcall(function()
		(require(script.Parent:WaitForChild("LavaFx")) :: any).join(Fx)
	end)
	if not ok then
		warn("[CarnivalFx] no lava looks: " .. tostring(err))
	end
	-- (the Shattered Sky's: client/SkyFx, Hunter/SkyAttacks)
	ok, err = pcall(function()
		(require(script.Parent:WaitForChild("SkyFx")) :: any).join(Fx)
	end)
	if not ok then
		warn("[CarnivalFx] no sky looks: " .. tostring(err))
	end
end

return Fx
