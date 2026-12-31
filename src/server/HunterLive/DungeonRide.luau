--[[
	THE RIDE (a hall of a walked raid Gate that goes somewhere: DungeonBuilder's event "ride").

	You walk onto something long: ore wagons on a rail, a night train, a barge, a sled. The way back shuts, it
	lurches, and the tunnel goes by. They come aboard after you. Something lies across the way and slides down
	the deck at you: JUMP. Near the end the way forks: stand on the LEFT half for two chests and the ones who
	keep them, on the RIGHT for the short way, and what the signs say is what you get. Then the brakes, and the
	door opens.

	NOTHING ON IT MOVES. The deck stands still between its two doors like any hall's floor; the tunnel goes by
	it, drawn by each player's own game (client/DungeonRide), as the lift's shaft does. So nobody is carried,
	left behind or lost, monsters and party members walk on it as on any floor, and there is no edge to fall off:
	the sides have a rail you see and a wall you don't.

		Ride.KIND[kind of place] -> which ride            Ride.CHAINS[layout]: laid out so that one fits
		Ride.choose(plan, layout, info, rank, rand)       one hall of the plan becomes a ride, or none does
		Ride.build(b, room, S, mark)                      DungeonBuilder's: the deck and what is on it
		Ride.install(X) -> { waves, start, step, holds, line, sign, clear }        X: what DungeonGoals gets, and
		                                                  seal(inst, room), aboard(inst, player, at), friends(inst, where), more(inst, room, n)

	THE RULES: one Hunter alone can ride it. A log takes a small share of Health (`most`), never the last of it.
	Whatever goes wrong, it arrives (`latest`).
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local CYL = Enum.PartType.Cylinder

local Ride = {}
Ride.CHAINS = { linear = true, descent = true, branch = true, islands = true, gauntlet = true }
Ride.CHANCE = 0.62
Ride.SIDE = 26 -- (studs of tunnel to see on either side of the deck)
Ride.TUNE = {
	aboard = 3.5, -- (seconds until whoever still stands in the doorway is pulled on)
	log = { first = 2.6, every = 5.5, warn = 1, cross = 2.3, over = 2.4, most = 0.07, share = 0.12, stop = 1 },
	fork = { secs = 7, least = 2.4, settle = 1.2 },
	brake = 1.3,
	beat = 5,
	latest = 150,
	waves = { 0.5, 0.45, 0.45 }, -- (of a hall's pack, one after the other)
	gold = { share = 0.6, chests = 2, crystals = 3 },
	quick = { crystals = 2 },
}
-- which one a place has
Ride.KIND = {}
for kind, places in {
	cart = "cavern mine nest burrows quarry den roots hive library",
	train = "subway nightschool upturned",
	barge = "ruin drowned lilypond bog crypt tomb wreck coral leviathan glasssea",
	sled = "ice snowfield crevasse citadel",
	wagon = "fort warcamp graveyard grove orchard bamboo mushroom jungle sanctum thornmaze papergarden market manor giant kingsroad opera slime colosseum carnival lastshow",
	slag = "forge lavatube caldera lair bastion obsidian",
	raft = "throne skyisle stormpeak roost celestial rift starfall dyingstar eclipse cathedral hourglass ridge lichtower glasswood firstgate saltflat mirror choir observatory worldspine",
	belt = "toybox luggage pantry funfair clockwork",
} do
	for id in string.gmatch(places, "%S+") do
		Ride.KIND[id] = kind
	end
end
-- art: what it is made of (its deck, the edge of it, its rail, its lamps and what lies far below)
Ride.LOOK = {
	cart = { name = "The Runaway Wagons", what = "wagon", deck = { rgb(118, 88, 60), M.WoodPlanks }, edge = { rgb(74, 70, 72), M.CorrodedMetal }, lamp = rgb(255, 190, 104), bed = { rgb(46, 40, 38), M.Slate }, load = "ore_heap", tint = rgb(108, 130, 150), log = { rgb(126, 92, 60), M.Wood } },
	train = { name = "The Last Train", what = "train", deck = { rgb(96, 102, 110), M.DiamondPlate }, edge = { rgb(196, 160, 62), M.Metal }, lamp = rgb(214, 232, 255), bed = { rgb(34, 36, 42), M.Concrete }, load = "bench_park", tint = rgb(66, 92, 126), log = { rgb(150, 154, 160), M.Metal } },
	barge = { name = "The Black Barge", what = "barge", deck = { rgb(104, 84, 64), M.WoodPlanks }, edge = { rgb(58, 48, 42), M.Wood }, lamp = rgb(176, 232, 196), bed = { rgb(26, 62, 70), M.SmoothPlastic }, load = "barrel", tint = rgb(112, 82, 56), log = { rgb(92, 78, 58), M.Wood } },
	sled = { name = "The Long Sled", what = "sled", deck = { rgb(146, 112, 82), M.WoodPlanks }, edge = { rgb(94, 112, 134), M.Metal }, lamp = rgb(255, 214, 150), bed = { rgb(150, 178, 200), M.Snow }, load = "crate", tint = rgb(140, 100, 70), log = { rgb(182, 216, 236), M.Ice } },
	wagon = { name = "The Wild Wagon", what = "wagon", deck = { rgb(132, 100, 66), M.WoodPlanks }, edge = { rgb(82, 60, 42), M.Wood }, lamp = rgb(255, 204, 122), bed = { rgb(62, 56, 42), M.Ground }, load = "crate", tint = rgb(148, 112, 68), log = { rgb(110, 80, 54), M.Wood } },
	slag = { name = "The Slag Barge", what = "barge", deck = { rgb(72, 66, 70), M.DiamondPlate }, edge = { rgb(140, 84, 50), M.CorrodedMetal }, lamp = rgb(255, 150, 70), bed = { rgb(84, 30, 16), M.Basalt }, load = "crucible", tint = rgb(92, 82, 82), log = { rgb(60, 52, 54), M.Metal } },
	raft = { name = "The Flying Stone", what = "stone", deck = { rgb(142, 140, 156), M.Slate }, edge = { rgb(96, 94, 114), M.Marble }, lamp = rgb(170, 206, 255), bed = { rgb(36, 40, 66), M.SmoothPlastic }, load = "ruin_block", tint = rgb(122, 120, 140), log = { rgb(120, 118, 136), M.Slate } },
	belt = { name = "The Long Belt", what = "belt", deck = { rgb(88, 92, 104), M.DiamondPlate }, edge = { rgb(214, 96, 72), M.SmoothPlastic }, lamp = rgb(255, 224, 140), bed = { rgb(52, 50, 60), M.Metal }, load = "crate", tint = rgb(92, 148, 196), log = { rgb(222, 178, 74), M.SmoothPlastic } },
}

function Ride.size(rank: number, rand: any): (number, number)
	return 54 + rank * 2, 126 + rank * 5 + math.floor(rand(0, 8))
end

-- (a room of the builder's that is one: the tunnel it stands in is wider than its deck)
function Ride.fit(room: any, stage: any): any
	if room.kind == "halls" and stage.event == "ride" then
		room.ride = Ride.LOOK[stage.ride or ""] and stage.ride or "cart"
		room.wide = room.W + Ride.SIDE * 2
	end
	return room
end

-- one hall of a plan becomes a ride: never the first, one with a mid-boss, a hoard or a quiet room in it, or
-- one that a fork opens from or into
function Ride.choose(out: { any }, layout: string, info: any, rank: number, rand: any): number?
	if not Ride.KIND[info.theme or ""] or not Ride.CHAINS[layout] or info.first or not (info.kind == nil or info.kind == "raid") then
		return nil
	end
	local always = info.ride == true
	if not always and (info.ride == false or rand() > Ride.CHANCE) then
		return nil
	end
	-- (a cage goes last; a ride that was promised takes a hoard's hall sooner than not come: in a Gate of two halls
	-- that is often the only one)
	local KEEP = { rest = not always, vault = not always, gauntlet = true }
	local best, score = nil, math.huge
	for p, st in out do
		local before, after = out[p - 1], out[p + 1]
		if p > 1 and st.kind == "halls" and not st.mid and not st.branch and not KEEP[st.event or ""] and not (info.event and st.event == info.event) and before and after and not before.branch and not after.branch then
			-- (past the middle, and rather where nothing else goes on)
			local s = math.abs(p - #out * 0.62) + (if st.event == "rescue" or st.event == "vault" or st.event == "rest" then 4 elseif st.event then 0.8 else 0) + (if before.event == "gauntlet" or after.event == "gauntlet" then 1 else 0) + rand() * 1.2
			if s < score then
				best, score = p, s
			end
		end
	end
	if best then
		out[best].event, out[best].shape, out[best].ride = "ride", "ride", Ride.KIND[info.theme]
	end
	return best
end

-- ── the deck ──
-- (room.W by room.D is the deck, wall to wall of what can be stood on; room.wide is the tunnel it stands in)
function Ride.build(b: any, room: any, S: any, mark: any)
	local kind = room.ride or "cart"
	local L = Ride.LOOK[kind]
	local W, D, H = room.W, room.D, room.H
	local r = b.rand
	local deckC, deckM, edgeC, edgeM = L.deck[1], L.deck[2], L.edge[1], L.edge[2]
	-- (to the middle of the wall it shares with the next hall, or through its own: a laid-out Gate's have one each)
	local floor = b:solid(V3(W, 2.4, D + (if room.gaps then 12 else 8)), room:cf(0, -1.2, D / 2), deckC, deckM, { name = "Floor" })
	floor:SetAttribute("Floor", true)
	-- the way below it: dark, and nothing anyone could take for ground
	b:deco(V3(room.wide, 0.6, D + 6), room:cf(0, -13, D / 2), L.bed[1], L.bed[2], { name = "RideBed", role = false })
	for side = -1, 1, 2 do
		-- (what you see at its edge, and the wall you don't: over the top of it there is nothing to fall into)
		b:solid(V3(1.4, 2.2, D), room:cf(side * (W / 2 - 0.7), 1.1, D / 2), edgeC, edgeM, { name = "RideRail", role = false })
		b:deco(V3(1.5, 0.3, D - 1), room:cf(side * (W / 2 - 0.7), 2.32, D / 2), L.lamp:Lerp(edgeC, 0.35), M.SmoothPlastic, { name = "RideRailTop", role = false })
		local wall = b:solid(V3(2, H, D + 6), room:cf(side * (W / 2 + 1), H / 2, D / 2), rgb(0, 0, 0), M.SmoothPlastic, { transparency = 1, shadow = false, name = "RideWall", role = false })
		wall.CanQuery = false
		b:deco(V3(1.2, 4.4, D), room:cf(side * (W / 2 - 0.2), -2.6, D / 2), edgeC:Lerp(rgb(0, 0, 0), 0.25), edgeM, { name = "RideSkirt", role = false })
	end
	-- (boards the length of it, no two alike, and a worn way down the middle)
	for k = -2, 2 do
		if k ~= 0 then
			b:deco(V3(W * 0.17, 0.08, D - 2), room:cf(k * W * 0.2, 0.03 + (k % 2) * 0.01, D / 2), if k % 2 == 0 then deckC:Lerp(rgb(0, 0, 0), 0.2) else deckC:Lerp(rgb(255, 255, 255), 0.09), deckM, { name = "FloorMark", role = false })
		end
	end
	for side = -1, 1, 2 do
		b:deco(V3(0.7, 0.12, D - 2), room:cf(side * W * 0.1, 0.08, D / 2), edgeC, edgeM, { name = "FloorMark", role = false })
	end
	-- four lengths of it, coupled: a dark joint, a lamp on a post at each side
	local n = 4
	for k = 0, n do
		local z = math.clamp(k * D / n, 3, D - 3)
		if k > 0 and k < n then
			b:deco(V3(W - 3, 0.12, 1.6), room:cf(0, 0.07, z), deckC:Lerp(rgb(0, 0, 0), 0.55), M.Metal, { name = "FloorMark", role = false })
			for side = -1, 1, 2 do
				b:deco(V3(2.4, 0.16, 4), room:cf(side * W * 0.2, 0.1, z), edgeC, edgeM, { name = "FloorMark", role = false })
			end
		end
		for side = -1, 1, 2 do
			local at = room:at(side * (W / 2 - 1.2), 0, z)
			b:post(at, 9, 0.9, edgeC, edgeM, { name = "RidePost", deco = true })
			b:deco(V3(3.4, 0.5, 0.5), CFrame.new(at + V3(-side * 1.4, 8.6, 0)), edgeC, edgeM, { name = "RideArm", role = false })
			b:glow(at + V3(-side * 2.6, 7.4, 0), 1.3, L.lamp, 34, 1.7, nil, "lamp_head")
		end
	end
	-- wheels (or runners, or great stones under a flying one), seen past its edge
	for k = 1, 6 do
		for side = -1, 1, 2 do
			local z = (k - 0.5) * D / 6
			if kind == "sled" or kind == "barge" or kind == "raft" then
				b:deco(V3(2.4, 2, D / 6 - 3), room:cf(side * (W / 2 + 0.6), -5.4, z), edgeC:Lerp(rgb(0, 0, 0), 0.2), edgeM, { name = "RideRunner", role = false })
			else
				b:deco(V3(1.6, 6.4, 6.4), room:cf(side * (W / 2 + 0.8), -7.4, z), edgeC:Lerp(rgb(0, 0, 0), 0.35), M.Metal, { shape = CYL, name = "RideWheel", role = if kind == "belt" then "gear" else false })
			end
		end
	end
	-- what it carries, along both sides, by turns: something to stand behind, and the middle always free
	local load = L.load
	for k = 1, 6 do
		local side = if k % 2 == 1 then -1 else 1
		local z = D * (0.16 + (k - 1) * 0.135)
		local x = side * (W / 2 - r(5.5, 7))
		local size = if load == "bench_park" then V3(3, 3.4, 9) elseif load == "barrel" then V3(3.6, 4.6, 3.6) elseif load == "crucible" then V3(6, 5.4, 6) elseif load == "ore_heap" then V3(7, 5, 7) else V3(5.4, 5, 5.4)
		local heap = b:solid(size, room:cf(x, size.Y / 2, z) * CFrame.Angles(0, if load == "bench_park" then (if side > 0 then 0 else math.pi) else r(-0.3, 0.3), 0), L.tint:Lerp(rgb(255, 255, 255), r(0, 0.12)), if load == "ore_heap" or load == "ruin_block" then M.Slate elseif load == "crucible" or load == "bench_park" then M.Metal else M.WoodPlanks, { name = "RideLoad", role = load, cover = true })
		mark(room, heap)
		if load == "crate" or load == "barrel" then
			b:solid(size * 0.7, room:cf(x - side * r(-1, 1), size.Y * 0.35, z + size.Z * 0.95) * CFrame.Angles(0, r(0, 1), 0), L.tint:Lerp(rgb(0, 0, 0), 0.12), M.WoodPlanks, { name = "RideLoad", role = load, cover = true })
		elseif load == "ore_heap" then
			b:crystals(room:at(x, 4.2, z), 3.2, S.light or L.lamp, if k % 2 == 0 then 22 else nil)
		end
	end
	-- the front of it: a lamp that looks ahead over the way out, and a brake lever beside it
	for side = -1, 1, 2 do
		b:solid(V3(5, 4.4, 3.4), room:cf(side * (W / 2 - 5), 2.2, D - 4), edgeC, edgeM, { name = "RideFront", role = "plinth", cover = true })
		b:deco(V3(3, 3, 0.8), room:cf(side * (W / 2 - 5), 5.6, D - 3.4), L.lamp, M.Neon, { name = "RideLamp", role = "lamp_head" })
	end
	-- (round all of it, and every piece set on the one below: its knob was a white cube that hung in the air beside it)
	local foot = room:cf(-13.5, 0.7, D - 5) * CFrame.Angles(0.42, 0, 0)
	local along = CFrame.Angles(0, 0, math.pi / 2)
	local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
	b:deco(V3(1.5, 3, 3), room:cf(-13.5, 0.7, D - 5), edgeC, M.Metal, { name = "RideLeverFoot", role = false, shape = CYL })
	b:deco(V3(4.6, 0.6, 0.6), foot * CFrame.new(0, 2.6, 0) * along, rgb(120, 124, 132), M.Metal, { name = "RideLever", role = false, shape = CYL })
	b:deco(V3(1.8, 0.95, 0.95), foot * CFrame.new(0, 5.4, 0) * along, rgb(196, 62, 48), M.Metal, { name = "RideLeverGrip", role = false, shape = CYL })
	b:deco(V3(1.15, 1.15, 1.15), foot * CFrame.new(0, 6.5, 0), rgb(196, 62, 48), M.Metal, { name = "RideLeverKnob", role = false, shape = BALL })
	-- (a mark in the middle of the floor for each half: what the fork's signs stand over later is drawn by the client)
end

-- where they come aboard: three abreast between what it carries, never at the way in
function Ride.spawns(room: any, rand: any): { Vector3 }
	local out = {}
	local n = math.max(5, math.floor((room.D - 56) / 13))
	for j = 0, n - 1 do
		for k = -1, 1 do
			table.insert(out, room:at(k * 11 + rand(-2, 2), 0, 40 + j * (room.D - 56) / (n - 1) + rand(-2, 2)))
		end
	end
	return out
end

-- ── what happens on it ──
function Ride.install(X: any): any
	local T = Ride.TUNE
	local H: any = {}

	local function people(inst: any): { any }
		local out = {}
		for _, player in X.standing(inst) do
			local p = X.at(player)
			if p then
				table.insert(out, { player = player, at = p })
			end
		end
		return out
	end
	local function onDeck(L: any, p: Vector3, m: number): boolean
		return math.abs(p.X - L.center.X) <= L.size.X / 2 + 1 and math.abs(p.Z - L.center.Z) <= L.size.Y / 2 - m and math.abs(p.Y - L.floorY) < 30
	end
	local function alive(room: any): { any }
		local out = {}
		for _, m in room.monsters or {} do
			if X.hp(m) > 0 and m.model.PrimaryPart then
				table.insert(out, m)
			end
		end
		return out
	end
	local function cue(inst: any, room: any, what: string, d: any?)
		local L = room.layout
		d = d or {}
		d.what, d.id, d.room = what, inst.id, room.index
		d.at, d.size = { L.center.X, L.floorY, L.center.Z }, { L.size.X, L.height or 40, L.size.Y }
		d.kind, d.wide = L.ride or "cart", L.wide or (L.size.X + Ride.SIDE * 2)
		X.send(inst, "ride", d)
	end
	H.cue = cue
	local function look(room: any): any
		return Ride.LOOK[room.layout.ride or "cart"] or Ride.LOOK.cart
	end

	-- (what comes aboard, out of a hall's pack: Dungeon's fill)
	function H.waves(n: number): { number }
		local out = {}
		for i, share in T.waves do
			out[i] = math.max(2, math.floor(n * share + 0.5))
		end
		return out
	end
	function H.start(inst: any, room: any, now: number)
		room.ride = { phase = "board", from = now }
		room.waveLine = "More of them climb aboard!"
		cue(inst, room, "ride", { since = 0 }) -- (the way it stands in, not moving yet)
	end
	function H.holds(room: any): boolean
		return room.ride ~= nil and room.ride.phase ~= "done"
	end
	-- (which half of the deck the party stands on: -1 the left, 1 the right, 0 both alike)
	function H.lean(inst: any, room: any): (number, boolean)
		local l, r = 0, 0
		for _, p in people(inst) do
			if onDeck(room.layout, p.at, -4) then
				if p.at.X < room.layout.center.X then
					l += 1
				else
					r += 1
				end
			end
		end
		return if l > r then -1 elseif r > l then 1 else 0, l == 0 or r == 0
	end

	local function depart(inst: any, room: any, s: any, now: number)
		local L = room.layout
		s.phase, s.t0 = "go", now
		s.nextLog, s.beatAt = now + T.log.first, now + T.beat
		-- (nobody is left on the platform)
		for k, p in people(inst) do
			if not onDeck(L, p.at, 1) then
				X.aboard(inst, p.player, V3(L.near.X + (k % 3 - 1) * 5, L.floorY + 3, L.near.Z + (if L.center.Z < L.near.Z then -9 else 9)))
			end
		end
		X.friends(inst, function(at: Vector3): Vector3?
			return if onDeck(L, at, 1) then nil else V3(L.near.X, L.floorY + 3, L.near.Z + (if L.center.Z < L.near.Z then -14 else 14))
		end)
		room.seal = X.seal(inst, room)
		cue(inst, room, "go", { since = 0 })
		X.say(inst, "Hold on! The " .. look(room).what .. " is moving.", "danger")
		X.tell(inst)
	end
	local function log(inst: any, room: any, s: any, now: number)
		local K, L = T.log, room.layout
		local w = s.log
		if w then
			-- (it goes from the front of the deck to the back of it: off the ground, it passes under you)
			for _, p in people(inst) do
				local along = (p.at.Z - (L.center.Z - L.size.Y / 2)) / L.size.Y
				local when = w.from + math.clamp(along, 0, 1) * K.cross
				if p.at.Y - L.floorY - 3 > K.over then
					w.up[p.player] = now
				end
				if now >= when and not w.past[p.player] then
					w.past[p.player] = true
					if now - (w.up[p.player] or 0) > 0.3 and onDeck(L, p.at, 0) then
						s.caught = (s.caught or 0) + 1
						X.knock(inst, p.player, K.most)
					else
						s.jumped = (s.jumped or 0) + 1
					end
				end
			end
			for _, m in alive(room) do
				local z = m.model.PrimaryPart.CFrame.Position.Z
				local when = w.from + math.clamp((z - (L.center.Z - L.size.Y / 2)) / L.size.Y, 0, 1) * K.cross
				if now >= when and not w.past[m] then
					w.past[m] = true
					if not (m.boss or m.mid) then
						X.hurt(m, m.hum.MaxHealth * K.share, nil)
						m.busyUntil = math.max(m.busyUntil or 0, now + K.stop)
					end
				end
			end
			if now > w.from + K.cross + 0.4 then
				s.log = nil
			end
		elseif now >= s.nextLog then
			s.nextLog = now + K.every
			s.logs = (s.logs or 0) + 1
			s.log = { from = now + K.warn, up = {}, past = {} }
			cue(inst, room, "log", { wait = K.warn, secs = K.cross })
		end
	end
	local function fork(inst: any, room: any, s: any, now: number)
		s.phase, s.forkAt = "fork", now + T.fork.secs
		s.log = nil
		cue(inst, room, "fork", { secs = T.fork.secs })
		X.tell(inst)
	end
	local function took(inst: any, room: any, s: any, now: number, side: number)
		s.side = side
		cue(inst, room, "took", { side = side })
		if side < 0 then
			-- (as it said: more of them, one with something about it, and two chests at the end of it)
			s.phase = "gold"
			local n = math.max(2, math.floor((room.waves and room.waves[1] or 4) * T.gold.share + 0.5))
			room.waves = room.waves or {}
			table.insert(room.waves, n)
			room.waveWho, room.waveLine = "", "The keepers of the gold climb aboard!"
			X.more(inst, room, n)
			s.nextLog = now + T.log.every
		else
			s.phase = "quick"
		end
		X.tell(inst)
	end
	local function arrive(inst: any, room: any, s: any, now: number)
		s.phase, s.stopAt = "brake", now + T.brake
		cue(inst, room, "over", {})
		X.tell(inst)
	end

	function H.step(inst: any, room: any, now: number)
		local s = room.ride
		if not s or s.phase == "done" then
			return
		end
		local L = room.layout
		if s.phase == "board" then
			local all, n = true, 0
			for _, p in people(inst) do
				n += 1
				all = all and onDeck(L, p.at, 6)
			end
			if n > 0 and all or now - s.from >= T.aboard then
				depart(inst, room, s, now)
			end
			return
		end
		if now >= (s.beatAt or 0) and s.phase ~= "brake" then
			s.beatAt = now + T.beat
			cue(inst, room, "ride", { since = now - s.t0, side = s.side, go = true })
		end
		local left = #alive(room)
		local more = (room.wave or 1) < #(room.waves or {})
		if s.phase == "go" then
			-- (the last lot is half down: the signs come up while the rest of them still fight)
			if (not more and left <= math.max(1, math.floor((room.waveSize or 0) / 2))) or now - s.t0 >= T.latest * 0.6 then
				if not s.log then
					fork(inst, room, s, now)
				else
					log(inst, room, s, now)
				end
			else
				log(inst, room, s, now)
			end
		elseif s.phase == "fork" then
			local side, one = H.lean(inst, room)
			if not one or side ~= s.lean then
				s.lean, s.since = side, now
			end
			local settled = one and left == 0 and now - (s.since or now) >= T.fork.settle and now >= s.forkAt - T.fork.secs + T.fork.least
			if now >= s.forkAt or settled then
				-- (as many on one side as on the other: the treasure)
				took(inst, room, s, now, if side == 0 then -1 else side)
			end
		elseif s.phase == "gold" or s.phase == "quick" then
			if left == 0 and not more or now - s.t0 >= T.latest then
				arrive(inst, room, s, now)
			elseif s.phase == "gold" then
				log(inst, room, s, now)
			end
		elseif s.phase == "brake" and now >= s.stopAt then
			s.phase = "done"
			for _, m in alive(room) do
				m.hum.Health = 0
			end
			room.waves = {}
			if s.side == -1 then
				for k = 1, T.gold.chests do
					X.chest(inst, V3(L.center.X + (k * 2 - T.gold.chests - 1) * 6, L.floorY, L.center.Z - 8), L.floorY, false)
				end
			end
			X.crystals(inst, L.center, if s.side == -1 then T.gold.crystals else T.quick.crystals, L.floorY)
		end
	end
	-- what the HUD asks of you
	function H.line(room: any, now: number): (string?, number?)
		local s = room.ride
		if not s then
			return nil
		end
		if s.phase == "board" then
			return "All aboard the " .. look(room).what .. "!"
		elseif s.phase == "go" then
			return string.format("Hold the %s! Jump over what slides at you", look(room).what)
		elseif s.phase == "fork" then
			local t = math.max(0, math.ceil(s.forkAt - now))
			return string.format("Stand LEFT: 2 chests and a fight. RIGHT: the short way (%d)", t), t
		elseif s.phase == "gold" then
			return "The treasure track! Bring down its keepers"
		end
		return "It's stopping. Get ready!"
	end
	return H
end

return Ride
