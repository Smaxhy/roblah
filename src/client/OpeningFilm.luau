--[[
	THE OPENING FILM (BitLeveling, ORIGINAL): what happens in it. client/OpeningCutscene plays it (the
	black, the words, skip, sound, getting everything ready), client/OpeningSet is where it happens,
	client/FilmActing is how everybody in it moves.

	The night you were six: a great bridge is broken, a Gate stands in the river, and something climbs
	out of it at the place where you hold on to the rail. Six Hunters come down out of the sky. "One
	day, that's you." Twelve years later you walk out along the same bridge, mended, and jump.

	EACH SHOT is one table in SHOTS: d its length; set(X) at the cut: who is there and all they will do
	in it, as keys on the shot's own seconds; cues { seconds, fn }; each(X, s, dt) for what follows
	something every frame; cam(X, s) the lens: where, at what, how wide, how far it leans. Everything is
	in the set's own studs (OpeningSet: x along the bridge, y over the water, +z our side of it).

	THE LENS has weight: `rail` runs it through its marks without a corner, starting and stopping
	softly (or already going at the cut). Something stands near it, in the middle and far off in every
	shot, and in more than half of them something passes close by (`near` says what: the check
	measures it). There is one shake, and it dies away.

		local film = OpeningFilm.new({ pref, set, cast, folder, lite, calm, snd, ui, level, leap, say, wash })
		film:start(id?)            the first shot (or one by name: the picture strip)
		film:step(dt) -> cframe, fov, id, over
		OpeningFilm.plan(pref) -> { shots = { { id, at, d, from } }, length }       pure
		OpeningFilm.people(pref, who?, lite?) -> { { id, make(room), extra? } }     extra: it plays without them

	The shots: 1 to 4 here, 5 in client/OpeningFight, 6 to 9 in client/OpeningMorning.
]]

local OpeningFilm = {}
local Film = {}
Film.__index = Film

local Acting = require(script.Parent:WaitForChild("FilmActing")) :: any
local StageFx = require(script.Parent:WaitForChild("StageFx")) :: any
local Set = require(script.Parent:WaitForChild("OpeningSet")) :: any
local Fight = require(script.Parent:WaitForChild("OpeningFight")) :: any
local Morning = require(script.Parent:WaitForChild("OpeningMorning")) :: any
local OpeningScore = require(script.Parent:WaitForChild("OpeningScore")) :: any

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local M = Enum.Material
local rad, sin, cos, clamp, noise = math.rad, math.sin, math.cos, math.clamp, math.noise
local ease = Acting.ease
local function mix(a: number, b: number, k: number): number
	return a + (b - a) * k
end
local function rx(d: number): CFrame
	return A(rad(d), 0, 0)
end
local function ry(d: number): CFrame
	return A(0, rad(d), 0)
end
local function rz(d: number): CFrame
	return A(0, 0, rad(d))
end

-- ── who is in it ────────────────────────────────────────────────────────────
-- six of the highest rank, one of each class (each has a look and a voice of their own in the game),
-- the child, and what comes out of the river
OpeningFilm.PARTY = {
	{ id = "tor", mood = "fierce", class = "tanker", color = rgb(255, 190, 90), weapon = "bulwark", look = { hair = 0, hairDye = "jet", skin = "umber", face = "resolute", beard = "full" } },
	{ id = "sable", mood = "fierce", class = "fighter", color = rgb(255, 200, 110), weapon = "ogre_greatsword", look = { hair = "k_braid", hairDye = "jet", skin = "tan", face = "daring", headwear = "sable_rings" } },
	{ id = "vesper", mood = "fierce", class = "assassin", color = rgb(120, 230, 255), weapon = "shadowglass", look = { hair = "k_messy", hairDye = "white", skin = "tan", face = "smirk" } },
	{ id = "redline", mood = "resolute", class = "ranger", color = rgb(150, 230, 150), weapon = "wyvern_longbow", look = { hair = "k_wolf", hairDye = "jet", skin = "fair", face = "focused" } },
	{ id = "ione", mood = "resolute", class = "mage", color = rgb(190, 150, 255), weapon = "sage_staff", look = { hair = "k_bob", hairDye = "navy", skin = "light", face = "soft", figure = "feminine" } },
	{ id = "lyra", class = "healer", color = rgb(150, 255, 210), weapon = "mercy_lantern", look = { hair = "k_twin_buns", hairDye = "peach", skin = "tan", face = "smile", headwear = "lyra_pins", figure = "feminine" } },
}
OpeningFilm.CHILD = { look = { hair = "k_messy", hairDye = "jet", skin = "light", face = "curious", top = "hoodie", topColor = "navy", trim = "crimson", bottom = "cargo", bottomColor = "charcoal", shoes = "sneakers", back = "long_scarf", backColor = "crimson", extra = "none", build = "slim" }, scale = 0.62 }
-- who it grows up to be, when nobody has made a Hunter yet: the same face, the same red scarf
OpeningFilm.GROWN = { preset = "fighter_c", look = { hair = "k_messy", hairDye = "jet", skin = "light", face = "calm", trim = "crimson", back = "long_scarf", backColor = "crimson", extra = "none" }, weapon = "crystal_longsword", rank = 3, class = "fighter" }
OpeningFilm.GIANT = { kind = "magma_golem", id = "cinderjaw", scale = 7 }

-- everybody the cut needs, in the order they are built: { id, make(room) -> client/Actors' actor }
function OpeningFilm.people(pref: string?, who: any?, lite: boolean?): { any }
	local Actors = require(script.Parent:WaitForChild("Actors")) :: any
	local list = {}
	local function add(id: string, make: any, extra: boolean?)
		table.insert(list, { id = id, make = make, extra = extra })
	end
	local G = who or OpeningFilm.GROWN
	add("you", function(room)
		local as = table.clone(G)
		as.name = "You"
		as.weapon = if type(G.weapon) == "string" then { base = G.weapon, stars = 3 } else G.weapon
		local a = Actors.person(room, as)
		-- (the face of your first cut, made before anybody sees it)
		return a and a:sheathe(true):mood("calm")
	end)
	if pref == "full" then
		add("child", function(room)
			local a = Actors.person(room, { name = "Child", look = OpeningFilm.CHILD.look, civilian = true, scale = OpeningFilm.CHILD.scale })
			if not a then
				return nil
			end
			-- (its scarf hangs loose, under the chin: you see its mouth)
			local torso = a.model:FindFirstChild("Torso")
			for _, p in a.model:GetChildren() do
				local piece = p:GetAttribute("GarbMesh")
				if torso and type(piece) == "string" and string.sub(piece, 1, 8) == "b_scarf." then
					local fit = p:FindFirstChild("Fit")
					if fit then
						fit:Destroy()
					end
					p.CFrame = p.CFrame * F(0, -0.24 * a.scale, 0.02 * a.scale)
					fit = Instance.new("WeldConstraint")
					fit.Name, fit.Part0, fit.Part1 = "Fit", torso, p
					fit.Parent = p
				end
			end
			return a:mood("afraid") -- (that face is made before it is needed)
		end)
		add("giant", function(room)
			local g = OpeningFilm.GIANT
			return Actors.monster(room, g.kind, { id = g.id, scale = g.scale })
		end)
		for _, p in OpeningFilm.PARTY do
			add(p.id, function(room)
				local a = Actors.person(room, { name = p.id, preset = p.id, look = p.look, weapon = { base = p.weapon, stars = 3 }, rank = 6, class = p.class })
				-- (the face each of them wears at their first cut, made before anybody sees it)
				return if a and p.mood then a:mood(p.mood) else a
			end)
		end
	end
	Morning.people(add, pref, lite) -- (last: whoever isn't there yet isn't missed)
	return list
end

local BLUE, PALE = rgb(110, 178, 255), rgb(196, 220, 255)
local WARM, FIRE = rgb(255, 196, 128), rgb(255, 122, 38)

-- ── the lens on its rail ────────────────────────────────────────────────────
-- marks: { t, eye, to, fov, lean? }; go = already moving at the cut, on = still moving at the end;
-- leaf = the eye is given in the hanging road's own space (along it from the hinge, up from it), and
-- goes where the road goes; low = how close it may come to the road (it sinks as it lands, and stops
-- there, softly)
local function rail(marks: { any }, o: any?): (any, number) -> (Vector3, Vector3, number, number)
	local q = o or {}
	local n = #marks
	local function slope(i: number, what: number): any
		local a, b = marks[math.max(1, i - 1)], marks[math.min(n, i + 1)]
		if (i == 1 and not q.go) or (i == n and not q.on) then
			return (a[what] :: any) * 0
		end
		return ((b[what] :: any) - a[what]) / math.max(1e-3, b[1] - a[1])
	end
	return function(X: any, s: number): (Vector3, Vector3, number, number)
		local i = 1
		while i < n - 1 and s >= marks[i + 1][1] do
			i += 1
		end
		local a, b = marks[i], marks[math.min(n, i + 1)]
		local h = math.max(1e-3, b[1] - a[1])
		local u = clamp((s - a[1]) / h, 0, 1)
		local u2, u3 = u * u, u * u * u
		local function at(what: number): any
			local p0, p1 = a[what] or 0, b[what] or 0
			return p0 * (2 * u3 - 3 * u2 + 1) + slope(i, what) * h * (u3 - 2 * u2 + u) + p1 * (3 * u2 - 2 * u3) + slope(math.min(n, i + 1), what) * h * (u3 - u2)
		end
		local eye = at(2)
		if q.leaf then
			eye = (X.set:hang(X.set.angle) * F(eye)).Position
		end
		if q.low then
			local soft = 0.7
			local over = eye.Y - (X.set:deckAt(eye.X, eye.Z).Position.Y + q.low)
			if over < soft then
				eye += V(0, (if over > -soft then (over + soft) ^ 2 / (4 * soft) else 0) - over, 0)
			end
		end
		return eye, at(3), at(4), at(5)
	end
end

-- ── how they stand and move (client/PlayerAnim's form; legs: planted on the floor) ──────────────
local POSE = {
	-- the child: one hand up on the rail, the other in its scarf
	hold = { root = { 7, 0, 4 }, neck = { -4, 0, -4 }, ra = { 74, -30, 20 }, la = { 120, 40, 0 }, legs = { -10, 7, 14, 8 } },
	jolt = { root = { -9, -8, -10 }, neck = { 8, 0, 6 }, ra = { 96, 34, 0 }, la = { 130, 40, 0 }, legs = { 26, 12, -14, 10 } },
	-- (its feet gone from under it, hanging by its hands)
	slip = { root = { -40, 6, 10, 1.5 }, neck = { 22, 0, -6 }, ra = { 176, 10, 0 }, la = { 172, 14, 0 }, rl = { 74, 9 }, ll = { 38, 13 } },
	kick = { root = { -34, -8, 4, 1.35 }, neck = { 20, 0, -4 }, ra = { 172, 8, 0 }, la = { 172, 14, 0 }, rl = { 30, 9 }, ll = { 80, 12 } },
	-- (on its knees at the post, both arms round it)
	cling = { root = { 14, 24, -10 }, neck = { -6, 0, 6 }, ra = { 86, -34, 0 }, la = { 104, 10, 0 }, legs = { 58, 9, -56, 10 } },
	knee = { root = { 16, 6, 0 }, neck = { 8, 0, 0 }, ra = { 62, -6, 0 }, la = { 70, -8, 0 }, legs = { 66, 7, -62, 8 } },
	awe = { root = { -9, 6, 2 }, neck = { -20, 0, 0 }, ra = { 24, 16, 0 }, la = { 84, 12, 0 }, legs = { 20, 7, -16, 9 } },
	shield = { root = { 30, 30, 12 }, neck = { 24, 22, 0 }, ra = { 134, -46, 20 }, la = { 84, 6, 0 }, legs = { 46, 9, -48, 11 } },
}
OpeningFilm.POSE = POSE

-- ── the shots ───────────────────────────────────────────────────────────────
local SHOTS: { [string]: any } = {}
OpeningFilm.SHOTS = SHOTS

-- a place on the west road as it hangs, `up` over it, facing `yaw`
local function on(X: any, x: number, z: number, yaw: number?, up: number?): any
	local turn = ry(yaw or 0)
	return function(): CFrame
		return F(X.set:deckAt(x, z).Position + V(0, up or 0, 0)) * turn
	end
end
-- a point on the rail (h over the road there), in the world
local function bar(X: any, x: number, h: number, side: number?): any
	return function(): Vector3
		local set = X.set
		return (set.base * set:hang(set.angle) * F((x - Set.HINGE) / cos(rad(set.angle)), h, (side or -1) * 16.6)).Position
	end
end

-- 1 RIVER: low over black water, fast. A searchlight goes over, a helicopter too, and the Gate
-- grows until there is nothing else, the broken bridge black in front of it
SHOTS.river = {
	d = 4,
	near = "the buoy",
	says = { 0.6, "The night the Gate opened, you were six." },
	set = function(X)
		X:stage(Set.HANG, 0)
		X:only({})
		X.set.aimed = true
		X.set.search.dim(0.66)
	end,
	cam = rail({
		{ 0, V(-63, 5, 272), V(2, 40, -40), 64, -5 },
		{ 1, V(-41.5, 5.4, 220), V(0, 50, -50), 62, -2.5 },
		{ 2.5, V(-27, 9, 148), V(-10, 57, -50), 57, 1.5 },
		{ 4, V(-30, 14.5, 98), V(-17, 54, -40), 50, 0 },
	}, { go = true }),
	each = function(X, s, dt)
		local k = ease("io", (s - 0.2) / 2.3)
		X.set.search.aim(V(-120, 2, 236):Lerp(V(-27, 37, 4), k) + V(0, sin(s * 3) * 1.4, 0))
		-- (it comes over us from behind, tail up, and goes on to the bridge)
		local h = ease("out", (s - 0.35) / 4.2)
		local at = V(-34, 27, 300):Lerp(V(-62, 128, 34), h) + V(0, sin(h * math.pi) * -10, 0)
		X.set.heli:place(F(at) * ry(mix(4, -22, h)) * rx(mix(-15, -6, h)) * rz(mix(2, 12, h)), dt)
		X:chop(dt, 0.75 * clamp(1 - math.abs(s - 0.9) / 1.6, 0, 1))
	end,
	cues = {
		{ 0, function(X)
			X.level(0.75, 1.4)
			X.snd(function(W)
				return W.bed("amb.rain", { volume = 1, fadeIn = 0.6 })
			end)
			X.snd(function(W)
				return W.play("nightWind")
			end)
			X.snd(function(W)
				return W.gate("hum", X.w(4, 60, -78), { rank = 6, near = 90, far = 520, volume = 1.3 })
			end)
			X.snd(function(W)
				return W.play("heavy.whoosh", nil, { volume = 0.5, pitch = 0.6 })
			end)
		end },
		{ 1, function(X)
			X.snd(function(W)
				return W.play("water.splash", X.w(-34, 2, 214), { volume = 0.7, pitch = 0.8 })
			end)
			X.snd(function(W)
				return W.play("chain.rattle", X.w(-34, 8, 214), { volume = 0.8, pitch = 0.7 })
			end)
		end },
		{ 1.6, function(X)
			-- (the beam finds the bus)
			X.pool.set(X.w(-24, 47, 14), 3.4, PALE, 40)
			X.snd(function(W)
				return W.play("boss.metal", X.w(-28, 36, 4), { volume = 0.5, pitch = 0.8 })
			end)
		end },
	},
}

-- 2 BUS: it goes another metre, its lit side right by the lens, wheels screaming; and there is the child
SHOTS.bus = {
	d = 3.2,
	near = "the bus",
	set = function(X)
		X:stage(Set.HANG, 0)
		X:only({ "child" })
		X.set.aimed = true
		X.set.search.aim(V(-27, 37, 4))
		X.pool.set(X.w(-24, 47, 14), 2, PALE, 40)
		local bus = function(s: number): Vector3
			return X.w(-38 + s * 3, 40, 2)
		end
		local c = X.p.child
		c:cut({ at = on(X, -50, -15.2, -112, 0.55), pose = POSE.hold, alive = 1.5, lift = 2 })
		c:look(-1, 0, bus)
		c:reach("L", -1, 0, bar(X, -50, 3.5))
		c:key(0.2, 0.34, POSE.jolt, "out"):key(0.45, 0.8, POSE.hold)
		-- (its feet go; it hangs by its hands, and pulls itself in)
		c:go(0.86, 1.24, on(X, -48.7, -15.3, -96, 0.55), "in")
		c:key(0.86, 1.2, POSE.slip, "in"):key(1.26, 1.5, POSE.kick):key(1.5, 1.72, POSE.slip)
		c:reach("R", 0.92, 1.14, bar(X, -49.6, 3.5), 1.86, 2.2)
		c:look(1.4, 1.65, X.w(-28, 32, -10))
		c:key(1.84, 2.3, POSE.cling, "over")
		c:go(1.84, 2.26, on(X, -49.3, -15.4, -104, 0.55), "over")
		-- (and then something else: the head comes round, to the gap)
		c:look(2.42, 2.7, X.w(-14, 45, -11.5))
		c:key(2.42, 2.9, { root = { -2, 16, -4 }, neck = { -2, 0, 3 }, ra = { 62, -58, 0 } })
		c:feel(0, "afraid")
		X.key.set(X.w(-41, 42.5, -6), 2.4, WARM, 22)
		X.rim.set(X.w(-52, 41, -21), 5, BLUE, 17)
	end,
	cam = rail({
		{ 0, V(-30.4, 36.6, -3), V(-46, 38.2, -6), 62, 4 },
		{ 1.15, V(-32.2, 36.8, -3.8), V(-46.5, 38, -7.4), 60, 3 },
		{ 2.2, V(-43.2, 39.1, -12), V(-49.3, 38.9, -15.2), 45, 0.5 },
		{ 3.05, V(-46.1, 39.3, -14.2), V(-49.2, 38.86, -15.3), 40, -1 },
		{ 3.2, V(-46.2, 39.3, -14.3), V(-49.2, 38.86, -15.3), 40, -1 },
	}),
	each = function(X, s, dt)
		-- the bus: a jerk, a stop, and then the long one
		local slid = 0.8 * ease("in", (s - 0.14) / 0.2) + 2.7 * ease("io", (s - 0.72) / 0.72)
		X.set:slide(slid)
		X.set:tilt(Set.HANG + 0.4 * ease("hit", (s - 0.2) / 0.5) + 1 * ease("over", (s - 0.72) / 0.7))
		if (s > 0.14 and s < 0.36) or (s > 0.76 and s < 1.4) then
			X:grind(dt)
		end
		-- (on its face: the Gate's blue from one side, a little of the bus's windows from the other)
		local near = ease("io", (s - 1.7) / 0.7)
		X.key.set(X.w(-41, 42.5, -6), mix(2.4, 0.9, near), WARM, 22)
		X.rim.set(X.w(-52, 41, -21):Lerp(X.w(-47.3, 40, -19.4), near), mix(5, 3.6, near), BLUE, 17)
	end,
	cues = {
		{ 0.14, function(X)
			X:jolt(0.55)
			X.snd(function(W)
				return W.play("boss.metal", X.w(-30, 34, 4), { volume = 1, pitch = 0.95 })
			end)
			X:stones(V(-27, 32, 1), 5, 7, V(0.6, 0.4, -0.2))
		end },
		{ 0.74, function(X)
			X:jolt(0.8)
			X.snd(function(W)
				return W.play("city.brake", X.w(-30, 34, 4), { volume = 0.9, pitch = 0.7 })
			end)
			X.snd(function(W)
				return W.play("boss.metal", X.w(-30, 34, 4), { volume = 1.2, pitch = 0.75 })
			end)
			X.snd(function(W)
				return W.play("earth.scrape", X.w(-30, 34, 4), { volume = 1, pitch = 0.8 })
			end)
			X:stones(V(-27, 32, 5), 7, 9, V(0.7, 0.3, -0.4))
		end },
		{ 1.42, function(X)
			X:jolt(0.6)
			X.snd(function(W)
				return W.play("metal.clang", X.w(-28, 34, 4), { volume = 1, pitch = 0.6 })
			end)
		end },
		{ 2.36, function(X)
			X.snd(function(W)
				return W.play("boss.quake", X.w(-10, 10, -20), { volume = 0.6, pitch = 0.8 })
			end)
		end },
	},
}

-- 3 IT COMES: over the child's shoulder, a hand as big as a truck takes the end of the road; and behind
-- the hand, out of the river, the rest of it, until its head hangs over the child's
local END = Set.WEST - Set.HINGE -- (the road's own end, from its hinge)
local DOWN = 0.76 -- (when it comes down)
local function handAt(s: number): (CFrame, (number) -> number)
	-- (up out of the dark, open, a moment in the air; down; then it pulls, and the road comes away under it)
	local up, down = ease("out", (s - 0.1) / 0.46), ease("in", (s - DOWN + 0.1) / 0.1)
	local pull = ease("io", (s - 1.2) / 0.3) * 1.4 + ease("io", (s - 1.78) / 1) * 1.6
	local y = mix(mix(-17, 7.6, up), 2.6, down)
	return F(END + mix(6, 1.6, up) + pull, y, 0) * rz(mix(mix(-24, -8, up), 0, down)), function(i: number)
		-- (each closes a moment after the one before it, digs, and lets go a little to dig again)
		local open = 0.16 * sin(clamp((s - 0.2 - i * 0.04) / 0.5, 0, 1) * math.pi)
		return open + ease("over", (s - DOWN + 0.03 - i * 0.022) / 0.13) - 0.16 * sin(clamp((s - 1.12 - i * 0.05) / 0.3, 0, 1) * math.pi)
	end
end
local SIDE = function(X: any): any
	return function(): Vector3
		return X:leaf(END - 6, -1, -25)
	end
end
local function holdRoad(X: any, g: any, at: (number) -> CFrame)
	g:grip("L", -1, 0, function(s: number)
		local cf = at(s)
		return X:leaf(cf.X + 8, cf.Y - 3, -6)
	end, { pole = X.w(30, 10, 60) })
end
SHOTS.comes = {
	d = 4.4,
	near = "the child",
	set = function(X)
		X:stage(14.4, 3.5, true)
		X:only({ "child", "giant" })
		X.set.aimed = true
		-- (the hand is lit from the river, all behind it by the Gate)
		X.key.set(X.w(-37, 47, 3), 3.2, PALE, 30)
		X.rim.set(X.w(-46, 43, -23), 6, BLUE, 22)
		local g = X.p.giant
		-- (bent double under the road, one arm up; then it stands, and leans over it)
		g:cut({ at = F(12, -100, -46) * ry(125), pose = { Torso = rx(-30), Head = rx(20) } })
		holdRoad(X, g, handAt :: any)
		g:grip("R", 1.46, 1.76, X.w(-30, 44, -26), { pole = X.w(-30, 30, -90), ease = "out" })
		g:grip("R", 1.76, 1.88, SIDE(X), { pole = X.w(-30, 60, -90), ease = "in" })
		g:go(1.36, 3.02, F(-3, -20, -35) * ry(125), "io")
		g:key(1.56, 3.08, { Torso = rx(-14), Head = rx(-4) }, "over")
		-- (drawn up; then at the child, the furnace in its chest wide open)
		g:key(3.18, 3.48, { Torso = rx(4) * ry(6), Head = rx(16), Jaw = rx(6) }, "io")
		g:key(3.48, 3.78, { Torso = rx(-13) * ry(-4), Head = rx(7), Jaw = rx(38) }, "over")
		g:go(3.44, 3.84, F(-7, -9, -33) * ry(125), "over")
		local c = X.p.child
		local head = function(): Vector3
			return g:part("Head").Position
		end
		c:cut({ at = on(X, -49.6, -15.6, -78, 0.55), pose = POSE.cling, alive = 1.4, lift = 2 })
		c:reach("L", -1, 0, bar(X, -50, 3.5))
		c:look(-1, 0, X.w(-26, 36, -8)):look(0.18, 0.42, X.w(-31, 44, -7))
		-- (the road jumps: off its feet, down on a knee, both hands on the post)
		c:go(DOWN, DOWN + 0.14, on(X, -49.9, -15.5, -70, 1.7), "out"):go(DOWN + 0.14, DOWN + 0.42, on(X, -50, -15.6, -74, 0.55), "in")
		c:key(DOWN, DOWN + 0.16, POSE.jolt, "out"):key(DOWN + 0.16, DOWN + 0.48, POSE.knee, "over")
		c:reach("R", DOWN + 0.16, DOWN + 0.4, bar(X, -50.3, 2.2), 1.76, 2.1)
		c:look(DOWN + 0.05, DOWN + 0.3, X.w(-38, 34, -6)):look(1.56, 2, head)
		-- (up again without knowing it, and a step back, and another)
		c:key(1.86, 2.4, POSE.awe)
		c:go(2.12, 2.95, on(X, -51.9, -15.2, -76, 0.55), "io", { gait = 0.5, turn = false })
		c:key(3.48, 3.76, POSE.shield, "out")
		c:look(3.48, 3.72, X.w(-60, 36, -8))
	end,
	cam = rail({
		{ 0, V(22.3, 2.7, -14.2), V(-32, 36.6, -9.8), 48, 0 },
		{ 0.66, V(22.5, 2.6, -14.2), V(-32, 37, -9.8), 47, 0 },
		{ 1.75, V(22, 2.2, -14.1), V(-33, 39, -12.6), 52, -1 },
		{ 3.1, V(21.4, 1.9, -13.9), V(-31, 43.8, -16), 63, 1.5 },
		{ 3.8, V(21, 1.7, -13.8), V(-31, 46.4, -16), 67, 2.5 },
		{ 4.4, V(21.4, 1.7, -13.8), V(-31, 46.6, -16), 66, 3 },
	}, { leaf = true }),
	each = function(X, s, _dt)
		X.set:tilt(14.4 + 2.6 * ease("hit", (s - DOWN) / 0.9) + 1 * ease("io", (s - 1.76) / 1))
		X.set:slide(3.5 + 0.9 * ease("out", (s - DOWN - 0.04) / 0.4))
		local at, curl = handAt(s)
		X:putHand(at, curl)
		local g = X.p.giant
		-- the fire in it lights the road as it opens
		local lit = ease("io", (s - 1.86) / 1.2) * 2.4 + ease("out", (s - 3.5) / 0.25) * 9
		X:maw(ease("out", (s - 3.46) / 0.2))
		X.fire.set((g:part("Torso") * F(0, 0, -20)).Position, lit * (0.9 + 0.2 * noise(s * 9, 2)), FIRE, 60)
		-- (the ship's light finds its head)
		local h = X.set.base:PointToObjectSpace(g:part("Head").Position)
		X.set.search.aim(V(70, 120, -60):Lerp(h, ease("io", (s - 1.76) / 1)))
		X.glow.set(X.w(-43, 42.5, -14), ease("out", (s - 3.5) / 0.2) * 4.5 * (0.85 + 0.3 * noise(s * 11, 5)), FIRE, 26)
		local roar = ease("out", (s - 3.52) / 0.2) * (1 - ease("io", (s - 4.2) / 0.4))
		X.gust = V(-46, 6, 8) * roar
		-- the river runs off it: off the hand first, then off its head and shoulders
		X:pour(if s > 1.66 and s < 3.8 then 1 - clamp((s - 3.1) / 0.7, 0, 1) else 0)
		X:drip(if s > 0.12 and s < 1.3 then 1 - clamp((s - 0.9) / 0.4, 0, 1) else 0, at)
	end,
	cues = {
		{ 0.04, function(X)
			X.snd(function(W)
				return W.play("water.boom", X.w(-20, 0, -10), { volume = 1.2, pitch = 0.8 })
			end)
			X.snd(function(W)
				return W.play("water.flow", X.w(-30, 34, -6), { volume = 1, pitch = 1.1 })
			end)
		end },
		{ DOWN, function(X)
			X:jolt(1.7)
			X:stones(V(-34, 35, -6), 16, 20, V(-0.5, 0.9, 0.1))
			X:stones(V(-30, 33, 0), 10, 16, V(-0.2, 0.8, 0.4))
			X:dust(V(-34, 35, -5), 3)
			X.level(1.05, 0.1)
			X.snd(function(W)
				return W.boss("strike", X.w(-32, 38, -10), { voice = "cinderjaw", move = "slam", rank = 6, volume = 1.2 })
			end)
			X.snd(function(W)
				return W.play("boss.crash", X.w(-32, 38, -10), { volume = 1.1 })
			end)
		end },
		{ 1.22, function(X)
			X.snd(function(W)
				return W.play("earth.scrape", X.w(-32, 38, -10), { volume = 1.1, pitch = 0.6 })
			end)
			X:stones(V(-34, 34, -5), 6, 9, V(0.7, 0.6, 0.1))
		end },
		{ 1.88, function(X)
			X:jolt(0.8)
			X:stones(V(-32, 34, -18), 9, 18, V(-0.3, 0.8, 0.3))
			X.snd(function(W)
				return W.play("boss.crash", X.w(-32, 34, -22), { volume = 0.8, pitch = 0.8 })
			end)
			X.snd(function(W)
				return W.play("boss.avalanche", X.w(-10, 10, -36), { volume = 0.9, pitch = 0.8 })
			end)
			X.snd(function(W)
				return W.play("water.flow", X.w(-10, 30, -36), { volume = 1.1, pitch = 0.8 })
			end)
			X.snd(function(W)
				return W.boss("growl", X.w(-10, 40, -36), { voice = "cinderjaw", rank = 6 })
			end)
		end },
		{ 2.5, function(X)
			-- (the cable goes, over its head)
			X.snd(function(W)
				return W.play("chain.rattle", X.w(-24, 62, -18), { volume = 1.2, pitch = 0.5 })
			end)
			X.snd(function(W)
				return W.play("metal.clang", X.w(-24, 62, -18), { volume = 1, pitch = 0.5 })
			end)
		end },
		{ 3.5, function(X)
			X.level(0, 0.3) -- (its roar, and nothing else)
			X:jolt(1.2, 0.8)
			X.snd(function(W)
				return W.boss("roar", X.w(-10, 50, -32), { voice = "cinderjaw", rank = 6, volume = 1.3 })
			end)
			X.snd(function(W)
				return W.play("fire.explode", X.w(-10, 40, -30), { volume = 0.9, pitch = 0.7 })
			end)
		end },
	},
}

-- 4 THE DROP: from inside the helicopter: six of them in its door, black against the Gate. Off they go,
-- and we go through the door after them, over the edge, down past the cable; the first to land breaks
-- the road, the others come down round him, and we stand behind them
local function heliAt(s: number): CFrame
	-- (it hangs in the wind, rears a little lighter as each goes, and turns away)
	local off = ease("in", (s - 1.4) / 2.4)
	return F(-42 + noise(s * 0.6, 1) * 1.2 + off * 30, 140 + sin(s * 1.9) * 0.3 + ease("io", (s - 0.45) / 1.4) * 3 + off * 20, 34 + off * 60) * ry(90 + off * 40) * rz(sin(s * 1.4) * 1.2 + off * 16)
end
local FACE = -56 -- (from the road's middle, toward its head)
local HELD = function(at: number): (CFrame, (number) -> number)
	return handAt(5), function(i: number)
		return 1 + 0.02 * sin(at * 1.3 + i)
	end
end
-- who; z: where on the rail; when each is off, and down; where (x, at = z, up = over the road)
local JUMPS = {
	{ id = "lyra", z = -8.8, off = 0.7, down = 2.98, x = -56.6, at = -13, up = 0.55, yaw = FACE - 40, dive = 14, roll = 0, family = "focus", rise = 3.5,
		wait = { root = { 4, -10, 4 }, neck = { 12, -14, 0 }, ra = { 44, 6, 0 }, la = { 20, 26, 0 }, legs = { 8, 6, -10, 7 } },
		fall = { root = { -8, 0, 0 }, neck = { 14, 0, 0 }, ra = { 96, 30, 0 }, la = { 60, 60, 0 }, rl = { 20, 5 }, ll = { -26, 7 } },
		land = { root = { 26, 0, 0 }, neck = { 0, 0, 0 }, ra = { 70, 20, 0 }, la = { 20, 34, 0 }, legs = { 54, 8, -50, 9 } } },
	{ id = "sable", z = -4.8, off = 0.52, down = 2.58, x = -55.4, at = -6.4, up = 0, yaw = FACE, dive = 74, roll = 0, family = "twohand", rise = 3.35,
		wait = { root = { 10, 12, 0 }, neck = { 12, -12, 0 }, ra = { 26, 22, 0 }, la = { 14, 30, 0 }, legs = { -14, 9, 18, 10 } },
		fall = { root = { 0, 0, 0 }, neck = { -26, 0, 0 }, ra = { -34, 24, 0 }, la = { -30, 26, 0 }, rl = { -10, 5 }, ll = { -22, 6 } },
		land = { root = { 30, -26, 0 }, neck = { 0, 22, 0 }, ra = { 20, 40, 0 }, la = { 62, 10, 0 }, legs = { 64, 12, -54, 12 } } },
	{ id = "tor", z = -1.7, off = 0.42, down = 2.42, x = -50.6, at = -5.2, up = 0, yaw = FACE, dive = 26, roll = 0, family = "shield", rise = 3.55,
		wait = { root = { 16, 6, 0, 0.1 }, neck = { 14, -8, 0 }, ra = { 14, 24, 0 }, la = { 46, -8, 0 }, legs = { 18, 9, -16, 10 } },
		fall = { root = { 10, 0, 0 }, neck = { -16, 0, 0 }, ra = { -20, 34, 0 }, la = { 92, -26, 0 }, rl = { 34, 9 }, ll = { -16, 10 } },
		land = { root = { 34, 14, 0 }, neck = { 10, -8, 0 }, ra = { -24, 34, 0 }, la = { 66, -26, 0 }, legs = { 66, 9, -60, 11 } } },
	{ id = "vesper", z = 1.7, off = 0.58, down = 2.7, x = -48.6, at = 1.2, up = 0, yaw = FACE - 8, dive = 80, roll = 360, family = "dual", rise = 3.45,
		wait = { root = { 30, -8, 0, 0.7 }, neck = { -10, 10, 0 }, ra = { 6, 26, 0 }, la = { 30, 20, 0 }, legs = { 46, 13, -36, 13 } },
		fall = { root = { 18, 0, 0 }, neck = { -20, 0, 0 }, ra = { -52, 20, 0 }, la = { -52, 20, 0 }, rl = { 40, 6 }, ll = { 16, 8 } },
		land = { root = { 46, 12, 0 }, neck = { -20, -8, 0 }, ra = { -46, 30, 0 }, la = { 74, 4, 0 }, legs = { 62, 16, -50, 14 } } },
	{ id = "ione", z = 5, off = 0.76, down = 3.24, x = -53, at = 5.6, up = 0, yaw = FACE, dive = 20, roll = 0, soft = true, family = "staff", rise = 3.75,
		wait = { root = { -2, 10, -3 }, neck = { 10, 12, 0 }, ra = { 40, 14, 0 }, la = { 12, 20, 0 }, legs = { 10, 6, -12, 7 } },
		fall = { root = { -10, 0, 0 }, neck = { 16, 0, 0 }, ra = { 104, 26, 0 }, la = { 44, 66, 0 }, rl = { 14, 4 }, ll = { -22, 6 } },
		land = { root = { 10, 0, 0 }, neck = { -6, 0, 0 }, ra = { 80, 20, 0 }, la = { 30, 50, 0 }, legs = { 20, 5, -24, 7 } } },
	{ id = "redline", z = 8.3, off = 0.64, down = 2.84, x = -40.6, at = 4.4, up = 8.9, yaw = FACE + 6, dive = 34, roll = 20, family = "bow", rise = 3.25,
		wait = { root = { 12, 26, 0, 0.2 }, neck = { 10, -20, 0 }, ra = { 24, 26, 0 }, la = { 34, 30, 0 }, legs = { 26, 9, -22, 10 } },
		fall = { root = { -8, 24, 0 }, neck = { -4, -22, 0 }, ra = { 60, 62, 0 }, la = { 70, 48, 0 }, rl = { 46, 8 }, ll = { -30, 9 } },
		land = { root = { 26, 40, 0 }, neck = { -6, -38, 0 }, ra = { 40, 10, 0 }, la = { 72, 16, 0 }, legs = { 50, 12, -46, 12 } } },
}
OpeningFilm.JUMPS = JUMPS
local function jump(X: any, q: any, look: any)
	local p = X.p[q.id]
	if not p then
		return
	end
	local function skid(s: number): Vector3
		return (heliAt(s) * F(4.6, -6.1, q.z)).Position
	end
	p:cut({ at = function(s: number)
		return F(skid(s))
	end, pose = q.wait, alive = 1.5, lift = 1.5 })
	-- (down on the knees first, then out)
	p:key(q.off - 0.26, q.off - 0.03, { root = { 26, 0, 0, 0.5 }, legs = { 44, 9, -30, 10 } }, "io")
	p:key(q.off - 0.03, q.off + 0.14, { root = { -6, 0, 0 }, rl = { -14, 6 }, ll = { -30, 7 } }, "out")
	p:key(q.off + 0.18, q.off + 0.6, q.fall, "io")
	local from = skid(q.off)
	p:along(q.off, q.down, function(u: number): CFrame
		local to = X.set:deckAt(q.x, q.at).Position + V(0, q.up, 0)
		-- (a step up and out, and then it is a fall; hers stops being one near the ground)
		local function high(k: number): number
			return from.Y + 6 * k - (6 + from.Y - to.Y) * k * k
		end
		local y = high(u)
		if q.soft and u > 0.72 then
			y = mix(high(0.72), to.Y, 1 - (1 - (u - 0.72) / 0.28) ^ 2.6)
		end
		local tip = q.dive * sin(clamp(u / 0.9, 0, 1) ^ 0.8 * math.pi)
		local roll = q.roll * (if q.roll > 90 then ease("io", (u - 0.15) / 0.6) else sin(u * math.pi))
		return F(mix(from.X, to.X, u), y, mix(from.Z, to.Z, u)) * ry(mix(0, q.yaw, ease("io", u))) * F(0, 3, 0) * rx(-tip) * rz(roll) * F(0, -3, 0)
	end)
	-- the ground: all the way down, a moment of it, and up into the way each of them stands
	p:key(q.down - 0.12, q.down - 0.01, { root = { 6, 0, 0 }, rl = { 14, 8 }, ll = { -8, 9 } }, "io")
	p:key(q.down - 0.01, q.down + 0.09, q.land, "out")
	p:key(q.rise, q.rise + 0.5, X.stance(q.family), "over")
	p:look(q.down + 0.2, q.down + 0.5, look)
end
SHOTS.drop = {
	d = 4.4,
	near = "the door's post, then the cable",
	set = function(X)
		X:stage(17.2, 4.4, true)
		X:only({ "child", "giant", "tor", "sable", "vesper", "redline", "ione", "lyra" })
		X:auras(0)
		X.set.aimed = true
		X.set.heli.inside = true
		X:crackUp(0)
		local g = X.p.giant
		g:cut({ at = F(-7, -18, -32) * ry(125), pose = { Torso = rx(-12), Head = rx(4), Jaw = rx(12) } })
		holdRoad(X, g, function()
			return (handAt(5))
		end)
		g:grip("R", -1, 0, SIDE(X), { pole = X.w(-30, 60, -90) })
		-- (it hears them, and its head follows them down)
		g:key(0.5, 1.2, { Torso = rx(-4), Head = rx(34) * ry(8) }, "io")
		g:key(1.5, 2.6, { Torso = rx(-9), Head = rx(2) }, "io")
		g:key(2.7, 3, { Torso = rx(-3), Head = rx(10) }, "out"):key(3.4, 3.95, { Torso = rx(-17), Head = rx(4), Jaw = rx(26) }, "over")
		local head = function(): Vector3
			return g:part("Head").Position
		end
		for _, q in JUMPS do
			jump(X, q, head)
		end
		-- (one looks along the row to him, he nods, and he's the first to go)
		local tor, sable = X.p.tor, X.p.sable
		if tor and sable then
			sable:look(-1, 0, function(): Vector3
				return tor:point("head")
			end)
			sable:look(0.34, 0.52, X.w(-50, 40, -6))
			tor:key(0.06, 0.16, { neck = { 30, -6, 0 } }):key(0.16, 0.26, { neck = { 10, -6, 0 } })
		end
		local c = X.p.child
		c:cut({ at = on(X, -52, -15.2, -84, 0.55), pose = POSE.shield, alive = 1.4, lift = 1.4 })
		c:reach("L", -1, 0, bar(X, -52.4, 3.5))
		c:key(2.6, 3, POSE.knee)
		c:look(2.62, 2.9, function()
			return X.w(-50.6, 41, -5.2)
		end)
		c:look(3.3, 3.6, function(): Vector3
			return if X.p.lyra then X.p.lyra:point("head") else X.w(-54, 42, -11)
		end)
	end,
	cam = rail({
		{ 0, V(-41.8, 137, 40.8), V(-41, 132, 0), 57, 0 },
		{ 0.6, V(-41.8, 137.2, 39.6), V(-41.4, 130, 0), 57, 0 },
		{ 1.08, V(-45.4, 140, 29), V(-46.6, 92, 6), 62, -5 },
		{ 1.7, V(-48.4, 125, 23), V(-50.4, 36, -1), 66, -9 },
		{ 2.36, V(-53, 79, 16), V(-51.4, 36, -4.5), 62, -3 },
		{ 2.98, V(-63.6, 42.6, 6), V(-42, 43, -7), 60, 1 },
		{ 4.4, V(-62.8, 41.8, 5.2), V(-37, 45.4, -10.6), 56, 2 },
	}, { low = 1 }),
	each = function(X, s, dt)
		X.set.heli:place(heliAt(s), dt)
		X:chop(dt, if s < 1.2 then 0.5 else 0)
		X.set:tilt(17.2 + 0.9 * ease("hit", (s - 2.42) / 0.8))
		local at, curl = HELD(s)
		X:putHand(at, curl)
		local g = X.p.giant
		local chest = g:part("Torso") * F(0, 2, -18)
		X.fire.set(chest.Position, 3.4 * (0.9 + 0.2 * noise(s * 9, 2)), FIRE, 60)
		X:maw(0.3 + 0.5 * ease("io", (s - 3.4) / 0.4))
		X.set.search.aim(X.set.base:PointToObjectSpace(g:part("Head").Position))
		if s < 1.5 then
			-- (the red light of the door on their backs, the Gate on the rest of them)
			X.glow.set((X.set.base * heliAt(s) * F(-0.5, -0.5, 0)).Position, 1.1 * (1 - ease("io", (s - 0.8) / 0.6)), rgb(255, 84, 60), 18)
			X.rim.set((X.set.base * heliAt(s) * F(12, 0, 0)).Position, 4, BLUE, 26)
		else
			X.key.set(X.w(-56, 49, 8), ease("io", (s - 1.8) / 0.5) * 3, PALE, 30)
			X.rim.set(X.w(-47, 46, -24), 6, BLUE, 28)
			X.glow.set(X.w(-42, 43, -8), ease("io", (s - 2) / 0.6) * 2.6 * (0.9 + 0.2 * noise(s * 10, 5)), FIRE, 24)
		end
		-- (each leaves a thread of light in their own colour on the way down)
		X:auras(ease("io", (s - 0.6) / 0.4) * (1 - ease("io", (s - 2.6) / 0.6)))
		-- (the air tears at them all the way down)
		local fast = ease("io", (s - 0.7) / 0.6) * (1 - ease("io", (s - 2.2) / 0.4))
		X.gust = V(0, 26 * fast, if s < 0.9 then 10 else 0)
		X:crackUp(ease("out", (s - 2.42) / 0.24))
	end,
	cues = {
		{ 0, function(X)
			X.snd(function(W)
				return W.play("nightWind", nil, { volume = 1.2 })
			end)
		end },
		{ 0.44, function(X)
			-- (the choir comes in as they let go)
			X.leap(0, "choir")
			X.level(1.15, 0.25)
			X.snd(function(W)
				return W.play("heavy.whoosh", nil, { volume = 0.7, pitch = 0.75 })
			end)
		end },
		{ 1.1, function(X)
			X.snd(function(W)
				return W.play("heavy.whoosh", nil, { volume = 0.9, pitch = 0.55 })
			end)
		end },
		{ 1.95, function(X)
			X.snd(function(W)
				return W.play("chain.rattle", X.w(-52, 80, 17), { volume = 0.9, pitch = 0.6 })
			end)
		end },
		{ 2.42, function(X)
			X:jolt(1.5)
			local at = V(-50.6, 35.4, -5.2)
			X:stones(at, 18, 17, V(0, 1, 0))
			X:dust(at, 3.2)
			X.fx:ring(X.w(at.X, at.Y + 0.3, at.Z), WARM, 15, 0.6)
			X.snd(function(W)
				return W.play("shield.bang", X.w(at.X, 36, at.Z), { volume = 1.3, pitch = 0.7 })
			end)
			X.snd(function(W)
				return W.play("boss.boom", X.w(at.X, 36, at.Z), { volume = 1 })
			end)
			X.snd(function(W)
				return W.play("earth.crack", X.w(at.X, 36, at.Z), { volume = 1.1 })
			end)
		end },
		{ 2.6, function(X)
			X:jolt(0.7)
			X:dust(V(-55.6, 37, -7.6), 1.6)
			X.fx:sparks(X.w(-55, 37.4, -7), rgb(255, 200, 120), 8, 22, 0.4, V(-0.6, 0.6, 0.3))
			X.snd(function(W)
				return W.play("metal.clang", X.w(-55.6, 37, -7.6), { volume = 1, pitch = 0.8 })
			end)
		end },
		{ 2.74, function(X)
			X.snd(function(W)
				return W.step("stone", X.w(-48.6, 36, 1.2), { run = true, weight = 0.6 })
			end)
		end },
		{ 2.86, function(X)
			X:jolt(0.45)
			X.snd(function(W)
				return W.play("boss.metal", X.w(-40.6, 41, 4.4), { volume = 0.7, pitch = 1.3 })
			end)
		end },
		{ 3.02, function(X)
			X:dust(V(-54.4, 37.4, -12.4), 1)
			X.snd(function(W)
				return W.step("stone", X.w(-54.4, 38, -12.4), { run = true, weight = 0.7 })
			end)
		end },
		{ 3.2, function(X)
			X.fx:ring(X.w(-53, 36.6, 6), rgb(190, 150, 255), 7, 0.7)
			X.snd(function(W)
				return W.play("cine.shimmer", X.w(-53, 39, 6), { volume = 0.7 })
			end)
		end },
		{ 3.5, function(X)
			X.snd(function(W)
				return W.boss("growl", X.w(-14, 50, -28), { voice = "cinderjaw", rank = 6, volume = 1.1 })
			end)
		end },
	},
}

-- 5 to 9 are files of their own
do
	local kit = { rail = rail, on = on, bar = bar, handAt = handAt, HELD = HELD, holdRoad = holdRoad, SIDE = SIDE }
	Fight.add(OpeningFilm, kit)
	Morning.add(OpeningFilm, kit)
	OpeningScore.join(SHOTS)
end

-- (a second number: that shot is entered so many seconds late)
local ORDER: { [string]: { any } } = {
	full = { { "river" }, { "bus" }, { "comes" }, { "drop" }, { "hold" }, { "freeze" }, { "climb" }, { "arrow" }, { "cut" }, { "promise" }, { "you" }, { "crane" }, { "leap" }, { "name" } },
	short = { { "you", 0.5 }, { "crane", 0.9 }, { "leap", 0.2 }, { "name", 0.1 } },
}
function OpeningFilm.plan(pref: string?): any
	local list, t = {}, 0
	for _, e in ORDER[if pref == "full" then "full" else "short"] do
		local s, from = SHOTS[e[1]], e[2] or 0
		table.insert(list, { id = e[1], at = t, d = s.d - from, from = from, near = s.near, says = s.says })
		t += s.d - from
	end
	return { shots = list, length = t }
end

-- ── the film ────────────────────────────────────────────────────────────────
local function quiet() end
function OpeningFilm.new(o: any): any
	local self: any = setmetatable({
		set = o.set, cast = o.cast, folder = o.folder, lite = o.lite == true, calm = o.calm == true,
		snd = o.snd or quiet, film = o.film or quiet, ui = o.ui or quiet, level = o.level or quiet, leap = o.leap or quiet, say = o.say or quiet, wash = o.wash or quiet,
		night = o.pref == "full",
		plan = OpeningFilm.plan(o.pref), p = {}, t = 0, now = 0, s = 0, cueAt = 1, shake = 0, die = 5, gust = V(0, 0, 0),
		rng = Random.new(41), air = {}, airAt = 0, time = 0, slow = 1,
	}, Film)
	self.fx = StageFx.new(o.folder, { lite = self.lite })
	-- the lamps: on the face, behind it, and what the picture needs besides
	self.key = self.fx:lamp(PALE, 16, 0)
	self.rim = self.fx:lamp(BLUE, 16, 0)
	self.glow = self.fx:lamp(FIRE, 20, 0)
	self.pool = self.fx:lamp(PALE, 40, 0)
	self.fire = self.fx:lamp(FIRE, 60, 0)
	local base = self.set.base
	local function wind(t: number): Vector3
		-- (off the river, in gusts)
		return V(-7 - noise(t * 0.6, 4) * 9, 0, 4 + noise(t * 0.8, 9) * 7) + self.gust
	end
	-- (a point of the set's, in the world)
	self.w = function(x: number, y: number, z: number): Vector3
		return (base * F(x, y, z)).Position
	end
	-- (how each kind of weapon is held: client/PlayerAnim's own stances, feet on the ground)
	self.stance = function(family: string): any
		local PA = require(script.Parent:WaitForChild("PlayerAnim")) :: any
		local st = PA.STANCES[family] or PA.STANCES.blade
		return { root = st.root, neck = st.neck, ra = st.ra, la = st.la, legs = { st.rl[1], st.rl[2], st.ll[1], st.ll[2] }, plant = 1, aim = { 0, 0, 0 } }
	end
	-- (the giants first: the others look at them, and hold on to what they shake)
	self.order, self.motes = {}, {}
	self.join = function()
		for id, a in self.cast do
			if self.p[id] then
				continue
			end
			local p = if a.person then Acting.person(a, base, wind) else Acting.giant(a, base)
			self.p[id] = p
			table.insert(self.order, if a.person then #self.order + 1 else 1, p)
			for _, d in if a.person then a.model:GetDescendants() else {} do
				if d:IsA("ParticleEmitter") and d.Parent and d.Parent:IsA("Attachment") and d.Rate > 0 then
					table.insert(self.motes, { pe = d, rate = d.Rate })
				end
			end
		end
	end
	self.join()
	self.falls = {}
	self:pieces()
	return self
end

-- (what flies in it, made before the first frame: stones, and the water off the giant)
function Film:pieces()
	local f = Instance.new("Folder")
	f.Name = "Pieces"
	f.Parent = self.folder
	self.bits = f
	if not self.night then
		return -- (the morning needs none of it)
	end
	local set = self.set
	for i = 1, if self.lite then 22 else 46 do
		local c = if i % 3 == 0 then rgb(52, 54, 60) elseif i % 3 == 1 then rgb(112, 114, 120) else rgb(84, 86, 94)
		local s = 0.4 + self.rng:NextNumber() ^ 2.2 * 1.3
		local p = set:part(f, V(s * self.rng:NextNumber(0.5, 1.2), s * self.rng:NextNumber(0.6, 1), s * self.rng:NextNumber(0.9, 2)), F(0, -400, 0), c, M.Slate, { Name = "Stone", Shape = Enum.PartType.Wedge })
		table.insert(self.air, { p = p, size = p.Size })
	end
	-- the river running off its head and arms
	self.falls = {}
	for i = 1, if self.lite then 3 else 6 do
		local host = set:part(f, V(9, 0.4, 7), F(0, -400, 0), PALE, M.SmoothPlastic, { Name = "Fall", Transparency = 1 })
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		pe.Color = ColorSequence.new(rgb(176, 210, 250))
		pe.LightEmission, pe.LightInfluence = 0.35, 0.4
		pe.Rate = 0
		pe.Lifetime = NumberRange.new(0.7, 1.2)
		pe.Speed = NumberRange.new(2, 8)
		pe.EmissionDirection = Enum.NormalId.Bottom
		pe.SpreadAngle = Vector2.new(24, 24)
		pe.Acceleration = V(0, -70, 0)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 5) })
		pe.Squash = NumberSequence.new(1.6)
		pe.Orientation = Enum.ParticleOrientation.VelocityParallel
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
		pe.Parent = host
		self.falls[i] = { host = host, pe = pe }
	end
	local host = set:part(f, V(26, 9, 4), F(0, -400, 0), FIRE, M.SmoothPlastic, { Name = "Furnace", Transparency = 1 })
	local function out(texture: string, life: number, speed: number, size: NumberSequence, clear: number): ParticleEmitter
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = texture
		pe.Color = ColorSequence.new(rgb(255, 214, 120), rgb(255, 92, 24))
		pe.LightEmission, pe.LightInfluence, pe.Brightness = 1, 0, 2
		pe.Rate = 0
		pe.Lifetime = NumberRange.new(life * 0.6, life)
		pe.Speed = NumberRange.new(speed * 0.5, speed)
		pe.EmissionDirection = Enum.NormalId.Front
		pe.SpreadAngle = Vector2.new(24, 24)
		pe.Acceleration = V(0, 14, 0)
		pe.Size = size
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, clear), NumberSequenceKeypoint.new(1, 1) })
		pe.Parent = host
		return pe
	end
	self.furnace = {
		host = host,
		fire = out("rbxasset://textures/particles/fire_main.dds", 0.7, 26, NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 13) }), 0.35),
		embers = out("rbxasset://textures/particles/fire_sparks_main.dds", 1.3, 48, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0.3) }), 0),
	}
	self:makeHand()
	self:makeCracks()
	Fight.pieces(self)
end

-- WHERE THE FIRST OF THEM LANDED: the road broken in rays from it, its plates thrown up in a ring
function Film:makeCracks()
	local set, r = self.set, self.rng
	local m = Instance.new("Folder")
	m.Name = "Cracks"
	m.Parent = self.bits
	local list: { any } = {}
	local x0, z0 = (-50.6 - Set.HINGE) / cos(rad(17.6)), -5.2
	local n = if self.lite then 6 else 10
	for i = 1, n do
		local a = i / n * math.pi * 2 + r:NextNumber(-0.2, 0.2)
		local at, w = V(x0, 0.07, z0), r:NextNumber(0.7, 1.1)
		for k = 1, if self.lite then 2 else 3 do
			-- (each piece a sliver, thinner than the one before and a little off its way)
			local long = r:NextNumber(2.6, 4.6)
			local to = at + V(cos(a), 0, sin(a)) * long
			local p = set:part(m, V(0.1, w, long), F(0, -400, 0), rgb(12, 13, 16), M.Slate, { Name = "Crack", Shape = Enum.PartType.Wedge })
			table.insert(list, { p = p, at = CFrame.lookAt((at + to) / 2, at) * rz(90), size = V(0.1, w, long), from = (k - 1) * 0.28 })
			at, w = to - V(cos(a), 0, sin(a)) * 0.3, w * 0.62
			a += r:NextNumber(-0.5, 0.5)
		end
	end
	for i = 1, if self.lite then 5 else 9 do
		local a = i / (if self.lite then 5 else 9) * math.pi * 2 + r:NextNumber(-0.2, 0.2)
		local far = r:NextNumber(3.4, 4.8)
		local size = V(r:NextNumber(2, 3.4), r:NextNumber(0.9, 1.5), r:NextNumber(2, 3.2))
		local p = set:part(m, size, F(0, -400, 0), rgb(58, 60, 66), M.Asphalt, { Name = "Plate", Shape = Enum.PartType.Wedge })
		table.insert(list, { p = p, at = F(x0 + cos(a) * far, 0.1, z0 + sin(a) * far) * A(0, -a - math.pi / 2, 0) * rx(r:NextNumber(4, 20)), up = true, from = 0.1 })
	end
	self.cracks = list
	self.cracked = -1
end
function Film:crackUp(k: number)
	local angle = self.set.angle
	if k == self.cracked and (angle == self.crackAngle or k <= 0) then
		return
	end
	self.cracked, self.crackAngle = k, angle
	local road = self.set.base * self.set:hang(angle)
	local parts, cfs = {}, {}
	for _, e in self.cracks do
		local u = clamp((k - e.from) / (1 - e.from), 0, 1)
		table.insert(parts, e.p)
		if u <= 0 then
			table.insert(cfs, F(0, -400, 0))
		elseif e.up then
			table.insert(cfs, road * e.at * F(0, (u - 1) * 2, 0))
		else
			e.p.Size = V(e.size.X, e.size.Y * u, e.size.Z)
			table.insert(cfs, road * e.at)
		end
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- THE HAND: the model's own is a closed fist, and what takes hold of a road has four fingers and a thumb.
-- Columns of the same black stone, six-sided, a round joint between each two and the fire showing there.
-- It lies in the hanging road's own space (x along it, y up from it), so it goes where the road goes
local FINGERS = {
	-- z, how thick, each piece's length, how far back it starts
	{ -11.4, 3.5, { 5.4, 5, 4.4 }, 0.6 },
	{ -7.6, 3.9, { 6.4, 5.8, 4.8 }, 0 },
	{ -3.7, 3.9, { 6.2, 5.6, 4.8 }, 0.1 },
	{ -0.2, 3.3, { 5, 4.4, 4 }, 0.9 },
}
local THUMB = { -14.8, 4, { 5.2, 4.8 }, 3 }
-- (each piece's angle from flat, up is positive: spread open in the air, and closed on the road)
local OPEN, SHUT = { 78, 44, 12 }, { 24, -16, -62 }
function Film:makeHand()
	local set = self.set
	local m = Instance.new("Model")
	m.Name = "Hand"
	m.Parent = self.bits
	local stone, dark, hot = rgb(104, 98, 106), rgb(76, 72, 82), rgb(255, 128, 36)
	local far = F(0, -400, 0)
	local function finger(q: any): any
		local f: any = { z = q[1], back = q[4], long = q[3], bones = {} }
		for i, long in q[3] do
			local d = q[2] * (1.1 - i * 0.12)
			local bone: any = { sides = {} }
			-- (three slabs across each other: a six-sided column)
			for _ = 1, 3 do
				table.insert(bone.sides, set:part(m, V(long, d * 0.866, d * 0.5), far, stone, M.Basalt, { Name = "Finger", CastShadow = true }))
			end
			bone.joint = set:ball(m, V(0, -400, 0), d * 1.12, if i == 1 then stone else dark, M.Basalt, { Name = "Finger" })
			if i < 3 or not self.lite then
				-- (a crack down its back with the fire in it: a long thin round thing, half sunk)
				bone.glow = set:part(m, V(long * 0.72, 0.5, d * 0.26), far, hot, M.Neon, { Name = "Seam" })
				bone.up = d * 0.46
				local round = Instance.new("SpecialMesh")
				round.MeshType = Enum.MeshType.Sphere
				round.Parent = bone.glow
			end
			f.bones[i] = bone
		end
		local d = q[2] * 0.56
		f.claw = set:part(m, V(d * 2.4, d, d), far, rgb(58, 54, 62), M.SmoothPlastic, { Name = "Claw", Reflectance = 0.12 })
		local round = Instance.new("SpecialMesh")
		round.MeshType = Enum.MeshType.Sphere
		round.Parent = f.claw
		return f
	end
	local hand: any = { list = {}, model = m }
	for _, q in FINGERS do
		table.insert(hand.list, finger(q))
	end
	hand.thumb = finger(THUMB)
	-- the back of it, where they come together
	hand.palm = {}
	for i, q in { { 3.4, -1.4, -9.4, 7.6 }, { 3.6, -1.2, -5.6, 8.4 }, { 3.4, -1.4, -1.8, 7.4 }, { 5.4, -3.6, -13, 6.6 } } do
		local b = set:ball(m, V(0, -400, 0), q[4], if i % 2 == 0 then dark else stone, M.Basalt, { Name = "Palm" })
		table.insert(hand.palm, { b, F(q[1], q[2], q[3]) })
	end
	self.hand = hand
end
-- at: where its knuckles are (the road's space); curl: how far each finger is shut, 0 to 1, the thumb last
function Film:putHand(at: CFrame?, curl: (number) -> number)
	local hand = self.hand
	if not at then
		if hand.there then
			hand.there = false
			hand.model.Parent = nil
		end
		return
	end
	if not hand.there then
		hand.there = true
		hand.model.Parent = self.bits
	end
	local road = self.set.base * self.set:hang(self.set.angle) * at
	if not hand.cut then
		hand.kept = road -- (where it lay before anything was cut)
	end
	local parts, cfs = {}, {}
	local function put(p: BasePart?, cf: CFrame)
		if p then
			table.insert(parts, p)
			table.insert(cfs, road * cf)
		end
	end
	local function lay(f: any, c: number, yaw: number)
		local spot = F(f.back, 0, f.z) * ry(yaw)
		local p = Vector3.zero
		for i, bone in f.bones do
			local a = rad(mix(OPEN[i], SHUT[i], c))
			local d = V(-cos(a), sin(a), 0)
			local q = p + d * f.long[i]
			-- (its length runs along -X, its top stays up)
			local cf = spot * F((p + q) / 2) * A(0, 0, -a)
			for k, side in bone.sides do
				put(side, cf * A(rad(k * 60), 0, 0))
			end
			put(bone.joint, spot * F(p))
			if bone.glow then
				put(bone.glow, cf * F(0, bone.up, (i % 2 - 0.5) * 0.7) * A(0, rad((i % 2 - 0.5) * 16), 0))
			end
			p = q
			if i == #f.bones then
				put(f.claw, spot * F(p + d * 0.4) * A(0, 0, -a + 0.2))
			end
		end
	end
	for i, f in hand.list do
		lay(f, curl(i), (i - 2.5) * 4)
	end
	lay(hand.thumb, curl(5), -24)
	for _, e in hand.palm do
		put(e[1], e[2])
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- ── what a shot asks for ────────────────────────────────────────────────────
function Film:stage(tilt: number, slid: number, parted: boolean?)
	self.set:tilt(tilt)
	self.set:slide(slid)
	self.set:snap(parted == true)
	self:putHand(nil, quiet :: any)
end
-- a place in the hanging road's own space (x from its hinge), in the world
function Film:leaf(x: number, y: number, z: number): Vector3
	return (self.set.base * self.set:hang(self.set.angle) * F(x, y, z)).Position
end
-- who is in this one; the rest wait in the wings
local function whole(model: Model): boolean
	local ok, yes = pcall(function()
		return (require(script.Parent:FindFirstChild("FigureReady") :: any) :: any).ready(model)
	end)
	return not ok or yes == true
end
function Film:only(ids: { string })
	local yes = {}
	for _, id in ids do
		yes[id] = true
	end
	for id, p in self.p do
		-- (one of the crowd who isn't dressed yet isn't missed)
		if yes[id] and (p.ready or string.sub(id, 1, 5) ~= "crowd" or whole(p.a.model)) then
			p.ready = true
			p:show()
		else
			p:hide()
		end
	end
end
function Film:jolt(k: number, die: number?)
	if k >= self.shake then
		self.shake, self.die = k, 5 * (die or 1)
	end
end
-- stones thrown from a place in the set, falling as stones do
-- (size: chips of what's hit, not lumps of the road, where the lens is right there)
function Film:stones(at: Vector3, n: number, speed: number, dir: Vector3, size: number?)
	local r = self.rng
	for _ = 1, if self.lite then math.ceil(n * 0.5) else n do
		self.airAt = self.airAt % #self.air + 1
		local e = self.air[self.airAt]
		local d = (dir.Unit + r:NextUnitVector() * 0.55).Unit
		e.t0 = self.time
		e.at = at + V(r:NextNumber(-3, 3), r:NextNumber(-0.6, 0.6), r:NextNumber(-3, 3))
		e.v = d * speed * r:NextNumber(0.5, 1.2)
		e.spin = V(r:NextNumber(-7, 7), r:NextNumber(-7, 7), r:NextNumber(-7, 7))
		local s = r:NextNumber(0.6, 1.3) * clamp(speed / 14, 0.6, 1.5)
		e.p.Size = e.size * s * (size or 1)
	end
end
function Film:dust(at: Vector3, size: number)
	self.fx:dust((self.set.base * F(at)).Position, size)
end
-- the bus's belly on the broken edge: a spray of sparks while it moves
function Film:grind(dt: number)
	self.grindAt = (self.grindAt or 0) - dt
	if self.grindAt > 0 then
		return
	end
	self.grindAt = 0.045
	local edge = self.set:deckAt(-27.4, 0).Position
	for _, z in { 1.6, 7 } do
		self.fx:sparks((self.set.base * F(edge.X, edge.Y + 0.5, z)).Position, rgb(255, 190, 90), 4, 26, 0.42, V(-0.5, 0.55, if z < 4 then -0.7 else 0.7))
	end
end
-- (the furnace in its chest: fire and embers out of it, 0 to 1)
function Film:maw(k: number)
	local e, g = self.furnace, self.p.giant
	if k > 0.02 and g then
		e.host.CFrame = g:part("Torso") * F(0, -3, -12)
		e.fire.Rate, e.embers.Rate = 34 * k, 40 * k
	elseif e.fire.Rate > 0 then
		e.fire.Rate, e.embers.Rate = 0, 0
	end
end
function Film:pour(k: number)
	local g = self.p.giant
	for i, e in self.falls do
		if k > 0.02 and g then
			local head, chest = g:part("Head"), g:part("Torso")
			local at = if i <= 2 then (head * F((i - 1.5) * 9, 2, -4)).Position elseif i <= 4 then (chest * F((i - 3.5) * 50, 9, -4)).Position else (chest * F((i - 5.5) * 24, 4, -14)).Position
			e.host.CFrame = F(at)
			e.pe.Rate = 46 * k
		elseif e.pe.Rate > 0 then
			e.pe.Rate = 0
		end
	end
end

-- (and off the hand as it comes up)
function Film:drip(k: number, at: CFrame)
	local e = self.falls[1]
	if k > 0.02 then
		e.host.CFrame = self.set.base * self.set:hang(self.set.angle) * at * F(0, 2, -6)
		e.pe.Rate = 60 * k
	end
end

-- (what glows round each of them: `k` of it)
function Film:auras(k: number)
	if k == self.aura then
		return
	end
	self.aura = k
	for _, e in self.motes do
		e.pe.Rate = e.rate * k
	end
end
-- (its rotor: a beat of air, five a second)
function Film:chop(dt: number, volume: number)
	self.chopAt = (self.chopAt or 0) - dt
	if self.chopAt <= 0 and volume > 0.02 then
		self.chopAt = 0.19
		self.snd(function(W)
			return W.play("heavy.whoosh", nil, { volume = volume * 0.4, pitch = 0.42 })
		end)
	end
end

-- ── every frame ─────────────────────────────────────────────────────────────
function Film:start(id: string?)
	self.now, self.t, self.over = 0, 0, false
	for i, s in self.plan.shots do
		if s.id == id then
			self.now, self.t = i - 1, s.at
		end
	end
	self:cut()
end
function Film:cut()
	self.now += 1
	local s = self.plan.shots[self.now]
	self.shot, self.at, self.id = SHOTS[s.id], s, s.id
	self.join() -- (who has come since: the crowd is still arriving while the film plays)
	for _, p in self.order do
		if p.stowed then
			p.stowed = nil
			p.a:sheathe(false)
		end
	end
	self.cueAt, self.s = 1, s.from
	self.said, self.washed = false, false
	self.say(nil)
	self.gust, self.shake, self.slow = V(0, 0, 0), 0, 1
	for _, l in { self.key, self.rim, self.glow, self.fire } do
		l.off()
	end
	self.pool.off()
	self:auras(1)
	if self.night then
		self:pour(0)
		self:maw(0)
		self.falls[1].pe.Rate = 0
		Fight.clear(self)
	end
	self.set.aimed = false
	if self.set.search then
		self.set.search.dim(1)
	end
	if self.set.heli then
		self.set.heli.inside = nil
	end
	self.shot.set(self)
	-- (everybody in place before anything asks where they are)
	for _, p in self.order do
		if not p.a.hidden and not p.a.dead then
			p:step(s.from, 0)
		end
	end
	-- (entered late: only what starts with the shot itself is heard)
	local cues = self.shot.cues
	while s.from > 0 and cues[self.cueAt] and cues[self.cueAt][1] < s.from do
		if cues[self.cueAt][1] <= 0 then
			cues[self.cueAt][2](self)
		end
		self.cueAt += 1
	end
end

function Film:lens(): (CFrame, number)
	local eye, to, fov, lean = self.shot.cam(self, clamp(self.s, 0, self.shot.d))
	local cf = CFrame.lookAt(eye, to) * A(0, 0, rad(-(lean or 0)))
	local k = self.shake
	if k > 0.01 and not self.calm then
		local t = self.time
		local s = math.min(k, 1.8) * 0.2
		cf *= F(noise(t * 17, 1) * s, noise(2, t * 19) * s, 0) * A(noise(t * 15, 3) * s * 0.05, noise(5, t * 14) * s * 0.03, noise(t * 13, 7) * s * 0.07)
	end
	return self.set.base * cf, fov
end

function Film:step(real: number): (CFrame, number, string, boolean)
	local dt = math.min(real, 0.1) * self.slow
	self.t += dt
	self.time += dt
	while self.now < #self.plan.shots and self.t >= self.plan.shots[self.now + 1].at - 1e-4 do
		self:cut()
	end
	local s = self.t - self.at.at + self.at.from
	self.s = s
	local says = self.at.says
	if says and not self.said and s >= says[1] then
		self.said = true
		self.say(says[2])
	end
	local white = self.shot.wash
	if white and not self.washed and s >= self.shot.d - white then
		self.washed = true
		self.wash(white)
	end
	local cues = self.shot.cues
	while cues and cues[self.cueAt] and s >= cues[self.cueAt][1] do
		local fn = cues[self.cueAt][2]
		self.cueAt += 1
		fn(self)
	end
	if self.shot.each then
		self.shot.each(self, s, dt)
	end
	for _, p in self.order do
		if not p.a.hidden and not p.a.dead then
			p:step(s, dt)
		end
	end
	-- (stones in the air)
	local parts, cfs = {}, {}
	for _, e in self.air do
		if e.t0 then
			local age = self.time - e.t0
			local at = e.at + e.v * age + V(0, -48 * age * age, 0)
			if age > 3 or at.Y < -3 then
				e.t0 = nil
				at = V(0, -400, 0)
			end
			table.insert(parts, e.p)
			table.insert(cfs, self.set.base * F(at) * A(e.spin.X * age, e.spin.Y * age, e.spin.Z * age))
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	self.shake *= math.exp(-dt * self.die)
	local cf, fov = self:lens()
	self.set:step(dt, cf.Position)
	return cf, fov, self.id, self.t >= self.plan.length
end

function Film:destroy()
	for _, p in self.p do
		p:rest()
	end
	self.bits:Destroy()
end

return OpeningFilm
