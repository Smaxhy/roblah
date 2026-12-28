--[[
	THE BIG THINGS ONLY ONE PLACE DOES, as they look and sound (server/HunterLive/DungeonOwnMore), and what
	you see before you have it (server/HunterLive/DungeonLast): "prize", "knock", "way".

	The server says where in its round a thing is, and says it again every few seconds; here it is moved every
	frame by the same sum, so what strikes is what you see strike. Nothing here can be touched.

		OwnFx.play(d, H)    d.what = "hands"  { at, long, short, turns = { long's, short's }, age, look, color }
		                             "swing"  { at, high, wide, low, time, age, look, color }
		                             "tide"   { at, size, stones, warn, cross, stay, color }
		                             "hop"    { at, player, up, color }
		                             "over"   that hall's is done with
		                             "prize"  { at, up, fall }: the chest over the hall comes down
		                             "knock"  { at, look, n }: something hits the boss's door from inside
		                             "way"    { list, wait, gap }: the fires up to that door, a pair at a time
		                             "coin"   { at }: a lucky coin in this hall turns (server/HunterLive/DungeonCoins)
		                             "got"    { at, n, of }: and somebody has it
]]
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Theme: any = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme") :: ModuleScript)
local CombatFx: any = require(script.Parent:WaitForChild("CombatFx") :: ModuleScript)
local Show: any = require(script.Parent:WaitForChild("DungeonShow") :: ModuleScript)
local T: any = Show.tools
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder

local OwnFx = {}
OwnFx.QUIET = 8 -- (this long without a word, and it's over)
local CUE: { [string]: (any, any) -> () } = {}
local function keyOf(d: any): string
	return "own" .. tostring(d.id or 0) .. ":" .. tostring(d.room or 0)
end
local function hue(d: any): Color3
	local c = d.color or { 255, 220, 150 }
	return rgb(c[1], c[2], c[3])
end
-- (told again: it goes on, and if this screen's own clock has slipped it is put right)
local function again(key: string, d: any): boolean
	local g = T.going[key]
	if g and g.what == d.what then
		g.heard = g.t
		if math.abs((g.from + g.t) - d.age) > 0.35 then
			g.from = d.age - g.t
		end
		return true
	end
	return false
end

-- ── the two hands ──
-- art: brass, a shadow on sand, sun and moon, planets on rods
local HANDS: any = {
	brass = { arm = { rgb(196, 152, 78), M.Metal }, tip = "gear" },
	sand = { arm = { rgb(92, 66, 48), M.SmoothPlastic }, tip = false },
	sun = { arm = { rgb(238, 206, 130), M.Foil }, tip = "ball", balls = { rgb(255, 216, 110), rgb(206, 220, 255) } },
	planet = { arm = { rgb(176, 140, 78), M.Metal }, tip = "ball", balls = { rgb(104, 156, 214), rgb(214, 140, 96) } },
}
function CUE.hands(d: any, H: any)
	local key = keyOf(d)
	if again(key, d) then
		return
	end
	local L = HANDS[d.look] or HANDS.brass
	local at, color = T.v3(d.at), hue(d)
	local f = T.folder(H, "hands")
	local hub = T.part(f, "ClockHub", V3(5, 6, 6), CFrame.new(at + V3(0, 2.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), L.arm[1], L.arm[2], 0, CYL)
	T.light(hub, color, 30, 1.4)
	local hands = {}
	for h = 1, 2 do
		local long = d.long * (if h == 1 then 1 else d.short)
		local y = if h == 1 then 3.6 else 2.4
		local set = {}
		local function add(name: string, size: Vector3, off: CFrame, c: Color3, m: Enum.Material, clear: number?, shape: Enum.PartType?): any
			local p = T.part(f, name, size, CFrame.new(at), c, m, clear, shape)
			table.insert(set, { p = p, off = CFrame.new(0, y, 0) * off })
			return p
		end
		add("ClockHand", V3(2.6, 0.9, long - 4), CFrame.new(0, 0, -(long - 4) / 2), L.arm[1], L.arm[2])
		add("ClockHand", V3(0.8, 0.5, long - 8), CFrame.new(0, 0.6, -(long - 6) / 2), color, M.Neon)
		-- (its point, and the light it throws on the floor: how wide it is, said plainly)
		add("ClockPoint", V3(0.9, 7, 7), CFrame.new(0, 0, -(long - 7)) * CFrame.Angles(0, 0, math.pi / 2) * CFrame.Angles(math.pi / 4, 0, 0), L.arm[1], L.arm[2])
		add("ClockGlow", V3(5, 0.1, long - 2), CFrame.new(0, 0.14 - y, -(long - 2) / 2), color, M.Neon, 0.55)
		if L.tip == "ball" then
			local s = if h == 1 then 8 else 6
			local b = add("ClockBall", V3(s, s, s), CFrame.new(0, 0.6, -(long - 2)), L.balls[h], M.SmoothPlastic, 0, BALL)
			T.light(b, L.balls[h], 24, 1.3)
		elseif L.tip == "gear" then
			T.dress(add("ClockGear", V3(1.4, 8, 8), CFrame.new(0, 0.9, -long * 0.5) * CFrame.Angles(0, 0, math.pi / 2), L.arm[1], L.arm[2]), "gear")
		end
		hands[h] = { set = set, speed = math.pi * 2 / (if h == 1 then d.turns[1] else -d.turns[2]) }
	end
	local hum = T.loop("amb.gears", at + V3(0, 5, 0), 1.1, 1.1)
	T.sound("gate.whomp", at, 1, 0.8)
	T.run(key, f, function(t: number)
		local g = T.going[key]
		if g and t - g.heard > OwnFx.QUIET or g and g.ending then
			return true
		end
		local age = (if g then g.from else d.age) + t
		for _, h in hands do
			local turn = CFrame.new(at) * CFrame.Angles(0, age * h.speed, 0)
			for _, s in h.set do
				s.p.CFrame = turn * s.off
			end
		end
		return false
	end, function()
		T.hush(hum, 0.6)
	end)
	local g = T.going[key]
	g.what, g.from, g.heard = "hands", d.age, 0
end

-- ── what swings ──
-- art: what hangs on the chain. build(add): add(name, size, offset from where the chain ends, color, material, clear?, shape?)
local SWING: any = {
	hammer = function(add: any, c: Color3)
		add("SwingHead", V3(15, 9, 9), CFrame.new(0, 0, 0), rgb(74, 70, 78), M.Metal)
		for s = -1, 1, 2 do
			add("SwingFace", V3(1.4, 9.8, 9.8), CFrame.new(s * 7.6, 0, 0), rgb(110, 104, 112), M.DiamondPlate)
			add("SwingHot", V3(0.5, 7, 7), CFrame.new(s * 8.4, 0, 0), c, M.Neon)
		end
	end,
	bell = function(add: any, c: Color3)
		T.dress(add("SwingBell", V3(12, 13, 12), CFrame.new(0, 0, 0), rgb(126, 150, 172), M.Metal), "bell_great")
		add("SwingBand", V3(1.2, 12.6, 12.6), CFrame.new(0, -5.2, 0) * CFrame.Angles(0, 0, math.pi / 2), c, M.Neon, 0.1, CYL)
		add("SwingClapper", V3(3.4, 3.4, 3.4), CFrame.new(0, -7, 0), rgb(84, 92, 104), M.Metal, 0, BALL)
	end,
	log = function(add: any, c: Color3)
		add("SwingLog", V3(19, 7, 7), CFrame.new(0, 0, 0), rgb(116, 84, 56), M.Wood, 0, CYL)
		for s = -1, 1, 2 do
			add("SwingCap", V3(2.4, 7.8, 7.8), CFrame.new(s * 8.8, 0, 0), rgb(88, 88, 96), M.Metal, 0, CYL)
			add("SwingRope", V3(1, 7.8, 7.8), CFrame.new(s * 4, 0, 0), c, M.Fabric, 0, CYL)
		end
	end,
	chandelier = function(add: any, c: Color3)
		T.dress(add("SwingLamp", V3(14, 9, 14), CFrame.new(0, 0, 0), rgb(214, 172, 92), M.Metal), "chandelier")
		for k = 1, 8 do
			local a = k / 8 * math.pi * 2
			add("SwingCandle", V3(0.9, 2.2, 0.9), CFrame.new(math.cos(a) * 6.4, 2.2, math.sin(a) * 6.4), c, M.Neon)
		end
	end,
	shard = function(add: any, c: Color3)
		T.dress(add("SwingShard", V3(8, 17, 8), CFrame.new(0, 0, 0) * CFrame.Angles(math.pi, 0, 0), c, M.Glass, 0.1), "crystal_shard")
		T.dress(add("SwingShard", V3(4, 9, 4), CFrame.new(4, 2.4, 1) * CFrame.Angles(math.pi, 0, 0.5), c:Lerp(rgb(255, 255, 255), 0.4), M.Neon, 0.15), "crystal_shard")
	end,
	anchor = function(add: any, c: Color3)
		add("SwingShank", V3(2, 14, 2), CFrame.new(0, 1, 0), rgb(86, 96, 100), M.CorrodedMetal)
		add("SwingStock", V3(1.6, 1.6, 10), CFrame.new(0, 6, 0), rgb(116, 84, 56), M.Wood)
		for s = -1, 1, 2 do
			add("SwingArm", V3(8.4, 2, 2), CFrame.new(s * 3.6, -4.6, 0) * CFrame.Angles(0, 0, s * 0.62), rgb(86, 96, 100), M.CorrodedMetal)
			add("SwingFluke", V3(1.4, 5, 5), CFrame.new(s * 7, -1.4, 0) * CFrame.Angles(0, 0, -s * 0.5), rgb(104, 116, 120), M.CorrodedMetal)
			add("SwingWeed", V3(0.5, 4, 1.4), CFrame.new(s * 5, -5.6, 0), c, M.Neon, 0.2)
		end
	end,
	ladle = function(add: any, c: Color3)
		add("SwingPot", V3(9, 11, 11), CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(120, 86, 48), M.Metal, 0, CYL)
		add("SwingLip", V3(1, 12, 12), CFrame.new(0, 4.4, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(172, 126, 68), M.Metal, 0, CYL)
		add("SwingBrass", V3(0.5, 10, 10), CFrame.new(0, 5, 0) * CFrame.Angles(0, 0, math.pi / 2), c, M.Neon, 0, CYL)
		add("SwingDrip", V3(0.8, 5, 0.8), CFrame.new(5.6, 1.6, 0), c, M.Neon)
	end,
	stone = function(add: any, c: Color3)
		T.dress(add("SwingStone", V3(13, 12, 12), CFrame.new(0, 0, 0), rgb(132, 122, 116), M.Slate), "rock_mass")
		add("SwingRope", V3(1.4, 13.4, 13.4), CFrame.new(0, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), c, M.Fabric, 0, CYL)
	end,
}
function CUE.swing(d: any, H: any)
	local key = keyOf(d)
	if again(key, d) then
		return
	end
	local at, color = T.v3(d.at), hue(d)
	local f = T.folder(H, "swing")
	local pivot = at + V3(0, d.high, 0)
	local rope = d.high - d.low - 6
	local reach = math.asin(math.clamp(d.wide / (rope + 6), 0.1, 0.96))
	local set = {}
	local function add(name: string, size: Vector3, off: CFrame, c: Color3, m: Enum.Material, clear: number?, shape: Enum.PartType?): any
		local p = T.part(f, name, size, CFrame.new(at), c, m, clear, shape)
		table.insert(set, { p = p, off = CFrame.new(0, -rope - 6, 0) * off })
		return p
	end
	local make = SWING[d.look] or SWING.stone
	make(add, color)
	T.light(set[1].p, color, 34, 1.6)
	local n = math.clamp(math.floor(rope / 4), 5, 11)
	for k = 1, n do
		local p = T.part(f, "SwingLink", V3(if k % 2 == 0 then 1.7 else 0.7, rope / n + 0.6, if k % 2 == 0 then 0.7 else 1.7), CFrame.new(at), rgb(112, 108, 112), M.Metal)
		table.insert(set, { p = p, off = CFrame.new(0, -(k - 0.5) / n * rope, 0) })
	end
	T.part(f, "SwingBeam", V3(4, 3, 20), CFrame.new(pivot + V3(0, 1, 0)), rgb(84, 72, 66), M.Wood)
	-- (its shadow under it: where it is, seen from anywhere in the hall)
	local shade = T.part(f, "SwingShade", V3(0.1, 12, 12), CFrame.new(at), color, M.Neon, 0.6, CYL)
	T.sound("chain.rattle", pivot, 1.2, 0.6)
	local side = 0
	T.run(key, f, function(t: number)
		local g = T.going[key]
		if g and t - g.heard > OwnFx.QUIET or g and g.ending then
			return true
		end
		local w = ((if g then g.from else d.age) + t) / d.time * math.pi * 2
		local a = math.sin(w) * reach
		local hang = CFrame.new(pivot) * CFrame.Angles(0, 0, a)
		for _, s in set do
			s.p.CFrame = hang * s.off
		end
		local x = math.sin(a) * (rope + 6)
		shade.CFrame = CFrame.new(at + V3(x, 0.16, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		-- (through the bottom of it: the rush of air)
		local s = if a > 0 then 1 else -1
		if s ~= side then
			side = s
			T.sound("wind.big", at + V3(0, 5, 0), 0.9, 1.3)
			T.sound("chain.rattle", pivot, 0.7, 0.75)
			T.shake(at, 0.22, 45)
		end
		return false
	end)
	local g = T.going[key]
	g.what, g.from, g.heard = "swing", d.age, 0
end

-- ── the tide ──
function CUE.tide(d: any, H: any)
	local key = keyOf(d)
	local at, color = T.v3(d.at), hue(d)
	local white = rgb(238, 248, 252)
	local W, D = d.size[1] - 1.5, d.size[2] - 1.5
	local f = T.folder(H, "tide")
	-- (ankle deep: the lit stones stand out of it)
	local sheet = T.part(f, "TideWater", V3(W, 0.5, 1), CFrame.new(at - V3(0, 3, 0)), color, M.Glass, 0.3)
	sheet.Reflectance = 0.08
	local foam, n = {}, 9
	for k = 1, n do
		table.insert(foam, { p = T.part(f, "TideFoam", V3(W * (0.1 + (k % 3) * 0.06), 0.14, 1.1), CFrame.new(at - V3(0, 3, 0)), white, M.SmoothPlastic, 0.3), x = ((k * 37) % 100 / 100 - 0.5) * W * 0.8, z = (k - 0.5) / n * D - D / 2, k = k })
	end
	-- (the wave: great round swells shoulder to shoulder, no two as high, with white water tumbling down their front)
	local rolls, m = {}, math.clamp(math.floor(W / 8), 10, 22)
	for k = 1, m do
		local x = (k - 0.5) / m * W - W / 2
		local size = W / m * 1.45 + math.sin(k * 2.3) * 1.5
		table.insert(rolls, {
			p = T.part(f, "TideRoll", V3(size, size, size), CFrame.new(at - V3(0, 14, 0)), color:Lerp(white, 0.12), M.Glass, 0.16, BALL),
			c = T.part(f, "TideCrest", V3(size, size, size) * 0.5, CFrame.new(at - V3(0, 14, 0)), white, M.SmoothPlastic, 0.1, BALL), x = x, r = size / 2, k = k,
		})
	end
	-- (where it's dry: a wall of light round every stone)
	local dry = {}
	for _, s in d.stones or {} do
		table.insert(dry, T.part(f, "TideDry", V3(6, 13.6, 13.6), CFrame.new(T.v3(s) + V3(0, 3, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(255, 214, 120), M.ForceField, 0.2, CYL))
	end
	local rush = T.loop("water.flow", at + V3(0, 3, 0), 1.4, 0.9)
	T.sound("wind.suck", at - V3(0, 0, D / 2), 1.3, 0.7)
	T.shake(at, 0.35, 200)
	local came, met = false, false
	T.run(key, f, function(t: number)
		local g = T.going[key]
		if g and g.ending then
			return true
		end
		local go = t - d.warn
		local down = math.clamp((go - d.cross - d.stay) / 1.2, 0, 1)
		-- (it draws itself up at the far end first)
		local up = math.clamp(t / d.warn, 0, 1)
		local front = D * math.clamp(go / d.cross, 0, 1)
		local past = math.clamp((go - d.cross) / 0.4, 0, 1)
		local y = 0.45 - 3 * down * down
		sheet.Size = V3(W, 0.5, math.max(0.5, front))
		sheet.CFrame = CFrame.new(at + V3(0, y + math.sin(t * 2.2) * 0.1, -D / 2 + front / 2))
		for _, r in rolls do
			local lift = math.min(5.4 - r.r, r.r * 0.3) + math.sin(t * 5 + r.k * 1.7) * 0.7 - (1 - up) * r.r * 1.8 - past * r.r * 2.4
			local z = -D / 2 + front + math.sin(t * 3 + r.k * 2.1) * 1.4
			r.p.CFrame = CFrame.new(at + V3(r.x, lift, z))
			local tumble = t * 6 + r.k * 2.4
			r.c.CFrame = CFrame.new(at + V3(r.x + math.sin(tumble) * 1.6, lift + r.r * (0.62 + math.cos(tumble) * 0.22), z + r.r * 0.72))
		end
		for _, s in foam do
			local z = (s.z + D / 2 + t * (7 + s.k % 4)) % D - D / 2
			s.p.CFrame = CFrame.new(at + V3(s.x + math.sin(t * 1.4 + s.k) * 2, y + 0.3, z))
			s.p.Transparency = if z + D / 2 > front then 1 else 0.3 + 0.7 * down
		end
		for _, p in dry do
			p.Transparency = 0.2 + 0.8 * math.max(past, 1 - up)
		end
		if go >= 0 and not came then
			came = true
			T.sound("boss.crash", at - V3(0, 0, D / 2), 1, 0.9)
			T.shake(at, 0.6, 200)
		end
		if past > 0 and not met then
			met = true
			T.sound("boss.crash", at + V3(0, 0, D / 2), 0.8, 1.1)
			pcall(CombatFx.dust, at + V3(0, 1, D / 2 - 3), 5, 20, white)
		end
		return down >= 1
	end, function()
		T.hush(rush, 0.8)
	end)
	T.going[key].what = "tide"
end

-- ── up you go ──
function CUE.hop(d: any, _H: any)
	local at = T.v3(d.at)
	pcall(CombatFx.groundRing, at + V3(0, 0.6, 0), hue(d), 8, { dust = true })
	T.sound("move.whoosh", at, 1.1, 1.3)
	T.sound("ab.nova", at, 0.5, 1.7)
	local me = Players.LocalPlayer
	if me and me.UserId == d.player and me.Character then
		local root = me.Character:FindFirstChild("HumanoidRootPart")
		local hum = me.Character:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			pcall(function()
				hum:ChangeState(Enum.HumanoidStateType.Freefall)
			end)
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = V3(v.X, d.up, v.Z)
		end
	end
end
-- ── what you see before you have it ──
-- art: gold, and the red heat behind a boss's door
local GOLD, HEAT = rgb(255, 206, 110), rgb(255, 96, 58)
function CUE.prize(d: any, _H: any)
	local at = T.v3(d.at)
	T.sound("chain.rattle", at + V3(0, d.up, 0), 1.2, 1.2)
	local done = false
	T.run("prize" .. tostring(d.at[3]), nil, function(t: number)
		if t < d.fall then
			return false
		end
		if not done then
			done = true
			T.shake(at, 0.5, 70)
			T.sound("metal.clang", at, 1, 0.8)
			T.sound("bell.chime", at, 1.1, 1.2)
			pcall(CombatFx.dust, at + V3(0, 0.6, 0), 3, 14)
			pcall(CombatFx.groundRing, at + V3(0, 0.3, 0), GOLD, 12, { dust = true })
			pcall(CombatFx.sparks, at + V3(0, 3, 0), GOLD, 26)
			pcall(CombatFx.debris, at + V3(0, 3, 0), 10, GOLD, 8, 0.9)
		end
		return true
	end)
end
function CUE.knock(d: any, _H: any)
	local at, look = T.v3(d.at), T.v3(d.look)
	local face = at + V3(0, 8, 0) - look * 2.5
	T.sound("gate.whomp", at, 1.3, 0.62)
	T.sound("boss.boom", at, 0.7, 0.8)
	T.shake(at, 0.55, 190)
	pcall(CombatFx.flash, face, HEAT, 3.4)
	pcall(CombatFx.sparks, face, HEAT, 14)
	pcall(CombatFx.dust, at + V3(0, 1, 0) - look * 3, 4, 18)
	pcall(CombatFx.debris, at + V3(0, 15, 0) - look * 3, 6, rgb(120, 112, 106), 9, 0.9)
	if d.n % 3 == 0 then
		T.sound("boss.growl", at, 1, 0.7)
	end
end
function CUE.way(d: any, _H: any)
	local n, lit = math.floor(#d.list / 2), 0
	local last = T.v3(d.list[#d.list])
	T.run("way" .. tostring(d.at[3]), nil, function(t: number)
		while lit < n and t >= d.wait + lit * d.gap do
			for s = 1, 2 do
				local at = T.v3(d.list[lit * 2 + s])
				pcall(CombatFx.flash, at, GOLD, 2.2)
				pcall(CombatFx.sparks, at, GOLD, 8)
			end
			T.sound("fire.whoosh", T.v3(d.list[lit * 2 + 1]), 1.1, 0.85 + lit * 0.14)
			lit += 1
		end
		if t < d.wait + n * d.gap + 0.35 then
			return false
		end
		-- (and whatever is up there has seen them lit)
		T.sound("boss.growl", last, 1.5, 0.6)
		T.shake(last, 0.4, 160)
		return true
	end)
end
-- a lucky coin: the server's own, kept turning; it isn't there any more when somebody has it
function CUE.coin(d: any, _H: any)
	local at = T.v3(d.at)
	local model, set, look, ring = nil :: Model?, {}, 0, 3
	T.run("coin" .. math.floor(at.X) .. ":" .. math.floor(at.Z), nil, function(t: number)
		if not model then
			if t > 120 then
				return true
			end
			if t >= look then
				look = t + 0.6
				local all = Workspace:FindFirstChild("Dungeons")
				for _, gate in if all then all:GetChildren() else {} do
					for _, m in gate:GetChildren() do
						local p = m.Name == "LuckyCoin" and m:FindFirstChild("Coin") :: BasePart?
						if p and (p.CFrame.Position - at).Magnitude < 2 then
							model = m
						end
					end
				end
				for _, p in if model then model:GetChildren() else {} do
					if p:IsA("BasePart") then
						table.insert(set, p)
					end
				end
			end
			return false
		end
		if not model.Parent then
			return true
		end
		-- (one that lies behind something is heard: a small chime from where it is)
		if t > ring then
			ring = t + 6
			T.sound("bell.chime", at, 0.35, 1.5)
		end
		local cf = CFrame.new(at + V3(0, math.sin(t * 1.7) * 0.4, 0)) * CFrame.Angles(0, t * 1.9, 0)
		for _, p in set do
			p.CFrame = cf
		end
		return false
	end)
end
function CUE.got(d: any, H: any)
	local at = T.v3(d.at)
	-- (each one rings higher than the last)
	T.sound("bell.chime", at, 1.5, 1 + d.n * 0.18)
	T.sound("holy.chime", at, if d.n >= d.of then 1.3 else 0.6, 0.9 + d.n * 0.1)
	pcall(CombatFx.flash, at, GOLD, if d.n >= d.of then 5 else 3)
	pcall(CombatFx.sparks, at, GOLD, if d.n >= d.of then 44 else 24)
	pcall(CombatFx.groundRing, at - V3(0, 3, 0), GOLD, if d.n >= d.of then 14 else 8, {})
	local f = T.folder(H, "got")
	local p = T.part(f, "CoinWord", V3(0.2, 0.2, 0.2), CFrame.new(at), GOLD, M.SmoothPlastic, 1)
	local g = Instance.new("BillboardGui")
	g.Size, g.StudsOffsetWorldSpace, g.MaxDistance = UDim2.fromScale(7, 3), V3(0, 2, 0), 160
	g.AlwaysOnTop, g.LightInfluence = true, 0
	local w = Instance.new("TextLabel")
	w.Size, w.BackgroundTransparency, w.TextScaled = UDim2.fromScale(1, 1), 1, true
	w.FontFace, w.Text, w.TextColor3 = Theme.fonts.display, d.n .. " / " .. d.of, GOLD
	w.TextStrokeTransparency = 0.3
	w.Parent = g
	g.Parent = p
	T.run("got" .. tostring(d.n), f, function(t: number)
		p.CFrame = CFrame.new(at + V3(0, 1 + 4 * (1 - (1 - math.min(1, t / 0.7)) ^ 3), 0))
		w.TextTransparency = math.clamp((t - 1.2) / 0.5, 0, 1)
		w.TextStrokeTransparency = 0.3 + 0.7 * w.TextTransparency
		return t > 1.8
	end)
end
function CUE.over(d: any)
	local g = T.going[keyOf(d)]
	if g and g.what ~= "tide" then
		g.ending = true
	end
end
function OwnFx.play(d: any, H: any)
	local fn = CUE[d.what or ""]
	if fn and d.at then
		fn(d, H)
	end
end
OwnFx.CUE, OwnFx.SWING, OwnFx.HANDS = CUE, SWING, HANDS
return OwnFx
