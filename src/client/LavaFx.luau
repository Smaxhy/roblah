--[[
	THE KETTLEKIN'S ATTACKS AS THEY LAND (BitLeveling, client; the lava arc). Their marks and their timing are the Night
	Carnival's (client/CarnivalFx, server/HunterLive/CarnivalMoves); this file only gives it what each of them looks and
	sounds like, by the attack's `look` (Hunter/LavaAttacks). Everything is client/CombatFx's pooled light, dust, chips
	and streaks in the attack's two colors: molten things are bright in the middle and go to deep red and black crust.

		LavaFx.join(CarnivalFx)     puts its looks in (client/MonsterAnim does, once)
]]
local Fx = {}
local V, UP = Vector3.new, Vector3.new(0, 1, 0)
local WHITE = Color3.new(1, 1, 1)
local BLACK, GRAY, SOOT = Color3.fromRGB(44, 38, 42), Color3.fromRGB(150, 140, 136), Color3.fromRGB(92, 84, 84)
local STEAM, HOT = Color3.fromRGB(226, 234, 238), Color3.fromRGB(255, 214, 120)
local rad, sin, cos, pi, max = math.rad, math.sin, math.cos, math.pi, math.max

local function side(dir: Vector3): Vector3
	return V(-dir.Z, 0, dir.X)
end
local function down(q: any, n: number, fn: (Vector3, number) -> (), off: number?)
	for i = 1, n do
		local u = (i - 0.5) / n
		fn(q.p + q.dir * (q.a.len * u) + side(q.dir) * (off or 0), u)
	end
end
local function lanes(q: any): { number }
	if q.a.lanes == 2 then
		local off = (q.a.gap or 6) / 2 + q.a.wide / 2
		return { -off, off }
	end
	return { 0 }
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
-- molten stuff thrown up: hot drops, black bits of crust, and the light of it on everything near
local function lava(F: any, q: any, at: Vector3, r: number, much: number)
	F.puff("drips", at + UP * 1.2, math.ceil(7 * much), q.c1, 0.7 + r * 0.09)
	F.puff("embers", at + UP * 0.6, math.ceil(8 * much), HOT, 0.6 + r * 0.06)
	F.chips(at + UP * 0.5, math.ceil(4 * much), BLACK, { long = 1.5, size = 0.3 + r * 0.03, dir = UP })
	F.light(at + UP * 2, q.c1, 3.4, r * 2.2, 0, 0.55)
end
local function boom(F: any, q: any, at: Vector3, r: number, shake: number)
	F.shockRing(at + UP * 0.3, q.c1, r)
	F.groundRing(at, q.c2, r * 0.75, { dust = true })
	F.shakeAt(at, shake, r + 50)
end
-- seams that split open away from a blow, and glow
local function cracks(F: any, q: any, at: Vector3, r: number, n: number)
	round(at, n, r * 0.24, function(p, out)
		local bend = (out + side(out) * (math.random() - 0.5) * 0.9).Unit
		local mid = p + out * r * 0.32
		F.streak(p + UP * 0.2, mid + UP * 0.2, q.c1, 0.42, 0.6)
		F.streak(mid + UP * 0.2, mid + bend * r * 0.36 + UP * 0.2, q.c2, 0.26, 0.5)
	end)
end

local LOOK: { [string]: any } = {}
Fx.LOOK = LOOK
local function L(name: string, wind: any?, hit: any, draw: (any, any) -> ())
	LOOK["kv_" .. name] = { wind = wind, hit = hit, draw = draw }
end

L("spit", { "fire.sizzle", 0.6, 1.3 }, { "slime.splat", 0.8, 0.9 }, function(F, q)
	lava(F, q, q.p, q.a.r, 1)
	F.groundRing(q.p, q.c1, q.a.r)
	F.puff("smoke", q.p + UP * 1, 2, SOOT, 0.9)
end)
L("stomp", nil, { "blunt.hit", 1, 0.8 }, function(F, q)
	F.impact(q.p + UP * 0.5, { color = q.c1, weight = 1 })
	F.groundRing(q.p, q.c1, q.a.r, { dust = true })
	F.chips(q.p + UP * 0.4, 5, BLACK, { long = 1.6, size = 0.3, dir = UP })
end)
L("hammer", { "golem.grind", 0.7, 1.2 }, { "earth.burst", 1, 1 }, function(F, q)
	boom(F, q, q.p, q.a.r, 0.4)
	cracks(F, q, q.p, q.a.r, 6)
	F.chips(q.p + UP * 0.6, 9, SOOT, { long = 1.8, size = 0.42, dir = UP })
	F.puff("embers", q.p + UP * 0.6, 7, q.c2, 0.9)
	F.dust(q.p, 1.8, 5)
end)
L("scrape", { "earth.scrape", 0.7, 1.2 }, { "earth.scrape", 1, 0.9 }, function(F, q)
	down(q, 6, function(at, u)
		F.later(u * 0.35, function()
			F.sparks(at + UP * 0.3, HOT, 4, UP - q.dir * 0.5)
			F.dust(at, 1.3, 3)
			F.streak(at - q.dir * 2 + UP * 0.2, at + q.dir * 2 + UP * 0.2, q.c1, 0.5, 0.5)
		end)
	end)
end)
L("shove", { "metal.clang", 0.5, 0.8 }, { "ab.shield", 0.9, 0.9 }, function(F, q)
	local len = q.a.len
	for i = 1, 3 do
		F.later((i - 1) * 0.07, function()
			F.slashArc(facing(q.p + q.dir * len * (0.2 + i * 0.16) + UP * 1.8, q.dir), { radius = len * 0.24 + i * 1.3, span = 110, width = 1, color = if i == 2 then q.c2 else q.c1, dur = 0.26 })
			F.dust(q.p + q.dir * len * (0.25 + i * 0.2), 1.6, 3)
		end)
	end
	F.shakeAt(q.p, 0.3, 40)
end)
L("streak", { "flier.flap", 0.8, 1.2 }, { "fire.whoosh", 0.9, 1.1 }, function(F, q)
	F.streak(q.p + UP * 2.4, q.p + q.dir * q.a.len + UP * 1.4, q.c1, 0.9, 0.4)
	F.streak(q.p + UP * 2.4, q.p + q.dir * q.a.len + UP * 1.4, WHITE, 0.26, 0.24)
	down(q, 6, function(at)
		F.puff("embers", at + UP * 1.4, 3, q.c1, 0.8)
	end)
end)
L("flare", { "fire.burst", 0.6, 1.6 }, { "fire.explode", 1, 1.2 }, function(F, q)
	F.coreFlash(q.p + UP * 3, WHITE, 4)
	F.shockRing(q.p + UP * 1, q.c1, q.a.r)
	F.shockRing(q.p + UP * 2.4, q.c2, q.a.r * 0.75, { delay = 0.07 })
	round(q.p, 10, q.a.r * 0.5, function(at, out)
		F.streak(at + UP * 2, at + out * q.a.r * 0.5 + UP * 0.6, q.c1, 0.7, 0.4)
	end)
	F.puff("flakes", q.p + UP * 3, 12, SOOT, 1.3)
	F.light(q.p + UP * 3, q.c1, 6, 34, 0, 0.7)
	F.shakeAt(q.p, 0.5, 60)
end)
L("roll", { "earth.rumble", 0.7, 1.3 }, { "boss.debris", 0.9, 1.1 }, function(F, q)
	down(q, 9, function(at, u)
		F.later(u * 0.5, function()
			F.chips(at + UP * 0.4, 4, BLACK, { long = 1.4, size = 0.34, dir = UP })
			F.dust(at, 1.9, 4)
			F.puff("embers", at + UP * 0.6, 3, q.c1, 0.8)
		end)
	end)
	F.later(0.5, function()
		boom(F, q, q.p + q.dir * q.a.len, 6, 0.4)
	end)
end)
L("stones", { "earth.scrape", 0.6, 1.5 }, { "ab.debris", 0.9, 1.2 }, function(F, q)
	fan(q, 6, function(d)
		F.streak(q.p + d * 2 + UP * 1, q.p + d * q.a.len + UP * 0.6, q.c1, 0.3, 0.28)
		F.chips(q.p + d * q.a.len * 0.7 + UP * 0.6, 3, BLACK, { long = 1.5, size = 0.32, dir = d + UP * 0.4 })
	end)
	F.dust(q.p + q.dir * q.a.len * 0.5, 1.8, 5)
end)
L("splash", { "water.bubble", 1, 0.6 }, { "slime.splat", 1.1, 0.7 }, function(F, q)
	lava(F, q, q.p, q.a.r, 1.8)
	F.groundRing(q.p, q.c1, q.a.r)
	round(q.p, 8, q.a.r * 0.4, function(at, out)
		F.streak(at + UP * 0.6, at + out * q.a.r * 0.45 + UP * (2.2 + math.random() * 2), q.c1, 0.55, 0.42)
		F.puff("drips", at + out * q.a.r * 0.35 + UP * 2, 2, q.c2, 1)
	end)
	F.puff("smoke", q.p + UP * 2, 5, SOOT, 1.6)
	F.shakeAt(q.p, 0.35, 55)
end)
L("quake", { "earth.rumble", 0.9, 0.9 }, { "earth.quake", 1, 1 }, function(F, q)
	if q.a.shape == "ring" then
		F.shockRing(q.p + UP * 0.5, q.c1, q.a.r, { r0 = q.a.inner })
		round(q.p, 14, (q.a.inner + q.a.r) / 2, function(at, out)
			F.chips(at + UP * 0.4, 3, SOOT, { long = 2, size = 0.5, dir = UP })
			F.dust(at, 2.2, 3)
			F.streak(at - side(out) * 2.4 + UP * 0.2, at + side(out) * 2.4 + UP * 0.2, q.c2, 0.45, 0.6)
		end)
	elseif q.a.shape == "cone" then
		for row = 1, 4 do
			F.later((row - 1) * 0.06, function()
				fan(q, row * 2 + 1, function(d)
					local at = q.p + d * (q.a.len * (row - 0.3) / 4)
					F.chips(at + UP * 0.5, 3, SOOT, { long = 2, size = 0.6, dir = UP })
					F.dust(at, 2.4, 3)
					F.streak(at - side(d) * 3 + UP * 0.3, at + side(d) * 3 + UP * 0.3, q.c1, 0.6, 0.5)
				end)
			end)
		end
	else
		boom(F, q, q.p, q.a.r, 0.6)
		cracks(F, q, q.p, q.a.r, 8)
		F.chips(q.p + UP * 0.6, 10, SOOT, { long = 2, size = 0.5, dir = UP })
	end
	F.shakeAt(q.p, 0.8, 80)
end)
L("lavaline", { "amb.lava", 1, 1.2 }, { "fire.whoosh", 1, 0.7 }, function(F, q)
	for _, off in lanes(q) do
		for _, s in { -0.32, 0, 0.32 } do
			local o = side(q.dir) * (off + s * q.a.wide)
			F.streak(q.p + o + UP * 0.4, q.p + o + q.dir * q.a.len + UP * 0.4, if s == 0 then HOT else q.c1, if s == 0 then 0.8 else 0.55, 0.6)
		end
		down(q, max(5, math.floor(q.a.len / 6)), function(at, u)
			F.later(u * 0.3, function()
				F.puff("drips", at + UP * 1.4, 3, q.c1, 1.1)
				F.chips(at + UP * 0.4, 2, BLACK, { long = 1.7, size = 0.42, dir = UP })
				F.puff("smoke", at + UP * 1.2, 1, SOOT, 1.5)
				F.light(at + UP * 2, q.c1, 2.6, q.a.wide * 2, 0, 0.5)
			end)
		end, off)
	end
	F.shakeAt(q.p + q.dir * q.a.len * 0.4, 0.5, 70)
end)
L("lash", { "reptile.hiss", 0.9, 0.7 }, { "whip.crack", 1, 0.8 }, function(F, q)
	F.slashArc(facing(q.p + UP * 1.4, q.dir), { radius = q.a.len * 0.84, span = q.a.angle, width = 1.4, color = q.c1, dur = 0.34, sweep = 0.16 })
	F.slashArc(facing(q.p + UP * 1.1, q.dir), { radius = q.a.len * 0.6, span = q.a.angle * 0.9, width = 0.8, color = HOT, dur = 0.26, sweep = 0.14 })
	fan(q, 6, function(d)
		F.puff("embers", q.p + d * q.a.len * 0.8 + UP * 1, 3, q.c1, 0.9)
	end)
end)
L("pounce", { "beast.growl", 0.9, 0.8 }, { "ab.hit.heavy", 0.9, 1 }, function(F, q)
	F.puff("smoke", q.p + UP * 1.2, 7, q.c1, 1.7)
	F.groundRing(q.p, q.c1, q.a.r, { dust = true })
	for _, s in { -1, 0, 1 } do
		local o = side(q.dir) * s * 1.3
		F.streak(q.p + o - q.dir * 2 + UP * 3, q.p + o + q.dir * 2 + UP * 0.4, HOT, 0.24, 0.26)
	end
end)
L("claws", { "beast.growl", 0.6, 1.2 }, { "blade.hit", 0.8, 1.2 }, function(F, q)
	local tilt = if q.n % 2 == 1 then 34 else -34
	for i = -1, 1 do
		F.slashArc(facing(q.p + q.dir * (0.8 + i * 0.7) + UP * (1.7 + i * 0.5), q.dir) * CFrame.Angles(0, 0, rad(tilt)), { radius = q.a.len * 0.7, span = q.a.angle, width = 0.3, color = q.c1, dur = 0.22 })
	end
	F.puff("flakes", q.p + q.dir * q.a.len * 0.5 + UP * 1.4, 4, q.c2, 0.9)
end)
L("ash", { "wind.suck", 0.8, 0.9 }, { "wind.burst", 1, 0.8 }, function(F, q)
	round(q.p, 9, q.a.r * 0.55, function(at)
		F.puff("smoke", at + UP * 2, 3, if math.random() < 0.5 then q.c1 else SOOT, 2.4)
	end)
	F.puff("flakes", q.p + UP * 3, 14, q.c1, 1.6)
	F.puff("embers", q.p + UP * 2, 6, Color3.fromRGB(255, 140, 60), 0.9)
end)
L("shard", { "blade.draw", 0.8, 1.3 }, { "thrust.swish", 1, 1 }, function(F, q)
	local far = q.p + q.dir * q.a.len
	F.streak(q.p + UP * 1.9, far + UP * 1.5, q.c1, 0.6, 0.32)
	F.streak(q.p + UP * 1.9, far + UP * 1.5, WHITE, 0.18, 0.22)
	F.shards(far + UP * 1.2, 6, q.c2, 2)
	down(q, 4, function(at)
		F.puff("shards", at + UP * 1.2, 2, q.c1, 0.8)
	end)
end)
L("panes", { "ab.combo.shatter", 0.5, 1.5 }, { "frost.shatter", 1, 1.1 }, function(F, q)
	local GLASS = { q.c1, q.c2, Color3.fromRGB(240, 196, 110) }
	if q.a.shape == "line" then
		for k, off in lanes(q) do
			down(q, max(5, math.floor(q.a.len / 7)), function(at, u)
				F.later(u * 0.24, function()
					F.shards(at + UP * 1, 5, GLASS[(k + math.floor(u * 9)) % 3 + 1], 2.6)
					F.streak(at + UP * 0.3, at + UP * 5 + q.dir * 1.6, GLASS[math.floor(u * 9) % 3 + 1], 0.8, 0.4)
				end)
			end, off)
		end
	else
		fan(q, 9, function(d)
			local c = GLASS[math.random(1, 3)]
			F.streak(q.p + d * 2 + UP * 2, q.p + d * q.a.len + UP * 0.8, c, 0.34, 0.34)
			F.shards(q.p + d * q.a.len * 0.72 + UP * 1, 4, c, 2)
		end)
	end
	F.shakeAt(q.p, 0.3, 50)
end)
L("shatter", { "ab.combo.shatter", 0.5, 1.2 }, { "frost.shatter", 1.1, 0.8 }, function(F, q)
	F.shockRing(q.p + UP * 0.6, q.c1, q.a.r, { r0 = q.a.inner })
	round(q.p, 14, (q.a.inner + q.a.r) / 2, function(at, out, i)
		local c = if i % 2 == 0 then q.c1 else q.c2
		F.shards(at + UP * 0.8, 4, c, 2.4)
		F.streak(at + UP * 0.2, at + out * 1.6 + UP * 5, c, 0.7, 0.42)
	end)
	F.shakeAt(q.p, 0.5, 60)
end)
L("relight", { "fire.sizzle", 0.6, 1.5 }, { "buff.up", 0.8, 1.1 }, function(F, q)
	F.puff("plus", q.p + UP * 1.6, 9, q.c2, 1.1)
	F.puff("flame", q.p + UP * 1, 7, q.c1, 1)
	F.groundRing(q.p, q.c1, q.a.r)
	round(q.p, 6, q.a.r * 0.6, function(at)
		F.streak(at + UP * 0.2, at + UP * 3.4, q.c1, 0.34, 0.5)
	end)
	F.light(q.p + UP * 3, q.c1, 4, 20, 0, 0.7)
end)
L("wick", { "fire.sizzle", 0.7, 1.6 }, { "ab.beam.fire", 0.8, 1.3 }, function(F, q)
	F.streak(q.p + UP * 3, q.p + q.dir * q.a.len + UP * 1.2, q.c1, 0.55, 0.36)
	F.streak(q.p + UP * 3, q.p + q.dir * q.a.len + UP * 1.2, WHITE, 0.18, 0.26)
	F.puff("flame", q.p + q.dir * q.a.len + UP * 0.8, 5, q.c1, 0.9)
	F.sparks(q.p + q.dir * q.a.len + UP * 0.8, q.c2, 6)
end)
L("steam", { "water.bubble", 1, 1.2 }, { "wind.burst", 0.9, 1.4 }, function(F, q)
	fan(q, 5, function(d)
		F.puff("jet", facing(q.p + d * 1.6 + UP * 1.8, d), 5, q.c1, 1.2)
		F.puff("mist", q.p + d * q.a.len * 0.7 + UP * 1.4, 3, q.c1, 1.9)
	end)
	F.puff("drips", q.p + q.dir * q.a.len * 0.4 + UP * 1.6, 4, q.c1, 0.8)
end)
L("steamring", { "water.bubble", 1.1, 0.8 }, { "wind.big", 0.9, 1.3 }, function(F, q)
	F.shockRing(q.p + UP * 0.6, q.c1, q.a.r, { r0 = q.a.inner })
	round(q.p, 10, (q.a.inner + q.a.r) / 2, function(at, out)
		F.puff("jet", facing(at - out * 2 + UP * 0.8, out + UP * 0.5), 3, q.c1, 1)
		F.puff("mist", at + UP * 1.4, 2, q.c1, 1.8)
	end)
	F.puff("drips", q.p + UP * 2, 10, q.c2, 1)
end)
L("lid", { "metal.clang", 0.7, 1.2 }, { "metal.clang", 1, 0.8 }, function(F, q)
	for i = 0, 4 do
		F.later(i * 0.05, function()
			local at = q.p + q.dir * (q.a.len * (0.12 + i * 0.2)) + UP * 1.7
			F.slashArc(facing(at, q.dir) * CFrame.Angles(0, rad(i * 70), 0), { radius = q.a.wide * 0.5, span = 330, width = 0.4, color = if i % 2 == 0 then q.c1 else q.c2, dur = 0.2 })
			F.sparks(at, HOT, 3)
		end)
	end
	F.streak(q.p + UP * 1.7, q.p + q.dir * q.a.len + UP * 1.7, q.c1, 0.5, 0.34)
end)
L("hook", { "chain.rattle", 1, 1 }, { "chain.rattle", 1.1, 1.4 }, function(F, q)
	local far = q.p + q.dir * q.a.len
	down(q, 9, function(at, u)
		local s = side(q.dir) * (if math.floor(u * 9) % 2 == 0 then 0.3 else -0.3)
		F.streak(at - q.dir * 1.4 + UP * 1.8 + s, at + q.dir * 1.4 + UP * 1.8 - s, if s.X + s.Z > 0 then q.c1 else q.c2, 0.32, 0.4)
	end)
	F.sparks(far + UP * 1, HOT, 10)
	F.chips(far + UP * 0.4, 4, BLACK, { long = 1.6, size = 0.36, dir = UP })
end)
L("torch", { "fire.burst", 0.8, 0.8 }, { "fire.explode", 0.9, 0.8 }, function(F, q)
	local big = q.a.len > 60
	fan(q, if big then 5 else 6, function(d)
		F.streak(q.p + d * 2 + UP * 2.4, q.p + d * q.a.len + UP * 0.9, q.c1, if big then 1.7 else 0.8, 0.46)
		F.puff("flame", q.p + d * q.a.len * 0.45 + UP * 1.4, if big then 6 else 4, q.c1, if big then 2.4 else 1.4)
		F.puff("embers", q.p + d * q.a.len * 0.8 + UP * 1.2, 4, HOT, 1.1)
	end)
	F.puff("smoke", q.p + q.dir * q.a.len * 0.7 + UP * 3, 5, SOOT, if big then 3 else 1.8)
	F.light(q.p + q.dir * q.a.len * 0.4 + UP * 3, q.c1, 5, if big then 50 else 26, 0, 0.6)
	F.shakeAt(q.p + q.dir * q.a.len * 0.4, if big then 0.8 else 0.35, 70)
end)
L("beat", { "steps.march", 0.7, 1.1 }, { "air.pound", 1.2, 0.8 }, function(F, q)
	-- (a skin that is struck: rings, one inside the other, and the dust jumps)
	local r0 = q.a.inner or 1
	for i = 1, 3 do
		F.shockRing(q.p + UP * (0.2 + i * 0.25), if i == 2 then q.c2 else q.c1, r0 + (q.a.r - r0) * i / 3, { r0 = max(1, r0), delay = (i - 1) * 0.05 })
	end
	round(q.p, 9, (r0 + q.a.r) / 2, function(at)
		F.puff("dust", at + UP * 0.3, 2, GRAY, 1.2)
		F.chips(at + UP * 0.3, 1, BLACK, { long = 1.3, size = 0.26, dir = UP })
	end)
	F.shakeAt(q.p, 0.4, 50)
end)
L("bubble", { "wind.suck", 1, 1.4 }, { "ab.combo.shatter", 1, 0.8 }, function(F, q)
	F.coreFlash(q.p + UP * 2, HOT, 3)
	lava(F, q, q.p, q.a.r, 1.6)
	F.shockRing(q.p + UP * 0.6, q.c2, q.a.r)
	round(q.p, 10, q.a.r * 0.5, function(at, out, i)
		F.shards(at + UP * 1.6, 3, if i % 2 == 0 then q.c1 else STEAM, 3)
		F.streak(at + UP * 3, at + out * q.a.r * 0.5 + UP * 0.4, q.c2, 0.4, 0.36)
	end)
	F.shakeAt(q.p, 0.45, 60)
end)
L("fist", { "giant.voice", 0.9, 0.8 }, { "boss.crash", 1.2, 0.8 }, function(F, q)
	F.coreFlash(q.p + UP * 2, q.c2, 4)
	boom(F, q, q.p, q.a.r, 1.2)
	F.shockRing(q.p + UP * 1.4, SOOT, q.a.r * 1.25, { delay = 0.06 })
	cracks(F, q, q.p, q.a.r * 1.15, 10)
	F.debris(q.p + UP * 1, 14, SOOT, q.a.r * 0.8, 1.6)
	lava(F, q, q.p, q.a.r, 1.8)
	round(q.p, 10, q.a.r * 0.8, function(at)
		F.puff("smoke", at + UP * 2, 2, SOOT, 3)
	end)
end)

function Fx.join(Host: any)
	for name, look in LOOK do
		Host.LOOK[name] = look
	end
end

return Fx
