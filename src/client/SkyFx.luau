--[[
	THE ATTACKS OF THE SHATTERED SKY AS THEY LAND (BitLeveling, client). Their marks and their timing are the Night
	Carnival's (client/CarnivalFx); this file gives each its own look and sound, by the attack's `look` (Hunter/SkyAttacks):
	seeds, straw and leaves on the green islands, coal and hot chips on the black ones. All of it is client/CombatFx's
	pooled light, dust and chips.

		SkyFx.join(CarnivalFx)      puts its looks in (CarnivalFx does, once)
]]
local Fx = {}
local V, UP = Vector3.new, Vector3.new(0, 1, 0)
-- art: what flies about when they land
local WHITE, SOOT, STONE = Color3.fromRGB(255, 250, 236), Color3.fromRGB(70, 56, 66), Color3.fromRGB(120, 92, 96)
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi

local function side(dir: Vector3): Vector3
	return V(-dir.Z, 0, dir.X)
end
local function down(q: any, n: number, fn: (Vector3, number) -> (), off: number?)
	for i = 1, n do
		local u = (i - 0.5) / n
		fn(q.p + q.dir * (q.a.len * u) + side(q.dir) * (off or 0), u)
	end
end
local function fan(q: any, n: number, fn: (Vector3, number) -> ())
	local all = rad(q.a.angle)
	for i = 1, n do
		local t = if n == 1 then 0 else ((i - 1) / (n - 1) - 0.5) * all * 0.92
		fn(V(q.dir.X * cos(t) - q.dir.Z * sin(t), 0, q.dir.X * sin(t) + q.dir.Z * cos(t)), t)
	end
end
local function round(at: Vector3, n: number, r: number, fn: (Vector3, Vector3, number) -> ())
	local a0 = math.random() * 6
	for i = 1, n do
		local t = a0 + i / n * pi * 2
		local out = V(cos(t), 0, sin(t))
		fn(at + out * r, out, i)
	end
end
local function facing(p: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(p, p + dir)
end

local LOOK: { [string]: any } = {}
Fx.LOOK = LOOK
local function L(name: string, wind: any?, hit: any, draw: (any, any) -> ())
	LOOK["sk_" .. name] = { wind = wind, hit = hit, draw = draw }
end

-- ── Downnest: seeds, straw, leaves ──
L("roll", { "plant.rustle", 0.8, 1.2 }, { "blunt.hit", 0.8, 1.3 }, function(F, q)
	down(q, 5, function(at, u)
		F.later(u * 0.3, function()
			F.puff("motes", at + UP * 1.2, 5, q.c1, 0.9)
			F.puff("leaves", at + UP * 0.8, 2, q.c2, 0.8)
			F.dust(at, 1.1, 2)
		end)
	end)
end)
L("seed", { "plant.creak", 0.7, 1.3 }, { "blunt.hit", 0.9, 1 }, function(F, q)
	F.impact(q.p + UP * 0.5, { color = q.c2, weight = 1 })
	F.groundRing(q.p, q.c2, q.a.r, { dust = true })
	F.chips(q.p + UP * 0.5, 7, q.c1, { long = 1.3, size = 0.3, dir = UP })
	F.puff("motes", q.p + UP * 1, 8, q.c2, 1)
end)
L("husk", { "plant.rustle", 0.6, 1.5 }, { "ab.whoosh", 0.7, 1.3 }, function(F, q)
	fan(q, 5, function(dir)
		local to = q.p + dir * q.a.len
		F.streak(q.p + UP * 1.2, to + UP * 0.6, q.c1, 0.4, 0.3)
		F.chips(q.p + dir * q.a.len * 0.6 + UP * 1, 2, q.c1, { long = 2, size = 0.22, dir = (dir + UP * 0.5).Unit })
	end)
	F.dust(q.p + q.dir * q.a.len * 0.5, 1.3, 4)
end)
L("roots", { "plant.creak", 0.9, 0.9 }, { "earth.burst", 0.7, 1.3 }, function(F, q)
	local mid = (q.a.inner + q.a.r) / 2
	round(q.p, 10, mid, function(at, out)
		F.chips(at + UP * 0.3, 2, q.c1, { long = 2.6, size = 0.34, dir = (UP + out * 0.3).Unit })
		F.dust(at, 1.1, 2)
	end)
	F.shockRing(q.p + UP * 0.3, q.c2, q.a.r)
end)
L("stem", { "wind.suck", 0.6, 1.4 }, { "ab.whoosh", 0.9, 1.2 }, function(F, q)
	F.streak(q.p + UP * 2, q.p + q.dir * q.a.len + UP * 1.6, q.c1, 0.8, 0.34)
	F.streak(q.p + UP * 2, q.p + q.dir * q.a.len + UP * 1.6, WHITE, 0.24, 0.22)
	F.puff("leaves", q.p + q.dir * q.a.len + UP * 1.4, 4, q.c1, 0.8)
end)
L("fan", { "wind.suck", 0.7, 1.2 }, { "ab.whoosh", 1, 1 }, function(F, q)
	local len = q.a.len
	F.slashArc(facing(q.p + q.dir * len * 0.3 + UP * 2, q.dir), { radius = len * 0.6, span = q.a.angle, width = 1.6, color = q.c1, dur = 0.3 })
	F.slashArc(facing(q.p + q.dir * len * 0.2 + UP * 2.6, q.dir), { radius = len * 0.45, span = q.a.angle, width = 0.7, color = q.c2, dur = 0.24 })
	fan(q, 4, function(dir)
		F.puff("motes", q.p + dir * len * 0.7 + UP * 1.4, 3, q.c1, 0.8)
	end)
end)
L("plant", { "ab.dash", 0.5, 1.4 }, { "blunt.hit", 1, 1 }, function(F, q)
	F.impact(q.p + UP * 0.6, { color = q.c1, weight = 1.2 })
	F.groundRing(q.p, q.c1, q.a.r, { dust = true })
	round(q.p, 6, q.a.r * 0.5, function(at)
		F.puff("leaves", at + UP * 0.8, 2, q.c1, 0.9)
	end)
	F.shakeAt(q.p, 0.2, 40)
end)
L("chaff", { "wind.suck", 1, 1 }, { "wind.burst", 0.9, 1.1 }, function(F, q)
	for _, off in { -0.34, 0, 0.34 } do
		down(q, 4, function(at, u)
			F.later(u * 0.35, function()
				F.puff("motes", at + UP * 1.6, 4, q.c1, 1.1)
				F.dust(at, 1.4, 2)
			end)
		end, off * q.a.wide)
		local a = q.p + side(q.dir) * off * q.a.wide + UP * 1.8
		F.streak(a, a + q.dir * q.a.len, q.c2, 0.4, 0.4)
	end
end)

-- ── Clinker Rise: coal, clinker, heat ──
L("tongs", { "metal.clang", 0.4, 0.7 }, { "metal.clang", 0.9, 0.9 }, function(F, q)
	local len = q.a.len
	F.slashArc(facing(q.p + q.dir * len * 0.25 + UP * 2.4, q.dir), { radius = len * 0.62, span = q.a.angle, width = 1.9, color = q.c1, dur = 0.26 })
	F.sparks(q.p + q.dir * len * 0.75 + UP * 2, q.c1, 9, q.dir)
	F.chips(q.p + q.dir * len * 0.7 + UP * 1, 5, SOOT, { long = 1.3, size = 0.34, dir = UP })
	F.shakeAt(q.p, 0.25, 40)
end)
L("plug", { "fire.sizzle", 0.8, 0.9 }, { "fire.explode", 0.9, 1.1 }, function(F, q)
	F.coreFlash(q.p + UP * 1.6, q.c1, 2.6)
	F.shockRing(q.p + UP * 0.4, q.c2, q.a.r)
	F.chips(q.p + UP * 0.6, 9, SOOT, { long = 1.5, size = 0.44, dir = UP })
	F.puff("embers", q.p + UP * 1, 10, q.c1, 1)
	F.puff("smoke", q.p + UP * 2, 3, STONE, 1.8)
	F.light(q.p + UP * 2, q.c1, 3.6, q.a.r * 2.4, 0, 0.5)
	F.shakeAt(q.p, 0.4, 50)
end)
L("rail", { "earth.scrape", 0.8, 1 }, { "earth.scrape", 1, 0.8 }, function(F, q)
	down(q, 6, function(at, u)
		F.later(u * 0.35, function()
			F.sparks(at + UP * 0.4, q.c2, 5, UP - q.dir * 0.4)
			F.dust(at, 1.6, 3)
			F.chips(at + UP * 0.3, 2, STONE, { long = 1.3, size = 0.3, dir = UP })
		end)
	end)
	F.shakeAt(q.p, 0.3, 44)
end)
L("coil", { "wind.suck", 0.8, 0.8 }, { "water.bubble", 1, 0.7 }, function(F, q)
	local mid = (q.a.inner + q.a.r) / 2
	F.shockRing(q.p + UP * 0.5, q.c1, q.a.r)
	round(q.p, 12, mid, function(at)
		F.puff("mist", at + UP * 1, 2, q.c1, 2)
		F.puff("embers", at + UP * 0.6, 2, q.c2, 0.7)
	end)
end)
L("train", { "fire.sizzle", 0.9, 1.2 }, { "fire.whoosh", 1, 0.9 }, function(F, q)
	down(q, 8, function(at, u)
		F.later(u * 0.4, function()
			F.puff("embers", at + UP * 1, 5, q.c2, 0.9)
			F.puff("smoke", at + UP * 1.6, 1, SOOT, 1.4)
			F.light(at + UP * 1.6, q.c1, 2.4, 13, 0, 0.35)
			F.dust(at, 1.3, 2)
		end)
	end)
	F.shakeAt(q.p, 0.3, 46)
end)
L("knot", { "fire.sizzle", 0.8, 1.3 }, { "fire.burst", 1, 1 }, function(F, q)
	F.coreFlash(q.p + UP * 1.4, q.c1, 2.4)
	F.shockRing(q.p + UP * 0.4, q.c1, q.a.r)
	round(q.p, 8, q.a.r * 0.6, function(at, out)
		F.streak(at + UP * 0.8, at + out * q.a.r * 0.4 + UP * 1.6, q.c1, 0.5, 0.36)
		F.puff("embers", at + UP * 0.8, 3, q.c1, 0.8)
	end)
	F.light(q.p + UP * 2, q.c1, 3.4, 16, 0, 0.45)
end)
L("skim", { "earth.scrape", 0.7, 1.2 }, { "fire.whoosh", 0.9, 0.8 }, function(F, q)
	for _, off in { -0.36, -0.12, 0.12, 0.36 } do
		down(q, 5, function(at, u)
			F.later(u * 0.4, function()
				F.chips(at + UP * 0.3, 2, SOOT, { long = 1.3, size = 0.28, dir = UP })
				F.puff("embers", at + UP * 0.5, 2, q.c2, 0.7)
			end)
		end, off * q.a.wide)
	end
	F.streak(q.p + side(q.dir) * q.a.wide * 0.4 + UP, q.p + side(q.dir) * q.a.wide * 0.4 + q.dir * q.a.len + UP, q.c2, 0.4, 0.4)
	F.streak(q.p - side(q.dir) * q.a.wide * 0.4 + UP, q.p - side(q.dir) * q.a.wide * 0.4 + q.dir * q.a.len + UP, q.c2, 0.4, 0.4)
end)
L("bite", { "insect.click", 0.7, 1 }, { "beast.bite", 0.9, 1.1 }, function(F, q)
	F.slashArc(facing(q.p + q.dir * q.a.len * 0.3 + UP * 1.8, q.dir), { radius = q.a.len * 0.5, span = 80, width = 1.4, color = q.c1, dur = 0.2 })
	F.puff("embers", q.p + q.dir * q.a.len * 0.6 + UP * 1.4, 7, q.c1, 0.8)
	F.impact(q.p + q.dir * q.a.len * 0.6 + UP * 1.4, { color = q.c1, weight = 1 })
end)

-- ── Glasswater Reach: thin water, salt, pearls ──
local function splash(F: any, at: Vector3, c: Color3, big: number)
	F.puff("mist", at + UP * 0.8 * big, 2, WHITE, 1.4 * big)
	F.chips(at + UP * 0.3, 4, c, { long = 1.1, size = 0.24 * big, dir = UP })
end
L("sheet", { "water.bubble", 0.9, 1 }, { "water.splash", 1, 0.9 }, function(F, q)
	for _, off in { -0.4, -0.2, 0, 0.2, 0.4 } do
		down(q, 5, function(at, u)
			F.later(u * 0.45, function()
				splash(F, at, q.c1, 1.1)
			end)
		end, off * q.a.wide)
		local a = q.p + side(q.dir) * off * q.a.wide + UP * 1.4
		F.streak(a, a + q.dir * q.a.len, q.c2, 0.5, 0.5)
	end
	F.shakeAt(q.p, 0.25, 50)
end)
L("mirror", { "wind.suck", 0.8, 1.3 }, { "ab.dash", 1, 0.9 }, function(F, q)
	F.streak(q.p + UP * 1.6, q.p + q.dir * q.a.len + UP * 1.2, WHITE, 1, 0.4)
	F.streak(q.p + UP * 1.6, q.p + q.dir * q.a.len + UP * 1.2, q.c2, 0.4, 0.5)
	down(q, 7, function(at, u)
		F.later(u * 0.35, function()
			splash(F, at + side(q.dir) * q.a.wide * 0.4, q.c2, 0.9)
			splash(F, at - side(q.dir) * q.a.wide * 0.4, q.c2, 0.9)
		end)
	end)
end)
L("glitter", { "holy.ding", 0.6, 1.4 }, { "ab.whoosh", 0.9, 1.3 }, function(F, q)
	fan(q, 8, function(dir)
		local to = q.p + dir * q.a.len
		F.streak(q.p + UP * 2.2, to + UP * 0.8, q.c1, 0.5, 0.34)
		F.chips(q.p + dir * q.a.len * 0.65 + UP * 1.2, 2, q.c1, { long = 1.8, size = 0.28, dir = (dir + UP * 0.4).Unit })
	end)
	F.slashArc(facing(q.p + q.dir * q.a.len * 0.25 + UP * 2, q.dir), { radius = q.a.len * 0.6, span = q.a.angle, width = 1.2, color = q.c2, dur = 0.26 })
end)
L("focus", { "wind.suck", 0.7, 1.6 }, { "bell.chime", 0.8, 1.2 }, function(F, q)
	F.coreFlash(q.p + UP * 0.8, WHITE, 3)
	F.shockRing(q.p + UP * 0.3, q.c1, q.a.r)
	F.streak(q.p + UP * 22, q.p, q.c1, 1.2, 0.4)
	F.light(q.p + UP * 2, q.c1, 4, q.a.r * 2.4, 0, 0.5)
	round(q.p, 7, q.a.r * 0.7, function(at)
		F.puff("motes", at + UP * 0.8, 2, q.c1, 0.9)
	end)
end)
L("loop", { "water.bubble", 0.8, 1.2 }, { "water.splash", 0.9, 1.1 }, function(F, q)
	local mid = (q.a.inner + q.a.r) / 2
	round(q.p, 14, mid, function(at, _, i)
		F.later(i * 0.018, function()
			splash(F, at, q.c1, 1)
		end)
	end)
	F.shockRing(q.p + UP * 0.4, q.c1, q.a.r)
	F.shockRing(q.p + UP * 0.4, WHITE, mid)
end)
L("pipette", { "water.bubble", 0.7, 1.6 }, { "water.splash", 0.8, 1.5 }, function(F, q)
	local from, to = q.p + UP * 3.4, q.p + q.dir * q.a.len + UP * 1
	F.streak(from, to, q.c2, 1.1, 0.3)
	F.streak(from, to, WHITE, 0.44, 0.34)
	splash(F, to - UP, q.c2, 1.3)
end)
L("pearls", { "holy.ding", 0.6, 1.2 }, { "blunt.hit", 0.7, 1.6 }, function(F, q)
	round(q.p, 6, q.a.r * (0.25 + 0.5 * math.random()), function(at)
		F.streak(at + UP * 16, at + UP * 0.4, q.c1, 0.7, 0.16)
		F.chips(at + UP * 0.4, 3, q.c1, { long = 1, size = 0.34, dir = UP })
		F.puff("mist", at + UP * 0.6, 1, WHITE, 1)
	end)
	F.shockRing(q.p + UP * 0.3, q.c2, q.a.r)
end)
L("spines", { "plant.creak", 0.6, 1.6 }, { "blade.swish", 0.9, 1.2 }, function(F, q)
	fan(q, 7, function(dir)
		F.streak(q.p + UP * 2.6, q.p + dir * q.a.len + UP * 0.5, q.c1, 0.7, 0.26)
		F.chips(q.p + dir * q.a.len + UP * 0.4, 2, q.c1, { long = 2.4, size = 0.3, dir = UP })
	end)
end)
L("sluice", { "earth.rumble", 1, 0.9 }, { "water.splash", 1.2, 0.7 }, function(F, q)
	for _, off in { -0.42, 0.42 } do
		down(q, 9, function(at, u)
			F.later(u * 0.6, function()
				splash(F, at, q.c2, 2)
				F.dust(at, 2.2, 2)
			end)
		end, off * q.a.wide)
	end
	F.shakeAt(q.p, 0.7, 90)
end)
L("stopper", { "earth.rumble", 0.9, 0.7 }, { "earth.burst", 1.1, 0.8 }, function(F, q)
	F.impact(q.p + UP * 0.8, { color = q.c1, weight = 2.4 })
	F.groundRing(q.p, q.c2, q.a.r, { dust = true })
	F.shockRing(q.p + UP * 0.4, WHITE, q.a.r)
	round(q.p, 12, q.a.r * 0.7, function(at, out)
		F.chips(at + UP * 0.4, 3, q.c1, { long = 1.6, size = 0.6, dir = (UP + out * 0.4).Unit })
		splash(F, at, q.c2, 1.5)
	end)
	F.shakeAt(q.p, 0.8, 90)
end)
L("breakers", { "water.bubble", 1.1, 0.7 }, { "water.splash", 1.2, 0.8 }, function(F, q)
	fan(q, 9, function(dir)
		for k = 1, 4 do
			F.later(k * 0.05, function()
				splash(F, q.p + dir * q.a.len * k / 4, q.c1, 0.8 + k * 0.3)
			end)
		end
		F.streak(q.p + UP * 3, q.p + dir * q.a.len + UP * 1.2, q.c2, 0.8, 0.36)
	end)
	F.shakeAt(q.p, 0.5, 70)
end)
L("mark", { "water.bubble", 1, 0.6 }, { "water.splash", 1.1, 0.7 }, function(F, q)
	for k, r in { q.a.inner + 2, (q.a.inner + q.a.r) / 2, q.a.r - 2 } do
		F.later((k - 1) * 0.12, function()
			F.shockRing(q.p + UP * 0.5, if k == 2 then WHITE else q.c1, r)
			round(q.p, 8 + k * 4, r, function(at)
				splash(F, at, q.c1, 1.5)
			end)
		end)
	end
	F.shakeAt(q.p, 0.6, 90)
end)
L("oldsea", { "water.bubble", 1.2, 0.5 }, { "water.splash", 1.3, 0.6 }, function(F, q)
	for _, off in { -0.42, -0.21, 0, 0.21, 0.42 } do
		down(q, 7, function(at, u)
			F.later(u * 0.7, function()
				splash(F, at, q.c2, 2.2)
				F.puff("mist", at + UP * 3, 1, q.c1, 3)
			end)
		end, off * q.a.wide)
		local a = q.p + side(q.dir) * off * q.a.wide + UP * 2.4
		F.streak(a, a + q.dir * q.a.len, WHITE, 0.8, 0.6)
	end
	F.shakeAt(q.p, 0.8, 100)
end)
L("backwash", { "earth.scrape", 1, 0.7 }, { "earth.burst", 1, 1 }, function(F, q)
	F.slashArc(facing(q.p + q.dir * q.a.len * 0.2 + UP * 3, q.dir), { radius = q.a.len * 0.7, span = q.a.angle, width = 2.6, color = q.c2, dur = 0.34 })
	fan(q, 9, function(dir)
		F.chips(q.p + dir * q.a.len * 0.7 + UP * 0.8, 4, q.c1, { long = 1.4, size = 0.5, dir = (dir + UP * 0.6).Unit })
		splash(F, q.p + dir * q.a.len * 0.85, q.c2, 1.3)
	end)
	F.shakeAt(q.p, 0.5, 70)
end)

-- ── Vesper Groves: petals, feathers, dusk ──
L("windfall", { "ab.dash", 0.6, 0.8 }, { "blunt.hit", 1.1, 0.8 }, function(F, q)
	F.impact(q.p + UP * 0.6, { color = q.c2, weight = 1.8 })
	F.groundRing(q.p, q.c1, q.a.r, { dust = true })
	round(q.p, 9, q.a.r * 0.6, function(at, out)
		F.puff("leaves", at + UP * 1, 2, q.c1, 1.2)
		F.chips(at + UP * 0.4, 2, q.c2, { long = 1.5, size = 0.36, dir = (UP + out * 0.5).Unit })
	end)
	F.shakeAt(q.p, 0.5, 60)
end)
L("drowsy", { "wind.suck", 0.7, 0.7 }, { "wind.burst", 0.8, 0.7 }, function(F, q)
	fan(q, 7, function(dir)
		for k = 1, 3 do
			F.later(k * 0.07, function()
				F.puff("leaves", q.p + dir * q.a.len * k / 3 + UP * 2, 2, q.c1, 1)
				F.puff("motes", q.p + dir * q.a.len * k / 3 + UP * 1.4, 2, q.c1, 1.1)
			end)
		end
	end)
	F.slashArc(facing(q.p + q.dir * 2 + UP * 3, q.dir), { radius = q.a.len * 0.5, span = q.a.angle, width = 1.4, color = q.c1, dur = 0.5 })
	F.slashArc(facing(q.p + q.dir * 4 + UP * 3, q.dir), { radius = q.a.len * 0.75, span = q.a.angle, width = 1, color = q.c2, dur = 0.6 })
end)
L("bell", { "metal.clang", 0.4, 0.5 }, { "bell.chime", 0.8, 0.7 }, function(F, q)
	local mid = (q.a.inner + q.a.r) / 2
	F.shockRing(q.p + UP * 1, q.c1, q.a.r)
	F.shockRing(q.p + UP * 2, q.c2, mid)
	round(q.p, 14, mid, function(at)
		F.puff("leaves", at + UP * 1.2, 2, q.c2, 1.1)
		F.puff("motes", at + UP * 0.8, 2, q.c1, 0.9)
	end)
end)
L("branch", { "plant.creak", 0.8, 0.8 }, { "ab.whoosh", 1.1, 0.8 }, function(F, q)
	for _, off in { -0.36, 0.36 } do
		local a = q.p + side(q.dir) * off * q.a.wide + UP * 1.6
		F.streak(a, a + q.dir * q.a.len, q.c1, 0.6, 0.4)
	end
	down(q, 7, function(at, u)
		F.later(u * 0.35, function()
			F.puff("leaves", at + UP * 1.6, 3, q.c2, 1)
			F.dust(at, 1.3, 2)
		end)
	end)
end)
L("sweep", { "blade.draw", 0.8, 0.8 }, { "blade.swish", 1.1, 0.7 }, function(F, q)
	local len = q.a.len
	F.slashArc(facing(q.p + q.dir * len * 0.2 + UP * 2.2, q.dir), { radius = len * 0.75, span = q.a.angle, width = 2.4, color = q.c1, dur = 0.3 })
	F.slashArc(facing(q.p + q.dir * len * 0.2 + UP * 2.3, q.dir), { radius = len * 0.72, span = q.a.angle, width = 0.8, color = WHITE, dur = 0.22 })
	fan(q, 6, function(dir)
		F.puff("leaves", q.p + dir * len * 0.7 + UP * 0.8, 2, q.c2, 0.9)
	end)
end)
L("split", { "blade.draw", 0.8, 1.2 }, { "blade.swish", 1.1, 1.1 }, function(F, q)
	F.streak(q.p + UP * 2.4, q.p + q.dir * q.a.len + UP * 0.8, WHITE, 0.6, 0.24)
	F.streak(q.p + UP * 2.4, q.p + q.dir * q.a.len + UP * 0.8, q.c1, 1.3, 0.34)
	down(q, 6, function(at, u)
		F.later(u * 0.15, function()
			F.chips(at + UP * 0.2, 3, q.c2, { long = 1.5, size = 0.34, dir = UP })
			F.dust(at, 1, 1)
		end)
	end)
	F.shakeAt(q.p, 0.25, 40)
end)
L("spores", { "plant.creak", 0.8, 0.8 }, { "wind.burst", 0.7, 0.9 }, function(F, q)
	round(q.p, 10, q.a.r * 0.6, function(at)
		F.puff("motes", at + UP * 0.8, 4, q.c1, 1.1)
	end)
	F.puff("smoke", q.p + UP * 1.4, 3, q.c2, 2)
	F.groundRing(q.p, q.c1, q.a.r, {})
end)
L("sheaf", { "plant.rustle", 0.9, 0.7 }, { "blade.swish", 1, 0.6 }, function(F, q)
	for _, off in { -0.4, -0.13, 0.13, 0.4 } do
		down(q, 5, function(at, u)
			F.later(u * 0.4, function()
				F.puff("leaves", at + UP * 1.4, 3, q.c1, 1.2)
				F.chips(at + UP * 0.3, 2, q.c2, { long = 2.6, size = 0.3, dir = UP })
			end)
		end, off * q.a.wide)
	end
	F.shakeAt(q.p, 0.25, 44)
end)

function Fx.join(Host: any)
	for name, look in LOOK do
		Host.LOOK[name] = look
	end
end

return Fx
