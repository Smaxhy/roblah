--[[
	WHAT THE FOUR MONARCHS LEFT IN THEIR WEAPONS, AS YOU SEE IT (client; server/HunterLive/Invasion/Gifts says
	when, Hunter/Invasion/Regalia GIFT says what they are). One look for each Monarch, whoever holds the weapon:

		corrow    toll    a small bell swings over a Hunter's head, brighter with each blow
		          ring    the third: it grows, goes where it is needed and rings (each class its own way)
		isaura    drop    a drop of glass hangs over a foe and grows
		          fall    it comes down
		marrowen  sow     a red seed in the street; a breath later the grass is up (a Healer's: white flowers)
		saverne   water   the water rises round a Hunter's feet
		          tide    high tide: it stands round them for as long as it lasts
		          wave    a Ranger's: over one foe and on to the next

		Gifts.play(d, sound, fxRoot)      one of them (client/HunterLive hands it on)
		Gifts.HOW                         every name there is (tests/regal_gifts_fx_check draws them all)
		Gifts.clear()                     all of it away

	It draws with the Invasion's own kit (Kit, Broken), in a folder of its own, and lets go of everything a few
	seconds after the last one. Yours is drawn whole; of the others', only what is near, and never their every toll.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE = Color3.new(1, 1, 1)
local UPRIGHT = A(0, 0, math.pi / 2) -- (a drum lies on its side: this stands it up)
local rad = math.rad

local Gifts = {}
Gifts.FAR = 150 -- (what happens further off is not drawn)
Gifts.OTHERS = 6 -- (as much of other people's as hangs in the air at one time)

local kit: any, lords: any, loop: any, untilT = nil, nil, nil, 0
local sing: any = nil
local bells: any, drops: any, waters: any = {}, {}, {}
local seeds = 0
local ON: any = {}

local function start(fxRoot: any)
	if kit then
		return
	end
	local shared = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Invasion")
	lords = require(shared:WaitForChild("Lords")) :: any
	kit = (require(script.Parent:WaitForChild("Kit")) :: any).new({
		fxRoot = fxRoot, hooks = require(shared:WaitForChild("Hooks")),
		sound = function(...)
			if sing then
				sing(...)
			end
		end,
	})
	loop = RunService.RenderStepped:Connect(function(dt)
		if os.clock() > untilT then
			Gifts.clear()
		elseif kit then
			kit:step(dt)
		end
	end)
end
function Gifts.clear()
	if loop then
		loop:Disconnect()
		loop = nil
	end
	if kit then
		local k = kit
		kit = nil
		k:clear()
	end
	bells, drops, waters, seeds = {}, {}, {}, 0
end

local function v3(t: any): Vector3
	return if type(t) == "table" then V(t.x or t[1] or 0, t.y or t[2] or 0, t.z or t[3] or 0) else Vector3.zero
end
local function rootOf(id: any): any
	local p = Players:GetPlayerByUserId(tonumber(id) or 0)
	local ch = p and p.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end
local function mine(d: any): boolean
	local p = Players.LocalPlayer
	return p ~= nil and p.UserId == d.player
end
local function count(t: any): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
local function out(k: number): number
	return 1 - (1 - math.clamp(k, 0, 1)) ^ 2.4
end
-- a ring of light running out over the ground: a low wall and its bright foot
local function wave(at: Vector3, r0: number, r1: number, L: any, tall: number, long: number)
	local h = kit.hold(at + V(0, 0.2, 0), "GiftWave")
	local wall = kit.ring(h, { color = L.color, wall = tall, n = 8 })
	local foot = kit.ring(h, { color = WHITE:Lerp(L.color, 0.35), w = 0.6, n = 8, bright = 3 })
	kit.run(function(age)
		local k = math.clamp(age / long, 0, 1)
		local r = r0 + (r1 - r0) * out(k)
		wall.set(r, 0.3 + 0.7 * k ^ 1.5, tall * (1 - 0.7 * k))
		foot.set(r, k ^ 2, nil, 0.3 + 0.9 * (1 - k))
		if k >= 1 then
			h:Destroy()
			return true
		end
		return nil
	end, "gift wave")
end
local function floorOf(root: any): Vector3
	return root.CFrame.Position - V(0, 2.9, 0)
end

-- ════════════════════════════ CORROW: THE BELL ════════════════════════════
-- it hangs from its top: set(where that is, how it leans, how big)
local function bell(L: any): any
	local gold, dark = L.color:Lerp(L.deep, 0.16), L.color:Lerp(L.deep, 0.55)
	-- (half as wide, tall, how far under its top; from the lip up)
	local rows: { any } = if kit.low() then { { 1, 0.26, -1.86, dark }, { 0.78, 1.1, -1.2, gold } } else { { 1.04, 0.2, -1.92, dark }, { 0.92, 0.4, -1.64, gold }, { 0.8, 0.5, -1.22, gold }, { 0.74, 0.14, -0.94, dark }, { 0.14, 0.36, -0.12, dark } }
	local b: any = { parts = {}, size = 0, clear = 0 }
	for _, r in rows do
		table.insert(b.parts, { p = kit.round({ name = "BellRing", size = V(r[2], r[1] * 2, r[1] * 2), cf = F(0, -300, 0), color = r[4], material = Enum.Material.Metal, shine = 0.12 }), size = V(r[2], r[1] * 2, r[1] * 2), y = r[3], drum = true })
	end
	table.insert(b.parts, { p = kit.round({ name = "Shoulder", ball = true, size = Vector3.one, cf = F(0, -300, 0), color = gold, material = Enum.Material.Metal, shine = 0.12 }), size = Vector3.one * 1.46, y = -0.78 })
	table.insert(b.parts, { p = kit.round({ name = "Clapper", ball = true, size = Vector3.one, cf = F(0, -300, 0), color = L.glow, material = Enum.Material.Neon }), size = Vector3.one * 0.46, y = -2.04, swings = true })
	function b.set(top: Vector3, lean: number, size: number, turn: number?)
		local cf = F(top) * A(0, turn or 0, 0) * A(0, 0, lean)
		for _, q in b.parts do
			if size ~= b.size then
				q.p.Size = q.size * size
			end
			local at = if q.swings then F(top) * A(0, turn or 0, 0) * A(0, 0, lean * 0.35) else cf
			q.p.CFrame = at * F(0, q.y * size, 0) * (if q.drum then UPRIGHT else CFrame.identity)
		end
		b.size, b.cf = size, cf
	end
	function b.fade(a: number)
		for _, q in b.parts do
			q.p.Transparency = if q.swings and a > 0.3 then 1 else a -- (light seen through metal is a ball, not a clapper)
		end
	end
	function b.gone()
		b.over = true
		for _, q in b.parts do
			q.p:Destroy()
		end
	end
	return b
end
local OVER = V(0, 7.4, 0) -- (its top, over a Hunter's middle: clear of their head and their name)

local function hang(d: any, L: any, root: any): any
	local s = bells[d.player]
	if s and not s.b.over then
		return s
	end
	s = { b = bell(L), at = os.clock(), n = 0, swung = os.clock(), top = root.CFrame.Position + OVER }
	bells[d.player] = s
	kit.run(function(age)
		local b = s.b
		if b.over or s.rings then
			return true
		end
		local now = os.clock()
		local r = rootOf(d.player)
		local idle = now - s.at
		if not r or idle > 9 then
			b.gone()
			if bells[d.player] == s then
				bells[d.player] = nil
			end
			return true
		end
		s.top = r.CFrame.Position + OVER + V(0, 2.4 * (1 - out(age / 0.22)), 0)
		-- (each toll swings it: harder the second time)
		local t = now - s.swung
		s.lean = math.sin(t * 13) * rad(20 + 9 * s.n) * math.exp(-t * 2.6)
		b.set(s.top, s.lean, 0.86 + 0.12 * s.n)
		b.fade(math.max(1 - out(age / 0.16), (if s.n < 2 then 0.25 else 0), math.clamp((idle - 8) / 1, 0, 1)))
		return nil
	end, "bell")
	return s
end
function ON.toll(d: any, L: any)
	local root = rootOf(d.player)
	if not root then
		return
	end
	local s = hang(d, L, root)
	s.n, s.at, s.swung = d.n or 1, os.clock(), os.clock()
	if mine(d) then
		kit.sound(nil, "bell.hit", root.CFrame.Position, 0.22, 1.5 + 0.12 * s.n)
	end
	-- (the sound of it, seen: a thin ring at the lip)
	local h = kit.hold(s.top - V(0, 1.9, 0), "Toll")
	local r = kit.ring(h, { color = L.glow, w = 0.16, n = 6, bright = 2.6 })
	kit.run(function(age)
		local k = age / 0.4
		if k >= 1 then
			h:Destroy()
			return true
		end
		r.set(1 + 2.2 * out(k), k, nil, 0.24 * (1 - k))
		return nil
	end, "toll")
end
-- how it rings in each class's hands: how big it gets, how high its top is over the place, what is seen besides
local RING: any = {
	fighter = { size = 3.1, up = 9.6 }, mage = { size = 2.7, up = 11 }, assassin = { size = 2.1, up = 6.6 },
	ranger = { size = 2, up = 8 }, tanker = { size = 3.9, up = 5.6, glass = 0.45 }, healer = { size = 2, up = 10 },
}
function ON.ring(d: any, L: any)
	local root = rootOf(d.player)
	if not root then
		return
	end
	local s = hang(d, L, root)
	s.rings = true
	bells[d.player] = nil
	local b = s.b
	local at, own = v3(d.at), RING[d.class] or RING.fighter
	local ground = V(at.X, at.Y - 2.9, at.Z)
	local from, size0 = s.top, math.max(0.9, b.size)
	local with = d.class == "fighter" or d.class == "tanker" or d.class == "healer" -- (it stays with whoever rang it)
	local rang = false
	kit.run(function(age)
		local r = with and rootOf(d.player)
		if r then
			at = r.CFrame.Position
			ground = floorOf(r)
		end
		local to = at + V(0, own.up - 2.9, 0)
		local k = math.clamp(age / 0.26, 0, 1)
		local t = age - 0.26
		-- (it is there, it swings, and with the swing back it has rung)
		local lean = if t < 0 then rad(-38) * k else math.sin(t * 12 - 1.2) * rad(34) * math.exp(-t * 2.4)
		b.set(from:Lerp(to, out(k)), lean, size0 + (own.size - size0) * out(k))
		b.fade(math.max(own.glass or 0, math.clamp((t - 0.55) / 0.35, 0, 1)))
		if k >= 1 and not rang then
			rang = true
			kit.sound(nil, "bell.hit", at, if mine(d) then 0.8 else 0.4, if d.class == "healer" then 1.25 else 0.95)
			if d.class == "healer" then
				-- (soft, and slow: three rings of light going out over everyone)
				for i = 0, 2 do
					kit.later(i * 0.16, function()
						local h = kit.hold(ground + V(0, 0.4 + i * 0.5, 0), "Soft")
						local ring = kit.ring(h, { color = L.glow, w = 1, n = 9, bright = 1.8 })
						kit.run(function(a2)
							local q = a2 / 0.9
							if q >= 1 then
								h:Destroy()
								return true
							end
							ring.set(1 + (d.radius or 25) * out(q), 0.25 + 0.75 * q, nil, 1.1 - 0.6 * q)
							return nil
						end, "soft ring")
					end)
				end
			else
				wave(ground, 1.5, d.radius or 8, L, if d.class == "assassin" then 2.4 else 3.4, 0.5)
				if d.class ~= "assassin" then
					kit.later(0.14, function()
						wave(ground, 1, (d.radius or 8) * 0.8, L, 2, 0.5)
					end)
				end
			end
			if d.pts then
				-- (through the first, and on: the sound of it as a band of gold from foe to foe)
				local last = at
				for i, p in d.pts do
					local a0, a1 = last, v3(p)
					last = a1
					kit.later(0.07 * (i - 1), function()
						local h = kit.hold(a0, "Through")
						local line = kit.beam(h, Vector3.zero, a1 - a0, { color = L.glow, color1 = L.color, w0 = 1.8, w1 = 1.1, alpha = 0.1, bright = 2.4 })
						wave(a1 - V(0, 2.9, 0), 1, 6, L, 2.4, 0.42)
						kit.run(function(a2)
							local q = a2 / 0.32
							if q >= 1 then
								h:Destroy()
								return true
							end
							line.Width0, line.Width1 = 1.8 * (1 - q), 1.1 * (1 - q)
							return nil
						end, "through")
					end)
				end
			end
			if mine(d) and d.class ~= "healer" then
				kit.fx("shakeAt", ground, 0.16, 40)
			end
		end
		if t > 0.92 then
			b.gone()
			return true
		end
		return nil
	end, "ring")
end

-- ════════════════════════════ ISAURA: THE DROP ════════════════════════════
-- two crystals foot to foot: a long point down, a short one up
local function gem(L: any, tall: number, wide: number): any
	local glass = L.glow:Lerp(L.color, 0.42)
	local o = { wide = wide, color = glass, deep = L.deep, material = Enum.Material.Glass, alpha = 0.12, lone = true, detail = if kit.low() then 2 else 1 }
	local g: any = { tall = tall }
	o.tall = tall * 0.74
	g.down = kit.crystal(o)
	o.tall = tall * 0.34
	g.up = kit.crystal(o)
	function g.set(cf: CFrame)
		g.down.set(cf * A(math.pi, 0, 0))
		g.up.set(cf)
	end
	function g.gone()
		g.down.gone()
		g.up.gone()
	end
	function g.crumble(o2: any)
		g.down.crumble(o2)
		g.up.crumble(o2)
	end
	return g
end
-- where a foe's drop hangs: over its head, but where you still see it if the foe is as tall as a house
local function headOf(on: any): number
	local ok, size = pcall(function()
		return on:GetExtentsSize()
	end)
	return if ok and size then math.clamp(size.Y * 0.62, 3.5, 11) else 5
end
local function over(s: any): Vector3
	local p = s.on and s.on.Parent and s.on.PrimaryPart
	if p then
		s.at = p.CFrame.Position
	end
	return s.at + V(math.cos(s.turn) * s.off, s.head, math.sin(s.turn) * s.off)
end
local function keyOf(d: any): string
	-- (one drop for each Hunter and foe)
	for key, s in drops do
		if s.player == d.player and s.on == d.on then
			return key
		end
	end
	return tostring(d.player) .. "|" .. tostring(os.clock()) .. "|" .. tostring(math.random(1e6))
end
function ON.drop(d: any, L: any)
	local key = keyOf(d)
	local s = drops[key]
	local n = d.n or 1
	if not s then
		if not mine(d) and count(drops) >= Gifts.OTHERS then
			return
		end
		s = { player = d.player, on = d.on, at = v3(d.at), head = headOf(d.on), turn = (tonumber(d.player) or 0) * 2.4, off = if mine(d) then 0 else 2.4 }
		drops[key] = s
		kit.run(function(age)
			local now = os.clock()
			if s.over or now > s.untilT or not s.on or not s.on.Parent then
				if s.g and not s.fell then
					s.g.crumble({ floor = s.at.Y - 2.9, push = 0.5 })
				end
				if drops[key] == s then
					drops[key] = nil
				end
				return true
			end
			local t = now - s.grown
			-- (it jumps a little as it grows, and turns)
			local hop = math.exp(-t * 7) * math.sin(t * 26) * 0.35
			s.g.set(F(over(s) + V(0, hop + 0.15 * math.sin(age * 2), 0)) * A(0, age * 1.3, 0))
			return nil
		end, "drop")
	end
	if s.g then
		s.g.gone()
	end
	s.n, s.grown, s.untilT = n, os.clock(), os.clock() + (d.left or 7)
	s.g = gem(L, 1.1 + 0.52 * n, 0.5 + 0.17 * n)
	s.g.set(F(over(s)))
	if mine(d) then
		kit.sound(nil, "frost.crackle", s.at, 0.16, 1.5 + 0.1 * n)
	end
end
function ON.fall(d: any, L: any)
	local key = keyOf(d)
	local s = drops[key] or { player = d.player, on = d.on, at = v3(d.at), head = headOf(d.on), turn = 0, off = 0 }
	s.over, s.fell = true, true
	drops[key] = nil
	if s.g then
		s.g.gone()
	end
	local top = over(s)
	local ground = V(s.at.X, s.at.Y - 2.9, s.at.Z)
	local g = gem(L, 4.9, 1.75)
	local h = kit.hold(top, "Streak")
	local streak = kit.beam(h, Vector3.zero, V(0, 7, 0), { color = L.glow, alpha = { { 0, 0.15 }, { 1, 1 } }, w0 = 1.1, w1 = 0, bright = 2.6 })
	streak.Enabled = false
	kit.run(function(age)
		-- (up a little, a breath, and down)
		local k = math.clamp((age - 0.12) / 0.16, 0, 1)
		local p = (top + V(0, 1.6 * out(age / 0.12), 0)):Lerp(V(top.X + (s.at.X - top.X), s.at.Y - 0.6, s.at.Z), k * k)
		g.set(F(p) * A(0, age * 7, 0))
		h.CFrame = F(p)
		streak.Enabled = k > 0
		if k < 1 then
			return nil
		end
		g.crumble({ floor = ground.Y, push = 1.5 })
		h:Destroy()
		wave(ground, 0.8, d.radius and d.class == "mage" and d.radius or 5.5, L, 2, 0.42)
		if d.class == "mage" then
			kit.spikes(ground, 6.5, 7, { tall = 3.6, wide = 1, color = L.color, color2 = L.color:Lerp(WHITE, 0.45), deep = L.deep, material = Enum.Material.Glass, alpha = 0.08, stay = 0.28 })
		elseif d.class == "healer" then
			local r = rootOf(d.player)
			if r then
				wave(floorOf(r), 0.6, 4, { color = L.glow, deep = L.deep }, 2.6, 0.7)
			end
		end
		kit.sound(nil, "frost.shatter", s.at, if mine(d) then 0.7 else 0.35, 1.1)
		if mine(d) then
			kit.fx("shakeAt", ground, 0.12, 30)
		end
		return true
	end, "fall")
end

-- ════════════════════════════ MARROWEN: THE SEED ════════════════════════════
function ON.sow(d: any, L: any)
	if not mine(d) and seeds >= Gifts.OTHERS then
		return
	end
	seeds += 1
	local at, r, wait = v3(d.at), d.radius or 7, d.wait or 1
	local flower = d.class == "healer"
	local petal = Color3.fromRGB(255, 240, 238) -- art: a white flower
	local light = if flower then petal else L.color
	local h = kit.hold(at + V(0, 0.14, 0), "Seed")
	local ring = kit.ring(h, { color = light, w = 0.24, n = 8, bright = 2 })
	kit.beam(h, V(-1.6, 0.05, 0), V(1.6, 0.05, 0), { color = L.color, tex = kit.TEX.glow, face = false, w = 3.2, alpha = 0.25, bright = 1.6 })
	-- (the first blades: this is where it comes up)
	local bud = kit.crystal({ tall = 1.5, wide = 0.6, color = if flower then petal else L.color, deep = L.deep, flat = true, detail = if kit.low() then 2 else 1 })
	kit.run(function(age)
		local k = math.clamp(age / wait, 0, 1)
		ring.set(0.5 + (r - 0.5) * out(k), 0.65 - 0.4 * k, nil, 0.16 + 0.22 * k)
		bud.set(F(at + V(0, -1.5 * (1 - out(age / 0.2)), 0)) * A(math.sin(age * 14) * 0.12 * k, age * 2, 0))
		if k < 1 then
			return nil
		end
		seeds = math.max(0, seeds - 1)
		bud.crumble({ floor = at.Y, push = 0.6 })
		h:Destroy()
		local o: any = if flower
			then { tall = 2.3, wide = 1.5, lean = 44, color = petal, color2 = L.glow:Lerp(petal, 0.5), deep = L.color, stay = 0.7 }
			else { tall = 5, wide = 1.2, lean = 20, color = L.color:Lerp(L.deep, 0.22), color2 = L.color, deep = L.deep, stay = 0.4 }
		o.flat, o.soil, o.foot, o.turn = true, true, Color3.fromRGB(74, 52, 44), age * 5 -- art: earth
		kit.spikes(at, r * 0.86, if flower then 12 else 11, o)
		wave(at, 1, r, { color = light, deep = L.deep }, if flower then 1 else 1.8, 0.4)
		kit.sound(nil, if flower then "holy.chime" else "plant.rustle", at, if mine(d) then 0.55 else 0.3, if flower then 1.2 else 1.35)
		return true
	end, "seed")
end

-- ════════════════════════════ SAVERNE: THE WATER ════════════════════════════
local HIGH = { { 0.7, 2.5 }, { 1.5, 2.8 }, { 3.2, 3.5 } } -- (how high it stands, how far out: at three, six, ten)
local function water(d: any, L: any, n: number, left: number)
	local s = waters[d.player]
	if not s then
		local root = rootOf(d.player)
		if not root then
			return
		end
		s = { high = 0, wide = 2, h = kit.hold(floorOf(root), "Water") }
		s.wall = kit.ring(s.h, { color = L.color, wall = 1, n = 7, bright = 1.4 })
		s.foam = kit.ring(s.h, { color = L.glow, w = 0.3, n = 7, bright = 2.2 })
		s.foot = kit.ring(s.h, { color = L.glow, w = 0.5, n = 7, bright = 1.6 })
		s.mist = kit.emit(s.h, { name = "Drops", tex = kit.TEX.star, color = L.glow, size = { { 0, 0.22 }, { 1, 0 } }, life = { 0.5, 0.9 }, speed = { 3, 7 }, spread = 40, accel = V(0, -16, 0), rate = 0, bright = 1.4 })
		waters[d.player] = s
		kit.run(function(age, dt)
			local now = os.clock()
			local r = rootOf(d.player)
			local gone = now > s.untilT or not r
			local want = if gone then { 0, s.wide + 1.4 } else HIGH[s.n]
			local go = 1 - math.exp(-dt * (if gone then 5 else 9))
			s.high += (want[1] - s.high) * go
			s.wide += (want[2] - s.wide) * go
			if r then
				s.h.CFrame = F(floorOf(r)) * A(0, age * (0.8 + 0.7 * s.n), 0)
			end
			local swell = s.high * (1 + 0.1 * math.sin(age * 5))
			local clear = math.clamp(1 - s.high / 0.7, 0, 1)
			s.wall.set(s.wide, math.max(0.52, clear), swell)
			s.foam.set(s.wide, math.max(0.2, clear), nil, 0.16 + 0.1 * s.n)
			s.foot.set(s.wide * 1.12, math.max(0.45, clear), nil, 0.5)
			-- (the foam rides on top of it)
			for _, beam in s.foam.rows[1].beams do
				beam.Attachment0.CFrame += V(0, swell, 0)
				beam.Attachment1.CFrame += V(0, swell, 0)
			end
			s.mist.Rate = if s.n == 3 and not gone then (if kit.low() then 8 else 22) else 0
			if gone and s.high < 0.06 then
				s.h:Destroy()
				if waters[d.player] == s then
					waters[d.player] = nil
				end
				return true
			end
			return nil
		end, "water")
	end
	s.n, s.untilT = n, os.clock() + left
end
function ON.water(d: any, L: any)
	water(d, L, math.clamp(d.n or 1, 1, 2), 8)
	local r = mine(d) and rootOf(d.player)
	if r then
		kit.sound(nil, "water.splash", r.CFrame.Position, 0.18, 1.3)
	end
end
function ON.tide(d: any, L: any)
	water(d, L, 3, d.left or 5)
	local r = rootOf(d.player)
	if r then
		wave(floorOf(r), 1, 9, L, 2.2, 0.5)
		kit.sound(nil, "water.splash", r.CFrame.Position, if mine(d) then 0.7 else 0.35, 0.9)
	end
end
function ON.wave(d: any, L: any)
	local at = v3(d.at)
	local root = rootOf(d.player)
	local from = if root then root.CFrame.Position else at + V(0, 0, 8)
	local pts = { at }
	if d.to then
		pts[2] = v3(d.to)
	else
		local way = V(at.X - from.X, 0, at.Z - from.Z)
		pts[2] = at + (if way.Magnitude > 0.1 then way.Unit else V(0, 0, -1)) * 7
	end
	-- (it comes up a little before the first, so a far shot doesn't drag a wave down the whole street)
	local way = V(at.X - from.X, 0, at.Z - from.Z)
	local first = at - (if way.Magnitude > 0.1 then way.Unit else V(0, 0, -1)) * math.min(9, way.Magnitude)
	local h = kit.hold(at, "Crest")
	local crest = kit.curtain(h, V(-3.4, 0, 0), V(3.4, 0, 0), { color = L.color, bright = 1.8 })
	local foam = kit.beam(h, V(-3.4, 2.5, -0.5), V(3.4, 2.5, -0.5), { color = L.glow, w = 0.7, bright = 2.4, alpha = 0.15 })
	kit.run(function(age)
		local k = math.clamp(age / 0.42, 0, 1)
		local a0, a1, q = first, pts[1], k / 0.45
		if k > 0.45 then
			a0, a1, q = pts[1], pts[2], (k - 0.45) / 0.55
		end
		local p, dir = a0:Lerp(a1, math.clamp(q, 0, 1)), V(a1.X - a0.X, 0, a1.Z - a0.Z)
		local foot = V(p.X, p.Y - 2.9, p.Z)
		if dir.Magnitude > 0.05 then
			h.CFrame = CFrame.lookAt(foot, foot + dir)
		end
		local tall = 2.7 * math.sin(math.clamp(k * 1.15 + 0.12, 0, 1) * math.pi) + 0.2
		crest.set(tall, 0.15 + 0.5 * k)
		foam.Attachment0.CFrame, foam.Attachment1.CFrame = F(-3.4, tall, -0.5), F(3.4, tall, -0.5)
		foam.Transparency = NumberSequence.new(0.1 + 0.9 * k ^ 3)
		if k >= 1 then
			h:Destroy()
			return true
		end
		return nil
	end, "crest")
	if mine(d) then
		kit.sound(nil, "water.splash", at, 0.3, 1.4)
	end
end

Gifts.HOW = {}
for name in ON do
	table.insert(Gifts.HOW, name)
end
table.sort(Gifts.HOW)

-- (how much is up at once; tests, and the eye on the budget)
Gifts.out = function(): number
	return count(bells) + count(drops) + count(waters) + seeds
end

function Gifts.play(d: any, sound: any, fxRoot: any)
	local f = type(d) == "table" and ON[d.how]
	if not f then
		return
	end
	local root = rootOf(d.player)
	local at = if d.at then v3(d.at) elseif root then root.CFrame.Position else nil
	local cam = workspace.CurrentCamera
	if not at or (cam and (cam.CFrame.Position - at).Magnitude > Gifts.FAR) then
		return
	end
	sing = sound
	start(fxRoot)
	if not mine(d) and (d.how == "toll" or d.how == "water") and (kit.low() or Gifts.out() >= Gifts.OTHERS) then
		return
	end
	untilT = os.clock() + 12
	local ok, err = pcall(f, d, lords.byId[d.lord] or lords.LIST[1])
	if not ok then
		warn("[GiftsFx] " .. d.how .. ": " .. tostring(err))
	end
end

return Gifts
