--[[
	THE RIDE, as it looks and sounds (server/HunterLive/DungeonRide says when; its deck is DungeonBuilder's).

	The deck you stand on is still. This is the way it goes along: the frames that come out of the dark ahead and
	pass over you, what stands beside the track, the track itself, and the wind. It gathers speed when the ride
	begins, runs, and brakes when it's over; then it stands where it stopped until you have gone.

		Ride.play(d, H)     one cue: d.what = "ride" | "log" | "fork" | "took" | "over", d.at (the deck's middle, on
		                    its floor), d.size, d.wide, d.kind;  H = { root = where to put things }

	Nothing here can be touched and nothing here decides anything. It runs on client/DungeonShow's clock, so
	leaving the Gate ends it with the rest.
]]
local CombatFx: any = require(script.Parent:WaitForChild("CombatFx") :: ModuleScript)
local Show: any = require(script.Parent:WaitForChild("DungeonShow") :: ModuleScript)
local T: any = Show.tools

local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local BLACK, WHITE = rgb(8, 8, 12), rgb(255, 255, 255)
local GOLD, CALM, RED = rgb(255, 196, 78), rgb(110, 232, 150), rgb(255, 74, 58)

local Ride = {}
Ride.SPEED = 74
Ride.AFTER = 40 -- (how long it stands there once it has stopped)

-- art: each way it goes along. frame: { color, material, role, thick }; lamp; wall; floor of the way; tie: what
-- lies across it; side: what stands beside it { role, size, color, material, y }; air: what comes past in the wind
Ride.LOOK = {
	cart = { frame = { rgb(104, 76, 50), M.Wood, "timber_beam", 2.6 }, lamp = rgb(255, 188, 104), wall = rgb(58, 52, 54), tie = { rgb(96, 70, 48), M.Wood }, rail = rgb(142, 140, 146), side = { { "rock_mass", V3(12, 15, 11), rgb(92, 86, 92), M.Slate }, { "crystal_shard", V3(4, 12, 4), rgb(106, 196, 255), M.Glass } }, sound = "amb.gears", pitch = 1.5 },
	train = { frame = { rgb(118, 126, 138), M.Metal, "bar_rail", 2 }, lamp = rgb(222, 238, 255), wall = rgb(40, 44, 52), tie = { rgb(78, 78, 84), M.Concrete }, rail = rgb(176, 180, 188), side = { { "pier_stone", V3(5, 30, 5), rgb(106, 112, 122), M.Concrete }, { "sign_box", V3(1.4, 6, 14), rgb(64, 150, 214), M.SmoothPlastic } }, sound = "amb.machine", pitch = 1.4 },
	barge = { frame = { rgb(94, 104, 98), M.Slate, "arch_stone", 3 }, lamp = rgb(150, 236, 190), wall = rgb(34, 48, 50), water = { rgb(42, 104, 112), rgb(202, 234, 226) }, side = { { "column_round", V3(5, 26, 5), rgb(112, 122, 112), M.Slate }, { "column_broken", V3(5, 15, 5), rgb(100, 112, 104), M.Slate } }, sound = "water.flow", pitch = 1.1 },
	sled = { frame = { rgb(166, 206, 230), M.Ice, "vault_rib", 3 }, lamp = rgb(206, 236, 255), wall = rgb(108, 138, 164), snow = rgb(236, 244, 250), side = { { "pine_tier", V3(11, 17, 11), rgb(196, 218, 226), M.Snow }, { "ice_mass", V3(10, 13, 9), rgb(168, 210, 234), M.Ice } }, sound = "amb.wind.cold", pitch = 1.3 },
	wagon = { frame = { rgb(100, 74, 50), M.Wood, "timber_beam", 2.4 }, lamp = rgb(255, 208, 128), wall = rgb(48, 48, 44), road = rgb(104, 92, 72), side = { { "tree_dead", V3(9, 24, 9), rgb(84, 70, 56), M.Wood }, { "lamp_post", V3(2, 15, 2), rgb(70, 66, 66), M.Metal } }, sound = "amb.wind", pitch = 1.2 },
	slag = { frame = { rgb(78, 70, 74), M.Basalt, "basalt_column", 3.4 }, lamp = rgb(255, 146, 62), wall = rgb(52, 38, 38), water = { rgb(214, 84, 30), rgb(66, 40, 36) }, side = { { "basalt_column", V3(9, 22, 9), rgb(74, 62, 64), M.Basalt }, { "ember", V3(4, 6, 4), rgb(255, 150, 62), M.Neon } }, sound = "amb.lava", pitch = 1 },
	raft = { frame = { rgb(150, 156, 184), M.Marble, "ring_seal", 2.6 }, lamp = rgb(178, 212, 255), wall = rgb(44, 48, 78), cloud = rgb(190, 202, 230), side = { { "rock_mass", V3(12, 10, 12), rgb(128, 126, 148), M.Slate }, { "obelisk", V3(5, 22, 5), rgb(148, 150, 178), M.Marble } }, sound = "wind.big", pitch = 0.9 },
	belt = { frame = { rgb(220, 92, 72), M.SmoothPlastic, false, 2.6 }, lamp = rgb(255, 226, 140), wall = rgb(66, 62, 84), tie = { rgb(116, 120, 132), M.Metal }, rail = rgb(214, 176, 74), side = { { "toy_block", V3(9, 9, 9), rgb(92, 158, 214), M.SmoothPlastic }, { "gear", V3(3, 15, 15), rgb(214, 176, 84), M.Metal } }, sound = "amb.gears", pitch = 1.9 },
}

local CUE: { [string]: (any, any) -> () } = {}
local function keyOf(d: any): string
	return "ride" .. tostring(d.id or 0) .. ":" .. tostring(d.room or 0)
end

-- ── the way it goes along ──
function CUE.ride(d: any, H: any)
	local key = keyOf(d)
	local g = T.going[key]
	if g then
		g.heard = g.t
		if d.go and not g.go then
			g.go = true
			g.start = g.t
		end
		return
	end
	local L = Ride.LOOK[d.kind] or Ride.LOOK.cart
	local at = T.v3(d.at)
	local W, high, D, wide = d.size[1], d.size[2], d.size[3], d.wide
	local f = T.folder(H, "ride")
	local gap = (wide - W) / 2
	local mid = W / 2 + gap / 2
	local LOW = -11.5
	local moving: { any } = {}
	-- (p goes along the way; every: how far on it starts again, when it has come past the near end)
	local function go(p: BasePart, off: CFrame, z: number, long: number, spin: number?): any
		local m = { p = p, off = off, z = z, long = long, spin = spin, clear = p.Transparency }
		table.insert(moving, m)
		return m
	end
	-- the walls of it: plain and dark, so nothing on them stands still beside what goes by
	local sheets = {}
	for side = -1, 1, 2 do
		local s = T.part(f, "RideSheet", V3(0.6, high + 13, D - 0.6), CFrame.new(at + V3(side * (wide / 2 - 0.5), (high - 13) / 2, 0)), L.wall, M.SmoothPlastic)
		table.insert(sheets, { p = s, side = side })
		-- (the dark it comes out of, and goes into)
		for e = -1, 1, 2 do
			T.part(f, "RideDark", V3(gap - 1, high + 12, 4), CFrame.new(at + V3(side * (mid + 0.6), (high - 13) / 2, e * (D / 2 - 2.2))), BLACK, M.SmoothPlastic)
		end
	end
	-- (and over the way on, where the tunnel is always still to come)
	T.part(f, "RideDark", V3(W + 3, high - 21, 1), CFrame.new(at + V3(0, 21 + (high - 21) / 2, -D / 2 + 1)), BLACK, M.SmoothPlastic)
	T.part(f, "RideDark", V3(W + 3, high - 21, 1), CFrame.new(at + V3(0, 21 + (high - 21) / 2, D / 2 - 1)), BLACK, M.SmoothPlastic)
	-- what is under it
	local beats = math.max(8, math.floor(D / 11))
	local pitch = D / beats
	for side = -1, 1, 2 do
		if L.water then
			local s = T.part(f, "RideWater", V3(gap, 0.6, D - 1), CFrame.new(at + V3(side * mid, LOW + 4, 0)), L.water[1], M.SmoothPlastic, 0.12)
			s.Reflectance = 0.06
			for i = 1, beats do
				local p = T.part(f, "RideFoam", V3(gap * (0.25 + i * 0.37 % 0.5), 0.2, 1 + i % 3), CFrame.new(at), L.water[2], M.SmoothPlastic, 0.25)
				go(p, CFrame.new(side * mid + (i * 0.61 % 1 - 0.5) * gap * 0.5, LOW + 4.4, 0), i * pitch, D)
			end
		elseif L.snow or L.road then
			for i = 1, beats do
				local p = T.part(f, "RideGround", V3(gap * (0.4 + i * 0.37 % 0.5), 0.5, 2 + i % 3 * 1.4), CFrame.new(at), L.snow or L.road, if L.snow then M.Snow else M.Cobblestone)
				go(p, CFrame.new(side * mid + (i * 0.61 % 1 - 0.5) * gap * 0.4, LOW - 0.6, 0) * CFrame.Angles(0, i * 0.2 % 0.5, 0), i * pitch, D)
			end
		elseif L.cloud then
			for i = 1, math.ceil(beats * 0.7) do
				local s = 9 + i % 3 * 4
				local p = T.part(f, "RideCloud", V3(s * 1.7, s * 0.55, s * 1.9), CFrame.new(at), L.cloud, M.SmoothPlastic, 0.35, Enum.PartType.Ball)
				go(p, CFrame.new(side * mid + (i * 0.61 % 1 - 0.5) * gap * 0.5, LOW - 1, 0), i * pitch / 0.7, D)
			end
		else
			for i = 1, beats do
				local p = T.part(f, "RideTie", V3(gap * 0.74, 0.8, 2.4), CFrame.new(at), L.tie[1], L.tie[2])
				go(p, CFrame.new(side * mid, LOW - 0.4, 0), i * pitch, D)
			end
			for k = -1, 1, 2 do
				T.part(f, "RideTrack", V3(0.8, 0.9, D - 2), CFrame.new(at + V3(side * mid + k * gap * 0.22, LOW + 0.4, 0)), L.rail, M.Metal)
			end
		end
	end
	-- the frames over it, a lamp in the middle of each
	local many = math.max(4, math.floor(D / 30))
	local top = math.min(high - 3, 31)
	local thick = L.frame[4]
	local lamps = {}
	for i = 1, many do
		local z = i * D / many
		for side = -1, 1, 2 do
			local p = T.part(f, "RideFrame", V3(thick, top + 13, thick), CFrame.new(at), L.frame[1], L.frame[2])
			go(p, CFrame.new(side * (wide / 2 - 3), (top - 13) / 2, 0), z, D)
			local l = T.part(f, "RideLamp", V3(0.8, 3.4, 1.6), CFrame.new(at), L.lamp, M.Neon)
			go(l, CFrame.new(side * (wide / 2 - 3 - thick / 2 - 0.4), 8, 0), z, D)
			table.insert(lamps, l)
			if i % 2 == 0 then
				T.light(l, L.lamp, 38, 1.6)
			end
		end
		local bar = T.part(f, "RideFrame", V3(wide - 5, thick, thick + 0.4), CFrame.new(at), L.frame[1], L.frame[2])
		go(bar, CFrame.new(0, top, 0), z, D)
		local l = T.part(f, "RideLamp", V3(7, 0.7, 1.2), CFrame.new(at), L.lamp, M.Neon)
		go(l, CFrame.new(0, top - thick / 2 - 0.35, 0), z, D)
		table.insert(lamps, l)
	end
	-- what stands beside it
	local n = math.max(3, math.floor(D / 34))
	local sides = {}
	for i = 1, n * 2 do
		local side = if i % 2 == 0 then 1 else -1
		local what = L.side[(math.floor((i - 1) / 2)) % #L.side + 1]
		local size = what[2] * (0.85 + i * 0.37 % 0.4)
		local p = T.part(f, "RideSide", size, CFrame.new(at), what[3], what[4])
		T.dress(p, what[1])
		go(p, CFrame.new(side * (mid + 3), LOW - 1 + size.Y / 2, 0) * CFrame.Angles(0, i * 1.9, 0), (i + 0.5) * D / (n * 2), D)
		table.insert(sides, { p = p, side = side })
		-- (and what the walls are made of, higher up)
		local k = V3(5, 7 + i % 3 * 3, 12 + i % 4 * 5)
		local q = T.part(f, "RideWall", k, CFrame.new(at), L.wall:Lerp(L.frame[1], 0.35), L.frame[2])
		T.dress(q, if L.frame[2] == M.Metal or L.frame[2] == M.SmoothPlastic then "relief_panel" else "rock_mass")
		go(q, CFrame.new(side * (wide / 2 - 2), 12 + i * 7 % 14, 0), i * D / (n * 2), D)
	end
	-- the wind: thin bright lines, low along both edges
	local wind = {}
	for i = 1, 10 do
		local p = T.part(f, "RideWind", V3(0.12, 0.12, 9 + i % 3 * 5), CFrame.new(at), WHITE, M.Neon, 1)
		local m = go(p, CFrame.new((if i % 2 == 0 then 1 else -1) * (W / 2 + 1.5 + i % 4), 1 + i * 1.7 % 13, 0), i * D / 10, D)
		m.fast = 1.7
		table.insert(wind, p)
	end
	local hum = nil
	local speed, moved, sparks, stopped = 0, 0, 0, nil
	local cam = T.cameraAt
	T.run(key, f, function(t: number, dt: number): boolean?
		local me = T.going[key]
		if me.ending and not me.ends then
			me.ends = t
		elseif not me.ends and t - (me.heard or 0) > Show.QUIET + 6 then
			return true
		end
		if stopped then
			return t - stopped > Ride.AFTER
		end
		if me.go and not hum then
			hum = { T.loop(L.sound, at + V3(0, 2, 0), 1.3, L.pitch), T.loop("wind.big", at + V3(0, 12, 0), 0.7, 1.2) }
		end
		local want = if me.ends then math.max(0, Ride.SPEED * (1 - (t - me.ends) / 1.6)) elseif me.go then Ride.SPEED * (if d.since and d.since > 3 then 1 else math.min(1, (t - (me.start or 0)) / 1.8)) else 0
		if me.jolt and t < me.jolt then
			want = 118
		end
		speed += (want - speed) * math.min(1, dt * 5)
		if me.ends and t - me.ends > 1.7 then
			speed, stopped = 0, t
			T.sound("gate.whomp", at, 1, 0.6)
			T.shake(at, 0.9, 200)
			for _, h in hum or {} do
				T.hush(h, 0.4)
			end
			hum = nil
		end
		moved += speed * dt
		-- (what hangs and rattles: a small shiver in all that goes by, none in the ground under your feet)
		for _, m in moving do
			local z = (m.z + moved * (m.fast or 1)) % m.long
			m.p.CFrame = CFrame.new(at.X, at.Y, at.Z - m.long / 2 + z) * m.off
		end
		local c = cam()
		for _, s in sheets do
			s.p.Transparency = if (c.X - at.X) * s.side > wide / 2 - 2 then 1 else 0
		end
		local blow = 1 - math.clamp(speed / Ride.SPEED - 0.35, 0, 0.6)
		for _, p in wind do
			p.Transparency = blow
		end
		if me.side ~= me.sideShown then
			-- (the track it took: gold in all its lamps, and heaps of it beside the way; or a clear, quiet stretch)
			me.sideShown = me.side
			local hue = if me.side < 0 then GOLD else CALM
			for _, l in lamps do
				l.Color = hue
				local pl = l:FindFirstChildOfClass("PointLight")
				if pl then
					pl.Color = hue
				end
			end
			if me.side < 0 then
				for i, s in sides do
					local p = T.part(f, "RideGold", V3(12, 17, 13), CFrame.new(at), GOLD, M.Foil)
					T.dress(p, "hoard_pile")
					go(p, CFrame.new(s.side * (W / 2 + 9), LOW + 8, 0) * CFrame.Angles(0, i, 0), i * D / #sides, D)
				end
			end
		end
		if speed > 20 then
			sparks -= dt
			if sparks <= 0 then
				sparks = if me.ends then 0.09 else 0.55
				local s = if math.random() < 0.5 then -1 else 1
				pcall(CombatFx.sparks, at + V3(s * (W / 2 + 0.6), -1.4, (math.random() - 0.5) * D * 0.8), L.lamp, if me.ends then 14 else 5)
			end
		end
		return
	end, function()
		for _, h in hum or {} do
			T.hush(h, 0.4)
		end
	end)
	T.going[key].go = d.go == true
	T.going[key].start = 0
end

-- it pulls away: a bell, a lurch
function CUE.go(d: any, H: any)
	d.go = true
	CUE.ride(d, H)
	local at = T.v3(d.at)
	T.sound("bell.ring", at + V3(0, 6, 0), 1, 0.9)
	T.sound("chain.rattle", at, 1.1, 0.6)
	T.sound("gate.whomp", at, 1, 0.7)
	T.shake(at, 1, 220)
	for side = -1, 1, 2 do
		pcall(CombatFx.dust, at + V3(side * d.size[1] * 0.45, 0, d.size[3] * 0.4), 4, 12)
	end
end

-- something lies across the way, and comes down the deck at you
function CUE.log(d: any, H: any)
	local L = Ride.LOOK[d.kind] or Ride.LOOK.cart
	local at = T.v3(d.at)
	local W, D = d.size[1], d.size[3]
	local f = T.folder(H, "log")
	local far = at.Z - D / 2 + 4
	local body = T.part(f, "RideLog", V3(W - 3.4, 2.7, 2.7), CFrame.new(at.X, at.Y + 12, far), L.frame[1]:Lerp(WHITE, 0.12), L.frame[2], 0, Enum.PartType.Cylinder)
	local bands = {}
	for k = -2, 2 do
		table.insert(bands, { p = T.part(f, "RideLogBand", V3(1.3, 3, 3), CFrame.new(at), RED, M.Neon, 0.05, Enum.PartType.Cylinder), x = k * (W - 8) / 4 })
	end
	-- (where it is about to be, on the floor ahead of it)
	local line = T.part(f, "RideLogLine", V3(W - 3, 0.16, 5), CFrame.new(at.X, at.Y + 0.16, far), RED, M.Neon, 0.35)
	local wait, secs, spin, thud, dust = d.wait or 1, d.secs or 2.3, 0, false, 0
	T.sound("bell.hit", V3(at.X, at.Y + 6, far), 1, 1.3)
	T.run("log" .. keyOf(d), f, function(t: number, dt: number): boolean?
		local k = (t - wait) / secs
		if k >= 1.02 then
			T.sound("wood.smack", at + V3(0, 0, D / 2), 1, 0.7)
			pcall(CombatFx.debris, at + V3(0, 2, D / 2 - 2), 10, L.frame[1], 8, 1.1)
			return true
		end
		local z, y = far, 1.35
		if t < wait then
			local fall = math.clamp(t / (wait * 0.5), 0, 1)
			y = 1.35 + 11 * (1 - fall * fall)
			line.Transparency = 0.25 + 0.3 * math.abs(math.sin(t * 12))
			if fall >= 1 and not thud then
				thud = true
				T.sound("boss.crash", V3(at.X, at.Y, far), 0.8, 1.2)
				T.shake(V3(at.X, at.Y, far), 0.5, 160)
				pcall(CombatFx.dust, V3(at.X, at.Y, far), 5, 18)
			end
		else
			z = at.Z - D / 2 + math.max(4 / D, k) * D
			spin += dt * 16
			dust -= dt
			if dust <= 0 then
				dust = 0.14
				pcall(CombatFx.dust, V3(at.X + (math.random() - 0.5) * W * 0.8, at.Y, z - 2), 1.1, 2) -- (small: lit by a blow beside it, more was a white cloud over the fight)
			end
			line.Transparency = 0.3
		end
		local cf = CFrame.new(at.X, at.Y + y, z) * CFrame.Angles(spin, 0, 0)
		body.CFrame = cf
		for _, b in bands do
			b.p.CFrame = cf * CFrame.new(b.x, 0, 0)
		end
		line.CFrame = CFrame.new(at.X, at.Y + 0.16, math.min(z + 5, at.Z + D / 2 - 2))
		return
	end)
end

-- the way forks: a sign over each half, and each half's floor lit in its colour
function CUE.fork(d: any, H: any)
	local at = T.v3(d.at)
	local W, D = d.size[1], d.size[3]
	local f = T.folder(H, "fork")
	T.sound("bell.ring", at + V3(0, 8, 0), 1, 1.25)
	T.sound("chain.rattle", at + V3(0, 10, -D / 2), 1, 0.9)
	local boards = {}
	for side = -1, 1, 2 do
		local hue = if side < 0 then GOLD else CALM
		local x, w = side * W / 4, W / 2 - 3
		-- (its edge, bright; the floor inside it only a breath of the colour)
		T.part(f, "ForkFloor", V3(w, 0.1, D - 14), CFrame.new(at + V3(x, 0.17, 0)), hue, M.SmoothPlastic, 0.78)
		for e = -1, 1, 2 do
			T.part(f, "ForkEdge", V3(0.7, 0.2, D - 14), CFrame.new(at + V3(x + e * (w / 2 - 0.3), 0.2, 0)), hue, M.Neon, 0.1)
			T.part(f, "ForkEdge", V3(w, 0.2, 0.7), CFrame.new(at + V3(x, 0.2, e * (D / 2 - 7))), hue, M.Neon, 0.1)
		end
		-- (what waits down that track, as a thing you can see: a heap of gold, or an arrow that says "on")
		local face = CFrame.new(at + V3(x, 16, -D * 0.2)) -- (over the front half of it: near enough to read from the back)
		local board = T.part(f, "ForkBoard", V3(w - 2, 7.6, 0.8), face, rgb(30, 28, 34), M.WoodPlanks)
		T.part(f, "ForkBoardRim", V3(w - 1, 0.6, 1), face * CFrame.new(0, 4, 0), hue, M.Neon)
		T.part(f, "ForkBoardRim", V3(w - 1, 0.6, 1), face * CFrame.new(0, -4, 0), hue, M.Neon)
		for e = -1, 1, 2 do
			T.part(f, "ForkChain", V3(0.5, 14, 0.5), face * CFrame.new(e * (w / 2 - 3), 10, 0), rgb(120, 116, 112), M.Metal)
		end
		T.light(board, hue, 40, 1.8)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 24
		gui.LightInfluence = 0
		gui.Parent = board
		for i, line in if side < 0 then { "2 CHESTS", "and a fight" } else { "SHORT WAY", "no fight" } do
			local text = Instance.new("TextLabel")
			text.BackgroundTransparency = 1
			text.Size = UDim2.fromScale(0.94, if i == 1 then 0.56 else 0.3)
			text.Position = UDim2.fromScale(0.03, if i == 1 then 0.06 else 0.62)
			text.Text = line
			text.TextScaled = true
			text.Font = Enum.Font.Oswald
			text.TextColor3 = if i == 1 then hue else WHITE
			text.Parent = gui
		end
		table.insert(boards, { side = side, face = face, parts = f })
		if side < 0 then
			for k = -1, 1, 2 do
				local p = T.part(f, "ForkGold", V3(4.6, 3.4, 4.6), CFrame.new(at + V3(x + k * 5, 1.7, -D / 2 + 9)), GOLD, M.Foil)
				T.dress(p, "hoard_pile")
			end
		else
			for k = 0, 2 do
				for e = -1, 1, 2 do
					T.part(f, "ForkArrow", V3(5.4, 0.24, 1.4), CFrame.new(at + V3(x + e * 1.8, 0.26, -D / 2 + 16 + k * 6)) * CFrame.Angles(0, e * 0.8, 0), hue, M.Neon)
				end
			end
		end
	end
	local secs = d.secs or 7
	T.run("fork" .. keyOf(d), f, function(t: number): boolean?
		local me = T.going["fork" .. keyOf(d)]
		return me.ending or t > secs + 1.5
	end)
end
function CUE.took(d: any)
	local at = T.v3(d.at)
	local g, fork = T.going[keyOf(d)], T.going["fork" .. keyOf(d)]
	if fork then
		fork.ending = true
	end
	if g then
		g.side, g.jolt = d.side, g.t + 0.6
	end
	T.sound("metal.clang", at + V3(0, 0, -d.size[3] / 2), 1.2, 0.6)
	T.sound("gate.whomp", at, 1.1, 0.8)
	T.sound(if d.side < 0 then "city.crystal" else "wind.burst", at, 1, if d.side < 0 then 0.8 else 1)
	for k = 1, 5 do
		pcall(CombatFx.sparks, at + V3(d.side * d.size[1] * 0.48, 0, (k / 5 - 0.5) * d.size[3] * 0.8), if d.side < 0 then GOLD else CALM, 14)
	end
	T.shake(at, 1.2, 240)
end
-- the brakes
function CUE.over(d: any)
	local at = T.v3(d.at)
	local g = T.going[keyOf(d)]
	if g then
		g.ending = true
	end
	T.sound("city.brake", at + V3(0, 1, 0), 1.1, 0.7)
	T.sound("earth.scrape", at, 1, 1.2)
	T.shake(at, 1.1, 240)
end

function Ride.play(d: any, H: any)
	local f = type(d) == "table" and d.at and d.size and CUE[d.what]
	if f then
		local ok, err = pcall(f, d, H or {})
		if not ok then
			warn("[DungeonRide] " .. tostring(err))
		end
	end
end
Ride.CUE = CUE
return Ride
