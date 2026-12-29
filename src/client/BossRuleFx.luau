--[[
	HOW A BOSS'S OWN ATTACK LANDS (BitLeveling, client). server/HunterLive/BossMoves lays the marks; each
	carries the attack's own id, and here that id has a look and a sound: strings snap down out of the
	dark, lanes of swords fall, a wave rolls over, a spine comes up. All of it is client/CombatFx's own
	pieces (light, sparks, bolts, splinters, dust), which every device can draw: no plain part is made here.

		BossRuleFx.has(id) -> boolean
		BossRuleFx.tell(F, d)             a mark has been laid (F: client/CombatFx, d: the telegraph)
		BossRuleFx.land(F, d, sound)      it lands. sound(id, at, volume, pitch)
		BossRuleFx.knows(F, d, sound)     a move it has learned glances off
		BossRuleFx.last(F, d, sound)      the last tenth is coming: it gathers
	Every id of BossMoves.MOVES and BossMoves.LAST has a line in LOOK (tests/boss_rules_check counts them).
]]
local BossRuleFx = {}

local V = Vector3.new
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local function v3(t: any): Vector3
	return if typeof(t) == "Vector3" then t else V(t[1] or 0, t[2] or 0, t[3] or 0)
end
local rnd = math.random

-- where a mark is felt: a few places inside it, the first its middle
local function spots(d: any): { Vector3 }
	local at = v3(d.at) + V(0, 0.3, 0)
	local out = {}
	if d.shape == "line" and d.dir then
		local dir, len = v3(d.dir), d.length or 20
		local n = math.clamp(math.floor(len / 14), 2, 6)
		-- (the long ones reach through the walls: only what is near its middle is worth drawing)
		local from, to = 0, len
		if len > 110 then
			from, to = len / 2 - 45, len / 2 + 45
		end
		for k = 1, n do
			table.insert(out, at + dir * (from + (to - from) * (k - 0.5) / n))
		end
	elseif d.shape == "cone" and d.dir then
		local dir, r = v3(d.dir), math.min(d.radius or 12, 60)
		local half = math.rad((d.angle or 60) / 2)
		for _, a in { 0, -0.55, 0.55 } do
			local w = a * half
			local q = V(dir.X * math.cos(w) - dir.Z * math.sin(w), 0, dir.X * math.sin(w) + dir.Z * math.cos(w))
			table.insert(out, at + q * r * (if a == 0 then 0.55 else 0.42))
		end
	elseif d.shape == "ring" then
		local inner = d.inner or 0
		local r = math.min((inner + (d.radius or 12)) / 2, inner + 14)
		local n = math.clamp(math.floor(r / 3), 5, 9)
		for k = 1, n do
			local a = k / n * math.pi * 2
			table.insert(out, at + V(math.cos(a), 0, math.sin(a)) * r)
		end
	else
		table.insert(out, at)
		local r = (d.radius or 6) * 0.6
		for k = 1, if r > 6 then 4 else 2 do
			local a = k / 4 * math.pi * 2 + rnd()
			table.insert(out, at + V(math.cos(a), 0, math.sin(a)) * r)
		end
	end
	return out
end
local function wide(d: any): number
	return math.clamp(d.radius or d.width or 8, 4, 26)
end

-- ── the ways a blow comes down ──
-- (F: CombatFx, d: the mark, at: its places, c: the colour, l: the look)
local WAY: { [string]: any } = {}
function WAY.strings(F: any, _d: any, at: { Vector3 }, c: Color3) -- thin bright threads snap taut out of the dark
	for i, p in at do
		F.streak(p + V(rnd(-5, 5), 26, rnd(-5, 5)), p, WHITE:Lerp(c, 0.3), 0.18, 0.4)
		F.streak(p + V(rnd(-9, 9), 20, rnd(-9, 9)), p, c, 0.12, 0.3)
		if i <= 3 then
			F.needles(p, c, 6, { dir = Vector3.yAxis, spread = 0.7, len = 1.4 })
		end
	end
end
function WAY.swords(F: any, _d: any, at: { Vector3 }, c: Color3) -- blades of light fall point first and stand
	for _, p in at do
		F.streak(p + V(0, 18, 0), p, c, 1.1, 0.22)
		F.streak(p, p + V(0, 5, 0), WHITE:Lerp(c, 0.25), 0.4, 0.55)
		F.needles(p + V(0, 0.4, 0), c, 6, { dir = Vector3.yAxis, spread = 0.8, len = 1.5 })
		F.sparks(p, c, 5)
	end
end
function WAY.stomp(F: any, d: any, at: { Vector3 }, c: Color3, l: any) -- a weight: cracks, dust thrown out low, a ring in the ground
	local p = at[1]
	local r = wide(d)
	F.decal(p, "earth", r * 0.7, 2.4)
	for i, q in at do
		F.dust(q, 2.2, 7, l.dust or rgb(150, 136, 116))
		if i > 1 then
			F.crystals(q, c, 4, 1.1)
		end
	end
	F.shockRing(p, c, r, { dur = 0.3, width = 0.6 })
	F.shakeAt(p, 0.35, r + 26)
end
function WAY.sun(F: any, d: any, at: { Vector3 }, c: Color3, l: any) -- white heat, and fire where it touched
	local p = at[1]
	F.coreFlash(p + V(0, 2, 0), c, math.min(4, wide(d) * 0.3), 0.3)
	for i, q in at do
		F.elementBurst(q + V(0, 0.6, 0), l.el or "fire", 1.5)
		if i <= 4 then
			F.streak(q, q + V(rnd(-2, 2), 9 + rnd() * 5, rnd(-2, 2)), c, 0.7, 0.4)
		end
	end
end
function WAY.wave(F: any, d: any, at: { Vector3 }, c: Color3) -- a wall of water stands up along it and breaks
	local dir = if d.dir then v3(d.dir) else V(1, 0, 0)
	local side = V(-dir.Z, 0, dir.X)
	for i, p in at do
		F.streak(p - side * 5, p + V(0, 7, 0) + side * 2, c, 1.5, 0.4)
		F.streak(p + V(0, 7, 0) + side * 2, p + side * 7, WHITE:Lerp(c, 0.45), 0.8, 0.45)
		F.elementBurst(p + V(0, 1, 0), "water", 1.3)
		if i % 2 == 1 then
			F.decal(p, "water", 5, 1.8)
		end
	end
end
function WAY.bones(F: any, _d: any, at: { Vector3 }, c: Color3) -- pale spikes come up out of the floor
	for _, p in at do
		for k = -1, 1 do
			F.streak(p + V(k * 1.8, -0.5, rnd(-1, 1)), p + V(k * 3, 6 + rnd() * 5, rnd(-2, 2)), c, 0.75 - math.abs(k) * 0.2, 0.55)
		end
		F.crystals(p, c, 5, 1.2)
		F.dust(p, 1.4, 4)
	end
end
function WAY.bolts(F: any, d: any, at: { Vector3 }, c: Color3) -- lightning
	for i, p in at do
		F.bolt(p + V(rnd(-8, 8), 34, rnd(-8, 8)), p, { color = c, width = if i == 1 then 0.6 else 0.35, life = 0.34 })
		F.needles(p, c, 7, { dir = Vector3.yAxis, spread = 0.9, len = 1.6 })
	end
	F.shockRing(at[1], c, wide(d), { dur = 0.22, width = 0.35 })
	F.decal(at[1], "lightning", wide(d) * 0.5, 1.4)
end
function WAY.beams(F: any, d: any, at: { Vector3 }, c: Color3) -- one hard beam along it, and its light left hanging
	local a, b = at[1], at[#at]
	if d.dir and #at > 1 then
		local dir = v3(d.dir)
		F.streak(a - dir * 8 + V(0, 1.4, 0), b + dir * 8 + V(0, 1.4, 0), c, math.min(2.2, (d.width or 8) * 0.24), 0.32)
		F.streak(a - dir * 8 + V(0, 1.4, 0), b + dir * 8 + V(0, 1.4, 0), WHITE, 0.4, 0.22)
	end
	for _, p in at do
		F.motes(p, c, 3, 1.1)
	end
	if d.shape ~= "line" then
		F.shockRing(a, c, wide(d), { r0 = d.inner or 0.4, dur = 0.26, width = 0.4 })
		F.coreFlash(a + V(0, 1, 0), c, 1.6, 0.2)
	end
end
function WAY.pages(F: any, _d: any, at: { Vector3 }, c: Color3) -- thin white cuts fly along it, a scrap of ink left
	for i, p in at do
		for _ = 1, 3 do
			local w = V(rnd() - 0.5, 0, rnd() - 0.5).Unit
			F.streak(p - w * 4 + V(0, 1 + rnd() * 3, 0), p + w * 4 + V(0, 1 + rnd() * 3, 0), WHITE:Lerp(c, 0.15), 0.35, 0.24)
		end
		F.shards(p + V(0, 1, 0), 3, WHITE:Lerp(c, 0.4), 2.6)
		if i == 1 then
			F.decal(p, "void", 4, 1.6)
		end
	end
end
function WAY.chains(F: any, d: any, at: { Vector3 }, c: Color3) -- a chain whips tight along it, striking sparks
	for i = 1, #at - 1 do
		F.bolt(at[i] + V(0, 1.2, 0), at[i + 1] + V(0, 1.2, 0), { color = c, width = 0.7, life = 0.4, jitter = 0.03 })
	end
	for _, p in at do
		F.sparks(p + V(0, 0.8, 0), rgb(255, 214, 130), 7)
		F.needles(p + V(0, 0.8, 0), rgb(255, 214, 130), 7, { dir = Vector3.yAxis, spread = 1, len = 1.3 })
		F.dust(p, 1.2, 3)
	end
	F.shockRing(at[1], c, math.min(12, wide(d)), { dur = 0.25, width = 0.3 })
end
function WAY.glass(F: any, d: any, at: { Vector3 }, c: Color3) -- it rings, and breaks
	for _, p in at do
		F.crystals(p + V(0, 0.6, 0), c, 7, 1.3)
	end
	F.shockRing(at[1], WHITE:Lerp(c, 0.5), wide(d), { r0 = d.inner or 0.4, dur = 0.34, width = 0.3 })
	F.elementBurst(at[1] + V(0, 1, 0), "frost", 1.2)
end
function WAY.sand(F: any, _d: any, at: { Vector3 }, c: Color3) -- the floor boils up in a column
	for _, p in at do
		F.dust(p, 2.6, 9, c)
		F.streak(p, p + V(rnd(-3, 3), 10, rnd(-3, 3)), c, 1.3, 0.5)
		F.needles(p, rgb(255, 226, 160), 5, { dir = Vector3.yAxis, spread = 0.5, len = 1.2 })
	end
end
function WAY.thorns(F: any, _d: any, at: { Vector3 }, c: Color3) -- they shoot up green, tipped with light
	for _, p in at do
		for k = 1, 3 do
			local a = k * 2.1 + rnd()
			F.streak(p, p + V(math.cos(a) * 2.4, 5 + rnd() * 4, math.sin(a) * 2.4), c, 0.45, 0.6)
		end
		F.elementBurst(p, "life", 0.9)
	end
end
function WAY.flames(F: any, d: any, at: { Vector3 }, c: Color3, l: any) -- a tongue of fire along it
	for i, p in at do
		F.elementBurst(p + V(0, 0.8, 0), l.el or "fire", 1.6)
		F.streak(p, p + V(rnd(-2, 2), 7, rnd(-2, 2)), c, 0.9, 0.35)
		if i <= 2 then
			F.decal(p, l.el or "fire", math.min(7, wide(d) * 0.5), 2)
			F.needles(p + V(0, 0.6, 0), c, 6, { dir = Vector3.yAxis, spread = 0.7, len = 1.6 })
		end
	end
end
function WAY.stings(F: any, _d: any, at: { Vector3 }, c: Color3) -- long needles slant down out of the air
	for _, p in at do
		F.streak(p + V(7, 16, 4), p, c, 0.5, 0.2)
		F.streak(p + V(7, 16, 4), p, WHITE, 0.14, 0.16)
		F.elementBurst(p, "venom", 0.7)
	end
end
function WAY.wind(F: any, d: any, at: { Vector3 }, c: Color3) -- rings of air, and streaks torn along them
	local m = v3(d.at)
	for _, p in at do
		local out = V(p.X - m.X, 0, p.Z - m.Z)
		local w = if out.Magnitude > 1 then V(-out.Z, 0, out.X).Unit else V(1, 0, 0)
		F.streak(p - w * 7 + V(0, 1.5, 0), p + w * 7 + V(0, 3, 0), c, 0.7, 0.35)
	end
	F.elementBurst(at[1] + V(0, 1, 0), "wind", 1.6)
	F.shockRing(at[1], c, wide(d), { r0 = d.inner or 0.6, dur = 0.4, width = 0.5 })
end
function WAY.dark(F: any, _d: any, at: { Vector3 }, c: Color3) -- the floor opens black, and something reaches up
	for i, p in at do
		F.elementBurst(p + V(0, 0.5, 0), "void", 1.3)
		F.streak(p, p + V(rnd(-3, 3), 6 + rnd() * 3, rnd(-3, 3)), c, 0.6, 0.5)
		if i <= 2 then
			F.decal(p, "void", 5, 2.2)
		end
	end
end
function WAY.bell(F: any, d: any, at: { Vector3 }, c: Color3) -- a sound you can see: ring after ring
	for k = 0, 2 do
		F.shockRing(at[1], c:Lerp(WHITE, k * 0.25), wide(d) * (0.6 + k * 0.25), { r0 = d.inner or 0.6, dur = 0.34, width = 0.3, delay = k * 0.07 })
	end
	F.elementBurst(at[1] + V(0, 1, 0), "sound", 1.1)
end

-- each attack: its way, its colour, its sound
local LOOK: { [string]: any } = {
	four_beats = { way = "strings", c = rgb(236, 222, 255), snd = "whip.crack" },
	kings_lanes = { way = "swords", c = rgb(255, 206, 112), snd = "blade.hit" },
	first_steps = { way = "stomp", c = rgb(206, 190, 168), snd = "giant.step" },
	collapse = { way = "sun", c = rgb(255, 150, 80), snd = "fire.explode" },
	tides = { way = "wave", c = rgb(70, 150, 235), snd = "water.boom" },
	ribs = { way = "bones", c = rgb(232, 224, 204), snd = "golem.crack" },
	three_rushes = { way = "stomp", c = rgb(170, 214, 255), dust = rgb(168, 170, 178), snd = "heavy.hit" },
	clock_hands = { way = "beams", c = rgb(255, 224, 150), snd = "cine.gong" },
	quarters = { way = "stomp", c = rgb(196, 168, 255), dust = rgb(150, 142, 160), snd = "boss.crash" },
	wrong_square = { way = "dark", c = rgb(120, 235, 160), snd = "void.blast" },
	pages = { way = "pages", c = rgb(250, 240, 214), snd = "blade.swish" },
	walking_bolts = { way = "bolts", c = rgb(150, 190, 255), snd = "volt.crack" },
	four_arms = { way = "wave", c = rgb(60, 190, 180), snd = "water.burst" },
	sand_coil = { way = "sand", c = rgb(222, 190, 128), snd = "step.sand" },
	eight_beams = { way = "beams", c = rgb(255, 240, 190), snd = "holy.ding" },
	folded = { way = "dark", c = rgb(190, 110, 255), snd = "void.boom" },
	lava_waves = { way = "flames", c = rgb(255, 120, 40), snd = "fire.burst" },
	clear_table = { way = "stomp", c = rgb(226, 170, 96), snd = "blunt.hit" },
	court = { way = "swords", c = rgb(160, 220, 190), snd = "ghost.exhale" },
	black_fire = { way = "flames", el = "void", c = rgb(150, 70, 220), snd = "fire.whoosh" },
	sting_rows = { way = "stings", c = rgb(236, 220, 90), snd = "thrust.hit" },
	gale = { way = "wind", c = rgb(190, 240, 226), snd = "wind.big" },
	chains = { way = "chains", c = rgb(236, 178, 84), snd = "chain.rattle" },
	prism_walls = { way = "glass", c = rgb(170, 220, 255), snd = "frost.shatter" },
	orbits = { way = "sun", el = "holy", c = rgb(170, 190, 255), snd = "arcane.blast" },
	coil = { way = "wave", c = rgb(80, 200, 160), snd = "aquatic.water" },
	turned_glass = { way = "sand", c = rgb(240, 214, 160), snd = "step.sand" },
	split_ground = { way = "bones", c = rgb(178, 216, 246), snd = "earth.crack" },
	thorn_rings = { way = "thorns", c = rgb(110, 200, 90), snd = "plant.splinter" },
	echoes = { way = "bell", c = rgb(214, 200, 240), snd = "bell.hit" },
	-- the last tenth
	last_roof = { way = "stomp", c = rgb(236, 214, 180), snd = "boss.avalanche", big = true },
	last_flood = { way = "wave", c = rgb(60, 140, 240), snd = "water.boom", big = true },
	last_sun = { way = "sun", c = rgb(255, 176, 80), snd = "fire.explode", big = true },
	last_grave = { way = "dark", c = rgb(140, 230, 170), snd = "void.boom", big = true },
	last_swarm = { way = "stings", c = rgb(150, 230, 90), snd = "insect.buzz", big = true },
	last_wheel = { way = "beams", c = rgb(255, 234, 170), snd = "cine.gong", big = true },
	last_storm = { way = "bolts", c = rgb(176, 200, 255), snd = "thunder", big = true },
	last_curtain = { way = "swords", c = rgb(236, 90, 110), snd = "blade.hit", big = true },
	last_stampede = { way = "stomp", c = rgb(240, 170, 100), snd = "boss.quake", big = true },
	last_glass = { way = "glass", c = rgb(200, 236, 255), snd = "frost.shatter", big = true },
}
BossRuleFx.LOOK, BossRuleFx.WAY = LOOK, WAY

function BossRuleFx.has(id: any): boolean
	return LOOK[id] ~= nil
end
-- (another boss's own server file brings its own attack: its look comes with it)
function BossRuleFx.add(id: string, look: any)
	LOOK[id] = look
end

-- many marks at once are one blow: the first few are drawn whole, the rest as light on the floor, and it is heard once
local heardAt, told, now0, drawn = -1, -1, -1, 0
function BossRuleFx.tell(F: any, d: any)
	local l = LOOK[d.motion]
	if not l then
		return
	end
	local now = os.clock()
	if now - told < 0.2 then
		return
	end
	told = now
	local at = spots(d)
	local t = math.clamp(tonumber(d.time) or 1, 0.2, 2)
	F.gather(at[1] + V(0, 2.5, 0), l.c, 10, 9, t)
	F.charge(at[1] + V(0, 3, 0), l.c, t, 1.3)
end
-- one mark's landing, whole (land draws ten of these at once and no more)
function BossRuleFx.draw(F: any, d: any)
	local l = LOOK[d.motion]
	WAY[l.way](F, d, spots(d), l.c, l)
end
function BossRuleFx.land(F: any, d: any, sound: any)
	local l = LOOK[d.motion]
	if not l then
		return
	end
	local now = os.clock()
	if now - now0 > 0.12 then
		now0, drawn = now, 0
	end
	drawn += 1
	local at = v3(d.at) + V(0, 0.3, 0)
	if drawn <= 10 then
		BossRuleFx.draw(F, d)
	else
		F.sparks(at, l.c, 4)
	end
	if now - heardAt > 0.14 then
		heardAt = now
		if sound then
			sound(l.snd, at, if l.big then 0.85 else 0.65)
		end
		if l.big then
			F.shakeAt(at, 0.45, 60)
		end
	end
end
function BossRuleFx.knows(F: any, d: any, sound: any)
	local p = v3(d.at) + V(0, 2 * (tonumber(d.size) or 1), 0)
	F.guard(p, nil, rgb(190, 214, 255), false)
	F.shockRing(p, rgb(190, 214, 255), 4 + 2 * (tonumber(d.size) or 1), { dur = 0.25, width = 0.3 })
	if sound then
		sound("shield.bang", p, 0.7)
	end
end
function BossRuleFx.last(F: any, d: any, sound: any)
	local l = LOOK[d.id] or { c = rgb(255, 120, 90) }
	local p = v3(d.at)
	local t = tonumber(d.time) or 1.4
	local size = math.clamp(tonumber(d.size) or 1, 1, 5)
	F.gather(p + V(0, 4, 0), l.c, 26, 22, t)
	F.charge(p + V(0, 3 + size * 2, 0), l.c, t, 2 + size * 0.5)
	F.glyph(p + V(0, 0.2, 0), l.c, 9 + size * 2, t + 1)
	F.vignette(l.c, 0.35)
	if sound then
		sound("boss.growl", p, 1)
	end
end

return BossRuleFx
