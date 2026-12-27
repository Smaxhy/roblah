--[[
	THE OPENING FILM, AFTER THE FIGHT (BitLeveling, ORIGINAL; client/OpeningFilm plays it): the Tank on
	one knee in the rain, and what he says to the child; the same face twelve years on; the walk out
	through the people, and the jump. The SHORT film is this without its first shot.

		Morning.people(add, pref, lite)     the people behind the ropes
		Morning.add(Film, K)                its shots, into OpeningFilm.SHOTS
]]

local Morning = {}

local Acting = require(script.Parent:WaitForChild("FilmActing")) :: any
local Set = require(script.Parent:WaitForChild("OpeningSet")) :: any

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local rad, sin, clamp = math.rad, math.sin, math.clamp
local ease = Acting.ease
local D = Set.ROAD

local BLUE, PALE = rgb(110, 178, 255), rgb(196, 220, 255)
local WARM, SUN = rgb(255, 196, 128), rgb(255, 208, 150)

local function mix(a: number, b: number, k: number): number
	return a + (b - a) * k
end
local function ry(d: number): CFrame
	return A(0, rad(d), 0)
end
local function rx(d: number): CFrame
	return A(rad(d), 0, 0)
end

-- the place on the road under the first tower where he says it, and where you stand twelve years later
local HERE = V(-123, D, -2)
-- (the lens in front of a face there: so far away, so far aside and up, for a head this big. Both shots
-- end and begin on it, one on the child's face, one on yours: only the face has grown)
local function face(k: number, away: number?): (Vector3, Vector3)
	local m = (away or 1) * k
	return HERE + V(0, 4.52 * k, 0) + V(4.84 * m, 0.2 * m, -1.5 * m), HERE + V(0, 4.42 * k, 0)
end

-- ── the people behind the ropes ─────────────────────────────────────────────
-- x, z, how tall, whose clothes, what they do; on = it sits on the shoulders of the one before it
local CROWD = {
	{ x = -119.4, z = 8.4, base = "assoc_officer", act = "salute", uniform = true },
	{ x = -112.4, z = -8.6, base = "hanbok_day", act = "clap" },
	{ x = -109.2, z = 8.6, base = "office", act = "wave" },
	{ x = -105, z = -8.4, base = "streetwear", act = "lift" },
	{ x = -105.5, z = -8.4, tall = 0.6, base = "student", act = "rider", on = "lift" },
	{ x = -98.2, z = 8.5, base = "shopkeeper", act = "cheer" },
	{ x = -94.6, z = -8.7, base = "winter", act = "clap" },
	{ x = -101.6, z = 8.2, tall = 0.62, base = "runner", act = "hop" },
	{ x = -119.4, z = -8.4, base = "assoc_agent", act = "salute", uniform = true },
	{ x = -88, z = 8.8, base = "scholar", act = "wave" },
	{ x = -91.2, z = -8.2, tall = 0.7, base = "student", act = "wave" },
	{ x = -84.4, z = -8.6, base = "chef", act = "cheer" },
	{ x = -115.6, z = 9.4, base = "salaryman", act = "clap" },
	{ x = -81.4, z = 8.4, base = "runner", act = "cheer" },
	{ x = -77.4, z = -8.8, base = "streetwear", act = "clap" },
	{ x = -84.8, z = 9.6, base = "hanbok_day", act = "clap" },
	{ x = -73.6, z = 8.6, base = "office", act = "wave" },
	{ x = -70.6, z = -8.4, tall = 0.66, base = "winter", act = "hop" },
}
-- (the first of them stand behind you under the tower, where the shot of your face looks)
table.insert(CROWD, 3, { x = -131.6, z = -8.2, base = "hanbok_day", act = "wave", back = true })
table.insert(CROWD, 4, { x = -136.4, z = 7.6, base = "salaryman", act = "clap", back = true })
Morning.CROWD = CROWD

function Morning.people(add: any, pref: string?, lite: boolean?)
	local Actors = require(script.Parent:WaitForChild("Actors")) :: any
	local n = if pref == "full" then (if lite then 9 else #CROWD) else (if lite then 5 else 9)
	for i = 1, n do
		local q = CROWD[i]
		add("crowd" .. i, function(room)
			local shared = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim") :: any
			local Looks = require(shared.Hunter.Looks) :: any
			local look = Looks.forPerson("opening_crowd_" .. i, q.base, { civilian = not q.uniform, uniform = q.uniform == true })
			local a = Actors.person(room, { name = "Crowd" .. i, look = look, civilian = true, scale = q.tall })
			-- (the face it wears in its picture is made before it is seen)
			return a and a:mood(if q.act == "salute" then "resolute" else "joy")
		end, true)
	end
end

-- (each of them alive in its own way, on the shot's seconds; `at` is what they look at)
local function crowd(X: any, at: any, up: number?)
	for i, q in CROWD do
		local p = X.p["crowd" .. i]
		if not p then
			continue
		end
		local yaw = if q.z > 0 then (if q.back then -34 else 14) else (if q.back then 214 else 166)
		local o = i * 1.7
		local base = F(q.x, D, q.z) * ry(yaw)
		local stand = { root = { 0, 0, 0 }, neck = { 0, 0, 0 }, ra = { 8, 7, 0 }, la = { 12, 6, 0 }, legs = { -8 + i % 3 * 6, 5, 9 - i % 3 * 6, 6 } }
		if q.on then
			-- (up on somebody's shoulders, its legs down in front)
			local low = CROWD[i - 1]
			base = F(low.x + 0.1, D + 3.02, low.z + (if low.z > 0 then 0.5 else -0.5)) * ry(yaw)
			stand = { root = { 4, 0, 0, 0 }, neck = { -4, 0, 0 }, ra = { 60, -10, 0 }, la = { 150, 14, 0 }, rl = { 84, 13 }, ll = { 84, 13 }, plant = 0 }
		end
		p:cut({ at = base, pose = stand, alive = 1.4, lift = 1 })
		p:look(-1, 0, at)
		local function beat(s: number, w: number): number
			return sin(s * w + o)
		end
		if q.act == "salute" then
			p:key(-1, -0.9, { root = { -3, 0, 0 }, neck = { -2, 0, 0 }, ra = { 128, -30, 60 }, la = { 2, 3, 0 }, legs = { -2, 3, 3, 4 } })
		elseif q.act == "wave" then
			p:key(-1, -0.9, function(s: number): any
				return { root = { -2, 6 * beat(s, 4), 3 * beat(s, 4) }, ra = { 166, 14 + 18 * beat(s, 11), 0 } }
			end)
		elseif q.act == "clap" then
			p:key(-1, -0.9, function(s: number): any
				local k = 0.5 + 0.5 * beat(s, 15)
				return { root = { -3, 0, 0 }, ra = { 92 + 6 * k, -34 + 22 * k, 0 }, la = { 92 + 6 * k, -34 + 22 * k, 0 } }
			end)
		elseif q.act == "cheer" then
			p:key(-1, -0.9, function(s: number): any
				local k = beat(s, 8)
				return { root = { -6 + 4 * k, 8 * beat(s, 4), 0 }, neck = { -10, 0, 0 }, ra = { 172, 20 + 8 * k, 0 }, la = { 164, 22 - 8 * k, 0 } }
			end)
		elseif q.act == "lift" then
			p:key(-1, -0.9, { root = { -4, 0, 0 }, ra = { 112, 26, 0 }, la = { 112, 26, 0 }, legs = { -10, 9, 11, 9 } })
		elseif q.act == "hop" then
			p:along(-1, 99, function(_: number, s: number): CFrame
				return base * F(0, math.max(0, beat(s, 9)) * 0.7, 0)
			end)
			p:key(-1, -0.9, function(s: number): any
				local k = beat(s, 9)
				return { root = { -6, 0, 0 }, ra = { 160 + 14 * k, 18, 0 }, la = { 150 - 10 * k, 20, 0 }, rl = { 14 * math.max(0, k), 5 }, ll = { -16 * math.max(0, k), 5 }, plant = 0 }
			end)
		elseif q.act == "rider" then
			p:key(-1, -0.9, function(s: number): any
				return { la = { 168, 16 + 16 * beat(s, 10), 0 }, root = { 4 + 4 * beat(s, 5), 0, 4 * beat(s, 5), 0 } }
			end)
		end
		p:feel(0, if q.act == "salute" then "resolute" else "joy")
		-- (the Gate opens over them: they look up at it, and some of them step back)
		if up and q.act ~= "salute" and not q.on then
			p:look(up + 0.12 + (i % 5) * 0.05, up + 0.5 + (i % 5) * 0.05, X.w(Set.DAWN_GATE.x, Set.DAWN_GATE.y, 0))
			if i % 3 == 0 then
				p:key(up + 0.1, up + 0.5, { root = { -12, -10, 0 }, neck = { -16, 0, 0 }, ra = { 96, 20, 0 }, la = { 30, 26, 0 } }, "out")
			end
		end
	end
end
local function names(X: any, extra: { string }): { string }
	local list = table.clone(extra)
	for i in CROWD do
		table.insert(list, "crowd" .. i)
	end
	local _ = X
	return list
end

function Morning.add(Film: any, K: any)
	local SHOTS, rail = Film.SHOTS, K.rail

	-- 6 THE PROMISE: the rain is stopping. He goes down on one knee, a hand on its head, and says it;
	-- and when he has gone, there is the child's face, and what has changed in it
	local KNEEL = { root = { 13, -24, 0 }, neck = { 6, 20, 0 }, ra = { 40, 10, 0 }, la = { -30, 18, 0 }, legs = { -64, 8, 84, 10 } }
	SHOTS.promise = {
		d = 4.4,
		near = "the Tank, going out past us",
		says = { 0.95, "One day, that's you." },
		set = function(X)
			X:stage(18.1, 4.4, true)
			X:only({ "child", "tor", "lyra", "sable", "ione" })
			-- (the Gate is shut: dark over the river, and only the lamps)
			local gate = X.set.gate
			if gate and gate.alive ~= false then
				gate:destroy()
			end
			for _, e in X.set.gateLights do
				e.l.Brightness = 0
			end
			X:auras(0.25)
			local c, t = X.p.child, X.p.tor
			local crown = function(): Vector3
				return c:point("head") + V(0.1, 0.42, 0)
			end
			c:cut({ at = F(HERE) * ry(-90), pose = { root = { 6, 4, 0 }, neck = { 4, 0, 0 }, ra = { 62, -40, 0 }, la = { 56, -42, 0 }, legs = { -6, 3, 8, 4 } }, alive = 1.3, lift = 1 })
			c:look(-1, 0, X.w(-116, 45, -3)):look(0.3, 0.75, function(): Vector3
				return t:point("head")
			end)
			c:key(0.62, 0.95, { root = { 9, -2, 2 }, neck = { -6, 0, -3 } }, "over")
			c:key(1.5, 2.2, { root = { -2, 0, 0 }, neck = { -12, 0, 0 }, ra = { 40, -30, 0 }, la = { 44, -36, 0 } })
			-- (he gets up and goes, and it looks after him; then out, to where all that was)
			c:look(2.3, 2.6, function(): Vector3
				return t:point("head")
			end)
			c:look(3.3, 3.75, X.w(20, 62, -8))
			c:key(3.3, 3.9, { root = { -5, 0, 0 }, neck = { -4, 0, 0 }, ra = { 12, 5, 0 }, la = { 8, 6, 0 }, legs = { -4, 4, 6, 4 } }, "over")
			c:feel(0, "afraid")
			c:feel(1.35, "curious")
			c:feel(3.45, "resolute")
			-- (his hands are free)
			t.stowed = true
			t.a:sheathe(true)
			t:cut({ at = F(HERE.X + 2.5, D, HERE.Z + 0.1) * ry(90), pose = { root = { 2, 0, 0 }, ra = { 14, 10, 0 }, la = { 18, 10, 0 }, legs = { -10, 8, 12, 8 } }, alive = 0.9, lift = 0.8 })
			t:key(-0.24, 0.46, KNEEL, "over")
			t:reach("R", 0.46, 0.8, crown, 1.84, 2.1)
			t:look(-1, 0, function(): Vector3
				return c:point("head")
			end)
			t:key(1.0, 1.12, { neck = { 18, 20, 0 } }):key(1.12, 1.3, { neck = { 4, 20, 6 } })
			-- (up, round, and out past the lens to the river: he has work to do)
			t:key(1.94, 2.36, { root = { 6, 10, 0 }, neck = { 0, 0, 0 }, ra = { 10, 14, 0 }, la = { 22, 12, 0 }, legs = { 10, 7, -12, 8 } }, "io")
			t:go(2.2, 3.36, F(-107, D, -7.4) * ry(-84), "io", { gait = 0.95 })
			t:look(2.16, 2.4, X.w(-100, 48, -8))
			t:feel(0, "calm")
			t:feel(1.1, "smile")
			t:feel(2.2, "resolute")
			-- (the others, further back, are looking at the river)
			for _, q in { { "lyra", -128.4, -8, -80, "focus" }, { "sable", -130.8, 3.6, -108, "twohand" }, { "ione", -134.6, -3.2, -84, "staff" } } do
				local p = X.p[q[1]]
				if p then
					p:cut({ at = F(q[2], D, q[3]) * ry(q[4]), pose = X.stance(q[5]), alive = 1.1, lift = 0.8 })
					p:look(-1, 0, if q[1] == "lyra" then function(): Vector3
						return c:point("head")
					end else X.w(0, 70, -60))
				end
			end
			X.key.set(X.w(-120.6, 51, 5), 1.7, WARM, 16)
			X.rim.set(X.w(-125.6, 50.2, 0.4), 1.5, BLUE, 9)
		end,
		cam = rail({
			-- (from the side: his hand comes down on its head. Then round to its face as he goes)
			{ 0, V(-123.6, 48.1, 7.4), V(-121.3, 46.9, -2.2), 44, 0 },
			{ 1.1, V(-123.2, 47.7, 6.2), V(-121.6, 46.8, -2.1), 41, 0 },
			{ 2.1, V(-122.4, 47.5, 5.2), V(-122, 46.8, -2), 41, 0 },
			{ 2.75, V(-120.2, 47.2, 1.6), V(-122.6, 46.75, -1.9), 40, 0 },
			{ 3.24, (face(0.62)), (select(2, face(0.62))), 40, 0 },
			{ 4.4, (face(0.62, 0.95)), (select(2, face(0.62))), 40, 0 },
		}),
		each = function(X, s, _dt)
			-- (the rain thins)
			if X.set.rain then
				local pe = X.set.rain:FindFirstChildOfClass("ParticleEmitter")
				if pe then
					X.rained = X.rained or pe.Rate
					pe.Rate = X.rained * mix(0.45, 0.12, clamp(s / 3, 0, 1))
				end
			end
			X.gust = V(5, 0, -3)
			local near = ease("io", (s - 2.6) / 0.8)
			X.key.set(X.w(-120.6, 51, 5):Lerp(X.w(-119, 48.4, 0.4), near), mix(1.5, 1.1, near), WARM, 16)
		end,
		cues = {
			{ 0, function(X)
				-- (the song's biggest part begins as the face has grown)
				X.leap(4.4)
				X.level(0.85, 0.8)
				X.snd(function(W)
					return W.step("stone", X.w(-118.6, D, -1.2), { weight = 1.2 })
				end)
				X.snd(function(W)
					return W.play("metal.clang", X.w(-118.6, D + 1, -1.2), { volume = 0.3, pitch = 0.7 })
				end)
			end },
			{ 2.5, function(X)
				X.level(1, 1.6)
			end },
			{ 2.62, function(X)
				X.snd(function(W)
					return W.step("stone", X.w(-120, D, -1), { weight = 1.1 })
				end)
			end },
			{ 3.02, function(X)
				X.snd(function(W)
					return W.step("stone", X.w(-126, D, 1), { weight = 1 })
				end)
			end },
		},
	}

	-- 7 YOU: the same place, the same framing, first light. The chin comes up; a breath; and you go
	local function dawn(X: any)
		if X.set.now ~= "dawn" then
			X.set:look("dawn")
		end
		X.set.dawnLight.Brightness = 0
	end
	SHOTS.you = {
		d = 1.9,
		near = "you",
		says = { 0.3, "Twelve years later." },
		set = function(X)
			dawn(X)
			X:only(names(X, { "you" }))
			crowd(X, X.w(HERE.X, 48.6, HERE.Z))
			local y = X.p.you
			y:cut({ at = F(HERE) * ry(-90), pose = { root = { -3, 0, 0 }, neck = { 8, -4, 0 }, ra = { 6, 6, 0 }, la = { 10, 8, 0 }, legs = { -8, 5, 9, 6 } }, alive = 0.8, lift = 1.3 })
			y:look(-1, 0, X.w(-100, 44, -6)):look(0.32, 0.78, X.w(20, 62, -8))
			y:key(0.36, 0.84, { root = { -7, 0, 0 }, neck = { -4, 0, 0 } }, "over")
			y:key(0.96, 1.2, { root = { 5, 5, 0 }, neck = { 2, 0, 0 } }, "io")
			y:go(1.04, 2.5, F(-111, D, -0.6) * ry(-90), "io", { gait = 1.05 })
			y:feel(0, "calm")
			y:feel(0.7, "resolute")
			X.key.set(X.w(-116, 51.5, 2.6), 0.9, SUN, 18)
			X.rim.set(X.w(-127.6, 51, -5), 1.2, BLUE, 12)
			X.fire.set(X.w(-126.4, 52, 3.4), 1.1, SUN, 12)
		end,
		cam = rail({
			{ 0, (face(1)), (select(2, face(1))), 40, 0 },
			{ 0.9, (face(1, 1.02)), (select(2, face(1))), 40, 0 },
			{ 1.9, V(-115.6, 48.5, -3.9), V(-122, 48.6, -1.2), 45, 0 },
		}),
		cues = {
			{ 0, function(X)
				if not X.night then
					X.leap(0.6) -- (the short way in: the same place in the song)
				end
				X.level(1, 0.5)
				X.ui("slam", 0.35)
				X.snd(function(W)
					return W.play("amb.birds.morning", nil, { volume = 0.8 })
				end)
				X.snd(function(W)
					return W.bed("amb.crowd", { volume = 0.5, fadeIn = 0.4 })
				end)
			end },
			{ 1.36, function(X)
				X.snd(function(W)
					return W.step("stone", X.w(-121, D, -2), {})
				end)
			end },
			{ 1.76, function(X)
				X.snd(function(W)
					return W.step("stone", X.w(-118, D, -1), {})
				end)
			end },
		},
	}

	-- 8 YOUR TURN: up from behind you as you go out between them; over the end of the road a Gate opens
	SHOTS.crane = {
		d = 3.1,
		near = "a wall lamp, then the great banner",
		set = function(X)
			dawn(X)
			X:only(names(X, { "you" }))
			local y = X.p.you
			crowd(X, function(): Vector3
				return y:point("head")
			end, 1.3)
			y:cut({ at = F(-117.4, D, -0.8) * ry(-90), pose = { root = { 4, 0, 0 } }, alive = 0.7, lift = 1.5 })
			y:go(-0.7, 1.62, F(-99.4, D, 0) * ry(-90), "out", { gait = 1.05 })
			-- (it opens: a step braced back, an arm up against the light; then down into the first stride)
			y:key(1.36, 1.7, { root = { -10, 10, 0 }, neck = { -14, -6, 0 }, ra = { 18, 26, 0 }, la = { 118, -10, 0 }, legs = { 26, 8, -24, 9 } }, "out")
			y:key(2.3, 2.7, { root = { 20, -8, 0 }, neck = { -12, 6, 0 }, ra = { -26, 18, 0 }, la = { 34, 4, 0 }, legs = { 40, 8, -38, 9 } }, "io")
			y:go(2.72, 3.3, F(-88, D, 0) * ry(-90), "in", { gait = 1.8 })
			y:look(1.3, 1.6, X.w(Set.DAWN_GATE.x, Set.DAWN_GATE.y, 0))
			local gate = X.set.skyGate
			if gate then
				gate.scale, gate.opening = 0, nil
				gate.model.Parent = nil
			end
			X.key.set(X.w(-108, 56, 8), 1.2, SUN, 26)
		end,
		cam = rail({
			{ 0, V(-126.8, 46.6, 3), V(-104, 50, -0.6), 58, -2 },
			{ 1, V(-125.8, 49.2, 3.3), V(-84, 53.4, -0.4), 60, -1 },
			{ 2.2, V(-121.6, 55.8, 4), V(-60, 52.6, 0), 61, 0 },
			{ 3.1, V(-118.4, 58, 4.2), V(-60, 52, 0), 61, 0 },
		}, { go = true }),
		each = function(X, s, _dt)
			local open = ease("out", (s - 1.3) / 0.8)
			X.set.dawnLight.Brightness = 5 * open
			X.rim.set(X.w(mix(-88, -84, open), 58, 0), 3.4 * open, BLUE, 40)
			-- (its wind, down the road at everybody)
			X.gust = V(-22, 3, 0) * (ease("out", (s - 1.34) / 0.2) * (1 - 0.6 * ease("io", (s - 1.9) / 0.8)))
		end,
		cues = {
			{ 0.1, function(X)
				X.snd(function(W)
					return W.bed("amb.crowd", { volume = 0.9, fadeIn = 0.4 })
				end)
			end },
			{ 1.3, function(X)
				local gate = X.set.skyGate
				if gate then
					gate.model.Parent = X.set.dawn
					gate:open(1)
				end
				X:jolt(0.6)
				X.fx:flash(X.w(Set.DAWN_GATE.x, Set.DAWN_GATE.y, 0), BLUE, 40, 0.5)
				X.snd(function(W)
					return W.gate("open", X.w(20, 70, 0), { rank = 6, near = 120, far = 600, volume = 1.3 })
				end)
				X.snd(function(W)
					return W.play("cine.whomp", nil, { volume = 0.8 })
				end)
			end },
			{ 2.75, function(X)
				X.snd(function(W)
					return W.step("stone", X.w(-98, D, 0), { run = true })
				end)
			end },
		},
	}

	-- they run, off the end of it, and the lens goes after them into the light
	local OFF = 1.16
	local FROM, INTO = V(Set.WEST - 0.6, D, 0), V(Set.DAWN_GATE.x - 1, Set.DAWN_GATE.y - 2, 0)
	local function flight(s: number): Vector3
		local u = clamp((s - OFF) / 1.46, 0, 1)
		return FROM:Lerp(INTO, u) + V(0, 15 * sin(u * math.pi) ^ 0.9 * (1 - 0.35 * u), 0)
	end
	SHOTS.leap = {
		d = 2.6,
		near = "you",
		wash = 0.4,
		set = function(X)
			dawn(X)
			X:only({ "you" })
			local gate = X.set.skyGate
			if gate then
				gate.model.Parent = X.set.dawn
				gate.opening = nil
				gate.scale = 1
			end
			local y = X.p.you
			pcall(function()
				y.a:sheathe(true)
			end)
			y:cut({ at = F(-72, D, -0.4) * ry(-90), pose = { root = { 16, 0, 0 } }, alive = 0.2, lift = 2.6 })
			y:go(-0.2, OFF, F(FROM) * ry(-90), "lin", { gait = 1.9, over = { neck = { -16, 0, 0 } } })
			y:along(OFF, 2.6, function(_: number, s: number): CFrame
				local at, on = flight(s), flight(s + 0.05)
				local d = on - at
				local tip = math.deg(math.atan2(-d.Y, math.max(0.1, d.X)))
				return F(at) * ry(-90) * F(0, 3, 0) * rx(clamp(-tip - 12, -40, 24)) * F(0, -3, 0)
			end)
			-- (down on the last step, and out of it)
			y:key(OFF - 0.16, OFF - 0.02, { root = { 34, 0, 0, 0.5 }, neck = { -26, 0, 0 }, ra = { -54, 16, 0 }, la = { -48, 16, 0 }, rl = { 66, 6 }, ll = { -34, 8 } }, "io")
			y:key(OFF - 0.02, OFF + 0.16, { root = { -10, 0, 0 }, neck = { -14, 0, 0 }, ra = { 60, 34, 0 }, la = { 120, 20, 0 }, rl = { 70, 6 }, ll = { -38, 9 } }, "out")
			y:key(OFF + 0.3, OFF + 0.62, { root = { -14, 26, 0 }, neck = { -4, -22, 0 }, ra = { 176, 26, 0 }, la = { 66, 34, 0 }, rl = { 54, 8 }, ll = { -30, 12 } }, "over")
			y:key(OFF + 0.8, 2.6, { root = { 14, 12, 0 }, neck = { -14, -10, 0 }, ra = { 190, 18, 0 }, la = { 40, 40, 0 }, rl = { 30, 8 }, ll = { -44, 10 } }, "io")
			y:look(-1, 0, X.w(INTO.X, INTO.Y, 0), 0.6)
			y:feel(0, "fierce")
			X.set.dawnLight.Brightness = 5
		end,
		cam = function(X, s)
			-- low behind, gaining on them; over the edge a moment after; and in
			local y = X.p.you
			local at = X.set.base:PointToObjectSpace(y.a.ground.Position)
			local run = clamp(s / OFF, 0, 1)
			local air = ease("io", (s - OFF - 0.06) / 1.1)
			local back = mix(mix(11.5, 7.6, ease("io", run)), 12, air)
			local eye = V(at.X - back, 0, mix(mix(4.4, 3, run), 1.6, air))
			local floor_ = D + mix(1.5, 2.2, run)
			eye = V(eye.X, mix(floor_, at.Y - 2.6 + 5 * air, clamp((s - OFF) / 0.4, 0, 1)), eye.Z)
			local to = V(at.X + 14, at.Y + mix(4.4, 3.4, air), at.Z):Lerp(V(INTO.X, INTO.Y, 0), 0.25 + 0.5 * air)
			return eye, to, mix(mix(60, 66, run), 80, ease("in", (s - OFF) / 1.44)), mix(-4, 3, ease("io", s / 2.4))
		end,
		each = function(X, s, _dt)
			local y = X.p.you
			local at = y:point("chest")
			X.rim.set(at + V(6, 3, 0), 3.6, BLUE, 18)
			X.key.set(at + V(-5, 3, 6), 1.4, SUN, 18)
			X.gust = V(-8 - 14 * clamp(s - OFF, 0, 1), 2, 0)
			local gate = X.set.skyGate
			if gate and s > 2 then
				gate.surgeAmt = math.max(gate.surgeAmt or 0, 1.4)
			end
		end,
		cues = {
			{ 0.02, function(X)
				X.level(1.1, 0.3)
			end },
			{ OFF - 0.06, function(X)
				X:jolt(0.5)
				local w = X.w(FROM.X, FROM.Y, FROM.Z)
				X.fx:ring(w + V(0, 0.3, 0), SUN, 7, 0.45)
				X.fx:dust(w, 1)
				X.snd(function(W)
					return W.play("heavy.whoosh", nil, { volume = 1, pitch = 1 })
				end)
				X.snd(function(W)
					return W.step("stone", w, { run = true, weight = 1.3 })
				end)
			end },
			{ OFF + 0.42, function(X)
				-- (and the weapon is out)
				pcall(function()
					X.p.you.a:sheathe(false)
				end)
				local at = X.p.you:point("R")
				X.fx:flash(at, PALE, 3, 0.2)
				X.fx:sparks(at, PALE, 7, 12, 0.3)
				X.snd(function(W)
					return W.play("blade.draw", nil, { volume = 1.1 })
				end)
			end },
			{ 2.16, function(X)
				X.snd(function(W)
					return W.gate("enter", nil, { rank = 6, volume = 1 })
				end)
				X.snd(function(W)
					return W.play("cine.shimmer", nil, { volume = 0.9 })
				end)
			end },
		},
	}
	for i = 0, 5 do
		-- (the run's own footfalls)
		table.insert(SHOTS.leap.cues, i + 2, { 0.12 + i * 0.17, function(X)
			X.snd(function(W)
				return W.step("stone", X.p.you:point("chest"), { run = true })
			end)
		end })
	end

	-- 9 THE NAME: out of the light (OpeningCutscene lays it over this)
	SHOTS.name = {
		d = 2,
		near = "nothing: it is the name's",
		set = function(X)
			dawn(X)
			X:only({})
		end,
		cam = rail({
			{ 0, V(-60, 118, 170), V(0, 70, 0), 50, 0 },
			{ 2, V(-60, 121, 176), V(0, 71, 0), 50, 0 },
		}),
		cues = {},
	}
end

return Morning
