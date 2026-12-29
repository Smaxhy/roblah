--[[
	WHAT ONE BOSS DOES AND NO OTHER (BitLeveling, server; ORIGINAL GAME CONTENT). Two lists, both read
	by server/HunterLive/BossRules, which says who has which (BossRuleBook):

	  MOVES[id]   an attack of a boss's own, made for its body and its place. It does it every third turn.
	  LAST[id]    THE LAST TENTH: something it never showed before, once, before it falls.

	Each is { say, pose, secs, run(c) }:
	  say    what to do about it, in a few words: said the first time
	  pose   how its body moves for it (client/MonsterAnim's BossMotion: slam, charge, sweep, light ...)
	  secs   how long it takes from the first mark to the last blow, at the plain warning: nothing else
	         is marked by it meanwhile
	  run    lays the marks. c = {
	    mark(shape, at, opts, after, share)   marked ground (Dungeon's telegraph): `after` seconds of
	         warning, `share` of the boss's own blow. Slower on Easy, quicker on Extreme: that's done for you
	    here, there    where it stands, and where the Hunter it is after stands (on the floor)
	    dir, side      from it to them, and across that
	    everyone       where each Hunter stands
	    center, half   the room: its middle, and half its size (x, 0, z)
	    span           the longer side of the room
	    phase, R()     its phase; a number from 0 to 1
	    later(t, fn)   fn after t seconds of warning time, unless it is down by then: fn(c) with fresh places
	  }

	Every mark's landing is drawn by client/BossRuleFx under the move's own id: a new one needs a line there.
	The rules a mark keeps: never less than 0.9 seconds (Extreme's are quicker), always a way out, and the
	way out is the same every time, so it can be learned.
]]
local BossMoves = {}

local V = Vector3.new
local pi, cos, sin = math.pi, math.cos, math.sin

local function turn(d: Vector3, deg: number): Vector3
	local a = math.rad(deg)
	return V(d.X * cos(a) - d.Z * sin(a), 0, d.X * sin(a) + d.Z * cos(a))
end
local function unit(v: Vector3, other: Vector3?): Vector3
	local f = V(v.X, 0, v.Z)
	return if f.Magnitude > 0.1 then f.Unit else (other or V(0, 0, -1))
end
BossMoves.turn, BossMoves.unit = turn, unit
-- a point kept inside the room
local function inside(c: any, p: Vector3, edge: number?): Vector3
	local e = edge or 6
	return V(math.clamp(p.X, c.center.X - c.half.X + e, c.center.X + c.half.X - e), p.Y, math.clamp(p.Z, c.center.Z - c.half.Z + e, c.center.Z + c.half.Z - e))
end
BossMoves.inside = inside
-- a line right across the room through a point
local function across(c: any, through: Vector3, dir: Vector3, width: number, after: number, share: number)
	c.mark("line", through - dir * c.span, { dir = dir, length = c.span * 2, width = width }, after, share)
end

-- ── its own attack ──
local M: { [string]: any } = {}
BossMoves.MOVES = M

-- THE CONDUCTOR: out, in, out, on the beat
M.four_beats = { say = "Follow the beat: out, in, out!", pose = "light", secs = 2.6, run = function(c: any)
	c.mark("circle", c.here, { radius = 17 }, 1, 1.2)
	c.mark("ring", c.here, { radius = 44, inner = 17 }, 1.8, 1.2)
	c.mark("circle", c.here, { radius = 17 }, 2.6, 1.3)
end }
-- THE KING UNDER EVERY KING: the road's lanes, every second one, and then the rest
M.kings_lanes = { say = "Every second lane burns. Then change lanes!", pose = "slam", secs = 2.1, run = function(c: any)
	for k = -3, 3 do
		across(c, c.there + c.side * (k * 14), c.dir, 13, if k % 2 == 0 then 1.05 else 2.1, 1.3)
	end
end }
-- THE FIRST TO COME THROUGH: it walks to you, one footprint after another
M.first_steps = { say = "It walks in a line. Step off it!", pose = "slam", secs = 2.7, run = function(c: any)
	local far = math.clamp((c.there - c.here).Magnitude, 16, 60)
	for k = 1, 5 do
		local foot = c.side * (if k % 2 == 0 then 4 else -4)
		c.mark("circle", c.here + c.dir * (far * k / 4) + foot, { radius = 11 + k * 0.6 }, 0.95 + (k - 1) * 0.35, 1.2)
	end
	c.mark("ring", c.here + c.dir * far, { radius = 34, inner = 20 }, 2.7, 1)
end }
-- THE LAST LIGHT: it falls in on itself, from the walls to the middle; then the middle goes
M.collapse = { say = "Run in close. Then get away from it!", pose = "light", secs = 3, run = function(c: any)
	c.mark("ring", c.here, { radius = c.span * 1.2, inner = 40 }, 1, 1.1)
	c.mark("ring", c.here, { radius = 40, inner = 26 }, 1.5, 1.1)
	c.mark("ring", c.here, { radius = 26, inner = 13 }, 2, 1.1)
	c.mark("circle", c.here, { radius = 14 }, 3, 1.4)
end }
-- THE DROWNED MOON and the sea's own: the tide takes one half of the room, and then the other
M.tides = { say = "The tide takes one half, then the other. Cross over!", pose = "light", secs = 2.5, run = function(c: any)
	local first = if c.R() < 0.5 then 1 else -1
	local w = c.half.X
	for k = 0, 1 do
		local s = if k == 0 then first else -first
		c.mark("line", V(c.center.X + s * w / 2, c.here.Y, c.center.Z - c.half.Z - 4), { dir = V(0, 0, 1), length = c.half.Z * 2 + 8, width = w }, 1.25 + k * 1.25, 1.4)
	end
end }
-- WHAT THE WORLD WAS BUILT ON: a spine down the room, and its ribs
M.ribs = { say = "Stand between the ribs!", pose = "slam", secs = 1.9, run = function(c: any)
	across(c, c.here, c.dir, 9, 1, 1.3)
	for k = -2, 3 do
		local at = c.here + c.dir * (k * 17 + 6)
		for _, s in { -1, 1 } do
			c.mark("line", at, { dir = c.side * s, length = 46, width = 7 }, 1.4 + math.abs(k) * 0.1, 1.2)
		end
	end
end }
-- THE STAG IN THE LIGHTNING, and all that charge: three rushes, corner to corner
M.three_rushes = { say = "Three rushes. Sidestep each one!", pose = "charge", secs = 2.7, run = function(c: any)
	local from, to = c.here, inside(c, c.there + c.dir * 16)
	for k = 0, 2 do
		local d = unit(to - from, c.dir)
		local far = (to - from).Magnitude + 6
		c.mark("line", from, { dir = d, length = far, width = 12 }, 1 + k * 0.7, 1.3)
		c.mark("circle", to, { radius = 9 }, 1.25 + k * 0.7, 1)
		local nextTo = inside(c, c.there + turn(d, if k == 0 then 125 else -125) * 34)
		from, to = to, nextTo
	end
end }
-- THE NOON THAT NEVER CAME: a clock's two hands go round
M.clock_hands = { say = "Go round with the clock's hands!", pose = "light", secs = 3, run = function(c: any)
	for k = 0, 4 do
		local d = turn(c.dir, 20 + k * 32)
		for _, s in { 1, -1 } do
			c.mark("line", c.here, { dir = d * s, length = c.span, width = 11 }, 1 + k * 0.5, 1.2)
		end
	end
end }
-- THE MAYOR OF NOWHERE: the city turns a quarter; two quarters fall, then the two you ran from
M.quarters = { say = "Two quarters fall. Then the other two!", pose = "sweep", secs = 3.1, run = function(c: any)
	for k = 0, 3 do
		c.mark("cone", c.here, { dir = turn(c.dir, k * 90), radius = c.span * 0.8, angle = 86 }, if k % 2 == 0 then 1.75 else 3.1, 1.3)
	end
end }
-- MAGISTER VELLCROFT: nine squares, and one of them is wrong
M.wrong_square = { say = "One square stays empty. Stand in it!", pose = "light", secs = 1.7, run = function(c: any)
	local free = math.floor(c.R() * 8) -- (never the middle one, where they stand)
	local n = 0
	for x = -1, 1 do
		for z = -1, 1 do
			local mine = x ~= 0 or z ~= 0
			if not (mine and n == free) then
				c.mark("circle", c.there + V(x * 17, 0, z * 17), { radius = 10.5 }, 1.7, 1.4)
			end
			n += if mine then 1 else 0
		end
	end
end }
-- THE ASH LIBRARIAN: pages fly out like a fan, then between where they flew
M.pages = { say = "Stand between the pages. Then swap!", pose = "light", secs = 2.2, run = function(c: any)
	for k = 0, 11 do
		c.mark("cone", c.here, { dir = turn(c.dir, k * 30), radius = 52, angle = 28 }, if k % 2 == 0 then 1.1 else 2.2, 1.2)
	end
end }
-- THE STORM WYRM: lightning walks after everybody, then strikes all round the last place
M.walking_bolts = { say = "Keep walking. Don't turn back!", pose = "ring", secs = 3.2, run = function(c: any)
	for k = 0, 3 do
		c.later(k * 0.55, function(n: any)
			for _, p in n.everyone do
				n.mark("circle", p, { radius = 8.5 }, 0.95, 1.1)
			end
		end)
	end
end }
-- THE KRAKEN REGENT: arms come in over the edge of the room, one from each side
M.four_arms = { say = "Arms reach in from the walls. Watch all four!", pose = "slam", secs = 2.6, run = function(c: any)
	for k = 0, 3 do
		local from = c.center + turn(V(0, 0, 1), k * 90 + 25) * c.span * 0.62
		from = V(from.X, c.here.Y, from.Z)
		local lead = c.there + turn(V(0, 0, 1), k * 131) * 5
		local d = unit(lead - from)
		c.mark("line", from, { dir = d, length = (lead - from).Magnitude + 16, width = 10 }, 1.05 + k * 0.5, 1.2)
	end
end }
-- THE SUN-WRAPPED KING: the sand winds in on you, a gap in it all the way
M.sand_coil = { say = "The sand winds in. Get out through the gap!", pose = "sweep", secs = 2.8, run = function(c: any)
	local gap = c.R() * 360
	for ringNo = 0, 2 do
		local r = 32 - ringNo * 11
		local n = 9 - ringNo * 2
		for k = 0, n - 1 do
			local a = 360 / n * k
			if a > 40 and a < 320 or ringNo == 2 then
				c.mark("circle", c.there + turn(V(0, 0, 1), gap + a) * (if ringNo == 2 then 0 else r), { radius = if ringNo == 2 then 13 else 9.5 }, 1.1 + ringNo * 0.8, 1.1)
			end
			if ringNo == 2 then
				break
			end
		end
	end
end }
-- THE SERAPH ENGINE: eight beams, and then the eight between
M.eight_beams = { say = "Stand between the beams. Then swap!", pose = "light", secs = 2.3, run = function(c: any)
	for wave = 0, 1 do
		for k = 0, 7 do
			c.mark("line", c.here, { dir = turn(c.dir, k * 45 + wave * 22.5), length = c.span, width = 8 }, 1.15 + wave * 1.15, 1.2)
		end
	end
end }
-- THE HOLLOW BETWEEN: here and there are the same place: it strikes where you are and where you would run
M.folded = { say = "It strikes both sides of itself. Go sideways!", pose = "light", secs = 2.1, run = function(c: any)
	for _, p in c.everyone do
		local over = c.here * 2 - p
		c.mark("circle", p, { radius = 10.5 }, 1.1, 1.2)
		c.mark("circle", V(over.X, c.here.Y, over.Z), { radius = 16 }, 1.1, 1.2)
	end
	across(c, c.here, c.dir, 10, 2.1, 1.3)
end }
-- THE CALDERA WRATH, THE ASH TITAN: waves of lava down the room, with a gap that moves
M.lava_waves = { say = "Three waves. Find the gap in each!", pose = "slam", secs = 3.1, run = function(c: any)
	local spots = { -0.5, 0.45, -0.1 }
	for k = 0, 2 do
		local z = c.center.Z + c.half.Z * (-0.62 + k * 0.62)
		local gap = c.center.X + c.half.X * spots[k + 1]
		local left, right = c.center.X - c.half.X - 4, c.center.X + c.half.X + 4
		c.mark("line", V(left, c.here.Y, z), { dir = V(1, 0, 0), length = math.max(4, gap - 8 - left), width = c.half.Z * 0.62 }, 1.1 + k, 1.3)
		c.mark("line", V(right, c.here.Y, z), { dir = V(-1, 0, 0), length = math.max(4, right - gap - 8), width = c.half.Z * 0.62 }, 1.1 + k, 1.3)
	end
end }
-- THANE HALLGRUND: his arm clears the table, one side and then the other
M.clear_table = { say = "Get behind the swing. Then go back!", pose = "sweep", secs = 2.7, run = function(c: any)
	c.mark("cone", c.here, { dir = c.dir, radius = 34, angle = 178 }, 1.4, 1.4)
	c.mark("cone", c.here, { dir = -c.dir, radius = 34, angle = 178 }, 2.7, 1.4)
end }
-- THE HOLLOW KING: the court gets up all round you, and one chair is empty
M.court = { say = "The court closes in. Leave by the empty chair!", pose = "slam", secs = 2.2, run = function(c: any)
	local gap = c.R() * 360
	for k = 1, 7 do
		c.mark("circle", c.there + turn(V(0, 0, 1), gap + k * 45) * 21, { radius = 9.5 }, 1.1, 1.2)
	end
	c.mark("circle", c.there, { radius = 15 }, 2.2, 1.4)
end }
-- THE DRAGON-KIN TYRANT: black fire, left, right, and then straight on
M.black_fire = { say = "Fire left, fire right, then the middle!", pose = "sweep", secs = 2.6, run = function(c: any)
	c.mark("cone", c.here, { dir = turn(c.dir, 52), radius = 60, angle = 76 }, 1, 1.3)
	c.mark("cone", c.here, { dir = turn(c.dir, -52), radius = 60, angle = 76 }, 1.75, 1.3)
	c.mark("cone", c.here, { dir = c.dir, radius = 66, angle = 40 }, 2.6, 1.5)
end }
-- THE WINGED CONSORT, THE GLASSWING QUEEN: stings down in rows
M.sting_rows = { say = "The stings come in rows. Step between them!", pose = "charge", secs = 2.3, run = function(c: any)
	for wave = 0, 1 do
		for k = -2, 2 do
			across(c, c.there + (if wave == 0 then c.side else c.dir) * (k * 18), if wave == 0 then c.dir else c.side, 7, 1.1 + wave * 1.2, 1.15)
		end
	end
end }
-- THE THUNDER ROC: the wind pushes from its wings: only right under it, or well behind, is calm
M.gale = { say = "Wind everywhere but under its wings. Go to it!", pose = "ring", secs = 2.7, run = function(c: any)
	c.mark("ring", c.here, { radius = c.span * 1.2, inner = 16 }, 1.9, 1.3)
	for _, s in { -1, 1 } do
		c.mark("line", c.here, { dir = turn(c.dir, s * 90), length = 30, width = 14 }, 2.7, 1.1)
	end
end }
-- THE BRASS MARQUESS: four chains cross on you; the squares between are free
M.chains = { say = "Chains cross on you. Step into a corner!", pose = "charge", secs = 2.2, run = function(c: any)
	for k = 0, 1 do
		local d = turn(c.dir, 45 + k * 90)
		across(c, c.there, d, 10, 1.05, 1.2)
	end
	across(c, c.there, c.dir, 9, 2.2, 1.2)
	across(c, c.there, c.side, 9, 2.2, 1.2)
end }
-- THE CHOIR OF FACETS: a prism stands up round you: out through a side, not a corner
M.prism_walls = { say = "Three walls of light. Stay in the middle, then run!", pose = "light", secs = 2.4, run = function(c: any)
	for k = 0, 2 do
		local d = turn(c.dir, k * 120)
		across(c, c.there + turn(d, 90) * 15, d, 12, 1.1, 1.2)
	end
	c.mark("circle", c.there, { radius = 14 }, 2.4, 1.4)
end }
-- THE LAST ASTRONOMER, THE FALLEN STAR: planets go by on their rounds
M.orbits = { say = "Stars go by in rings. Move with the gaps!", pose = "light", secs = 2.9, run = function(c: any)
	local a0 = c.R() * 360
	for step = 0, 2 do
		for k = 0, 2 do
			local a = a0 + step * 40
			c.mark("circle", c.here + turn(V(0, 0, 1), a + k * 120) * 17, { radius = 8.5 }, 1.05 + step * 0.9, 1.1)
			c.mark("circle", c.here + turn(V(0, 0, 1), -a + k * 120 + 60) * 34, { radius = 10.5 }, 1.05 + step * 0.9, 1.1)
		end
	end
end }
-- THE TIDE WITHIN, THE RIVER SERPENT: it winds round you, and pulls tight
M.coil = { say = "It coils round you. Stay in, then break out!", pose = "ring", secs = 2.4, run = function(c: any)
	c.mark("ring", c.there, { radius = 34, inner = 13 }, 1.1, 1.3)
	c.mark("circle", c.there, { radius = 15 }, 2.4, 1.5)
end }
-- THE ONE WHO TURNS IT: the same three places again, the other way round
M.turned_glass = { say = "Remember the three spots. They fall again!", pose = "slam", secs = 3.8, run = function(c: any)
	local spots = {}
	for k = 0, 2 do
		spots[k + 1] = inside(c, c.there + turn(c.dir, k * 120) * (if k == 0 then 0 else 20))
	end
	for k = 1, 3 do
		c.mark("circle", spots[k], { radius = 11 }, 1.1 + (k - 1) * 0.4, 1.1)
		c.mark("circle", spots[4 - k], { radius = 13 }, 2.6 + (k - 1) * 0.6, 1.3)
	end
end }
-- HRIMGAR and THE STONE KING: the ground splits from where the hammer falls
M.split_ground = { say = "The ground splits. Stand between the cracks!", pose = "slam", secs = 2, run = function(c: any)
	c.mark("circle", c.here, { radius = 15 }, 1, 1.4)
	for k = -2, 2 do
		c.mark("line", c.here, { dir = turn(c.dir, k * 26), length = 66, width = 8 }, 1.3 + math.abs(k) * 0.35, 1.2)
	end
end }
-- THE THORN MOTHER: thorns come up in rings, and roots between
M.thorn_rings = { say = "Thorns come up in rings. Stand between them!", pose = "slam", secs = 2.3, run = function(c: any)
	for k = 0, 2 do
		c.mark("ring", c.there, { radius = 11 + k * 14, inner = 4 + k * 14 }, 1.1, 1.2)
	end
	for k = 0, 1 do
		c.mark("ring", c.there, { radius = 18 + k * 14, inner = 11 + k * 14 }, 2.3, 1.2)
	end
end }
-- THE HUSH LORD, THE BORROWED VOICE: a bell nobody hears: it strikes where you were a moment ago
M.echoes = { say = "It strikes where you just were. Keep moving!", pose = "light", secs = 3, run = function(c: any)
	for k = 0, 2 do
		c.later(k * 0.6, function(n: any)
			for _, p in n.everyone do
				n.mark("circle", p, { radius = 10 }, 1, 1.1)
				n.mark("ring", p, { radius = 26, inner = 19 }, 1.45, 0.9)
			end
		end)
	end
end }

-- ── the last tenth ──
-- (longer warned than anything else it does, and no part of it takes more than HALF of anybody's Health)
local L: { [string]: any } = {}
BossMoves.LAST = L
BossMoves.LAST_MOST = 0.5

-- halls of stone: the whole roof, in four falls, and one third of the room stays clear each time: the
-- middle first (nobody is far from it), a side, the middle, the other side
L.last_roof = { say = "The roof is coming down! Run to the clear third!", pose = "slam", secs = 5.4, run = function(c: any)
	local order = if c.R() < 0.5 then { 2, 1, 2, 3 } else { 2, 3, 2, 1 }
	for wave = 0, 3 do
		for third = 1, 3 do
			if third ~= order[wave + 1] then
				local w = c.half.X * 2 / 3
				c.mark("line", V(c.center.X - c.half.X + w * (third - 0.5), c.here.Y, c.center.Z - c.half.Z - 4), { dir = V(0, 0, 1), length = c.half.Z * 2 + 8, width = w }, 2.1 + wave * 1.1, 1.6)
			end
		end
	end
end }
-- water: the sea comes in from the far wall, wall after wall of it, each with one gap
L.last_flood = { say = "The sea is coming in! Find the gap in each wave!", pose = "light", secs = 4.6, run = function(c: any)
	local gap = c.center.X + (c.R() * 2 - 1) * c.half.X * 0.5
	for k = 0, 3 do
		local d = c.half.Z * 0.5
		local z = c.center.Z - c.half.Z + d * (k + 0.5)
		local g = math.clamp(gap + (if k % 2 == 0 then -1 else 1) * k * 5, c.center.X - c.half.X + 12, c.center.X + c.half.X - 12)
		local left, right = c.center.X - c.half.X - 4, c.center.X + c.half.X + 4
		c.mark("line", V(left, c.here.Y, z), { dir = V(1, 0, 0), length = math.max(3, g - 9 - left), width = d }, 1.6 + k, 1.5)
		c.mark("line", V(right, c.here.Y, z), { dir = V(-1, 0, 0), length = math.max(3, right - g - 9), width = d }, 1.6 + k, 1.5)
	end
end }
-- fire and stars: everything burns but one place; then it is another place
L.last_sun = { say = "Everything burns! Run to the safe circle!", pose = "light", secs = 4.6, run = function(c: any)
	local a = c.R() * 360
	local near = math.min(c.half.X, c.half.Z)
	for k = 0, 1 do
		local safe = inside(c, c.center + turn(V(0, 0, 1), a + k * 150) * math.min(24, near * 0.45), 14)
		c.mark("ring", V(safe.X, c.here.Y, safe.Z), { radius = c.span * 1.3, inner = 13 }, 2.3 + k * 2.3, 1.8)
	end
end }
-- the dead: hands come up after everybody, faster and faster; then the grave shuts
L.last_grave = { say = "Don't stand still! The ground wants you!", pose = "slam", secs = 4.8, run = function(c: any)
	for k = 0, 6 do
		c.later(k * 0.55, function(n: any)
			for _, p in n.everyone do
				n.mark("circle", p, { radius = 7.5 + k * 0.25 }, 1, 1.1)
			end
		end)
	end
	c.mark("circle", c.here, { radius = 24 }, 4.8, 1.8)
end }
-- wings and thorns: rows from every side at once, four times, the way turning
L.last_swarm = { say = "They come from every side! Step between the rows!", pose = "charge", secs = 4.9, run = function(c: any)
	for wave = 0, 3 do
		local d = turn(V(0, 0, 1), wave * 45)
		local s = turn(d, 90)
		for k = -3, 3 do
			across(c, c.center + s * (k * 20 + (if wave % 2 == 0 then 0 else 10)), d, 8, 1.5 + wave * 1.1, 1.3)
		end
	end
end }
-- engines and orreries: a wheel of beams goes round it three times
L.last_wheel = { say = "The wheel is turning! Go round with it!", pose = "light", secs = 4.8, run = function(c: any)
	for k = 0, 6 do
		for s = 0, 2 do
			c.mark("line", c.here, { dir = turn(c.dir, 30 + k * 21 + s * 120), length = c.span, width = 12 }, 1.5 + k * 0.55, 1.3)
		end
	end
end }
-- wings: the storm: a bolt on everybody, then the sky splits the room, then a bolt again
L.last_storm = { say = "Spread out and keep moving! Lightning!", pose = "ring", secs = 4.7, run = function(c: any)
	for k = 0, 2 do
		c.later(k * 1.5, function(n: any)
			for i, p in n.everyone do
				n.mark("circle", p, { radius = 12 }, 1.2, 1.4)
				if i == 1 then
					local d = turn(n.dir, 45 + k * 60)
					across(n, p + turn(d, 90) * 20, d, 10, 1.7, 1.2)
					across(n, p - turn(d, 90) * 20, d, 10, 1.7, 1.2)
				end
			end
		end)
	end
end }
-- masks, kings and courts: the floor is a board, and it changes colour four times
L.last_curtain = { say = "The floor changes four times! Jump to the clear square!", pose = "sweep", secs = 5, run = function(c: any)
	local w, h = c.half.X / 2, c.half.Z / 2
	for wave = 0, 3 do
		for x = 0, 3 do
			for z = 0, 1 do
				if (x + z + wave) % 2 == 0 then
					c.mark("line", V(c.center.X - c.half.X + w * (x + 0.5), c.here.Y, c.center.Z - c.half.Z + z * h * 2), { dir = V(0, 0, 1), length = h * 2, width = w }, 1.6 + wave * 1.13, 1.4)
				end
			end
		end
	end
end }
-- horns and teeth: the whole herd, five times through where you stand, from the walls
L.last_stampede = { say = "It won't stop running! Sidestep, again and again!", pose = "charge", secs = 4.8, run = function(c: any)
	for k = 0, 4 do
		c.later(k * 0.75, function(n: any)
			local d = turn(V(0, 0, 1), k * 72 + 20)
			across(n, n.there, d, 15, 1.3 + (if k == 0 then 0.2 else 0), 1.4)
		end)
	end
end }
-- glass and mirrors: rings go out from it, and come back in
L.last_glass = { say = "The rings go out, then come back! Mind your step!", pose = "ring", secs = 4.9, run = function(c: any)
	for k = 0, 3 do
		c.mark("ring", c.here, { radius = 13 + k * 13, inner = k * 13 }, 1.5 + k * 0.45, 1.3)
	end
	for k = 0, 3 do
		c.mark("ring", c.here, { radius = 13 + (3 - k) * 13, inner = (3 - k) * 13 }, 3.55 + k * 0.45, 1.3)
	end
end }

return BossMoves
