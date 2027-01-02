--[[
	THE MOVES OF THE ONES WHO COME WITH YOU (server; BitLeveling, ORIGINAL).
	Everyone who fights beside you has a real moveset (Hunter/NpcMoveset), and none of it was ever used
	the way it plays: a ring was drawn and a number came off whatever stood near. Here they use the
	game's own plays (server/HunterLive/Plays: a second one, that only they use). A Tanker rides in
	shoulder first, a Mage plants it and sets it off, an Assassin is behind it before the first cut,
	and what you see is what lands.

	Three things are theirs:
	  the hand     a play asks for its key again, or to be let go (H.tell). They press it as people do: a
	               little late, on two beats out of three, and they hold a charge until it is full
	  the measure  what their moves deal is what their skill always dealt, no more: it gathers while they
	               fight (`owed`), and a move takes its worth out of that, by what moves like it really
	               land (`lands`, learned as they go)
	  manners      what is near you is yours: it isn't pulled, thrown, lifted, stopped or swapped away. No
	               doors, no wall between you and what you fight. One of a team at a time

		local X = Moves.install(L)      L: Allies' own helpers (see there)
		X.earn(r, class, tp, pos, now, w)      once a second in a fight: what their moves are worth by now
		X.cast(r, moves, o) -> bool            o: { now, class, target, tp, pos, dist, st, held, low, lead }
		X.ult(r, ab, o, times, crowd) -> bool  the big one: `times` plain blows on each of `crowd`
		X.show(r, ab, o)                       the same, dealing nothing (a heal that was given already)
		X.heard(r, m, amount)                  a plain blow of theirs landed
		X.struck(r, m, amount) -> amount       a blow is about to land on them
		X.busy(r, now) -> bool                 both hands full: no step and no blow of their own
		X.drop(r)                              nothing of theirs left running
		Moves.EVERY, APART, YOURS, RATE, WANT, CALLS, HAND, POSE
]]
local Moves = {}
Moves.EVERY = { 8, 12 } -- seconds between two of one Hunter's
Moves.APART = 1.2 -- and between two of a team's
Moves.YOURS = 13 -- a foe this near to a player is theirs
Moves.COOL = { Q = 9, E = 12, R = 16, T = 22 }
-- what their skill dealt before, a second, in plain blows, on each of those it reached (Allies: its
-- weight over its cooldown). The same in all, over more kinds of moves
Moves.RATE = { fighter = 1.7 / 6, tanker = 0.6 / 7, assassin = 3.4 / 6, ranger = 1.35 / 8, mage = 2 / 7, healer = 1.4 / 5.5, summoner = 0.75 }

-- when a move is worth it. near: round themselves · far: a way in · crowd: worth more for each one more ·
-- big: for something that lasts · held: when something is after them · flee: when something is on one who
-- shoots · low: when a friend is · moves: it moves foes about · wall: it stands in the way · min: foes
Moves.WANT = {
	["charge/cut"] = { near = true, crowd = 0.15 }, ["charge/shot"] = { crowd = 0.15 }, ["charge/quake"] = { near = true, crowd = 0.25 },
	["string/cuts"] = { near = true }, ["string/thrusts"] = {}, ["string/steps"] = { far = true },
	called = { crowd = 0.15 }, plant = { crowd = 0.15 }, boomerang = { crowd = 0.25 }, bounce = { crowd = 0.25 }, split = { crowd = 0.25 },
	lob = { crowd = 0.25 }, ["sweep/beam"] = { crowd = 0.25 }, ["sweep/breath"] = { near = true, crowd = 0.25 }, ["sweep/wheel"] = { near = true, crowd = 0.3 },
	["pulse/rings"] = { near = true, crowd = 0.3 }, ["pulse/columns"] = { crowd = 0.2 },
	brand = { big = 0.6 }, stance = { big = 0.3 }, focus = {}, ["facing/blade"] = { far = true }, ["facing/shot"] = {},
	height = { near = true, crowd = 0.25, moves = true },
	["turret/bolt"] = { big = 0.4 }, ["turret/spray"] = { near = true, crowd = 0.3 }, ["turret/lantern"] = { big = 0.3, low = 0.8 },
	["trap/foot"] = { flee = 0.9 }, trap = { crowd = 0.1 }, fence = { crowd = 0.25 },
	shatter = { crowd = 0.2, moves = true, wall = true }, ["shatter/ring"] = { near = true, crowd = 0.3, wall = true },
	roller = { crowd = 0.25 }, ["roller/tide"] = { crowd = 0.25, moves = true }, loose = { crowd = 0.15 },
	["hook/to"] = { far = true }, ["hook/from"] = { moves = true, far = true }, ["hook/swing"] = { far = true, crowd = 0.2 },
	seize = { moves = true }, tether = { moves = true }, ["drain/leash"] = {}, ["drain/all"] = { near = true, crowd = 0.3 },
	link = { crowd = 0.3, min = 2 }, ["swap/foe"] = { moves = true, far = true }, ["swap/double"] = { near = true, held = 0.3 },
	echo = {}, ["decoy/burst"] = { flee = 0.8, held = 0.3 }, ["decoy/dummy"] = { held = 0.5, big = 0.2 },
	trail = { crowd = 0.2 }, ["anchor/line"] = { far = true, crowd = 0.2 }, ["anchor/burst"] = { near = true }, ["anchor/mend"] = { held = 0.4 },
	ride = { far = true, crowd = 0.2, moves = true }, flow = { far = true, crowd = 0.2 }, ["veil/smoke"] = { held = 0.4 }, ["veil/burrow"] = { far = true, crowd = 0.2 },
	skyfall = { far = true, crowd = 0.25 }, gates = { never = true },
	riposte = { near = true, held = 0.9 }, shell = { near = true, held = 0.7 }, lives = { near = true, held = 0.7 },
	banner = { big = 0.3, crowd = 0.1, any = true }, lend = { low = 1.2, held = 0.2 }, vow = { held = 0.6, big = 0.3, any = true },
	pack = { big = 0.4 }, hush = { near = true, crowd = 0.35 }, ["inout/spot"] = { crowd = 0.4, min = 2, moves = true }, ["inout/self"] = { near = true, crowd = 0.4, min = 2, moves = true },
	thread = { far = true, crowd = 0.2 }, ["grown/blade"] = { near = true, big = 0.3 }, ["grown/shield"] = { held = 0.4, wall = true }, bowl = { near = true, moves = true },
	juggle = { near = true, moves = true }, carry = { far = true, crowd = 0.2, moves = true }, ["carry/drop"] = { near = true, moves = true }, opening = { near = true, big = 0.5 },
	stowaway = { far = true, held = 0.2 }, guided = { crowd = 0.2 }, ["guided/pillar"] = { low = 0.6, crowd = 0.1 }, locks = { crowd = 0.3 },
	["locks/hands"] = { crowd = 0.4, min = 2, moves = true }, longshot = { long = true }, paint = { crowd = 0.3 }, ["paint/wall"] = { crowd = 0.2, wall = true },
	["bond/give"] = { low = 0.5, any = true }, ["bond/step"] = { low = 0.8, any = true }, ["bond/share"] = { never = true }, ["bond/fetch"] = { never = true },
	garden = { big = 0.3, crowd = 0.2 }, ["garden/light"] = { near = true, low = 0.6 },
	-- (these take hold of what they hit: never of the one you are busy with)
	["dome/keepout"] = { held = 0.7, low = 0.5, moves = true }, maypole = { near = true, crowd = 0.3, moves = true }, ["weakspot/eye"] = { big = 0.4, moves = true },
	ringed = { near = true, crowd = 0.3, moves = true },
	["seesaw/slab"] = { crowd = 0.25, moves = true }, ["callback/one"] = { crowd = 0.2, moves = true }, ["windup/turn"] = { crowd = 0.25, moves = true }, ["thread/loop"] = { crowd = 0.25, moves = true },
	-- (what heals, sings, shines and is called: Hunter/PlaysMagic4 and the packs it joins)
	["poise/wrap"] = { low = 1, any = true }, ["poise/front"] = { near = true, held = 0.6 }, ["poise/calm"] = { near = true, held = 0.6 }, ["poise/dare"] = { near = true, held = 0.4 },
	windrun = { low = 0.4, any = true }, lifeline = { low = 0.8, any = true }, pace = { low = 0.6, any = true }, ["mercy/seal"] = { big = 0.3, low = 0.4 }, ["mercy/flash"] = { held = 0.4 }, rewind = { held = 0.5 }, harvest = { near = true, crowd = 0.3 },
	bed = { low = 0.8, any = true }, grove = { low = 0.7, any = true }, season = { near = true, crowd = 0.3 }, bud = { crowd = 0.25 }, forest = { low = 0.5, crowd = 0.25 }, gale = { near = true, crowd = 0.3, moves = true }, second = { low = 1, any = true }, chalice = { low = 0.7, any = true },
	lull = { near = true, crowd = 0.3 }, peal = { near = true, crowd = 0.3 }, ["street/ring"] = { low = 0.4, crowd = 0.2 }, ["street/rounds"] = { low = 0.7, any = true },
	["squire/knight"] = { big = 0.3 }, ["squire/warden"] = { held = 0.5, low = 0.3 }, ["squire/stag"] = { far = true, crowd = 0.25 }, ["squire/court"] = { big = 0.3, crowd = 0.2, moves = true }, march = { crowd = 0.3 }, ["march/banner"] = { big = 0.3, crowd = 0.3, moves = true }, ["march/riders"] = { far = true, crowd = 0.25, moves = true },
	["lantern/stand"] = { low = 0.7, any = true }, ["sun/noon"] = { crowd = 0.3 }, sun = { low = 0.7, any = true }, grace = { low = 0.9, any = true }, rebirth = { low = 0.9, any = true }, orchard = { low = 0.8, any = true },
	["dome/rain"] = { held = 0.6, low = 0.4, moves = true }, signature = { near = true, crowd = 0.3 }, timber = { near = true, crowd = 0.25 }, ["dome/fortress"] = { near = true, held = 0.5, crowd = 0.3, moves = true },
	-- (Hunter/PlaysMagic3, 5 and 6. `moves`: it carries them off, lifts, sinks or throws them)
	["current/lash"] = { crowd = 0.25, moves = true }, ["current/road"] = { far = true, crowd = 0.1, moves = true },
	upturn = { crowd = 0.25, moves = true }, ["upturn/all"] = { near = true, crowd = 0.3, moves = true },
	phase = { far = true, held = 0.3 }, burnin = { big = 0.5 }, weather = { crowd = 0.3 }, ["weather/thunder"] = { crowd = 0.3, big = 0.2 }, scissor = { crowd = 0.2 },
	pitfall = { crowd = 0.3, moves = true }, catcher = { held = 0.6, moves = true }, overhead = { crowd = 0.2 }, ["overhead/stone"] = { held = 0.3, crowd = 0.2 },
	cell = { crowd = 0.3, moves = true }, ["cell/crystal"] = { big = 0.4 }, stormeye = { near = true, crowd = 0.3, held = 0.3 }, ["stormeye/calm"] = { near = true, low = 0.6, held = 0.3 },
	tread = { far = true, crowd = 0.2, moves = true }, bundle = { crowd = 0.4, min = 2, moves = true }, kindle = { crowd = 0.25 }, crossing = { crowd = 0.2 },
	shove = { crowd = 0.2, held = 0.3, moves = true }, circler = { crowd = 0.25 }, taps = { crowd = 0.25 }, kneel = { crowd = 0.3, moves = true }, turnover = { crowd = 0.3, moves = true },
	encore = { crowd = 0.3 }, prism = { crowd = 0.3 }, cyclone = { crowd = 0.4, moves = true }, swallow = { crowd = 0.4, moves = true }, toll = { crowd = 0.35 }, orbits = { near = true, crowd = 0.3 },
	arcway = { crowd = 0.35 }, sunrise = { crowd = 0.3 }, flights = { crowd = 0.3 }, overcast = { crowd = 0.35 }, windwall = { crowd = 0.3, moves = true },
	flood = { crowd = 0.35, moves = true }, whiteout = { crowd = 0.35, moves = true }, icepeak = { near = true, crowd = 0.3, moves = true }, runes = { crowd = 0.35, moves = true },
	circles = { crowd = 0.25, moves = true }, rink = { near = true, crowd = 0.3, moves = true }, liverod = { near = true, crowd = 0.3 }, pools = { crowd = 0.35, moves = true },
	mountain = { crowd = 0.35, moves = true }, whitesky = { crowd = 0.35 }, constellation = { crowd = 0.35, moves = true }, leafpage = { crowd = 0.35, moves = true }, twinsuns = { crowd = 0.3, moves = true },
	bellows = { near = true, crowd = 0.25, moves = true }, horizon = { crowd = 0.25, moves = true }, skycrack = { crowd = 0.35, moves = true }, ninth = { crowd = 0.25, big = 0.4, moves = true }, icecrown = { near = true, crowd = 0.3, moves = true },
	gusts = { crowd = 0.35, moves = true }, spearline = { crowd = 0.25, moves = true },
	-- (a Gravecaller's)
	["bones/cage"] = { crowd = 0.35, moves = true }, ["bones/wall"] = { crowd = 0.25, moves = true, wall = true }, ["bones/hands"] = { crowd = 0.35 }, ["bones/coat"] = { near = true, held = 0.5 },
	["bones/hand"] = { crowd = 0.3, big = 0.3 }, ["bones/gate"] = { crowd = 0.35 }, ["point/one"] = { big = 0.4 }, ["point/rush"] = { crowd = 0.3 },
	-- (moves without a play: by their shape)
	nova = { near = true, crowd = 0.3 }, shockwave = { near = true, crowd = 0.3 }, slash = { near = true }, cone = { near = true, crowd = 0.2 }, orbit = { near = true, crowd = 0.2 },
	dash = { far = true }, leap = { far = true }, blink = { far = true }, taunt = { near = true, held = 0.4 }, field = { crowd = 0.3 }, rain = { crowd = 0.3 },
	ward = { near = true, held = 0.7 }, dome = { held = 0.7, low = 0.5 }, renew = { low = 0.9, any = true }, motes = { low = 0.9, any = true }, haste = { any = true }, aura = { big = 0.3, any = true },
} :: { [string]: any }

-- those who call others call them first, and again when they are gone: the rest of their moves come between
-- (a Beastcaller's bull and bear were always worth more, and one in three never called its pack in a fight)
Moves.CALLS = { pack = 2, squire = 2, march = 2 } :: { [string]: number }

-- how long until the key goes down again, by what it says then (never: it does it by itself)
Moves.HAND = {
	["SET OFF"] = { 0.9, 1.7 }, ["SEND IT"] = { 0.18, 0.34 }, ["CASH IN"] = { 3, 4.6 }, ["BREAK IT"] = { 0.9, 1.5 }, LOOSE = { 1.2, 2.2 },
	SHOVE = { 0.8, 1.3 }, HAUL = { 0.7, 1.2 }, CHANGE = { 1.1, 2 }, RETURN = { 0.9, 1.6 }, ["GIVE BACK"] = { 1.6, 2.2 }, BURST = { 2.2, 3.8 },
	MEND = { 3.2, 4.8 }, SEND = { 1, 2 }, CHARGE = { 3, 5 }, PULL = { 1, 1.8 }, ["CALL IT"] = false, CRASH = { 0.9, 1.4 },
	["DROP IT"] = { 1.2, 2.2 }, ["ALL OF IT"] = { 2.4, 4 }, AGAIN = { 0.5, 0.75 }, AWAY = { 0.55, 0.8 }, DOWN = { 0.55, 0.8 }, WHIP = { 1.5, 2.4 }, ["STEP OUT"] = { 1.2, 2.1 },
	SHOOT = { 1.5, 2.3 },
	["TURN IT"] = { 1.5, 2.3 }, DROP = { 0.85, 1.1 }, ["STEP IN"] = { 1, 1.8 }, ["OPEN IT"] = { 1.8, 3 }, THROW = { 1.3, 2.3 }, HEAVIER = { 0.5, 0.8 }, FIRE = { 0.9, 1.7 },
	["LET IT FALL"] = { 2.6, 3.4 }, BREAK = { 1.4, 2.3 }, SHATTER = { 1.4, 2.3 }, ["BLOW IT OUT"] = { 2.4, 3.6 }, ["DRAG THEM"] = { 0.8, 1.3 }, ["PULL BACK"] = { 0.8, 1.3 },
	["SEND IT ON"] = { 1, 1.8 }, POINT = { 0.5, 0.8 }, ["NEXT PAGE"] = { 0.5, 0.9 }, ["HURL THEM"] = { 2.4, 3.4 }, ["LET GO"] = { 2.4, 3.2 }, NOW = { 0.75, 0.95 },
	["ALL CHARGE"] = { 5.5, 7.5 }, ["LINE UP"] = { 1.6, 2 }, ["ROOF DOWN"] = { 0.4, 0.9 }, NOON = false,
} :: { [string]: any }

-- what the body does with it (client/NpcPoses), as it goes off and at the beats that follow
Moves.POSE = {
	charge = "gather", ["charge/shot"] = "aim", ["string/thrusts"] = "thrust", ["string/steps"] = "thrust", called = "raise", plant = "throw", ["plant/ground"] = "plant",
	boomerang = "throw", bounce = "throw", split = "push", lob = "throw", ["sweep/beam"] = "push", ["sweep/breath"] = "push", ["sweep/wheel"] = "spin", pulse = "slam",
	brand = "throw", stance = "raise", ["focus/blade"] = "spin", ["focus/bolt"] = "push", ["facing/blade"] = "thrust", ["facing/shot"] = "aim", height = "leap",
	turret = "plant", trap = "plant", fence = "raise", shatter = "slam", roller = "push", loose = "raise", hook = "throw", seize = "push", tether = "throw",
	drain = "push", link = "raise", swap = "spin", echo = "spin", ["echo/mirror"] = "thrust", decoy = "roll", ["anchor/line"] = "thrust", anchor = "plant", ride = "ram", flow = "thrust",
	["veil/smoke"] = "roll", ["veil/burrow"] = "plant", skyfall = "leap", riposte = "brace", shell = "brace", lives = "raise", banner = "plant", lend = "push", vow = "brace",
	pack = "call", hush = "raise", inout = "raise", thread = "thrust", grown = "spin", ["grown/shield"] = "brace", bowl = "push", juggle = "raise", carry = "ram", ["carry/drop"] = "leap",
	opening = "thrust", stowaway = "roll", guided = "push", ["guided/pillar"] = "raise", locks = "gather", longshot = "aim", paint = "push", bond = "push", garden = "plant",
	current = "push", upturn = "raise", ["upturn/all"] = "slam", phase = "thrust", burnin = "push", weather = "raise", scissor = "push", pitfall = "slam", catcher = "brace",
	overhead = "raise", ["overhead/arrow"] = "aim", cell = "raise", stormeye = "raise", tread = "thrust", bundle = "throw", kindle = "push", crossing = "push", shove = "push",
	weakspot = "aim", circler = "throw", taps = "plant", kneel = "raise", turnover = "raise", encore = "raise", prism = "push", cyclone = "raise", swallow = "raise", toll = "raise",
	orbits = "spin", arcway = "raise", sunrise = "raise", flights = "aim", overcast = "raise", windwall = "push",
	flood = "raise", whiteout = "push", icepeak = "slam", runes = "raise", circles = "raise", rink = "slam", liverod = "raise", pools = "raise",
	mountain = "raise", whitesky = "raise", constellation = "aim", leafpage = "raise", twinsuns = "raise", bellows = "push", horizon = "aim", skycrack = "aim", ninth = "raise", icecrown = "slam",
	gusts = "push", spearline = "throw",
	dash = "thrust", leap = "leap", blink = "spin", nova = "slam", shockwave = "slam", slash = "spin", cone = "push", taunt = "taunt", ward = "brace", dome = "raise",
} :: { [string]: any }
Moves.BEAT = {
	loose = { cut = "spin", shot = "loose", quake = "slam", out = "push", one = "push", rain = "push" }, beat = { cuts = "spin", thrusts = "thrust", steps = "thrust", rings = "slam", columns = "slam" },
	burst = "push", smash = "slam", dash = "thrust", dive = "slam", shove = "push", cash = "push", mark = "raise", crash = "slam", change = "spin", snap = "thrust", answer = "thrust",
	give = "slam", pounce = "call", pull = "spin", slam = "slam", throw = "throw",
	up = "raise", spike = "slam", off = "push", whip = "throw", fall = { carry = "slam" },
} :: { [string]: any }

local V3 = Vector3.new
local rnd = math.random

function Moves.install(L: any): any
	local X: any = { runs = 0, landed = 0, used = {}, bit = {} } -- (used, bit: [play form] = times it was cast, blows of it that landed; tests read them)
	local P: any, H: any = nil, nil
	local serial = 0
	local now_: any = nil -- whose move this is, while it runs
	local run: () -> () -- (sets the clock going: below)
	local lands: { [string]: number } = {} -- [move] = what it deals in all against what one foe takes of it
	local FoeBody: any = nil
	pcall(function()
		FoeBody = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("FoeBody"))
	end)

	local function flat(v: Vector3): Vector3
		local f = V3(v.X, 0, v.Z)
		return if f.Magnitude > 1e-3 then f.Unit else V3(0, 0, -1)
	end
	local function v3t(v: Vector3): { number }
		return { math.floor(v.X * 10 + 0.5) / 10, math.floor(v.Y * 10 + 0.5) / 10, math.floor(v.Z * 10 + 0.5) / 10 }
	end
	local function posOf(m: any): Vector3?
		if not m or m.removed then
			return nil -- (fallen, and its body is gone: they look for somebody else)
		end
		local root = m.model and m.model.PrimaryPart
		return if root and m.hum.Health > 0 then root.Position else nil
	end
	-- near a player: theirs
	local function yours(m: any): boolean
		local mp = posOf(m)
		return mp ~= nil and #L.playersNear(mp, Moves.YOURS) > 0
	end
	local function great(m: any): boolean
		return m.boss or m.mid or m.elite or m.raidBoss or m.worldBoss or false
	end
	-- each of them is somebody to the plays, as a player is: an id under every real one, and a body
	local function keyOf(r: any): any
		if not r.key or r.key.Character ~= r.model then
			serial += 1
			r.key = { UserId = -1000 - serial, Parent = true, Character = r.model, r = r }
			r.model:SetAttribute("CastId", r.key.UserId)
		end
		return r.key
	end
	local function standing(r: any): boolean
		return r.model ~= nil and r.model.Parent ~= nil and r.hum.Health > 0 and not r.knocked
	end

	-- ── the plays' helpers, for one of them ──
	-- what their moves can land on: the monsters of the place they're in
	local function within(center: Vector3, radius: number, spare: number): { any }
		return if now_ then L.near(now_.r, center, radius + spare) else {}
	end
	local function build(): boolean
		if P then
			return true
		end
		local base = L.helpers and L.helpers()
		if not base or not base.healPlayer or not base.MovePlay then
			return false
		end
		H = table.clone(base)
		H.monsterPos = posOf
		H.monstersIn = function(center: Vector3, radius: number): { any }
			local out = {}
			for _, m in within(center, radius, 14) do
				local mp = posOf(m)
				if mp and not m.rival then
					local off = V3(mp.X - center.X, 0, mp.Z - center.Z).Magnitude
					local gap, over = off, math.abs(mp.Y - center.Y)
					if FoeBody then
						gap, over = FoeBody.off(m, center)
					end
					if (off < radius + m.def.size * 2 or gap < radius + 1) and over < radius + 8 then
						table.insert(out, m)
					end
				end
			end
			return out
		end
		H.nearestAhead = function(pos: Vector3, look: Vector3, range: number, dot: number, skip: any?): any
			local best, bd = nil, math.huge
			for _, m in within(pos, range, 14) do
				local mp = posOf(m)
				if mp and not m.rival and not (skip and skip[m]) then
					local d = (mp - pos).Magnitude
					if d >= range + m.def.size * 2 and FoeBody then
						local gap, over = FoeBody.off(m, pos)
						d = gap + over
					end
					if d < range + m.def.size * 2 and d < bd and (d < 4 or look:Dot(flat(mp - pos)) > dot) then
						best, bd = m, d
					end
				end
			end
			return best
		end
		H.along = function(pos: Vector3, dir: Vector3, length: number, width: number): { any }
			local out = {}
			for _, m in within(pos + dir * length * 0.5, length * 0.5, width + 14) do
				local mp = posOf(m)
				if mp and not m.rival then
					local rel = V3(mp.X - pos.X, 0, mp.Z - pos.Z)
					local t = rel:Dot(dir)
					local deep, wide = 0, 0
					if FoeBody then
						deep, wide = FoeBody.across(m, dir), FoeBody.across(m, V3(-dir.Z, 0, dir.X))
					end
					if t > -2 - deep and t < length + math.max(m.def.size * 2, deep) and (rel - dir * t).Magnitude < width + math.max(m.def.size * 1.5, wide) then
						table.insert(out, m)
					end
				end
			end
			return out
		end
		-- (what is near you stays where it is, and nobody lands where there is no floor)
		H.clearDistance = function(from: Vector3, dir: Vector3, dist: number, body: any?): number
			if body and body.PrimaryPart and #L.playersNear(body.PrimaryPart.Position, Moves.YOURS) > 0 then
				return 0
			end
			local far = base.clearDistance(from, dir, dist, body)
			if not body and far > 3 and base.under then
				local ok, drop = pcall(base.under, from + dir * far + V3(0, 2, 0))
				if ok and (drop == nil or drop > 12) then
					return 0
				end
			end
			return far
		end
		H.under = function(from: Vector3): number?
			return if now_ and (now_.r.aloft or 0) > os.clock() then 12 else base.under(from)
		end
		H.as = function(key: any, fn: any, ...: any): any
			local was = now_
			now_ = key
			local ok, out = pcall(fn, ...)
			now_ = was
			if P then
				run() -- (a second half that begins when all else is over has nobody else to set the clock going)
			end
			if not ok then
				warn("[AllyMoves] " .. tostring(out))
				return nil
			end
			return out
		end
		H.addGuard = function(who: any, mult: number, seconds: number)
			local r = type(who) == "table" and rawget(who, "r")
			if r then
				base.guardNpc(r, math.max(mult, 0.5), math.min(seconds, 5))
			elseif base.addGuard then
				-- (a friend's shield over you: half of what it is over themselves)
				base.addGuard(who, 1 - (1 - mult) * 0.5, math.min(seconds, 4))
			end
		end
		H.addBuff = function(who: any, buff: any, seconds: number)
			local r = type(who) == "table" and rawget(who, "r")
			if r and type(buff) == "table" and type(buff.dmg) == "number" then
				base.buffNpc(r, { dmg = math.min(buff.dmg, 1.08) }, math.min(seconds, 6))
			end
		end
		H.buffNpc = function(r: any, buff: any, seconds: number)
			if type(buff) == "table" and type(buff.dmg) == "number" then
				base.buffNpc(r, { dmg = math.min(buff.dmg, 1.08) }, seconds)
			end
		end
		H.guardNpc = function(r: any, mult: number, seconds: number)
			base.guardNpc(r, math.max(mult, 0.6), seconds)
		end
		-- (what a move mends is a little, out of what one cast may give: Allies gives the rest)
		local function give(hum: any, share: number): number
			local r = now_ and now_.r
			local left = r and r.mends
			if not left then
				return 0
			end
			local had = left[hum] or left.each or 0
			local s = math.min(share, had)
			left[hum] = had - s
			return s
		end
		H.healPlayer = function(p: any, share: number)
			local s = give(p.hum, share)
			if s <= 0 then
				return
			end
			if type(p.player) == "table" then
				p.hum.Health = math.min(p.hum.MaxHealth, p.hum.Health + p.hum.MaxHealth * s)
			else
				base.healPlayer({ hum = p.hum, player = p.player, root = p.root }, s)
			end
		end
		H.healNpc = function(r: any, share: number)
			local s = give(r.hum, share)
			if s > 0 then
				base.healNpc(r, s)
			end
		end
		H.npcAlliesIn = function(center: Vector3, radius: number): { any }
			local out = {}
			for _, r in base.npcAlliesIn(center, radius) do
				if now_ and r.dungeon == now_.r.dungeon and not r.knocked then
					table.insert(out, r)
				end
			end
			return out
		end
		H.playersIn = function(center: Vector3, radius: number): { any }
			return L.playersNear(center, radius)
		end
		H.slow = function(m: any, factor: number, seconds: number)
			if not great(m) then
				base.slow(m, math.max(factor, 0.55), math.min(seconds, 2))
			end
		end
		H.stun = function(m: any, seconds: number)
			if not great(m) and not yours(m) then
				base.stun(m, math.min(seconds, 0.8))
			end
		end
		H.push = function(m: any, from: Vector3, ab: any, far: number?)
			if not great(m) and not yours(m) then
				base.push(m, from, if ab.knock then { knock = math.min(ab.knock, 34) } else ab, far)
			end
		end
		H.lure = function(m: any, at: Vector3, seconds: number)
			if not great(m) and not yours(m) then
				base.lure(m, at, math.min(seconds, 2.5))
			end
		end
		H.walking, H.cools = {}, {}
		H.fx = function(what: string, d: any)
			if type(d) == "table" and type(d.player) == "number" and d.player < 0 then
				d.npc = true
				if type(d.n) == "number" and d.n > 0 then
					d.n = -d.n -- (a cast's number is its own: yours count up from one, theirs down)
				end
				local r = now_ and now_.r
				local b = d.ev and Moves.BEAT[d.ev]
				local id = if type(b) == "table" then b[d.form] or b[d.play] else b
				if r and id and d.play and not (d.ev == "beat" and d.k == 1 and d.play == "string") then
					L.pose(r, id)
				end
			end
			base.fx(what, d)
		end
		H.tell = function(key: any, d: any)
			local r = type(key) == "table" and rawget(key, "r")
			if not r then
				return
			elseif d.fx == "again" and (d.left or 0) > 0 then
				X.press(r, key, d)
			elseif d.fx == "playMove" then
				X.body(r, key, d)
			end
		end
		local ok, made = pcall(function()
			return (L.Plays or require(script.Parent:WaitForChild("Plays"))).install(H)
		end)
		if not ok then
			warn("[AllyMoves] " .. tostring(made))
			return false
		end
		P = made
		X.plays = P
		return true
	end

	-- ── the clock ── (twenty times a second while one of them has something standing, and not at all else)
	local ticking = false
	local function tick()
		if P.running() == 0 then
			ticking = false
			return
		end
		P.step(os.clock())
		task.delay(0.05, tick)
	end
	function run()
		if not ticking and P.running() > 0 then
			ticking = true
			task.delay(0.05, tick)
		end
	end

	-- ── the hand ──
	-- where they aim now: at what they fight, or the nearest
	local function aimOf(r: any): any
		local mp = posOf(r.prey)
		if not mp then
			local root = r.model.PrimaryPart
			local bd = math.huge
			for _, m in L.near(r, root.Position, 36) do
				local at = posOf(m)
				if at and (at - root.Position).Magnitude < bd then
					mp, bd = at, (at - root.Position).Magnitude
				end
			end
		end
		return mp and { mp.X, mp.Y, mp.Z } or nil
	end
	function X.press(r: any, key: any, d: any)
		local slot = d.slot
		local w = P.waiting(key, slot)
		local c = w and w.c
		if not c then
			return
		end
		local function down()
			if standing(r) then
				local now = P.waiting(key, slot)
				if now and now.c == c then
					H.as(key, P.again, key, slot, aimOf(r))
					run()
				end
			end
		end
		if d.hold then
			-- (full, more often than not)
			local full = math.max(0.2, (d.left or 1) - 0.5)
			local t = full * (if rnd() < 0.72 then 1.01 else 0.5)
			r.busyUntil = math.max(r.busyUntil or 0, os.clock() + t)
			task.delay(t, function()
				local now = P.waiting(key, slot)
				if standing(r) and now and now.c == c then
					r.busyUntil = os.clock() + 0.3
					H.as(key, P.letGo, key, slot, aimOf(r))
					run()
				end
			end)
			return
		end
		if d.word == "ON THE BEAT" then
			if c.told then
				return
			end
			c.told = true
			for k = 1, c.ab.beats or 3 do
				if rnd() < 0.7 then
					task.delay((c.ab.beat or 0.7) * k + (rnd() - 0.4) * 0.2, down)
				end
			end
			return
		end
		local h = Moves.HAND[d.word]
		if h == false then
			return
		end
		h = h or { 0.3, 0.48 }
		local t = math.min(h[1] + rnd() * (h[2] - h[1]), math.max(0.1, (d.left or 1) - 0.1))
		if d.word == "SHOOT" then
			r.busyUntil = math.max(r.busyUntil or 0, os.clock() + t) -- (it steadies while they stand)
		end
		task.delay(t, down)
	end
	-- an aim that passes over them one by one (a mark for each), or draws a line across where they stand
	local function drawn(r: any, key: any, ab: any, at: Vector3, look: Vector3)
		local n = if ab.play == "locks" then 8 else 10
		local list = if ab.play == "locks" then L.near(r, at, 18) else {}
		local side = V3(-look.Z, 0, look.X)
		if ab.form == "river" or rnd() < 0.4 then
			side = look
		end
		for i = 1, n do
			task.delay((i - 1) * (if ab.play == "locks" then 0.15 else 0.1), function()
				if standing(r) then
					local p = if #list > 0 then posOf(list[(i - 1) % #list + 1]) elseif ab.play == "locks" then nil else at + side * ((i - 1) / (n - 1) - 0.5) * 22
					if p then
						P.steer(key, { p.X, p.Y, p.Z })
					end
				end
			end)
		end
		r.drawing = os.clock() + n * 0.15
	end
	-- their body: sprung up, dropped, set running (a player's own machine does that for a player)
	function X.body(r: any, key: any, d: any)
		local root = r.model.PrimaryPart :: BasePart
		local now = os.clock()
		if d.kind == "spring" then
			pcall(function()
				r.hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end)
			root.AssemblyLinearVelocity = V3(root.AssemblyLinearVelocity.X, math.min(d.up or 54, 54), root.AssemblyLinearVelocity.Z)
			r.aloft, r.busyUntil = now + 0.5, now + 0.55
		elseif d.kind == "dive" then
			local dir = if type(d.dir) == "table" then V3(d.dir[1], 0, d.dir[3]) else V3(0, 0, 0)
			root.AssemblyLinearVelocity = dir * 24 + V3(0, -100, 0)
			r.busyUntil = now + 0.3
		elseif d.kind == "sky" then
			local time = math.min(d.time or 1, 1.6)
			root.AssemblyLinearVelocity = V3(0, 95, 0)
			r.busyUntil = now + time + 0.25
			task.delay(0.3, function()
				if root.Parent then
					root.Anchored = true
				end
			end)
			-- (and down, whatever became of the move)
			task.delay(time - 0.04, function()
				if root.Parent then
					root.Anchored = false
					root.AssemblyLinearVelocity = V3(0, -90, 0)
				end
			end)
		elseif d.kind == "ride" then
			r.ride = { untilT = now + math.min(d.time or 1.4, 2), key = key }
			r.busyUntil = r.ride.untilT
			X.ridden(r, now)
		elseif d.kind == "stop" then
			r.ride = nil
			r.busyUntil = now + 0.15
		end
	end
	function X.ridden(r: any, now: number)
		local ride = r.ride
		if not ride then
			return
		elseif now > ride.untilT then
			r.ride = nil
			return
		end
		local root = r.model.PrimaryPart :: BasePart
		local aim = aimOf(r)
		local way = if aim then flat(V3(aim[1], 0, aim[3]) - root.Position) else flat(root.CFrame.LookVector)
		P.steer(ride.key, aim)
		r.hum.WalkSpeed, r.pace = 38, 38
		r.hum:MoveTo(root.Position + way * 24)
	end
	function X.busy(r: any, now: number): boolean
		if r.key and r.prey and P and now > (r.drawing or 0) then
			local aim = aimOf(r)
			if aim then
				P.steer(r.key, aim)
			end
		end
		if r.ride then
			X.ridden(r, now)
		end
		return now < (r.busyUntil or 0)
	end

	-- ── the measure ──
	function X.earn(r: any, class: string, tp: Vector3, pos: Vector3, now: number, w: number?)
		local dt = now - (r.earnAt or -9)
		if dt < 0.95 then
			return
		end
		r.earnAt = now
		dt = math.min(dt, 1.6)
		local n = 1
		if class == "fighter" then
			n = #L.near(r, tp, 10)
		elseif class == "tanker" then
			n = #L.near(r, pos, 26)
		elseif class == "mage" then
			n = #L.near(r, tp, 12)
		elseif class == "ranger" then
			n = math.min(4, #L.near(r, pos, 55))
		end
		local rate = (Moves.RATE[class] or 0.25) * (w or 1) * math.max(1, n)
		r.owed = math.min((r.owed or 0) + rate * dt, rate * 17)
	end
	local function learn(c: any)
		task.delay(math.clamp((c.ab.duration or 1) + 1.5, 2.5, 9), function()
			if c.dealt > 0 then
				lands[c.ab.id] = (lands[c.ab.id] or 1.3) * 0.6 + (c.dealt / c.asked) * 0.4
			else
				-- (it hit nothing: the next like it is worth no more for that)
				lands[c.ab.id] = math.max(0.7, (lands[c.ab.id] or 1.3) * 0.85)
			end
		end)
	end

	-- ── a move going off ──
	local function reachOf(ab: any, w: any): number
		if w.any then
			return 40
		elseif w.near then
			return if ab.play == "sweep" or ab.shape == "cone" or ab.play == "charge" and ab.form == "cut" or ab.play == "string" or ab.shape == "slash" then (ab.range or 12) else math.max(8, ab.radius or 10)
		end
		return math.max(ab.range or 0, ab.radius or 0, 10)
	end
	local function wantOf(ab: any): any
		return Moves.WANT[(ab.play or "") .. "/" .. (ab.form or "")] or Moves.WANT[ab.play or ab.shape or "none"] or {}
	end
	-- how good it is now (nil: not now)
	local function fits(r: any, ab: any, o: any): number?
		local w = wantOf(ab)
		if w.never or o.dist > reachOf(ab, w) + (o.target.def.size or 1) * 2 or (w.min and o.crowd < w.min) or ((w.moves or w.wall) and o.yours) then
			return nil
		end
		local s = 1 + rnd() * 0.8 + (w.crowd or 0) * math.min(4, o.crowd - 1)
		if w.far then
			s += if o.dist > 13 then 0.7 else -0.2
		elseif w.long then
			s += if o.dist > 22 then 0.7 else -0.6
		end
		if w.big then
			s += if great(o.target) then w.big else -0.4
		end
		if w.held then
			s += if o.held or o.hurt then w.held else -0.6
		end
		if w.low then
			s += if o.low then w.low else -0.4
		end
		if w.flee then
			s += if o.pressed then w.flee else -0.9
		end
		if r.summoner and o.now >= (r.callAt or 0) then
			s += Moves.CALLS[ab.play or ""] or 0
		end
		if r.lastSlot == ab.slot then
			s -= 0.8
		end
		return s
	end
	-- the moves without a play of their own: a dash through them, a ring, a line, a place that burns
	local function plain(c: any)
		local ab, pos, look = c.ab, c.pos, c.look
		local kind, shape = ab.kind, ab.shape
		local function set(list: { any }, share: number, from: Vector3, light: boolean?)
			for _, m in list do
				if m.hum.Health > 0 then
					c.apply(m, c.dmg * share, from, share, light)
				end
			end
		end
		local function later(t: number, fn: any)
			task.delay(t, function()
				if c.fine() then
					H.as(c.player, fn)
				end
			end)
		end
		local spots = {}
		if kind == "dash" or kind == "blink" then
			local want = math.min(ab.range or 24, (c.at - pos).Magnitude + (if shape == "leap" then 0 else 5))
			local d = H.clearDistance(pos, look, want)
			local dest = pos + look * d
			c.ch:PivotTo(CFrame.lookAt(dest, dest + (if shape == "dash" then look else flat(c.at - dest))))
			c.msg.to = v3t(dest)
			set(if shape == "leap" then H.monstersIn(dest, ab.radius or 9) else H.along(pos, look, d + 5, ab.width or 5), 1, pos)
		elseif kind == "zone" or kind == "construct" then
			local at = if shape == "orbit" then pos else c.at
			c.msg.to, c.msg.at = v3t(at), v3t(if kind == "construct" then pos else at)
			for k = 1, 5 do
				later(k * math.min(ab.duration or 4, 5) / 5, function()
					set(H.monstersIn(if shape == "orbit" then c.root.Position else at, ab.radius or 11), 0.2, at, k > 1)
				end)
			end
		elseif kind == "beam" or kind == "projectile" or kind == "chain" then
			c.msg.to = v3t(pos + look * math.min(ab.range or 40, (c.at - pos).Magnitude + 10))
			local list = if kind == "beam" then H.along(pos, look, ab.range or 40, ab.width or 4) else H.monstersIn(c.at, if kind == "chain" then (ab.jump or 14) else 5)
			for i = #list, (ab.chains or ab.count or 4) + 1, -1 do
				table.remove(list, i)
			end
			set(list, 1, pos)
			for _, m in list do
				table.insert(spots, v3t(posOf(m) or c.at))
			end
		else
			local own = ab.center == "self" or shape == "taunt" or kind == "shield" or kind == "buff" or kind == "heal"
			local at = if own then pos else c.at
			c.msg.to = v3t(at)
			local list = H.monstersIn(at, ab.radius or ab.range or 11)
			for i = #list, 1, -1 do
				local mp = posOf(list[i])
				if ab.arc and mp and (mp - pos).Magnitude > 4 and look:Dot(flat(mp - pos)) < ab.arc then
					table.remove(list, i)
				end
			end
			later(math.min(ab.delay or 0.12, 0.8), function()
				set(list, 1, at)
			end)
			for _, m in list do
				table.insert(spots, v3t(posOf(m) or at))
			end
		end
		c.msg.targets = spots
	end
	-- dmg: what one foe takes of all of it
	local function go(r: any, ab: any, o: any, dmg: number, mends: any?): any
		local key = keyOf(r)
		local root = r.model.PrimaryPart :: BasePart
		local now = o.now
		local pos = root.Position
		local at = posOf(o.target) or o.tp or pos + root.CFrame.LookVector * 12
		local look = if (at - pos).Magnitude > 1 then flat(at - pos) else flat(root.CFrame.LookVector)
		root.CFrame = CFrame.lookAt(pos, pos + look)
		r.prey = o.target
		r.mends = mends or { each = 0.02 }
		local place = r.dungeon
		local floorY = math.floor((pos.Y - 3) * 100) / 100
		local msg: any = {
			ability = ab.id, casterClass = r.class, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot, player = key.UserId, rank = r.rank,
			at = v3t(pos), dir = { look.X, 0, look.Z }, floor = floorY, radius = ab.radius, range = ab.range, duration = ab.duration, npc = true, up = ab.up,
		}
		local c: any
		c = {
			player = key, ch = r.model, h = r.hum, root = root, ab = ab, slot = ab.slot, class = r.class, pos = pos, look = look, aim = { at.X, at.Y, at.Z }, at = at,
			floorY = floorY, dmg = dmg, base = o.base or dmg, msg = msg, focus = rnd(2, 4), dealt = 0, asked = dmg,
			fine = function(): boolean
				return standing(r) and r.dungeon == place
			end,
			smartAim = function(range: number, _radius: number): Vector3
				local mp = posOf(r.prey) or at
				local here = root.Position
				local off = V3(mp.X - here.X, 0, mp.Z - here.Z)
				return if off.Magnitude > range then V3(here.X, pos.Y, here.Z) + off.Unit * range else V3(mp.X, pos.Y, mp.Z)
			end,
		}
		local what = (ab.play or ab.shape or "?") .. " " .. (ab.form or "")
		c.apply = function(m: any, amount: number, from: Vector3, _share: number?, light: boolean?)
			if amount > 0 and not m.rival then
				c.dealt += amount
				r.owed = (r.owed or 0) - amount / math.max(1e-6, c.base)
				X.landed += 1
				X.bit[what] = (X.bit[what] or 0) + 1
				L.hit(r, m, amount, ab.element)
			end
			if light or m.hum.Health <= 0 then
				return
			end
			if ab.slow then
				H.slow(m, ab.slow, ab.slowFor or 2)
			end
			if ab.stun then
				H.stun(m, ab.stun)
			end
			if ab.knock or ab.launch then
				H.push(m, from, ab)
			end
		end
		H.as(key, function()
			if not (ab.play and P.run(c)) then
				plain(c)
			end
		end)
		if ab.play == "locks" or ab.play == "paint" then
			drawn(r, key, ab, at, look)
		end
		if not r.busyUntil or r.busyUntil < now + 0.35 then
			r.busyUntil = now + 0.35
		end
		local id = Moves.POSE[(ab.play or "") .. "/" .. (ab.form or "")] or Moves.POSE[ab.play or ab.shape or "none"] or "raise"
		L.pose(r, id)
		msg.n = msg.n and -math.abs(msg.n)
		L.fx("ability", msg)
		X.runs += 1
		X.used[what] = (X.used[what] or 0) + 1
		r.castN = (r.castN or 0) + 1
		run()
		if dmg > 0 then
			learn(c)
		end
		-- (up first, and then down on them: one move's worth in the two)
		if ab.play == "height" then
			c.dmg *= 0.55
			task.delay(0.34, function()
				if c.fine() then
					r.aloft = os.clock() + 0.4
					local here = root.Position
					local two = table.clone(c)
					two.pos, two.look, two.msg = here, flat((posOf(r.prey) or at) - here), table.clone(msg)
					two.apply = c.apply
					H.as(key, P.run, two)
					L.pose(r, if ab.form == "slam" then "slam" else "loose")
					run()
				end
			end)
		end
		return c
	end

	X.go, X.wantOf, X.lands, X.build = go, wantOf, lands, build
	-- one of a team at a time, a second apart, and never into the middle of yours
	local streets: any = { castAt = -9 }
	local function clear(o: any): boolean
		local st = o.st or streets
		return o.now - (st.castAt or -9) >= Moves.APART and o.now - (st.leadUlt or -9) >= 1.6
	end
	function X.cast(r: any, moves: any, o: any): boolean
		local now = o.now
		if r.moveAt == nil then
			r.moveAt = now + 1 + rnd() * 5
		end
		if now < r.moveAt or not clear(o) or not build() then
			return false
		end
		o.crowd = math.max(1, #L.near(r, o.tp, 12))
		o.pressed = L.ranged(o.class) and #L.near(r, o.pos, 8) > 0
		o.yours = #L.playersNear(o.tp, Moves.YOURS) > 0
		o.hurt = r.hum.Health < r.hum.MaxHealth * 0.6
		r.slotAt = r.slotAt or {}
		local best, bs = nil, 0
		for _, slot in { "Q", "E", "R", "T" } do
			local ab = moves[slot]
			if ab and now >= (r.slotAt[slot] or 0) then
				local s = fits(r, ab, o)
				if s and s > bs then
					best, bs = ab, s
				end
			end
		end
		if not best then
			r.moveAt = now + 0.4
			return false
		end
		local b = o.base
		-- (its worth of what has gathered, by how much of a move like it lands)
		local each = math.clamp(math.max(0, r.owed or 0) / math.clamp(lands[best.id] or 1.3, 0.6, 8), 0.5, 5)
		r.lastSlot = best.slot
		r.slotAt[best.slot] = now + (Moves.COOL[best.slot] or 12)
		r.moveAt = now + Moves.EVERY[1] + rnd() * (Moves.EVERY[2] - Moves.EVERY[1])
		if Moves.CALLS[best.play or ""] then
			r.callAt = now + 14
		end
		;(o.st or streets).castAt = now
		go(r, best, o, b * each, if o.class == "healer" then { each = 0.03 } else nil)
		return true
	end
	function X.ult(r: any, ab: any, o: any, times: number, crowd: number): boolean
		if not ab or wantOf(ab).never or not build() then
			return false
		end
		o.crowd = crowd
		-- (what it dealt before, on as many)
		r.owed = (r.owed or 0) + times * crowd
		local each = math.clamp(times * crowd / math.clamp(lands[ab.id] or 1.3, 0.6, 8), times * 0.7, times * 2)
		;(o.st or streets).castAt = o.now + 0.6
		r.moveAt = math.max(r.moveAt or 0, o.now + 4)
		go(r, ab, o, o.base * each)
		return true
	end
	-- (a heal was given: the same move is seen, and it deals nothing)
	function X.show(r: any, ab: any, o: any): boolean
		if not ab or wantOf(ab).never or not clear(o) or not build() then
			return false
		end
		;(o.st or streets).castAt = o.now
		go(r, ab, o, 0, { each = 0 })
		return true
	end

	function X.heard(r: any, m: any, amount: number)
		if P and r.key then
			H.as(r.key, P.onHurt, r.key, m, amount, true)
			run()
		end
	end
	function X.struck(r: any, m: any?, amount: number): number
		if not P or not r.key then
			return amount
		end
		local out = H.as(r.key, P.struck, r.key, m, amount)
		run()
		return if type(out) == "number" then math.max(amount * 0.35, out) else amount
	end
	function X.drop(r: any)
		if P and r.key then
			P.clear(r.key)
		end
		r.ride, r.busyUntil = nil, nil
		local root = r.model and r.model.PrimaryPart
		if root and root.Anchored then
			root.Anchored = false
		end
	end
	return X
end

return Moves
