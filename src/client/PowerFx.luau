--[[
	WHAT A GATE'S POWERS LOOK LIKE (BitLeveling, client; Hunter/GatePowers). The server says
	{ fx = "power", how, player, at | from, to, radius?, wait?, fall?, left? }; each `how` is one of ON below.

		PowerFx.play(d)          one of them
		PowerFx.step()           what stays with a Hunter: the sparks that circle (their character's Pow_orbs)
		PowerFx.HOW              every name there is (tests/gate_powers_check reads it)

	Built from client/FxPieces alone, so quality, the part budget and other people's share are the same.
	Each is told from the others by its shape: lightning comes down, stars fall, ice stands, a cut is a
	line, a shadow stays where you were.
]]
local Players = game:GetService("Players")

local PowerFx = {}
local V = Vector3.new
local UP = V(0, 1, 0)
local X: any, Fx: any = nil, nil
local function load(): boolean
	if not X then
		X = require(script.Parent:WaitForChild("FxPieces"))
		Fx = require(script.Parent:WaitForChild("CombatFx"))
	end
	return X ~= nil and Fx ~= nil
end
local EL = {
	bolt = "lightning", freeze = "frost", shards = "frost", star = "fire", quake = "earth", mote = "holy", pyre = "fire",
	cut = "void", trail = "fire", ice = "frost", mirror = "void", thorn = "earth", notyet = "holy", wide = "earth",
}
local KIND = { storm = "lightning", fire = "fire", frost = "frost", shade = "void", light = "holy", stone = "earth", deal = "blood" }

local function v3(t: any): Vector3
	return if type(t) == "table" then V(t.x or t[1] or 0, t.y or t[2] or 0, t.z or t[3] or 0) else V(0, 0, 0)
end
local function owner(d: any): (any, any)
	local p = Players:GetPlayerByUserId(tonumber(d.player) or 0)
	local ch = p and p.Character
	return ch, ch and ch:FindFirstChild("HumanoidRootPart")
end
local function flat(a: Vector3): Vector3
	local f = V(a.X, 0, a.Z)
	return if f.Magnitude > 0.01 then f.Unit else V(0, 0, -1)
end
local function ring(i: number, n: number, turn: number?): Vector3
	local a = i / n * math.pi * 2 + (turn or 0)
	return V(math.cos(a), 0, math.sin(a))
end

local ON: { [string]: (any, any, Vector3) -> () } = {}
PowerFx.ON = ON

-- you took it: its kind's colour closes round you and goes up
ON.take = function(_d, P, at)
	local g = V(at.X, P.floor, at.Z)
	X.seal(P, g, 5, 1)
	X.ring(P, g, 7, { t0 = 0.1 })
	for i = 1, 8 do
		local r = ring(i, 8)
		X.line(P, g + r * 4, g + r * 1.3 + UP * 8.5, 0.95, 0.04, 0.6, { t0 = 0.06 + i * 0.025, grow = true, bend = ring(i + 2, 8) * 2.2, color = P.hue, color1 = P.hot, bright = 4 })
	end
	X.sparks(P, g + UP, 3, { n = 10, t0 = 0.3 })
	Fx.light(at, P.hue, 5, 8, 18, 0.5)
end
ON.bolt = function(d, P, at)
	local wait = tonumber(d.wait) or 0
	local top = at + V(math.random(-5, 5), 44, math.random(-5, 5))
	X.bolt(P, top, at, { w = 0.95, life = 0.2, t0 = wait })
	X.bolt(P, top + V(4, 0, 3), at, { w = 0.45, life = 0.3, t0 = wait + 0.03, color = P.hot })
	X.later(wait, function()
		X.core(P, at, 2.4, { rays = 0.9 })
		X.ring(P, at, 5.5, {})
		X.sparks(P, at, 4, { n = 16 })
		Fx.light(at, P.hue, 7, 10, 26, 0.3)
		Fx.hitSound(at, { element = "lightning", weight = 1.2 })
	end)
end
ON.freeze = function(d, P, at)
	local r = tonumber(d.radius) or 3
	X.spikes(P, at, r * 1.15, "ice", { life = 1.1 })
	X.core(P, at, 1.6, { rays = 0.4 })
	X.ring(P, at, r * 1.7, { t0 = 0.03 })
	Fx.hitSound(at, { element = "frost", weight = 1 })
end
-- the last blow goes on past the one it hit
ON.wide = function(d, P, at)
	local r = tonumber(d.radius) or 14
	local side = V(-P.dir.Z, 0, P.dir.X)
	-- (one broad bow of a blow, opening past the foe it hit: two halves, thick where they meet)
	for i = 0, if P.low then 0 else 1 do
		local mid = at + P.dir * r * (0.42 + i * 0.22) + UP * (0.5 - i * 0.6)
		for _, k in { -1, 1 } do
			local tip = at - P.dir * r * (0.2 - i * 0.1) + side * k * r * (0.78 - i * 0.16) + UP * (0.5 - i * 0.6)
			local bow = P.dir * r * 0.24 + side * k * r * 0.16
			X.line(P, tip, mid, 0.02, 2.6 - i * 1.2, 0.36, { t0 = i * 0.06, grow = true, bend = bow, color = P.hue, color1 = P.hot, bright = 4 })
			X.line(P, tip, mid, 0.01, 0.95, 0.3, { t0 = i * 0.06, grow = true, bend = bow, color = P.hot, bright = 8 })
		end
	end
	X.ring(P, at, r * 0.8, { t0 = 0.04 })
	X.dust(P, at + P.dir * r * 0.3, r * 0.5, { n = 8 })
end
ON.shards = function(d, P, at)
	local r = tonumber(d.radius) or 17
	local n = if P.low then 8 else 14
	for i = 1, n do
		local w = ring(i, n, 0.2)
		X.missile(P, at + w * 1.6 + UP * 0.4, at + w * r + UP * (0.2 + (i % 3) * 0.7), 0.2, "shard", { size = 1.15 })
	end
	X.ring(P, at, r * 0.7, {})
	X.spikes(P, at, r * 0.62, "ice", { t0 = 0.12, life = 0.7 })
	Fx.light(at, P.hue, 5, 8, 22, 0.35)
	Fx.hitSound(at, { element = "frost", weight = 1.6 })
end
ON.star = function(d, P, at)
	local fall = tonumber(d.fall) or 0.42
	local g = V(at.X, P.floor, at.Z)
	local from = g + V(-15, 52, 9)
	X.missile(P, from, g + UP * 0.6, fall, "rock", { size = 2.4, w = 2.2 })
	for i = 1, 2 do
		X.tail(P, function(t)
			local u = math.clamp(t / fall, 0, 1)
			return from:Lerp(g, u * (0.72 + 0.28 * u)) + V(math.sin(t * 40 + i * 3) * 0.5, 0, math.cos(t * 40 + i * 3) * 0.5)
		end, fall, { w = 1.3, lag = 0.16, color = P.hot, color1 = P.hue })
	end
	-- (where it will land)
	X.ring(P, g, 6, { t0 = 0 })
	X.blow(P, g, 4, { t0 = fall, R = 7 })
end
ON.quake = function(d, P, at)
	local r = tonumber(d.radius) or 16
	local g = V(at.X, P.floor, at.Z)
	X.shockwall(P, g, r, {})
	X.ground(P, g, r * 0.5, { life = 0.9 })
	X.dust(P, g, r * 0.7, { n = 12 })
	X.mark(P, g, r * 0.4, 2)
	Fx.hitSound(g, { element = "earth", weight = 2 })
end
-- the light it leaves, and it finds you wherever you have run to
ON.mote = function(d, P, at)
	local _, root = owner(d)
	local fall = tonumber(d.fall) or 0.7
	local side = V(-P.dir.Z, 0, P.dir.X) * (if math.random() < 0.5 then -1 else 1)
	local last = root and root.Position or at + UP * 4
	X.tail(P, function(t)
		local u = math.clamp(t / fall, 0, 1)
		if root and root.Parent then
			last = root.Position
		end
		local k = u * u * (3 - 2 * u)
		return at:Lerp(last, k) + (UP * 3.4 + side * 3) * math.sin(k * math.pi)
	end, fall, { w = 1.7, lag = 0.22, color = P.hue, color1 = P.hue, bright = 5 })
	X.tail(P, function(t)
		local u = math.clamp(t / fall, 0, 1)
		local k = u * u * (3 - 2 * u)
		return at:Lerp(last, k) + (UP * 3.4 + side * 3) * math.sin(k * math.pi)
	end, fall, { w = 0.75, lag = 0.1, color = Color3.new(1, 1, 1), color1 = P.hot, bright = 9 })
	X.core(P, at, 1.3, { rays = 0.5 })
	X.later(fall, function()
		X.core(P, last, 1.6, { rays = 0.6 })
		X.ring(P, last, 4, { up = true })
		X.petals(P, last, 1.6, if P.low then 3 else 6, { rise = 4, life = 0.9 })
	end)
end
ON.pyre = function(d, P, at)
	local r = tonumber(d.radius) or 12
	X.blow(P, at, 4, { R = r * 0.62, ground = false })
	X.smoke(P, at, r * 0.5, 0.7)
	X.ring(P, at, r, { t0 = 0.04 })
end
ON.cut = function(d, P, _at)
	local a, b = v3(d.from), v3(d.to)
	X.smear(P, a, b, { w = 2.6, life = 0.24 })
	local way = b - a
	if way.Magnitude < 1 then
		return
	end
	for i = -1, 1 do
		X.cut(P, a:Lerp(b, 0.5) + UP * (0.7 + i * 0.5) + V(-way.Unit.Z, 0, way.Unit.X) * i * 0.7, way, way.Magnitude * (0.56 - math.abs(i) * 0.12), 1.35 - math.abs(i) * 0.5, 0.36, { t0 = (i + 1) * 0.03 })
	end
	-- (across it, where it went through them)
	local over = V(-way.Unit.Z, 0, way.Unit.X)
	for i = 1, 3 do
		X.cut(P, a:Lerp(b, 0.2 + i * 0.2) + UP * 0.6, over + UP * (if i % 2 == 0 then 0.7 else -0.7), 2.6, 0.5, 0.26, { t0 = 0.08 + i * 0.03 })
	end
	Fx.hitSound(a:Lerp(b, 0.5), { element = "void", weight = 1.2 })
end
-- the ground you dashed over, for as long as it bites
local function path(d: any): (Vector3, Vector3, number)
	local a, b = v3(d.from), v3(d.to)
	return a, b, math.clamp(math.floor((b - a).Magnitude / 3.4 + 0.5), 2, 8)
end
-- a tongue of flame: broad at its foot, bent, up to a point, a hot one inside it. Many short ones, each
-- leaning another way, are a fire
local function tongue(P: any, foot: Vector3, h: number, w: number, life: number, i: number)
	local lean, bow = ring(i * 5 + 1, 9) * h * 0.22, ring(i * 3 + 2, 5) * h * 0.24
	X.line(P, foot - UP * 0.1, foot + UP * h + lean, w * 1.5, 0.03, life, { grow = true, bend = bow, color = P.hue, color1 = P.hue, bright = 3 })
	if not P.low then
		X.line(P, foot - UP * 0.1, foot + UP * h * 0.58 + lean * 0.5, w * 0.75, 0.03, life * 0.8, { grow = true, bend = bow * 0.6, color = P.hot, color1 = P.accent, bright = 6 })
	end
end
ON.trail = function(d, P, _at)
	local a, b, n = path(d)
	local left = tonumber(d.left) or 3
	a, b = V(a.X, P.floor, a.Z), V(b.X, P.floor, b.Z)
	X.line(P, a + UP * 0.12, b + UP * 0.12, 1.5, 1, left, { grow = true, linger = true, color = P.hue, color1 = P.hue, bright = 3, tr = 0.1 })
	for i = 0, n do
		local at = a:Lerp(b, i / n)
		for k = 0, math.floor(left / 0.36) do
			X.later(i * 0.025 + k * 0.36, function()
				tongue(P, at + ring(i * 3 + k, 7) * 0.6, 2.4 + ((i * 5 + k * 3) % 4) * 0.7, 1, 0.46, i + k * 2)
			end)
		end
		if i % 3 == 0 then
			X.embers(P, at, 1.8, left * 0.8)
		end
	end
	Fx.light(a:Lerp(b, 0.5) + UP * 2, P.hue, 3, 14, 12, left)
end
ON.ice = function(d, P, _at)
	local a, b, n = path(d)
	local left = tonumber(d.left) or 3
	a, b = V(a.X, P.floor, a.Z), V(b.X, P.floor, b.Z)
	for i = 0, n do
		X.spikes(P, a:Lerp(b, i / n), 3.4, "ice", { t0 = i * 0.03, life = left, rings = { { 0.62, if P.low then 2 else 4, 0.95 } } })
	end
	X.line(P, a + UP * 0.1, b + UP * 0.1, 2.2, 1.6, left, { grow = true, linger = true, color = P.hue, color1 = P.hot, bright = 1.6, tr = 0.3 })
	Fx.light(a:Lerp(b, 0.5) + UP * 2, P.hue, 2, 12, 10, left)
end
-- your shadow, where you just were; then it swings
ON.mirror = function(d, P, at)
	local ch = owner(d)
	local wait, r = tonumber(d.wait) or 0.55, tonumber(d.radius) or 14
	local face = flat(v3(d.look))
	-- (you, as you stood there: every limb where it was round your middle, and the blade in its hand)
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if root then
		local stood = CFrame.lookAt(at, at + face)
		for _, name in { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
			local limb = ch:FindFirstChild(name)
			if limb and limb:IsA("BasePart") then
				local cf, size = stood * root.CFrame:Inverse() * limb.CFrame, limb.Size
				X.part(P, nil, { Name = "Shade", Size = size, CFrame = cf, Color = P.hue, Transparency = 0.15 }, wait + 0.22, function(p, k)
					local gone = math.clamp((k * (wait + 0.22) - wait) / 0.22, 0, 1)
					p.CFrame = cf + face * gone * 5
					p.Transparency = 0.15 + 0.85 * gone
				end)
			end
		end
	end
	X.ring(P, V(at.X, P.floor, at.Z), 4, {})
	X.gather(P, at, wait)
	local side = V(-face.Z, 0, face.X)
	X.later(wait, function()
		X.cut(P, at + UP * 0.4 + face * 3, side + UP * 0.35, r * 0.75, 2, 0.32)
		X.cut(P, at + UP * 0.4 + face * 3, side - UP * 0.35, r * 0.75, 2, 0.32, { t0 = 0.05 })
		X.ring(P, V(at.X, P.floor, at.Z), r * 0.8, {})
		X.core(P, at, 2, { rays = 0.8 })
		Fx.hitSound(at, { element = "void", weight = 1.8 })
	end)
end
-- spines, out of the blow you took and into whoever gave it
ON.thorn = function(d, P, at)
	local _, root = owner(d)
	local from = if root then root.Position else at - P.dir * 4
	local n = if P.low then 5 else 9
	for i = 1, n do
		local out = (ring(i, n) + UP * (0.25 + (i % 3) * 0.3)).Unit
		X.line(P, at + out * 0.3, at + out * (2.6 + (i % 2) * 1.3), 0.95, 0.02, 0.3, { t0 = 0.05, grow = true, color = P.hue, color1 = P.hot, bright = 4 })
	end
	X.line(P, from, at, 0.1, 0.9, 0.2, { grow = true, color = P.hue, color1 = P.hot, bright = 4 })
	X.core(P, at, 1.1, { rays = 0.4, t0 = 0.05 })
	X.sparks(P, at, 2.4, { n = 8 })
end
-- the blow that should have been the last
ON.notyet = function(d, P, at)
	local r = tonumber(d.radius) or 20
	X.blow(P, at, 5, { R = r * 0.55, ground = false })
	X.dome(P, at, 8, 1.3)
	X.shafts(P, at, 9, {})
	X.ring(P, at, r, { t0 = 0.06 })
	X.petals(P, at + UP * 2, 5, if P.low then 6 else 14, { rise = 5, life = 1.5 })
	Fx.light(at, P.hue, 8, 14, 40, 0.8)
end
-- what each of them sounds like (client/WorldSfx): { recording, loudness, pitch, seconds after, or the
-- word for the wait the server sent }. Those with a blow in them say that themselves (Fx.hitSound)
local SOUND: { [string]: { any } } = {
	take = { { "ab.buff", 0.5, 1.05 }, { "holy.chime", 0.35, 1.1, 0.14 } },
	bolt = { { "ab.proc.chain", 0.35, 1.1, "wait" } },
	freeze = { { "frost.cracks", 0.4, 1.1 } },
	wide = { { "ab.whoosh.big", 0.5, 0.95 }, { "ab.hit.heavy", 0.4, 0.95, 0.06 } },
	shards = { { "frost.shatter", 0.55, 1.05 } },
	star = { { "cine.meteor", 0.5, 1.15 }, { "ab.boom", 0.6, 1, "fall" }, { "ab.debris", 0.35, 1, "fall" } },
	quake = { { "ab.crack", 0.5, 0.9 }, { "ab.debris", 0.4, 0.95, 0.12 } },
	mote = { { "heal.sparkle", 0.35, 1.1 }, { "heal.aura", 0.4, 1.15, "fall" } },
	pyre = { { "fire.explode", 0.55, 1.05 }, { "fire.sizzle", 0.3, 1, 0.3 } },
	cut = { { "ab.dash", 0.4, 1.15 }, { "blade.hit", 0.45, 1.1, 0.08 } },
	trail = { { "fire.whoosh", 0.32, 1.1 } },
	ice = { { "frost.crackle", 0.4, 1.05 } },
	mirror = { { "void.reverse", 0.35, 1.25 }, { "heavy.whoosh", 0.45, 0.95, "wait" } },
	thorn = { { "plant.snap", 0.45, 1.05 }, { "thrust.hit", 0.35, 1.15, 0.05 } },
	notyet = { { "cine.whomp", 0.6, 0.9 }, { "holy.swell", 0.6, 1, 0.08 }, { "bell.chime", 0.4, 0.8, 0.2 } },
}
PowerFx.SOUND = SOUND
local heardAt: { [string]: number } = {}
PowerFx.GAP = 0.09 -- (a chain of the same one is heard as one roll, not as noise)
local function voice(d: any, how: string, at: Vector3, mine: boolean): number
	local W = require(script.Parent:WaitForChild("WorldSfx")) :: any
	local list = SOUND[how]
	local t = os.clock()
	if not W or not list or t - (heardAt[how] or -9) < PowerFx.GAP then
		return 0
	end
	heardAt[how] = t
	local made = 0
	for i, l in list do
		-- (somebody else's: what starts it and what lands, not the rest)
		if i > 1 and not mine and type(l[4]) ~= "string" then
			continue
		end
		local after = if type(l[4]) == "string" then tonumber(d[l[4]]) or 0 else l[4] or 0
		local ok, played = pcall(W.play, l[1], at, { volume = l[2] * (if mine then 1 else 0.6), pitch = l[3], delay = after })
		if ok and played ~= false then
			made += 1
		end
	end
	return made
end
PowerFx.voice = voice

PowerFx.HOW = {}
for how in ON do
	table.insert(PowerFx.HOW, how)
end

local function lookOf(d: any, how: string, at: Vector3): any
	local ch, root = owner(d)
	local mine = Players.LocalPlayer ~= nil and tonumber(d.player) == Players.LocalPlayer.UserId
	local el = EL[how] or KIND[d.kind or ""] or "physical"
	return X.look({ at = at, floor = tonumber(d.floor), element = el, tier = if how == "notyet" then 5 elseif how == "star" or how == "pyre" then 4 else 3, me = mine, model = ch, dir = root and root.CFrame.LookVector or nil })
end
function PowerFx.play(d: any)
	local how = tostring(d.how)
	local fn = ON[how]
	if not fn or not load() then
		return
	end
	local at = v3(d.at or d.from)
	voice(d, how, at, Players.LocalPlayer ~= nil and tonumber(d.player) == Players.LocalPlayer.UserId)
	local ok, err = pcall(function()
		fn(d, lookOf(d, how, at), at)
	end)
	if not ok then
		warn("[PowerFx] " .. how .. ": " .. tostring(err))
	end
end

-- ── the sparks that circle ──
local round: { [any]: { at: number, look: any, lookAt: number } } = setmetatable({}, { __mode = "k" }) :: any
local LAP = 0.5 -- (each piece of the way round is drawn this long, the next one takes over from it)
function PowerFx.step(now: number?)
	local t = now or os.clock()
	for _, player in Players:GetPlayers() do
		local ch = player.Character
		local n = ch and tonumber(ch:GetAttribute("Pow_orbs")) or 0
		if n <= 0 then
			continue
		end
		local st = round[ch]
		if st and t < st.at then
			continue
		end
		local root = ch:FindFirstChild("HumanoidRootPart")
		if not root or not load() then
			continue
		end
		st = st or { at = 0, look = nil, lookAt = 0 }
		round[ch] = st
		st.at = t + LAP - 0.03
		if not st.look or t > st.lookAt then
			st.look = lookOf({ player = player.UserId }, "bolt", root.Position)
			st.lookAt = t + 2
		end
		for i = 1, math.min(n, if st.look.low then 3 else 6) do
			local a0 = i / n * math.pi * 2
			X.tail(st.look, function(s)
				local a = a0 + (t + s) * 4.6
				local at = root.Position
				return at + V(math.cos(a) * 3.3, math.sin(a * 1.7 + i) * 0.7 + 0.4, math.sin(a) * 3.3)
			end, LAP, { w = 0.85, lag = 0.2, color = st.look.hot:Lerp(st.look.hue, 0.35), color1 = st.look.hue, bright = 5 })
		end
	end
end

return PowerFx
