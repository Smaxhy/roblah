--[[
	WHAT A MOVE'S OWN WAY SOUNDS LIKE, beat by beat (client; BitLeveling).
	The cast, the release and the landing of every move have their sounds in client/AbilitySfx. What
	comes after them (a trap that snaps, a blade that comes back into the hand, a thread that is pulled)
	is a beat of its play (Hunter/MovePlay, server/HunterLive/Plays), and has its own here.

		Voices.of(play, ev, form?) -> { layers }?, landing?
		AbilitySfx.beat(d)          plays one (client/HunterLive hands it every fx "play", beside PlayFx)

	A layer: { sound, volume, pitch, delay }. A sound is one of WorldSfx's bank; "@impact" the move's own
	element (WorldSfx.magic), "#hit" and "#boom" by its rank (client/AbilitySfx.expand).
	`ev form` goes before `ev`. A beat that only ends something may stay quiet: it isn't here.
	The plays of blades and bodies (client/PlayFxBlades...) and the Monarchs' (client/ReignFx) sound
	where they are drawn.
]]
local Voices = {}

local LIGHT = 0.3
Voices.VOICES = {
	-- held, and pressed again
	charge = { loose = { { "ab.release.heavy", 0.7 }, { "@impact", 0.5, 0.95, 0.03 } } },
	string = {
		beat = { { "blade.swish", 0.55, 1.05 }, { "#hit", 0.4, 1, 0.06 } }, ["beat thrusts"] = { { "thrust.swish", 0.6, 1.05 }, { "thrust.hit", 0.4, 1, 0.06 } },
		["beat steps"] = { { "ab.dash", 0.4, 1.1 }, { "blade.swish", 0.5, 1.1, 0.05 } },
	},
	called = { mark = { { "arcane.shimmer", 0.4, 1.2 } }, fall = { { "@explosion", 0.7 }, { "#boom", 0.5, 1, 0.03 } } },
	plant = { stick = { { "thrust.hit", 0.6 }, { "arcane.shimmer", LIGHT, 1.3, 0.05 } }, burst = { { "@explosion", 0.8 }, { "ab.crack", 0.35, 1, 0.04 } } },
	boomerang = { throw = { { "thrown.whoosh", 0.7 } }, caught = { { "thrown.whoosh", 0.4, 1.25 }, { "metal.clang", 0.22, 1.5, 0.04 } } },
	bounce = {
		hop = { { "@projectile", 0.4, 1.1 }, { "#hit", 0.35 } }, skip = { { "earth.scrape", 0.25, 1.4 }, { "#hit", 0.3, 1.1 } },
		send = { { "@projectile", 0.5 } }, ["return"] = { { "thrown.whoosh", 0.5, 1.2 } },
	},
	split = { shot = { { "@projectile", 0.4, 1.15 } }, ["break"] = { { "frost.shatter", 0.5, 1.1 } }, fork = { { "@impact", 0.5, 1.15 }, { "ab.whoosh", 0.3, 1.2 } } },
	lob = { mark = { { "arcane.shimmer", 0.25, 1.3 } }, lob = { { "ab.whoosh", 0.6, 0.9 } }, land = { { "@explosion", 0.75 }, { "ab.debris", 0.35, 1, 0.06 } } },
	sweep = { lit = { { "@beam", 0.4 } } },
	pulse = { beats = { { "@charge", 0.35 } }, beat = { { "@nova", 0.5 } } },
	brand = {
		brand = { { "ab.proc.mark.set", 0.6 } }, stack = { { "ab.proc.mark.set", 0.35, 1.2 } },
		cash = { { "ab.proc.mark", 0.7 }, { "@explosion", 0.5, 1, 0.03 } },
	},
	-- how you stand, where you look, how high you are
	stance = {
		stance = { { "blade.draw", 0.5, 0.9 } }, wave = { { "ab.whoosh.big", 0.6 } }, blast = { { "@nova", 0.6 } },
		echo = { { "ab.proc.echo", 0.4 } }, leech = { { "ab.proc.drain", 0.45 } },
	},
	focus = { focus = { { "ab.charge", 0.4, 1.1 } } },
	facing = { way = { { "ab.whoosh", 0.5 } } },
	height = {
		spring = { { "ab.launch", 0.5 } }, dive = { { "wind.burst", 0.5, 1.2 } }, crash = { { "ab.slam", 0.7 }, { "ab.crack", 0.4, 1, 0.03 } },
		shower = { { "@projectile", 0.5 }, { "ab.whoosh", 0.4, 1.1 } },
	},
	-- what you leave standing
	turret = {
		stand = { { "arcane.morph", 0.45 }, { "earth.scrape", 0.2, 1.3 } }, beat = { { "@cast", 0.22, 1.2 } }, shoot = { { "@projectile", 0.35, 1.2 } },
		gone = { { "magic.poof", 0.3 } },
	},
	trap = { leave = { { "air.flick", 0.4 } }, set = { { "metal.clang", 0.22, 1.35 } }, snap = { { "chain.clink", 0.7 }, { "@impact", 0.6, 1, 0.02 } } },
	fence = { stand = { { "@charge", 0.4 } }, cut = { { "@impact", 0.45 } }, close = { { "@explosion", 0.6 } } },
	shatter = {
		rise = { { "@charge", 0.4 }, { "earth.rumble", 0.35 } }, walk = { { "earth.scrape", 0.35, 0.9 } }, smash = { { "ab.debris", 0.7 }, { "@explosion", 0.6 } },
	},
	roller = { roll = { { "earth.rumble", 0.45 } }, gone = { { "ab.debris", 0.5 } } },
	loose = { circle = { { "arcane.shimmer", 0.35 } }, loose = { { "@projectile", 0.4, 1.15 } } },
	anchor = { anchor = { { "metal.clang", 0.35, 0.9 } }, snap = { { "ab.teleport", 0.5 }, { "@impact", 0.4, 1, 0.05 } } },
	gates = { doors = { { "gate.swoosh", 0.5 } }, through = { { "ab.teleport", 0.45 } }, gone = { { "gate.down", 0.3 } } },
	banner = { plant = { { "wood.smack", 0.6, 0.8 }, { "ab.buff", 0.5, 1, 0.08 } }, move = { { "wind.burst", 0.35 } } },
	-- a hold on them
	hook = { line = { { "chain.rattle", 0.6 }, { "ab.whoosh", 0.4 } }, land = { { "chain.clink", 0.5 }, { "#hit", 0.5 } } },
	seize = {
		miss = { { "ab.whoosh", 0.35 } }, hold = { { "chain.rattle", 0.4 } }, lift = { { "void.suck", 0.4 } }, throw = { { "ab.whoosh.big", 0.6 } },
		slam = { { "ab.slam", 0.75 }, { "ab.crack", 0.4, 1, 0.03 } }, shove = { { "air.pound", 0.5 } },
	},
	tether = { tie = { { "chain.rattle", 0.45 } }, peg = { { "metal.clang", 0.28, 1.2 } }, meet = { { "@explosion", 0.7 }, { "ab.slam", 0.5 } }, gone = { { "chain.clink", 0.25 } } },
	drain = { latch = { { "void.suck", 0.4 } }, drink = { { "ab.proc.drain", 0.6 } }, sip = { { "ab.proc.drain", 0.25, 1.2 } } },
	link = { web = { { "ab.proc.chain", 0.5 } } },
	hush = { hush = { { "void.suck", 0.6 } }, ["break"] = { { "ab.boom", 0.6 } } },
	inout = { draw = { { "void.suck", 0.55 } }, throw = { { "air.pound", 0.6 }, { "@nova", 0.5, 1, 0.02 } } },
	-- where you are, and where you aren't
	swap = { double = { { "arcane.morph", 0.4 } }, change = { { "ab.teleport", 0.7 } }, gone = { { "magic.poof", 0.3 } } },
	echo = { double = { { "arcane.morph", 0.35 } }, strike = { { "ab.proc.echo", 0.5 }, { "#hit", LIGHT } } },
	decoy = { double = { { "arcane.morph", 0.4 } }, burst = { { "magic.poof", 0.5 }, { "@explosion", 0.6 } } },
	trail = { run = { { "ab.dash", 0.4 } }, drop = { { "@cast", 0.2, 1.2 } }, burst = { { "@explosion", 0.5 } } },
	ride = { ride = { { "ab.dash", 0.6 } }, crash = { { "ab.slam", 0.6 } } },
	flow = { dash = { { "ab.dash", 0.5, 1.05 } } },
	veil = { under = { { "magic.poof", 0.5 } }, out = { { "ab.whoosh", 0.5 } } },
	skyfall = { up = { { "ab.launch", 0.7 } }, shower = { { "@projectile", 0.5 } }, ring = { { "arcane.shimmer", LIGHT } }, crash = { { "ab.slam", 1 }, { "#boom", 0.7 } } },
	-- what is taken, and given back
	riposte = {
		set = { { "blade.draw", 0.45 } }, took = { { "metal.clang", 0.6 } }, give = { { "ab.release.heavy", 0.6 } },
		answer = { { "blade.hit", 0.6 }, { "ab.release", 0.4 } }, spent = { { "ab.ui.fizzle", 0.35 } },
	},
	shell = { shell = { { "ab.shield", 0.55 } }, took = { { "shield.hit", 0.45 } }, burst = { { "@nova", 0.7 } }, mend = { { "ab.heal", 0.5 } } },
	lives = { plates = { { "ab.shield", 0.5 } }, plate = { { "frost.shatter", 0.5 } }, fly = { { "@projectile", 0.4 } }, burst = { { "@nova", 0.6 } } },
	lend = { send = { { "heal.sparkle", 0.45 } }, spot = { { "ab.heal", 0.4 } } },
	vow = { vow = { { "holy.chime", 0.5 } } },
	pack = { call = { { "ab.buff", 0.4 } }, walk = { { "#hit", 0.3, 1.1 } }, pounce = { { "ab.dash", 0.35 }, { "#hit", 0.35, 1, 0.08 } }, blast = { { "@explosion", 0.5 } } },
	-- steered, aimed, drawn (Hunter/PlaysMagic)
	guided = { go = { { "ab.whoosh", 0.4 } }, fly = { { "@projectile", 0.5 } }, pass = { { "@impact", 0.4 } }, burst = { { "@explosion", 0.75 }, { "ab.debris", LIGHT, 1, 0.05 } } },
	locks = { aim = { { "ab.charge", 0.35 } }, marks = { { "arcane.shimmer", LIGHT, 1.1 } }, loose = { { "@projectile", 0.55 }, { "ab.whoosh.big", 0.4 } } },
	longshot = {
		draw = { { "bow.draw", 0.6 } }, steady = { { "arcane.shimmer", LIGHT, 1.4 } }, loose = { { "bow.release", 0.8 }, { "ab.whoosh.big", 0.5 } },
		through = { { "arrow.hit", 0.5 }, { "#hit", 0.4 } },
	},
	paint = {
		line = { { "arcane.shimmer", LIGHT } }, dots = { { "@cast", LIGHT } }, off = { { "@explosion", 0.5 } }, lie = { { "@beam", LIGHT } },
		fall = { { "@impact", 0.5 } }, bite = { { "@impact", 0.28, 1.1 } },
	},
	bond = {
		tie = { { "holy.chime", 0.5 } }, at = { { "holy.ding", LIGHT } }, feed = { { "heal.sparkle", 0.25 } }, step = { { "ab.teleport", 0.5 } },
		arrive = { { "ab.teleport", 0.45 } }, pull = { { "chain.rattle", 0.4 } }, split = { { "shield.hit", LIGHT } },
	},
	garden = { sow = { { "plant.rustle", 0.6 } }, grow = { { "plant.creak", 0.6 }, { "@buff", 0.4 } }, mend = { { "heal.sparkle", LIGHT } } },
	-- a move that waits on the next one, two halves, three things (Hunter/PlaysMagic2)
	prelude = {
		wake = { { "ab.buff", 0.5 } }, skip = { { "ab.teleport", 0.4, 1.2 } }, spend = { { "ab.release", 0.4 } }, snap = { { "air.flick", 0.45 } },
	},
	poles = {
		fold = { { "void.suck", 0.5 } }, pole = { { "metal.clang", 0.4, 0.75 }, { "earth.crack", LIGHT } }, snap = { { "@explosion", 0.6 }, { "air.pound", 0.4 } },
		bite = { { "@impact", 0.4 } },
	},
	figure = { star = { { "holy.ding", 0.4 } }, fill = { { "holy.ding", 0.25, 1.2 } }, burn = { { "@explosion", 0.7 }, { "holy.chime", 0.4 } } },
	halves = { first = { { "@cast", 0.5 } }, second = { { "@impact", 0.6 } }, both = { { "@explosion", 0.8 }, { "ab.nova", 0.4 } } },
	glide = {
		up = { { "flier.flap", 0.5 }, { "wind.burst", 0.4 } }, shot = { { "@projectile", 0.4 } }, feathers = { { "air.flick", 0.4 } }, fold = { { "flier.flap", 0.4, 0.9 } },
	},
	triad = { three = { { "bell.chime", 0.45 } }, use = { { "@cast", 0.5 } }, arc = { { "@projectile", 0.5 } } },
	-- what mends: a bandage, a line, a breath, a bud of light (Hunter/PlaysMagic4)
	poise = {
		front = { { "shield.hit", 0.7, 0.7 }, { "metal.clang", 0.5, 0.7 } }, clang = { { "shield.hit", 0.8 } }, hold = { { "metal.clang", LIGHT, 1.2 } }, march = { { "ab.whoosh.big", 0.6, 0.8 } }, crash = { { "#boom", 0.9 }, { "metal.clang", 0.7, 0.8 } },
		skin = { { "ab.shield", 0.6 }, { "arcane.shimmer", 0.3 } }, held = { { "shield.hit", 0.6 } }, shed = { { "@explosion", 0.7 } }, ["shed calm"] = { { "earth.crack", 0.8 }, { "ab.debris", 0.5 } },
		dare = { { "ab.release.heavy", 0.6, 0.75 } }, heat = { { "ab.proc.mark", LIGHT } }, answer = { { "#hit", 0.6 } }, roar = { { "#boom", 0.8 }, { "beast.growl", 0.5, 0.7 } },
		stand = { { "earth.scrape", 0.6 } }, layer = { { "earth.scrape", 0.4, 1.2 } }, crack = { { "ab.crack", 0.7 } },
		wrap = { { "plant.rustle", 0.4, 1.3 } }, turn = { { "heal.sparkle", 0.35 }, { "air.flick", LIGHT, 1.2 } }, tie = { { "ab.heal", 0.5 }, { "air.flick", 0.5, 0.9 } },
		tear = { { "ab.ui.fizzle", 0.4 } },
	},
	windrun = {
		off = { { "wind.burst", 0.5 }, { "ab.dash", 0.35, 1.1 } }, take = { { "wind.burst", 0.35, 1.3 }, { "heal.sparkle", 0.4, 1, 0.05 } }, spin = { { "air.flick", 0.5 }, { "#hit", LIGHT } },
		leap = { { "ab.whoosh.big", 0.6, 1.15 } },
	},
	lifeline = { line = { { "@beam", 0.4, 1.2 } }, run = { { "heal.sparkle", 0.12, 1.2 } }, snap = { { "ab.heal", 0.5 }, { "@impact", 0.35 } } },
	pace = {
		anvil = { { "metal.clang", 0.7, 0.6 }, { "ab.charge", 0.5 } }, stroke = { { "metal.clang", 1, 0.8 }, { "#hit", 0.5 } }, lift = { { "ab.whoosh.big", 0.7, 0.7 } }, master = { { "#boom", 1 }, { "metal.clang", 0.9, 0.6 } },
		set = { { "ab.heal", 0.4 } }, step = { { "plant.rustle", 0.25, 1.2 } }, lose = { { "ab.ui.fizzle", 0.3 } }, rest = { { "ab.heal", 0.8 }, { "plant.rustle", 0.5 } },
		count = { { "bell.chime", 0.3, 0.8 } }, note = { { "bell.hit", 0.4, 1.1 } }, voice = { { "heal.sparkle", LIGHT, 1.2 } },
		rings = { { "bell.chime", 0.4, 0.9 } }, breath = { { "holy.ding", 0.4 } }, clear = { { "holy.choir", 0.5 }, { "ab.heal", 0.4, 1.1, 0.05 } },
	},
	dome = {
		rain = { { "water.flow", 0.8 }, { "ab.shield", 0.4 } }, fall = { { "water.splash", LIGHT } }, turn = { { "wind.suck", 0.7, 0.8 } }, wave = { { "water.boom", 1 }, { "@explosion", 0.7 } },
		fan = { { "flier.flap", 0.8 }, { "ab.shield", 0.5 } }, feather = { { "thrown.whoosh", 0.6, 1.3 } }, fly = { { "wind.big", 0.9 }, { "@explosion", 0.7 } },
		open = { { "flier.flap", 0.9, 0.7 }, { "ab.shield", 0.5 } }, catch = { { "ab.proc.mark", 0.4 }, { "wood.smack", LIGHT } }, spin = { { "wind.suck", 0.8 } }, scatter = { { "wind.big", 0.9 }, { "@explosion", 0.7 } },
		round = { { "water.bubble", 0.7 }, { "ab.shield", 0.4, 1.2 } }, shut = { { "water.bubble", 0.7, 0.8 }, { "chain.clink", 0.3 } }, dent = { { "shield.hit", 0.5, 1.3 } }, pop = { { "water.splash", 0.7 }, { "@impact", 0.5 } },
		fort = { { "earth.rumble", 0.7 }, { "metal.clang", 0.5, 0.7, 0.2 } }, block = { { "shield.hit", 0.7 } }, push = { { "earth.scrape", LIGHT } },
		walls = { { "ab.whoosh.big", 0.7 } }, fell = { { "earth.burst", 0.8 }, { "@explosion", 0.8 } },
		rise = { { "ab.shield", 0.6 }, { "plant.rustle", LIGHT, 0.8 } }, bump = { { "shield.hit", 0.5 } }, burst = { { "@nova", 0.65 }, { "holy.chime", 0.4 } },
	},
	mercy = {
		flash = { { "@beam", 0.7 }, { "holy.chime", 0.6, 1.3 } }, mirror = { { "frost.shatter", 0.5, 1.2 }, { "ab.heal", 0.7 } },
		seal = { { "holy.chime", 0.55 }, { "ab.proc.mark.set", 0.4, 1, 0.1 } }, serve = { { "#hit", 0.45 }, { "heal.sparkle", LIGHT, 1, 0.1 } }, kneel = { { "heal.sparkle", 0.35 } },
		["break"] = { { "frost.shatter", 0.5, 1.2 }, { "@nova", 0.55, 1, 0.03 } }, bless = { { "holy.ding", 0.5 } },
	},
	rewind = {
		back = { { "arcane.morph", 0.5, 0.75 } }, tick = { { "bell.hit", 0.14, 1.5 } }, whole = { { "ab.heal", 0.6 }, { "@nova", 0.4, 1.1, 0.04 } },
	},
	harvest = {
		burst = { { "@nova", 0.6 }, { "holy.ding", 0.35, 1.1, 0.1 } }, pick = { { "heal.sparkle", 0.5, 1.2 } }, call = { { "ab.whoosh", 0.5, 1.2 } }, home = { { "ab.heal", 0.55 } },
	},
	-- whom you call (Hunter/PlaysHosts)
	squire = {
		come = { { "ab.release.heavy", 0.6, 0.8 } }, ["come warden"] = { { "plant.creak", 0.8, 0.7 }, { "earth.rumble", 0.4 } },
		["come stag"] = { { "beast.growl", 0.6, 0.7 }, { "gate.swoosh", 0.4 } }, ["come court"] = { { "beast.growl", 0.8 }, { "ab.slam", 0.5 } },
		strike = { { "blade.swish", 0.5 }, { "#hit", 0.4, 1, 0.14 } }, leap = { { "ab.whoosh.big", 0.6 } }, land = { { "metal.clang", 0.5, 0.8 }, { "ab.slam", 0.7 } },
		block = { { "wood.smack", 0.9 }, { "plant.creak", 0.4 } }, tend = { { "plant.rustle", LIGHT }, { "ab.heal", LIGHT } }, swat = { { "wood.smack", 0.45 } },
		roots = { { "earth.crack", 0.6 }, { "plant.creak", 0.6, 0.9 } }, turn = { { "earth.scrape", 0.6 }, { "beast.growl", 0.35, 0.8 } }, run = { { "ab.slam", LIGHT, 1.3 } },
		toss = { { "#hit", 0.6 } }, rear = { { "beast.growl", 0.8, 0.6 } }, stamp = { { "#boom", 1 }, { "earth.rumble", 0.7 } },
		wolf = { { "beast.growl", 0.6, 1.3 }, { "wind.suck", 0.4 } }, bear = { { "beast.growl", 0.7, 0.75 } }, stomp = { { "#boom", 0.8 }, { "earth.crack", 0.5 } },
		hawk = { { "flier.flap", 0.6 }, { "ab.whoosh", 0.5, 1.3 } }, dive = { { "#hit", 0.9 } }, charge = { { "beast.growl", 0.9 }, { "ab.whoosh.big", 0.7 } }, meet = { { "#boom", 1 } },
	},
	march = {
		plant = { { "ab.whoosh.big", 0.8, 0.7 }, { "earth.quake", 0.8, 1, 0.2 }, { "gate.swoosh", 0.4, 0.8, 0.1 } }, arrive = { { "metal.clang", 0.45, 1.1 }, { "ab.release", 0.35 } },
		ride = { { "ab.whoosh.big", 0.7, 0.8 }, { "earth.rumble", 0.5 } }, join = { { "ab.dash", 0.5 } }, heap = { { "metal.clang", 0.6 }, { "#boom", 0.7 } },
		form = { { "metal.clang", 0.5, 0.8 }, { "ab.release.heavy", 0.5 } }, push = { { "#hit", 0.35 } }, charge = { { "ab.whoosh.big", 0.8 }, { "earth.rumble", 0.6 } },
		gate = { { "gate.down", 0.8, 0.8 }, { "arcane.morph", 0.5 } }, rank = { { "gate.swoosh", 0.6 }, { "metal.clang", 0.35, 0.9 } }, salute = { { "#boom", 1 }, { "blade.draw", 0.7 } },
	},
	-- light (Hunter/PlaysHoly)
	lantern = {
		stand = { { "holy.chime", 0.7, 0.8 }, { "ab.slam", 0.3 } }, take = { { "ab.heal", 0.5 }, { "holy.ding", 0.4, 1.2 } }, sear = { { "@impact", 0.4 } },
		burst = { { "@explosion", 0.7 }, { "holy.chime", 0.4 } }, run = { { "ab.dash", 0.5 }, { "holy.ding", 0.3, 0.9, 0.1 } }, light = { { "holy.ding", 0.6, 1.1 }, { "@impact", 0.35 } },
	},
	sun = {
		hang = { { "@charge", 0.6, 1.1 } }, beat = { { "@beam", LIGHT } }, fall = { { "ab.whoosh.big", 0.5 } }, flare = { { "@explosion", 0.9 } },
		rise = { { "holy.choir", 0.7, 0.8 }, { "ab.charge", 0.5, 0.7 } }, early = { { "ab.ui.fizzle", 0.4 } }, noon = { { "#boom", 1 }, { "holy.choir", 0.8, 1.1 } }, warm = { { "arcane.shimmer", LIGHT } },
		sing = { { "holy.choir", 0.5, 1.2 } }, mend = { { "holy.chime", 0.3, 1.1 } }, send = { { "ab.launch", 0.6 } }, hit = { { "@explosion", 0.8, 0.9 } },
	},
	grace = {
		open = { { "ab.whoosh.big", 0.8, 0.7 }, { "holy.choir", 0.6 } }, shine = { { "ab.heal", 0.8 }, { "holy.chime", 0.6 } },
		feather = { { "ab.shield", 0.8 }, { "holy.ding", 0.7, 1.3 } }, beat = { { "wind.burst", 1, 0.8 }, { "#boom", 0.8 } },
	},
	rebirth = {
		fold = { { "@charge", 0.7, 0.7 }, { "plant.creak", 0.4 } }, fed = { { "ab.proc.drain", 0.6 } }, pulse = { { "earth.rumble", 0.3, 1.2 }, { "arcane.shimmer", 0.3 } },
		rise = { { "#boom", 1 }, { "holy.choir", 0.8 }, { "ab.heal", 0.7 } }, drift = { { "heal.sparkle", LIGHT } },
	},
	orchard = {
		grow = { { "plant.creak", 0.8, 0.7 }, { "earth.rumble", 0.5 } }, ripe = { { "holy.ding", 0.25, 1.4 } }, eat = { { "ab.heal", 0.5 }, { "plant.rustle", 0.4 } },
		drop = { { "wood.smack", 0.5, 1, 0.38 } }, shake = { { "plant.rustle", 0.9 }, { "#boom", 0.5 } },
	},
	-- what every Hunter can learn (Hunter/PlaysCraft)
	heels = {
		blink = { { "ab.teleport", 0.6 } }, air = { { "air.flick", 0.8 }, { "ab.proc.echo", 0.5 } }, twice = { { "#hit", 0.8 }, { "blade.swish", 0.4, 1.2, 0.09 } },
		off = { { "ab.dash", 0.5, 1.1 }, { "wind.burst", 0.3 } }, wind = { { "air.flick", 0.4, 1.2 } }, gust = { { "wind.burst", 0.8 }, { "#hit", 0.6 } }, burst = { { "ab.dash", 0.8 }, { "ab.whoosh", 0.4 } },
	},
	-- what stands before others (Hunter/PlaysWard)
	-- a tree they fell, a fortress that walks (Hunter/PlaysTimber)
	timber = {
		tree = { { "plant.creak", 0.9, 0.7 }, { "earth.rumble", 0.6 } }, chop = { { "wood.smack", 1 }, { "plant.snap", 0.4, 1.1, 0.04 } },
		fall = { { "plant.creak", 1, 0.62 }, { "wind.suck", 0.5, 1, 0.2 } }, crash = { { "plant.splinter", 1 }, { "earth.quake", 0.7 }, { "@explosion", 0.8 } },
	},
	-- the dead that get up again (Hunter/PlaysGrave; one by one: client/Raised)
	point = {
		throw = { { "thrown.whoosh", 0.6, 1.2 } }, stick = { { "thrust.hit", 0.7, 0.9 }, { "armor.rattle", 0.35, 1.4, 0.06 } },
		call = { { "earth.scrape", 0.5, 0.8 }, { "ghost.exhale", 0.5 } }, strike = { { "ab.debris", 0.6 }, { "@impact", 0.8 }, { "#hit", 0.6, 1, 0.05 } },
	},
	corpse = {
		swap = { { "ab.teleport", 0.6, 0.85 }, { "ghost.exhale", 0.5, 1.2 } }, bones = { { "earth.crack", 0.6, 1.2 }, { "#hit", 0.5, 1, 0.03 } },
		run = { { "armor.rattle", 0.7, 1.2 }, { "@charge", 0.5 } }, burst = { { "@explosion", 0.9 }, { "ab.debris", 0.6, 1.2, 0.05 } }, rain = { { "ab.debris", 0.4, 1.4 } },
		drink = { { "void.suck", 0.55, 1.2 }, { "@heal", 0.6, 1, 0.15 } }, give = { { "ghost.exhale", 0.8, 0.85 }, { "@nova", 0.6 } },
	},
	bones = {
		up = { { "earth.crack", 0.8 }, { "armor.rattle", 0.4, 0.8, 0.08 } }, fly = { { "ab.whoosh.big", 0.7 }, { "ab.crack", 0.6 } }, land = { { "#hit", 0.7 }, { "ab.debris", 0.5, 1.2, 0.04 } },
		reach = { { "earth.scrape", 0.6, 0.75 }, { "ghost.exhale", 0.5, 0.8, 0.1 } }, squeeze = { { "armor.rattle", 0.4, 1.3 }, { "ab.crack", 0.3, 1.2, 0.03 } }, let = { { "earth.scrape", LIGHT, 0.9 } },
		close = { { "earth.crack", 0.7, 0.9 }, { "earth.scrape", 0.4, 0.7, 0.1 } }, shut = { { "@explosion", 0.7 }, { "armor.rattle", 0.5, 0.75, 0.04 } },
		on = { { "armor.rattle", 0.7 }, { "@buff", 0.4 } }, crack = { { "ab.crack", 0.6, 1.15 }, { "thrown.whoosh", 0.4, 1.3, 0.05 } }, shed = { { "ab.debris", 0.7 }, { "@nova", 0.6 } },
		off = { { "ab.debris", LIGHT, 1.3 } }, rise = { { "earth.rumble", 0.9 }, { "earth.crack", 0.7, 0.8, 0.25 } }, lift = { { "ab.launch", 0.6, 0.85 }, { "#hit", 0.5 } },
		turn = { { "ab.whoosh.big", 0.8, 0.8 } }, slam = { { "#boom", 1 }, { "@explosion", 0.9, 0.85 }, { "ab.debris", 0.6, 0.9, 0.08 } },
		open = { { "earth.rumble", 0.9, 0.85 }, { "void.whisper", 0.7 }, { "chain.rattle", 0.4, 0.8, 0.2 } }, runs = { { "ab.whoosh.big", 0.6, 0.85 }, { "@explosion", 0.7 } }, closed = { { "earth.crack", 0.5, 0.8 } },
	},
	wake = {
		open = { { "void.suck", 0.7, 0.8 }, { "earth.rumble", 0.7 } }, up = { { "#boom", 0.8 }, { "@explosion", 0.8 }, { "ghost.exhale", 0.8, 0.8, 0.1 } },
		rush = { { "ghost.exhale", 0.7, 1.15 }, { "ab.whoosh.big", 0.5 } }, hit = { { "@explosion", 0.9 }, { "#hit", 0.7 } },
	},
	signature = {
		three = { { "@charge", 0.8 }, { "arcane.shimmer", 0.6 } }, shape = { { "ab.dash", 0.6 }, { "#hit", 0.7, 1, 0.24 } }, gather = { { "void.suck", 0.8 } }, all = { { "#boom", 1 }, { "@explosion", 1 } },
	},
	-- songs (Hunter/PlaysSongs)
	lull = {
		sing = { { "holy.choir", 0.55, 1.1 } }, hush = { { "heal.sparkle", LIGHT, 0.8 } }, sleep = { { "bell.chime", 0.4, 0.7 } },
		wake = { { "#hit", 0.6 }, { "bell.hit", 0.4, 1.3 } }, last = { { "holy.chime", 0.4, 1.3 } },
	},
	note = {
		hop = { { "bell.chime", 0.5, 1.1 } }, over = { { "ab.heal", 0.35 } }, ring = { { "bell.ring", 0.7 }, { "@nova", 0.5 } },
		tone = { { "ab.charge", 0.5, 1.2 } }, grow = { { "arcane.shimmer", LIGHT, 1.4 } }, shatter = { { "frost.shatter", 0.8, 1.2 }, { "bell.hit", 0.4, 1.4 } },
		call = { { "@cast", 0.7 }, { "bell.ring", 0.4, 1.2 } }, reply = { { "bell.chime", 0.45, 0.9 }, { "heal.sparkle", LIGHT } },
		leap = { { "ab.whoosh", 0.45, 1.2 }, { "bell.chime", 0.4 } }, land = { { "bell.hit", 0.6 }, { "ab.slam", 0.3, 1.2 } }, echo = { { "bell.ring", 0.35, 1.3 } },
	},
	street = {
		key = { { "bell.hit", 0.45, 1.2 } }, chord = { { "bell.ring", 0.7 }, { "@nova", 0.4 } },
		round = { { "ab.heal", 0.4 }, { "holy.chime", 0.3 } }, pass = { { "ab.heal", 0.45, 1.15 }, { "bell.chime", 0.3, 1.2 } }, glow = { { "ab.proc.echo", 0.5 } }, alone = { { "heal.sparkle", LIGHT } }, ring = { { "bell.ring", 0.7 }, { "@nova", 0.5 } },
	},
	peal = {
		hang = { { "chain.clink", 0.6, 0.7 }, { "holy.choir", 0.35, 0.8 } }, load = { { "bell.chime", 0.3, 1.3 } },
		stroke = { { "bell.ring", 1, 0.6 }, { "#boom", 0.5 } }, hum = { { "bell.chime", LIGHT, 0.8 } },
	},
	-- what grows (Hunter/PlaysBloom)
	bed = { sow = { { "plant.rustle", 0.45 } }, bloom = { { "@nova", 0.5, 1.15 }, { "plant.creak", LIGHT, 1.3 } } },
	grove = {
		grow = { { "plant.rustle", 0.6 }, { "ab.dash", 0.4 } }, step = { { "heal.sparkle", 0.25, 1.2 } }, bloom = { { "@nova", 0.7 }, { "plant.creak", 0.4, 1.2, 0.05 } },
		wilt = { { "plant.rustle", 0.3, 0.8 } },
	},
	season = {
		winter = { { "frost.shatter", 0.6, 0.7 }, { "wind.big", 0.5, 0.8 } }, thaw = { { "frost.shatter", 0.7, 1.1 }, { "water.boom", 0.6, 1, 0.08 } },
		spring = { { "holy.choir", 0.6 }, { "#boom", 0.5, 1.1 }, { "plant.rustle", 0.5, 1, 0.1 } }, petal = { { "heal.sparkle", 0.3 } },
	},
	bud = {
		grow = { { "plant.creak", 0.8, 0.7 }, { "earth.rumble", 0.6 } }, feed = { { "heal.sparkle", 0.3, 0.8 } }, sip = { { "ab.proc.drain", 0.2, 0.8 } },
		open = { { "#boom", 0.8 }, { "holy.choir", 0.5, 1.1, 0.05 } },
	},
	forest = {
		tree = { { "plant.creak", 0.8, 0.75 }, { "ab.slam", 0.5, 0.9, 0.1 } }, rustle = { { "plant.rustle", 0.25 } }, wake = { { "#boom", 0.7 }, { "plant.creak", 0.6, 0.9, 0.05 }, { "holy.choir", 0.4, 1, 0.1 } },
	},
	gale = {
		into = { { "wind.suck", 0.8 } }, out = { { "wind.big", 0.9 }, { "#boom", 0.6 } }, reach = { { "ab.heal", 0.35 } }, still = { { "wind.burst", 0.25, 0.8 } },
		drift = { { "heal.sparkle", LIGHT } },
	},
	second = {
		mark = { { "holy.chime", 0.6 }, { "@nova", 0.5 } }, back = { { "ab.teleport", 0.7, 0.8 }, { "ab.heal", 0.6, 1, 0.08 } }, fade = { { "holy.ding", 0.4 } },
	},
	chalice = {
		dew = { { "water.bubble", 0.4 } }, drop = { { "water.bubble", LIGHT, 1.3 } }, spill = { { "water.splash", 0.5 }, { "shield.hit", 0.3 } }, shower = { { "ab.whoosh", 0.4 } }, wash = { { "water.burst", 0.7 }, { "ab.heal", 0.6 } },
		bonk = { { "wood.smack", 0.9, 0.7 }, { "bell.hit", 0.5, 0.8 } }, drink = { { "ab.heal", 0.8 }, { "water.bubble", 0.4 } }, splash = { { "water.splash", 0.7 }, { "@impact", 0.5 } },
		cup = { { "holy.chime", 0.6, 0.8 }, { "bell.ring", LIGHT, 0.7 } }, fill = { { "water.bubble", 0.35, 1.2 } }, pour = { { "water.flow", 0.8 } },
		flood = { { "water.boom", 0.7 }, { "ab.heal", 0.6 } },
	},
	-- streams, lifts, clouds, what closes on them (Hunter/PlaysMagic3)
	current = {
		flow = { { "@projectile", 0.5 }, { "ab.whoosh.big", 0.35, 0.9 } }, turn = { { "ab.whoosh.big", 0.6, 0.8 } }, crash = { { "@explosion", 0.8 }, { "ab.debris", LIGHT, 1, 0.05 } },
		bite = { { "#hit", 0.2, 1.1 } },
	},
	upturn = {
		weigh = { { "air.pound", 0.5 } }, rise = { { "void.suck", 0.45, 1.2 }, { "earth.crack", 0.35 } }, join = { { "ab.launch", 0.5 } }, down = { { "ab.whoosh.big", 0.45, 1.1 } },
		land = { { "ab.slam", 0.8 }, { "#boom", 0.5, 1, 0.03 } },
	},
	phase = { out = { { "ab.teleport", 0.5, 1.2 } }, cut = { { "blade.swish", 0.45, 1.2 }, { "#hit", LIGHT, 1, 0.04 } }, back = { { "ab.teleport", 0.5, 0.85 }, { "@nova", 0.5, 1, 0.1 } } },
	burnin = { lit = { { "@beam", 0.45 } }, heat = { { "@charge", 0.14, 1.3 } }, burst = { { "@explosion", 0.85 }, { "ab.debris", LIGHT, 1, 0.05 } } },
	weather = {
		gather = { { "earth.rumble", 0.5, 0.8 }, { "wind.burst", LIGHT } }, bolt = { { "@impact", 0.6 }, { "ab.crack", 0.35, 1.2 } }, rumble = { { "earth.rumble", LIGHT, 0.7 } },
		puff = { { "magic.poof", 0.5 } }, cling = { { "@impact", 0.16, 0.9 } },
	},
	scissor = { close = { { "ab.whoosh.big", 0.5, 1.2 } }, meet = { { "metal.clang", 0.5, 1.2 }, { "@explosion", 0.6, 1, 0.02 } } },
	pitfall = {
		mud = { { "earth.rumble", 0.5, 0.9 }, { "ab.debris", LIGHT, 0.8 } }, set = { { "earth.crack", 0.6, 0.9 } }, burst = { { "@explosion", 0.8 }, { "ab.debris", 0.4, 1, 0.04 } },
		heavy = { { "void.suck", 0.55, 0.8 } }, flip = { { "ab.launch", 0.55, 0.9 }, { "air.pound", LIGHT, 1.2 } }, slam = { { "ab.slam", 0.8 }, { "#boom", 0.4, 1, 0.03 } },
		stamp = { { "ab.slam", 0.6, 1.1 }, { "earth.crack", 0.5, 1, 0.05 } }, gape = { { "earth.crack", 0.6, 0.8 }, { "ab.debris", 0.5, 0.9, 0.1 } },
	},
	catcher = {
		blast = { { "@nova", 0.6 }, { "wind.burst", LIGHT } }, catch = { { "shield.hit", 0.5, 1.2 } }, throw = { { "@projectile", 0.6 }, { "thrown.whoosh", LIGHT } }, smash = { { "@explosion", 0.8 }, { "ab.debris", LIGHT, 1, 0.04 } },
		turn = { { "ab.whoosh", 0.5, 1.3 } }, off = { { "air.pound", 0.4, 1.2 } }, blow = { { "wind.burst", 0.6 }, { "@nova", 0.4, 1, 0.03 } },
	},
	overhead = {
		drop = { { "ab.whoosh.big", 0.4, 0.8 } }, land = { { "metal.clang", 0.5, 0.8 }, { "#boom", 0.3, 1, 0.02 } }, crash = { { "ab.slam", 0.85 }, { "@explosion", 0.4, 1, 0.03 } },
		raise = { { "earth.rumble", 0.55 } }, took = { { "shield.hit", 0.5, 0.8 } }, fire = { { "ab.launch", 0.6, 0.8 }, { "earth.scrape", LIGHT } }, burst = { { "@explosion", 0.9 }, { "ab.debris", 0.5, 1, 0.04 } },
		up = { { "bow.release", 0.6 }, { "@projectile", LIGHT } }, fall = { { "ab.whoosh.big", 0.55, 0.7 } },
		hang = { { "ab.charge", 0.6, 0.7 }, { "earth.rumble", LIGHT, 0.7 } }, go = { { "ab.whoosh.big", 0.1, 0.6 } }, ["fall rock"] = { { "ab.whoosh.big", 0.75, 0.6 }, { "ab.launch", 0.4, 0.7 } }, ["crash rock"] = { { "@explosion", 1 }, { "ab.boom", 0.7, 0.7, 0.03 }, { "ab.debris", 0.6, 0.9, 0.1 } },
	},
	cell = {
		walls = { { "earth.scrape", 0.5, 1.2 }, { "@cast", LIGHT } }, snap = { { "frost.shatter", 0.9 }, { "@explosion", 0.5, 1.1, 0.03 } },
		ball = { { "@cast", 0.5 }, { "ab.whoosh", LIGHT, 0.7 } }, go = { { "ab.whoosh", 0.12, 0.6 } }, ["burst water"] = { { "@nova", 0.8 }, { "ab.boom", 0.4, 1.2, 0.03 } },
		grow = { { "arcane.shimmer", 0.5 }, { "@charge", LIGHT } }, feed = { { "arcane.shimmer", 0.45, 1.3 } }, burst = { { "frost.shatter", 0.6, 1.2 }, { "@explosion", 0.8, 1, 0.03 } },
	},
	stormeye = {
		rise = { { "holy.chime", 0.5 }, { "@buff", LIGHT } }, shine = { { "holy.ding", LIGHT, 1.1 } }, gone = { { "arcane.shimmer", LIGHT, 0.8 } },
		ring = { { "ab.launch", 0.6, 0.8 }, { "@charge", 0.4 } }, blast = { { "@explosion", 1 }, { "ab.boom", 0.6, 0.8, 0.03 } },
		storm = { { "bow.draw", 0.6 }, { "wind.burst", LIGHT, 0.9 } }, rain = { { "arrow.hit", LIGHT } }, volley = { { "bow.release", 0.7, 0.9 }, { "arrow.hit", 0.6, 0.8, 0.08 } },
	},
	-- ══ the last plain spells and shots (server/HunterLive/PlaysMagic5) ══
	tread = {
		run = { { "ab.dash", 0.6 }, { "@cast", LIGHT } }, pile = { { "air.pound", 0.22, 1.3 } }, full = { { "ab.release.heavy", 0.6, 1.3 } }, boom = { { "ab.boom", 1 }, { "@nova", 0.7, 1, 0.02 }, { "air.pound", 0.6, 0.7, 0.05 } },
		gale = { { "wind.burst", 0.5 } }, lance = { { "thrust.swish", 0.5, 1.1 }, { "@projectile", 0.35, 1.1 } }, gone = { { "wind.burst", LIGHT, 0.8 } },
	},
	bundle = {
		throw = { { "thrown.whoosh", 0.6 } }, tie = { { "chain.rattle", 0.5, 1.2 }, { "#hit", LIGHT } }, drag = { { "chain.rattle", 0.6, 0.8 }, { "ab.whoosh.big", 0.5 } },
		slam = { { "ab.slam", 0.85 }, { "#hit", 0.5, 1, 0.03 } }, snap = { { "chain.clink", 0.6 }, { "#hit", 0.4 } },
	},
	kindle = {
		ball = { { "@projectile", 0.7 }, { "ab.whoosh", LIGHT } }, burst = { { "@explosion", 0.8 } }, blow = { { "@explosion", 1, 0.8 }, { "ab.boom", 0.6, 0.9, 0.03 }, { "ab.debris", LIGHT, 1, 0.08 } },
	},
	crossing = {
		note = { { "bell.chime", 0.55, 0.7 } }, ring = { { "@beam", 0.4, 0.9 } }, grind = { { "@impact", 0.6, 0.7 }, { "ab.crack", 0.45, 1.3 } },
	},
	shove = {
		push = { { "ab.release.heavy", 0.7 }, { "air.pound", 0.6, 0.8 } }, bump = { { "#hit", 0.5 } }, pull = { { "void.suck", 0.7, 1.2 } }, heap = { { "ab.slam", 0.9 }, { "ab.debris", LIGHT, 1, 0.04 } },
	},
	weakspot = {
		open = { { "arcane.morph", 0.5 }, { "@buff", LIGHT } }, lit = { { "ab.proc.mark.set", 0.45 } }, found = { { "ab.proc.mark", 0.7 }, { "@impact", 0.6 } }, gone = { { "arcane.shimmer", LIGHT, 0.8 } },
	},
	circler = {
		go = { { "thrown.whoosh", 0.6, 1.1 }, { "metal.clang", LIGHT, 1.5 } }, round = { { "blade.hit", 0.6 } }, cut = { { "blade.swish", 0.32, 1.3 } }, back = { { "thrown.whoosh", 0.45, 1.3 }, { "chain.clink", LIGHT, 1.2, 0.25 } },
	},
	taps = {
		tap = { { "wood.smack", 0.55, 0.8 }, { "holy.ding", LIGHT } }, light = { { "holy.chime", 0.6 }, { "@impact", 0.4 } }, chord = { { "holy.chime", 0.9, 0.8 }, { "@nova", 0.7 } },
	},
	kneel = {
		raise = { { "ab.charge", 0.4 } }, kneel = { { "holy.ding", 0.5, 0.8 }, { "ab.slam", 0.4, 1.2 } }, fall = { { "ab.whoosh.big", 0.6, 0.7 } }, crash = { { "ab.slam", 1 }, { "bell.chime", 0.5, 0.6, 0.02 }, { "ab.debris", LIGHT, 1, 0.06 } },
	},
	encore = {
		open = { { "arcane.morph", 0.8, 0.7 }, { "@charge", 0.5 } }, page = { { "@beam", 0.7 }, { "arcane.shimmer", 0.5, 1.2 } }, shut = { { "ab.whoosh.big", 0.8, 0.6 } }, slam = { { "ab.boom", 1, 0.8 }, { "ab.slam", 0.9, 0.7, 0.02 }, { "ab.debris", 0.5, 1, 0.08 } },
	},
	prism = {
		rise = { { "@charge", 0.7 }, { "holy.chime", 0.6, 1.2 } }, beams = { { "@beam", 0.22, 1.3 } }, white = { { "@nova", 1 }, { "ab.release.heavy", 0.8 }, { "holy.chime", 0.6, 0.8, 0.05 } },
	},
	cyclone = {
		rise = { { "wind.burst", 1, 0.7 }, { "@charge", 0.4 } }, at = { { "wind.burst", 0.12, 0.6 } }, catch = { { "ab.whoosh", 0.45, 1.2 } }, hurl = { { "ab.whoosh.big", 0.9, 0.8 }, { "ab.release.heavy", 0.6 } }, crash = { { "ab.boom", 1 }, { "ab.debris", 0.6, 1, 0.05 } },
	},
	swallow = {
		point = { { "void.suck", 1, 0.7 }, { "@charge", 0.4 } }, feed = { { "ab.proc.drain", 0.4, 1.2 } }, close = { { "void.suck", 0.8, 1.4 } }, burst = { { "@explosion", 1, 0.7 }, { "ab.boom", 0.9, 0.8, 0.03 } },
	},
	toll = {
		hang = { { "chain.rattle", 0.6, 0.7 }, { "ab.whoosh.big", 0.5, 0.6 } }, toll = { { "bell.chime", 0.9, 0.6 }, { "@nova", 0.4 } }, loud = { { "bell.chime", 1, 0.75 }, { "ab.boom", 0.6, 1.1, 0.02 } },
	},
	orbits = {
		stars = { { "@charge", 0.7 }, { "arcane.shimmer", 0.6, 0.8 } }, brush = { { "arcane.shimmer", 0.25, 1.4 } }, line = { { "@beam", 1 }, { "ab.release.heavy", 0.6 } }, gone = { { "arcane.shimmer", LIGHT, 0.7 } },
	},
	arcway = {
		spark = { { "@charge", 0.5 } }, leap = { { "@impact", 0.7 }, { "ab.proc.chain", 0.5 } }, arch = { { "@beam", 0.5, 0.7 } }, fall = { { "ab.whoosh.big", 0.6, 1.2 } }, roof = { { "@explosion", 1 }, { "ab.boom", 0.9, 0.9, 0.03 } },
	},
	sunrise = {
		rise = { { "@charge", 0.8, 0.7 }, { "ab.nova", 0.4, 0.6 } }, alight = { { "@impact", 0.5 } }, noon = { { "ab.charge", 0.7, 1.3 } }, burst = { { "@explosion", 1 }, { "ab.boom", 1, 0.8, 0.03 } },
	},
	flights = {
		draw = { { "bow.draw", 0.7 } }, flight = { { "bow.release", 0.7 }, { "thrown.whoosh", 0.3, 1.2 } }, turn = { { "ab.whoosh.big", 0.6, 1.3 } }, fall = { { "arrow.hit", 0.7 }, { "#hit", 0.4 } },
	},
	overcast = {
		dark = { { "ab.nova", 0.6, 0.6 }, { "earth.rumble", 0.5, 0.7 } }, bolt = { { "@impact", 0.55 } }, hush = { { "ab.charge", 0.6, 0.7 } }, drop = { { "@explosion", 1 }, { "ab.boom", 1, 0.8, 0.02 }, { "ab.debris", 0.5, 1, 0.08 } },
	},
	windwall = {
		wall = { { "wind.burst", 1, 0.6 }, { "ab.whoosh.big", 0.8, 0.7 } }, sweep = { { "ab.whoosh", 0.4 } }, ["break"] = { { "ab.boom", 1 }, { "wind.burst", 0.8, 0.8, 0.02 } },
	},
	flood = {
		rise = { { "ab.whoosh.big", 0.8, 0.6 }, { "@charge", 0.5 } }, drain = { { "ab.whoosh.big", 0.9, 0.6 }, { "void.suck", 0.5, 1.2 } }, gulp = { { "@explosion", 1 }, { "ab.boom", 0.8, 0.9, 0.03 } },
	},
	whiteout = {
		blow = { { "wind.burst", 0.9, 0.8 }, { "@charge", 0.4 } }, ice = { { "frost.shatter", 0.45, 1.3 } }, wind = { { "ab.whoosh", 0.12, 0.8 } }, gust = { { "wind.burst", 1, 0.6 }, { "ab.whoosh.big", 0.6 } }, shatter = { { "frost.shatter", 1, 0.8 }, { "@explosion", 0.7 } },
	},
	icepeak = {
		peak = { { "earth.rumble", 0.9 }, { "@nova", 0.8 }, { "frost.shatter", 0.4, 0.8, 0.1 } }, slide = { { "ab.debris", 0.9, 0.8 }, { "ab.whoosh.big", 0.6, 0.7 } }, crack = { { "ab.crack", 0.9, 0.8 } },
		["break"] = { { "frost.shatter", 1, 0.7 }, { "ab.boom", 1, 0.8, 0.02 }, { "ab.debris", 0.6, 1, 0.08 } },
	},
	runes = {
		open = { { "arcane.morph", 0.8, 0.7 }, { "@charge", 0.4 } }, write = { { "ab.proc.mark.set", 0.6 } }, rune = { { "@impact", 0.7 }, { "ab.proc.chain", 0.5 } }, last = { { "@explosion", 1 }, { "ab.boom", 1, 0.8, 0.03 } },
	},
	circles = {
		open = { { "arcane.morph", 0.8 }, { "arcane.shimmer", 0.6, 0.8, 0.2 } }, echo = { { "@beam", 0.4, 1.3 } }, copy = { { "ab.proc.echo", 0.8 }, { "arcane.shimmer", 0.5, 1.2 } }, aim = { { "ab.charge", 0.8, 0.8 } },
		fire = { { "@beam", 1, 0.8 }, { "ab.release.heavy", 0.9 }, { "ab.boom", 0.8, 0.9, 0.05 } },
	},
	rink = {
		freeze = { { "@nova", 0.7 }, { "frost.shatter", 0.4, 1.2, 0.05 } }, knock = { { "earth.scrape", 0.4, 1.6 }, { "#hit", 0.4 } }, bump = { { "#hit", 0.6, 0.9 } }, crack = { { "ab.crack", 0.8, 1.1 } },
		["break"] = { { "frost.shatter", 1, 0.8 }, { "@explosion", 0.6 }, { "ab.debris", 0.5, 1, 0.05 } },
	},
	liverod = {
		storm = { { "ab.nova", 0.6, 0.6 }, { "earth.rumble", 0.6, 0.7 } }, strike = { { "@impact", 0.8 }, { "ab.proc.chain", 0.4 } }, call = { { "ab.charge", 0.8, 0.7 } },
		great = { { "@explosion", 1 }, { "ab.boom", 1, 0.8, 0.02 }, { "ab.debris", 0.5, 1, 0.08 } },
	},
	pools = {
		clouds = { { "ab.nova", 0.4, 0.6 }, { "@charge", 0.4 } }, drop = { { "ab.whoosh", 0.16, 1.4 } }, pool = { { "@impact", 0.22, 1.2 } }, boil = { { "ab.charge", 0.6, 0.8 } }, burst = { { "@explosion", 1 }, { "ab.boom", 0.6, 1.1, 0.03 } },
	},
	mountain = {
		hang = { { "earth.rumble", 0.9, 0.7 }, { "@charge", 0.4 } }, over = { { "ab.whoosh", 0.1, 0.6 } }, fall = { { "ab.whoosh.big", 1, 0.6 } }, land = { { "ab.boom", 1, 0.6 }, { "@explosion", 0.8 }, { "ab.debris", 0.9, 0.8, 0.06 } },
		split = { { "ab.crack", 1, 0.7 } }, burst = { { "ab.boom", 1, 0.8 }, { "ab.debris", 1, 0.9, 0.04 } },
	},
	whitesky = {
		white = { { "ab.nova", 0.6, 1.2 }, { "@charge", 0.4 } }, strike = { { "@impact", 0.7 } }, blind = { { "ab.charge", 0.8, 1.2 } }, down = { { "@explosion", 1 }, { "ab.boom", 1, 0.9, 0.02 } },
	},
	constellation = {
		night = { { "arcane.morph", 0.6, 0.6 } }, star = { { "arcane.shimmer", 0.7, 1.2 }, { "ab.proc.mark.set", 0.4 } }, figure = { { "arcane.shimmer", 0.8, 0.8 }, { "ab.charge", 0.5, 1.2 } }, falls = { { "@explosion", 1 }, { "ab.boom", 0.8, 1, 0.03 } },
	},
	leafpage = {
		page = { { "arcane.morph", 0.7, 1.1 }, { "ab.whoosh.big", 0.4, 0.6 } }, drift = { { "ab.whoosh", 0.08, 1.2 } }, land = { { "@nova", 0.7 }, { "ab.whoosh.big", 0.5, 0.8 } }, turn = { { "ab.whoosh.big", 0.9, 0.9 } }, flung = { { "@explosion", 0.9 }, { "ab.boom", 0.5, 1.1, 0.03 } },
	},
	twinsuns = {
		rise = { { "earth.rumble", 0.6, 1.1 }, { "@charge", 0.6 } }, meet = { { "@explosion", 1 }, { "ab.boom", 1, 0.7, 0.02 } },
	},
	bellows = {
		stand = { { "ab.whoosh.big", 0.5, 0.6 } }, blow = { { "ab.whoosh.big", 0.8, 0.8 }, { "@beam", 0.6 } }, burn = { { "@impact", 0.5 } },
	},
	horizon = {
		shot = { { "ab.release.heavy", 0.9 }, { "ab.whoosh.big", 0.6, 1.4 } }, line = { { "ab.charge", 0.7, 0.8 } }, back = { { "ab.whoosh.big", 1, 0.6 }, { "ab.boom", 0.9, 0.8, 0.1 } }, through = { { "#hit", 0.6 } },
	},
	skycrack = {
		shot = { { "ab.release.heavy", 0.7 }, { "frost.shatter", 0.6, 0.7, 0.24 } }, bolt = { { "@impact", 0.9 } }, breaks = { { "ab.crack", 1, 0.6 } }, shards = { { "frost.shatter", 1, 0.6 }, { "@explosion", 0.9 }, { "ab.boom", 0.7, 0.9, 0.12 } },
	},
	ninth = {
		eight = { { "arcane.morph", 0.6, 1.3 }, { "@charge", 0.4 } }, spear = { { "ab.whoosh", 0.4, 1.4 }, { "#hit", 0.4, nil, 0.12 } }, call = { { "ab.charge", 0.9, 0.7 } }, ninth = { { "ab.release.heavy", 0.8 }, { "@explosion", 1, nil, 0.1 }, { "ab.boom", 1, 0.8, 0.12 } },
	},
	icecrown = {
		crown = { { "@nova", 0.8 }, { "frost.shatter", 0.4, 0.8, 0.06 } }, close = { { "earth.scrape", 0.8, 0.8 }, { "frost.shatter", 0.5, 1 } }, ring = { { "ab.crack", 0.8, 1 } }, burst = { { "frost.shatter", 1, 0.7 }, { "@explosion", 0.8 }, { "ab.boom", 0.6, 1, 0.03 } },
	},
	gusts = {
		gale = { { "wind.burst", 0.6, 1.2 } }, gust = { { "wind.burst", 1, 0.8 }, { "ab.whoosh.big", 0.6 } }, bump = { { "#hit", 0.6, 0.8 } }, still = { { "ab.whoosh", 0.3, 0.7 } },
	},
	spearline = {
		throw = { { "ab.release.heavy", 0.7 }, { "ab.whoosh.big", 0.5, 1.2 } }, stand = { { "@impact", 0.9 }, { "ab.boom", 0.4, 1.2 } }, line = { { "ab.proc.chain", 0.2 } }, back = { { "ab.whoosh.big", 0.9, 1.1 }, { "@beam", 0.6 } }, caught = { { "@explosion", 0.7 } },
	},
	turnover = {
		stand = { { "earth.rumble", 0.45 }, { "chain.clink", LIGHT, 1.4 } }, sand = { { "earth.scrape", 0.25, 1.4 } }, turn = { { "ab.whoosh.big", 0.6, 0.8 } }, burst = { { "@impact", 0.9, 0.8 }, { "ab.debris", 0.6, 1, 0.03 } }, gone = { { "earth.scrape", LIGHT, 0.8 } },
	},
} :: { [string]: { [string]: { any } } }

-- the beats where it lands: heard there, and as heavy as the move is
Voices.LANDS = {
	fall = true, burst = true, land = true, cash = true, crash = true, slam = true, smash = true, meet = true, close = true, gulp = true, shatter = true, last = true, great = true, land = true, down = true, falls = true, flung = true, shards = true, ninth = true, back = true, blast = true, both = true, snap = true, burn = true, off = true,
}

function Voices.of(play: any, ev: any, form: any?): ({ any }?, boolean)
	local set = Voices.VOICES[tostring(play)]
	if not set then
		return nil, false
	end
	return set[tostring(ev) .. " " .. tostring(form)] or set[tostring(ev)], Voices.LANDS[tostring(ev)] == true
end

return Voices
