--[[
	WHAT THE FILMS SOUND LIKE IN THE GAME (client/Films): the game's own sounds (client/WorldSfx, AbilitySfx) on the
	films' own beats. client/Cinematics.film plays them. The films in a place of their own are silent.
		Sound.open(film, length)    it begins: what lies under it, the music made ready
		Sound.beat(film, beat)      one beat, where the camera is
		Sound.time(film, t)         the film's clock, every frame: what has a second of its own (Score.AT)
		Sound.close(film, skipped)
		Sound.ready(film)           loads its cinema sounds (client/Films/Score), well before it plays
	A beat: a list of { name, volume, pitch, later? }. UNDER: from that beat on these ambiences lie under the film.
	RISE: a recording that ends exactly so many seconds after the beat. SONG: the music starts with that beat and
	its biggest part begins so many seconds later.
]]
local Workspace = game:GetService("Workspace")
local Score = require(script.Parent:WaitForChild("Score")) :: any
local Sound = {}
Sound.OF = {
	sixwings = {
		start = { { "wind.night", 0.4, 1 } },
		jump = { { "earth.crack", 0.7, 1 }, { "ab.launch", 0.9, 0.9 } },
		sprout = { { "holy.rise", 0.8, 1 }, { "ab.nova", 0.7, 1.1 }, { "wind.burst", 0.9, 1 } },
		beat = { { "wind.big", 1, 0.8 }, { "ab.whoosh.big", 1, 0.8 } },
		dive = { { "ab.whoosh.big", 1, 1.1 }, { "fire.whoosh", 0.7, 0.8, 0.3 } },
		crash = { { "ab.boom.big", 1, 0.6 }, { "earth.quake", 1, 0.8 }, { "ab.bassdrop", 0.8, 1 } },
		shatter = { { "earth.burst", 1, 0.8 }, { "ab.debris", 0.8, 0.9, 0.2 } },
		sand = { { "wind.big", 0.9, 0.85 }, { "earth.rumble", 0.5, 1.2 } },
		water = { { "water.boom", 1, 0.85 }, { "water.flow", 0.8, 0.9 } },
		ice = { { "frost.shatter", 0.8, 0.75 }, { "frost.crackle", 0.9, 1 } },
		fire = { { "fire.explode", 1, 0.7 }, { "earth.quake", 0.7, 1 } },
		leaf = { { "holy.rise", 0.6, 1.1 }, { "wind.big", 0.7, 1 } },
		stone = { { "earth.burst", 0.9, 0.9 }, { "ab.slam", 0.8, 0.9, 0.35 } },
		wing = { { "wind.suck", 0.6, 1.1 }, { "holy.chime", 0.5, 1, 0.15 } },
		close = { { "wind.suck", 1, 0.8 }, { "ab.charge.big", 0.8, 0.8 } },
		breath = { { "void.suck", 0.8, 1 } },
		burst = { { "ab.boom.big", 1, 0.55 }, { "ab.bassdrop", 1, 0.9 }, { "holy.choir", 1, 1 } },
		pulse = { { "ab.nova", 0.7, 0.9 }, { "bell.chime", 0.6, 0.8 } },
		sweep = { { "wind.big", 1, 0.65 }, { "ab.boom.big", 0.9, 0.7 } },
		horizon = { { "earth.rumble", 0.5, 0.7 } },
		land = { { "ab.hit.light", 0.4, 0.9 }, { "wind.big", 0.5, 1 } },
	},
	volcano = {
		come = { { "void.suck", 0.5, 1.1 }, { "ab.nova", 0.6, 0.7, 0.2 } },
		gone = { { "void.suck", 0.6, 0.9 } },
		kneel = { { "water.flow", 0.3, 1 } },
		touch = { { "ab.bassdrop", 0.5, 0.8 }, { "fire.sizzle", 0.6, 1 } },
		crack = { { "earth.crack", 0.9, 0.75 }, { "earth.rumble", 0.8, 0.9 } },
		boil = { { "water.bubble", 1, 0.8 }, { "fire.sizzle", 0.9, 0.8 }, { "earth.quake", 0.7, 0.9 } },
		burst = { { "water.boom", 1, 0.7 }, { "ab.boom.big", 1, 0.65 }, { "earth.burst", 1, 0.75 } },
		ring = { { "water.splash", 1, 0.75 }, { "water.flow", 0.9, 0.8 } },
		hush = { { "wind.suck", 0.5, 0.75 } },
		breath = { { "void.suck", 0.6, 0.8 }, { "earth.rumble", 0.4, 0.7 } },
		erupt = { { "ab.boom.big", 1, 0.5 }, { "fire.explode", 1, 0.6 }, { "ab.bassdrop", 1, 0.8 }, { "earth.quake", 1, 0.7, 0.15 } },
		bolt = { { "bolt.hit", 0.6, 0.85 }, { "thunder", 0.7, 0.8, 0.12 } },
		rock = { { "fire.whoosh", 0.8, 0.8 }, { "water.boom", 0.8, 0.95, 0.3 } },
		fall = { { "ab.slam", 1, 0.65 }, { "earth.quake", 1, 0.75 }, { "fire.whoosh", 0.9, 0.65 } },
		fist = { { "ab.nova", 1, 0.8 }, { "ab.bassdrop", 0.9, 1.1 } },
		stone = { { "earth.crack", 1, 0.9 }, { "frost.cracks", 0.8, 0.7 }, { "ab.slam", 0.7, 0.8, 0.2 } },
		wind = { { "wind.big", 1, 0.8 } },
		calm = { { "water.flow", 0.35, 0.9 }, { "wind.big", 0.3, 0.9 } },
	},
	-- the dungeon beneath: stone, iron, a heart a long way down, voices that were never anybody's
	system = {
		start = { { "golem.grind", 0.3, 0.5 }, { "void.whisper", 0.25, 0.6 } },
		locks = { { "golem.grind", 0.7, 0.55 }, { "chain.rattle", 0.4, 0.6 }, { "metal.clang", 0.35, 0.45, 0.35 } },
		climb = { { "arcane.rise", 0.45, 0.6 }, { "earth.scrape", 0.6, 0.6 }, { "metal.clang", 0.3, 0.5, 0.5 } },
		unlock = { { "ab.slam", 0.8, 0.5 }, { "metal.clang", 0.7, 0.35 }, { "bell.hit", 0.5, 0.35, 0.05 } },
		doors = { { "earth.scrape", 1, 0.45 }, { "golem.grind", 0.9, 0.45 }, { "wind.night", 0.6, 0.7, 0.5 } },
		pulse = { { "heart", 0.9, 0.62 }, { "heart", 0.6, 0.55, 0.26 } },
		watch = { { "golem.grind", 0.6, 0.7 }, { "void.whisper", 0.5, 0.7, 0.2 }, { "earth.scrape", 0.4, 0.8, 0.6 } },
		bar = { { "earth.scrape", 0.9, 0.7 }, { "heavy.whoosh", 0.9, 0.45, 0.3 } },
		barred = { { "metal.clang", 1, 0.4 }, { "ab.slam", 0.9, 0.6 }, { "gate.down", 0.6, 0.6 } },
		drive = { { "golem.smash", 1, 0.6 }, { "earth.burst", 1, 0.65 }, { "earth.crack", 0.9, 0.7, 0.12 } },
		reach = { { "armor.rattle", 0.5, 1 } },
		dark = { { "void.suck", 0.8, 0.6 }, { "cine.whomp", 0.7, 0.6 } },
		eyes = { { "cine.boom", 0.8, 0.5 }, { "void.whisper", 0.7, 0.5 }, { "heart", 0.8, 0.6, 0.3 } },
		rise = { { "earth.rumble", 0.7, 0.55 }, { "monster.vocal", 0.35, 0.35, 0.2 } },
		rings = { { "golem.grind", 0.8, 0.4 }, { "arcane.morph", 0.5, 0.5 }, { "volt.static", 0.3, 0.6, 0.4 } },
		hand = { { "earth.scrape", 0.6, 0.5 }, { "void.reverse", 0.5, 0.7 } },
		scan = { { "arcane.shimmer", 0.6, 0.8 }, { "arcane.beam", 0.35, 1.2 } },
		corrupt = { { "volt.static", 0.7, 0.7 }, { "ab.ui.fizzle", 0.6, 0.6 } },
		found = { { "void.whisper", 0.8, 0.45 }, { "cine.gong", 0.45, 0.6 } },
		trial = { { "monster.vocal", 0.4, 0.4 }, { "cine.gong", 0.6, 0.5 } },
		kneel = { { "step.giant", 1, 0.6 }, { "golem.grind", 0.8, 0.5 }, { "boss.metal", 0.5, 0.5, 0.25 } },
		close = { { "void.suck", 0.9, 0.9 }, { "golem.crack", 0.8, 0.7 } },
		shatter = { { "earth.burst", 1, 0.55 }, { "ab.boom.big", 1, 0.55 }, { "frost.shatter", 0.5, 0.5 }, { "boss.debris", 0.9, 0.7, 0.2 } },
		fall = { { "ab.drop.sweep", 0.9, 0.7 }, { "wind.big", 1, 0.8 } },
		land = { { "ab.slam", 1, 0.6 }, { "ab.hit.heavy", 0.8, 0.7 }, { "ab.debris", 0.7, 0.8, 0.12 } },
		descend = { { "cine.tunnel", 0.5, 0.6 }, { "golem.grind", 0.5, 0.35 } },
		guard1 = { { "step.giant", 1, 0.7 }, { "golem.smash", 1, 0.6 } },
		guard2 = { { "step.giant", 1, 0.62 }, { "boss.metal", 0.9, 0.6 }, { "ab.debris", 0.6, 0.7, 0.1 } },
		guard3 = { { "step.giant", 1, 0.75 }, { "earth.burst", 0.8, 0.7 } },
		guard4 = { { "step.giant", 1, 0.58 }, { "golem.smash", 0.9, 0.5 } },
		-- (the first fight, take by take)
		ready = { { "blade.draw", 0.7, 0.85 }, { "armor.rattle", 0.5, 1 } },
		charge = { { "golem.roar", 0.8, 0.6 } },
		swing = { { "heavy.whoosh", 1, 0.5 }, { "ab.whoosh.big", 1, 0.65 } },
		slide = { { "earth.scrape", 0.9, 1.1 }, { "blade.hit", 0.5, 1.1 } },
		coil = { { "armor.rattle", 0.5, 1.1 }, { "heavy.whoosh", 0.7, 1, 0.2 } },
		counter = { { "ab.hit.heavy", 1, 0.8 }, { "blade.hit", 0.9, 0.75 }, { "golem.crack", 1, 0.8 }, { "ab.debris", 0.8, 0.8, 0.15 } },
		fallen1 = { { "golem.smash", 0.9, 0.7 }, { "ab.debris", 0.8, 0.75, 0.1 } },
		lines = { { "arcane.beam", 0.7, 0.7 }, { "earth.crack", 0.7, 0.9, 0.05 } },
		over_line = { { "ab.whoosh.big", 0.9, 1.1 }, { "blade.swish", 0.6, 0.9, 0.1 } },
		through = { { "ab.dash", 1, 0.85 }, { "blade.swish", 1, 0.8 } },
		burst = { { "blade.hit", 1, 0.7 }, { "ab.boom.big", 0.8, 0.7 }, { "ab.debris", 0.9, 0.8, 0.1 } },
		leap = { { "void.reverse", 0.9, 0.6 }, { "void.whisper", 0.7, 0.5 } },
		turn = { { "blade.hit", 1, 0.8 }, { "golem.smash", 0.7, 0.8, 0.04 } },
		parry1 = { { "blade.hit", 0.9, 1 }, { "blade.swish", 0.7, 0.9 } },
		parry2 = { { "blade.hit", 0.9, 1.08 }, { "blade.swish", 0.7, 1, 0.08 } },
		parry3 = { { "blade.hit", 1, 0.92 }, { "blade.swish", 0.8, 0.85, 0.08 } },
		pinned = { { "golem.smash", 1, 0.8 }, { "earth.burst", 0.8, 0.8 } },
		over = { { "ab.whoosh", 0.9, 0.9 }, { "blade.swish", 0.8, 0.75, 0.5 } },
		mask = { { "ab.hit.heavy", 1, 0.75 }, { "golem.crack", 1, 0.9 }, { "ab.debris", 0.8, 0.9, 0.1 } },
		columns = { { "earth.burst", 1, 0.7 }, { "earth.quake", 0.9, 0.8 }, { "earth.burst", 0.9, 0.65, 0.26 }, { "earth.burst", 0.9, 0.6, 0.58 } },
		block = { { "golem.grind", 0.9, 0.4 }, { "heavy.whoosh", 0.9, 0.4 } },
		split = { { "blade.hit", 1, 0.6 }, { "ab.boom.big", 1, 0.55 }, { "earth.burst", 1, 0.55, 0.04 }, { "boss.avalanche", 0.8, 0.8, 0.3 } },
		dive = { { "ab.drop.sweep", 1, 0.9 }, { "wind.big", 0.9, 1.1 } },
		crater = { { "ab.boom.big", 1, 0.5 }, { "ab.slam", 1, 0.55 }, { "earth.quake", 1, 0.65 }, { "boss.debris", 1, 0.7, 0.15 } },
		hush = { { "ab.debris", 0.4, 0.7 }, { "armor.rattle", 0.4, 0.9, 0.3 }, { "blade.swish", 0.5, 0.8, 0.45 } },
		there = { { "void.reverse", 0.9, 0.8 }, { "ab.teleport", 0.8, 0.45 }, { "heart", 0.8, 0.6, 0.2 } },
		strike = { { "ab.launch", 0.8, 1 }, { "ab.dash", 0.8, 1 }, { "ab.dash", 0.7, 1.05, 0.16 }, { "ab.dash", 0.7, 1.1, 0.32 }, { "ab.dash", 0.7, 1.15, 0.48 }, { "ab.dash", 0.7, 1.2, 0.64 } },
		gather = { { "void.suck", 0.8, 1 }, { "blade.swish", 0.9, 0.7, 0.75 } },
		-- (at the catch everything stops: HOLD)
		catch = { { "blade.hit", 0.5, 1.15 } },
		flick = { { "ab.boom.big", 1, 0.5 }, { "cine.impact", 1, 0.6 }, { "void.blast", 0.9, 0.6 }, { "ab.bassdrop", 1, 0.8 } },
		wreck = { { "boss.avalanche", 0.8, 0.7 }, { "earth.burst", 0.9, 0.5 }, { "boss.crash", 0.8, 0.6, 0.15 } },
		wreck2 = { { "earth.burst", 1, 0.55 }, { "boss.crash", 0.9, 0.7 }, { "ab.debris", 0.9, 0.7, 0.15 } },
		tumble = { { "ab.hit.heavy", 1, 0.8 }, { "ab.hit", 0.8, 0.7, 0.24 }, { "earth.scrape", 0.6, 1, 0.3 } },
		dig = { { "blade.hit", 0.9, 0.65 }, { "earth.scrape", 1, 0.9 }, { "earth.crack", 0.8, 0.85, 0.05 } },
		breath = { { "heart", 0.9, 0.7 }, { "heart", 0.6, 0.65, 0.26 } },
		arms = { { "golem.grind", 1, 0.35 }, { "void.reverse", 0.7, 0.5 }, { "chain.rattle", 0.5, 0.5, 0.2 } },
		weight = { { "ab.boom.big", 1, 0.45 }, { "earth.quake", 1, 0.6 }, { "boss.avalanche", 1, 0.6, 0.1 } },
		rebuild = { { "thunder", 0.9, 0.7 }, { "volt.crack", 0.8, 0.7 }, { "golem.grind", 0.9, 0.7, 0.4 } },
		armor = { { "boss.metal", 1, 0.55 }, { "metal.clang", 0.9, 0.45, 0.2 }, { "metal.clang", 0.9, 0.38, 0.42 } },
		stand = { { "thunder", 0.5, 0.6 }, { "heart", 0.7, 0.8 }, { "armor.rattle", 0.4, 0.9, 0.3 } },
		title = { { "cine.gong", 0.9, 0.45 }, { "monster.vocal", 0.4, 0.3 }, { "void.whisper", 0.7, 0.4, 0.3 } },
		fight = { { "blade.draw", 0.5, 0.9 } },
	},
	systemend = {
		strike = { { "golem.roar", 0.9, 0.55 }, { "heavy.whoosh", 1, 0.45, 0.34 } },
		fist = { { "golem.smash", 1, 0.5 }, { "earth.quake", 1, 0.6 }, { "ab.boom.big", 1, 0.5 }, { "boss.debris", 1, 0.7, 0.15 } },
		arm = { { "ab.dash", 0.9, 0.95 }, { "heavy.whoosh", 1, 0.5, 0.38 }, { "golem.grind", 0.8, 0.5, 0.5 } },
		over = { { "ab.launch", 1, 0.9 }, { "ab.whoosh.big", 0.9, 0.9 } },
		high = { { "void.reverse", 0.7, 0.6 }, { "blade.swish", 0.8, 0.6, 0.2 } },
		fall = { { "ab.drop.sweep", 1, 0.95 }, { "wind.big", 0.9, 1.15 } },
		start = { { "heavy.whoosh", 1, 0.6 }, { "armor.rattle", 0.5, 0.9 } },
		-- (the blade goes in, and the white sky cracks from end to end)
		pierce = { { "ab.hit.heavy", 1, 0.7 }, { "ab.boom.big", 1, 0.5 }, { "frost.shatter", 0.9, 0.42, 0.06 }, { "golem.crack", 0.8, 0.5, 0.3 } },
		still = { { "void.reverse", 0.5, 0.5 } },
		knee = { { "step.giant", 1, 0.5 }, { "golem.grind", 0.9, 0.4 } },
		impact = { { "golem.smash", 1, 0.5 }, { "earth.quake", 0.9, 0.55 } },
		rings = { { "golem.crack", 1, 0.6 }, { "boss.crash", 0.8, 0.6, 0.2 }, { "metal.clang", 0.7, 0.35, 0.55 } },
		guards = { { "golem.crumble", 1, 0.6 }, { "golem.crumble", 0.9, 0.5, 0.35 }, { "ab.debris", 0.8, 0.6, 0.2 } },
		reach = { { "earth.scrape", 0.6, 0.5 }, { "monster.vocal", 0.3, 0.3 } },
		open = { { "golem.grind", 0.5, 0.8 }, { "void.whisper", 0.5, 0.6 } },
		core = { { "holy.rise", 0.7, 0.8 }, { "holy.chime", 0.6, 0.6 } },
		judge = { { "arcane.shimmer", 0.6, 0.7 }, { "arcane.morph", 0.5, 0.7 } },
		dissolve = { { "wind.suck", 0.9, 0.6 }, { "holy.swell", 0.6, 0.6 } },
		alone = { { "heart", 0.8, 0.65 }, { "heart", 0.5, 0.58, 0.26 } },
		down = { { "void.whisper", 0.7, 0.45 }, { "cine.gong", 0.5, 0.5 } },
		asks = { { "volt.static", 0.35, 0.6 }, { "void.whisper", 0.6, 0.6 } },
	},
	inherit = {
		start = { { "heart", 0.8, 0.7 }, { "holy.chime", 0.4, 0.5 } },
		comes = { { "holy.rise", 0.6, 0.7 }, { "arcane.rise", 0.4, 0.7 } },
		enters = { { "ab.bassdrop", 1, 0.7 }, { "holy.swell", 0.9, 0.7 }, { "heart", 1, 0.55, 0.1 } },
		light = { { "ab.charge.big", 0.7, 0.6 }, { "void.reverse", 0.7, 0.6 } },
		rings = { { "golem.grind", 0.6, 0.6 }, { "arcane.morph", 0.7, 0.6 }, { "metal.clang", 0.5, 0.5, 0.3 } },
		press = { { "wind.suck", 1, 0.7 }, { "void.suck", 0.8, 0.7 } },
		symbol = { { "ab.boom.big", 1, 0.5 }, { "ab.nova", 0.8, 0.7 }, { "cine.gong", 0.8, 0.6 } },
		eyes = { { "cine.boom", 0.8, 0.6 }, { "heart", 1, 0.6 } },
		breaks = { { "frost.shatter", 0.8, 0.6 }, { "ab.ui.fizzle", 0.7, 0.5 }, { "volt.static", 0.6, 0.6 } },
		anew = { { "arcane.shimmer", 0.8, 0.8 }, { "ab.ui.ready.chime", 0.6, 0.6, 0.3 } },
		found = { { "void.whisper", 0.6, 0.5 }, { "cine.gong", 0.5, 0.7 } },
		given = { { "void.whisper", 0.6, 0.45 }, { "cine.gong", 0.6, 0.6 } },
		answers = { { "void.whisper", 0.8, 0.4 }, { "cine.gong", 0.9, 0.45 }, { "holy.choir", 0.8, 0.7 } },
		rest = { { "heart", 0.7, 0.8 }, { "wind.night", 0.4, 0.8 } },
	},
	-- the seven seconds of the opening: what is near the lens (the great things are client/Films/Score)
	bridge = {
		-- (an empty row is a silence that is meant: the breath before the cut, and what a greater sound already says)
		pass = { { "heavy.whoosh", 0.6, 1.1 } },
		crack = { { "volt.crack", 0.5, 1.5 } },
		tear = { { "void.blast", 0.8, 0.8 }, { "volt.crack", 0.6, 0.8 } },
		wave = { { "frost.shatter", 0.7, 1.05, 0.05 }, { "wind.burst", 0.9, 0.9 } },
		open = { { "void.blast", 0.5, 0.55 } },
		reach = { { "armor.rattle", 0.4, 1.1 } },
		burst = { { "void.blast", 1, 0.6 }, { "monster.vocal", 0.5, 0.5 } },
		slam = { { "step.giant", 1, 0.6 }, { "earth.burst", 1, 0.7 } },
		crush = { { "earth.crack", 1, 0.8 }, { "ab.debris", 0.8, 0.85, 0.08 } },
		rail = { { "metal.clang", 1, 0.5 }, { "boss.metal", 0.7, 0.8, 0.05 } },
		eyes = { { "golem.roar", 0.6, 0.5 } },
		push = { { "earth.scrape", 0.9, 0.8 } },
		lift = { { "armor.rattle", 0.6, 0.6 } },
		sweep = { { "heavy.whoosh", 1, 0.55 } },
		draw = { { "blade.draw", 0.9, 0.95 } },
		launch = { { "earth.crack", 0.8, 1.1 }, { "ab.launch", 0.8, 1 } },
		dodge = { { "ab.whoosh.big", 1, 0.75 }, { "earth.scrape", 0.7, 1.2 } },
		charge = { { "ab.charge.big", 0.8, 1 } },
		jump = { { "earth.burst", 0.7, 1.1 } },
		turn = { { "heavy.whoosh", 0.7, 1.15 } },
		slow = {},
		hit = { { "blade.hit", 1, 0.8 } },
		fast = { { "heavy.whoosh", 0.8, 1.3 } },
		blast = { { "ab.boom.big", 1, 0.6 }, { "void.blast", 0.8, 0.8 }, { "ab.debris", 0.9, 0.8, 0.12 } },
		thrown = { { "golem.roar", 1, 0.65 }, { "step.giant", 0.8, 0.7, 0.2 } },
		gone = {},
		land = { { "ab.hit.heavy", 0.6, 1 }, { "earth.scrape", 0.9, 1.05 } },
		slide = {},
		off = { { "earth.burst", 0.7, 1.15 }, { "ab.launch", 0.9, 0.95 } },
		dive = { { "void.suck", 0.9, 1 } },
		inside = { { "wind.burst", 0.9, 0.75 } },
		bolts = { { "bolt.hit", 0.8, 0.8 }, { "thunder", 0.8, 0.8, 0.12 } },
		gather = { { "void.reverse", 0.9, 1 } },
		white = {},
		title = {},
		melt = { { "ab.debris", 0.35, 1.4 } },
		done = {},
	},
}
Sound.UNDER = {
	sixwings = {
		start = { { "amb.wind", 0.55, 0.9 } },
		jump = { { "amb.wind", 0.9, 1.1 } },
		sprout = { { "amb.wind", 0.9, 1.1 }, { "amb.choir", 0.45, 1 } },
		crash = { { "amb.wind", 0.35, 0.85 } },
		sand = { { "amb.wind", 0.35, 0.85 }, { "amb.desert", 1, 1 } },
		water = { { "amb.wind", 0.35, 0.85 }, { "amb.water.lap", 1.2, 0.85 } },
		ice = { { "amb.wind.cold", 0.7, 1 }, { "amb.ice", 1.2, 1 } },
		fire = { { "amb.lava", 1, 1 }, { "amb.fire", 0.9, 0.9 } },
		leaf = { { "amb.wind", 0.35, 1 }, { "amb.forest", 1.1, 1 } },
		stone = { { "amb.wind", 0.35, 0.85 }, { "amb.cave", 1, 0.85 } },
		close = { { "amb.hum", 0.9, 0.7 }, { "amb.choir", 0.8, 0.9 } },
		burst = { { "amb.choir", 1.2, 1 }, { "amb.space", 0.7, 1 } },
		sweep = { { "amb.choir", 1, 1 }, { "amb.wind", 0.9, 1 } },
		land = { { "amb.wind", 0.6, 0.9 } },
	},
	volcano = {
		start = { { "amb.water.lap", 0.7, 0.95 }, { "amb.wind", 0.3, 0.9 } },
		crack = { { "amb.water.lap", 0.7, 0.8 }, { "amb.hum", 0.8, 0.6 } },
		boil = { { "amb.water.lap", 1, 0.7 }, { "amb.lava", 0.7, 0.8 } },
		burst = { { "amb.lava", 1, 0.85 }, { "amb.water.lap", 1, 0.7 } },
		hush = { { "amb.lava", 0.3, 0.7 }, { "amb.wind", 0.25, 0.7 } },
		erupt = { { "amb.lava", 1.2, 0.9 }, { "amb.thunder", 1, 0.9 }, { "amb.fire", 0.9, 0.8 } },
		stone = { { "amb.wind", 0.8, 0.8 }, { "amb.fire", 0.4, 0.8 } },
		calm = { { "amb.water.lap", 0.8, 0.95 }, { "amb.wind", 0.4, 0.9 } },
	},
	system = {
		start = { { "amb.cave", 0.8, 0.7 }, { "amb.hum", 0.5, 0.5 } },
		doors = { { "amb.cave", 0.9, 0.7 }, { "amb.gears", 0.5, 0.5 }, { "amb.wind.cold", 0.4, 0.7 } },
		watch = { { "amb.cave", 0.8, 0.65 }, { "amb.eerie", 0.9, 0.8 } },
		dark = { { "amb.evil", 0.7, 0.6 } },
		rings = { { "amb.evil", 0.9, 0.6 }, { "amb.hum", 1, 0.45 } },
		scan = { { "amb.hum", 1, 0.9 }, { "amb.evil", 0.7, 0.6 } },
		shatter = { { "amb.space", 0.9, 0.7 }, { "amb.hum", 0.6, 0.4 } },
		fall = { { "amb.wind", 1.2, 1.1 }, { "amb.space", 0.9, 0.7 } },
		land = { { "amb.space", 1, 0.7 }, { "amb.hum", 0.6, 0.45 } },
		charge = { { "amb.space", 0.9, 0.7 }, { "amb.wind", 1, 1 } },
		hush = { { "amb.space", 1, 0.7 }, { "amb.hum", 0.5, 0.45 } },
		there = { { "amb.space", 1, 0.7 }, { "amb.evil", 1, 0.6 }, { "amb.hum", 1, 0.45 } },
		flick = { { "amb.space", 1, 0.8 }, { "amb.wind", 1, 1 } },
		arms = { { "amb.space", 1, 0.7 }, { "amb.thunder", 0.9, 0.8 }, { "amb.hum", 0.9, 0.5 } },
		stand = { { "amb.space", 1, 0.75 }, { "amb.thunder", 0.6, 0.8 } },
	},
	systemend = {
		strike = { { "amb.space", 0.9, 0.7 }, { "amb.thunder", 0.7, 0.8 } },
		start = { { "amb.space", 0.9, 0.7 }, { "amb.thunder", 0.4, 0.8 } },
		still = { { "amb.space", 0.5, 0.5 } },
		knee = { { "amb.space", 0.9, 0.6 }, { "amb.hum", 0.5, 0.4 } },
		core = { { "amb.choir", 0.8, 0.7 }, { "amb.hum", 0.6, 0.6 } },
		dissolve = { { "amb.choir", 0.7, 0.6 }, { "amb.wind.cold", 0.6, 0.7 } },
		alone = { { "amb.space", 0.6, 0.6 } },
	},
	bridge = {
		start = { { "amb.wind", 0.8, 1 }, { "amb.water.lap", 0.4, 0.8 } },
		tear = { { "amb.wind", 1, 1.05 }, { "amb.hum", 0.7, 0.6 } },
		inside = { { "amb.space", 1, 0.9 }, { "amb.thunder", 1, 0.9 } },
	},
	inherit = {
		start = { { "amb.space", 0.6, 0.6 } },
		comes = { { "amb.space", 0.6, 0.6 }, { "amb.choir", 0.5, 0.7 } },
		enters = { { "amb.choir", 0.9, 0.7 }, { "amb.hum", 1, 0.5 } },
		press = { { "amb.hum", 1.2, 0.8 }, { "amb.choir", 0.8, 0.8 } },
		symbol = { { "amb.choir", 1, 0.8 }, { "amb.space", 0.7, 0.7 } },
		found = { { "amb.choir", 0.7, 0.7 }, { "amb.space", 0.8, 0.7 } },
		rest = { { "amb.space", 0.7, 0.7 }, { "amb.wind", 0.3, 0.9 } },
	},
}
-- HOLD: at that beat everything stops for so long (seconds), the music nearly; the next beat's UNDER brings it back
Sound.HOLD = {
	system = { catch = 1.15 },
	systemend = { still = 0.7 },
}
-- TAIL: after a film that ends in the dark nothing stops dead: what lies under it goes in so many seconds (its last chord is in Score.AT)
Sound.TAIL = { systemend = 3.4, inherit = 2.4 }
Sound.RISE = {
	sixwings = { dive = { 0.85, volume = 0.6 }, close = { 1.2, volume = 0.8 } },
	volcano = { boil = { 0.8, volume = 0.6 }, hush = { 1, volume = 0.8 } },
	system = { eyes = { 1.6, volume = 0.6 }, gather = { 0.9, volume = 0.9 }, trial = { 0.85, volume = 0.8 }, descend = { 1, volume = 0.5 }, arms = { 0.85, volume = 0.8 } },
	systemend = { core = { 1.2, volume = 0.5 } },
	inherit = { comes = { 1.6, volume = 0.6 }, press = { 0.9, volume = 0.8 } },
}
Sound.SONG = {
	sixwings = { cue = "archMode", at = "sprout", lands = 11.2 }, -- (the burst: the mode plays on with it)
	volcano = { cue = "worldBoss", at = "crack", lands = 5.5 }, -- (the eruption)
	system = { cue = "bossTop", at = "eyes", lands = 13.43 }, -- (its biggest part: the first of the four is cut open; all of the fight is on it)
	bridge = { cue = "opening", at = "start", lands = 4.24 }, -- (the blow; Avenger Fate, as the older opening has it)
	inherit = { cue = "awakening", at = "start", lands = 6.3 }, -- (the symbol)
}
local G: any = nil
local function near(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent.Parent:WaitForChild(name)) :: any
	end)
	return if ok then m else nil
end
local begun = false
local due = 1 -- (the next row of Score.AT)
-- what lies under it from this beat on: the game's own air and the cinema's
local function under(film: string, beat: string): any
	local a, b = Sound.UNDER[film] and Sound.UNDER[film][beat], Score.UNDER[film] and Score.UNDER[film][beat]
	if not a or not b then
		return a or b
	end
	local list = table.clone(a)
	for _, row in b do
		table.insert(list, row)
	end
	return list
end
function Sound.ready(film: string)
	local Movie = near("MovieSfx")
	local names = {}
	for _, list in Score.OF[film] or {} do
		for _, s in list do
			table.insert(names, s[1])
		end
	end
	for _, r in Score.RISE[film] or {} do
		table.insert(names, r[2])
	end
	for _, s in Score.AT[film] or {} do
		if s[2] ~= "breath" then
			table.insert(names, s[2])
		end
	end
	if Movie then
		pcall(Movie.ready, names)
	end
end
function Sound.open(film: string, length: number)
	local Scene, Music = near("SceneSfx"), near("Music")
	begun, due = true, 1
	Sound.ready(film)
	if Scene then
		pcall(Scene.open, { kind = "film", length = length }, { film = film, floor = under(film, "start") })
	end
	if Music and Sound.SONG[film] then
		pcall(Music.prepare, Sound.SONG[film].cue)
	end
	Sound.beat(film, "start")
end
function Sound.close(film: string, skipped: boolean?)
	if not begun then
		return -- (it never came up)
	end
	local Scene, Music = near("SceneSfx"), near("Music")
	if Scene then
		pcall(Scene.close, skipped, Sound.TAIL[film])
	end
	-- (the music goes on for a breath: whatever comes next may take it over)
	if Music and Sound.SONG[film] then
		pcall(Music.moment, Sound.SONG[film].cue, 3)
	end
	begun = false
end
function Sound.time(film: string, t: number)
	local list = Score.AT[film]
	while begun and list and list[due] and list[due][1] <= t do
		local s = list[due]
		due += 1
		local Movie = near("MovieSfx")
		-- (a film that starts in the middle doesn't make up for what came before)
		if Movie and s[2] == "breath" then
			pcall(Movie.breath, s[3])
		elseif Movie and t - s[1] < 0.3 then
			pcall(Movie.play, s[2], { volume = s[3], pitch = s[4], side = s[5] ~= 0 and s[5] or nil })
		end
	end
end
function Sound.beat(film: string, beat: string)
	local Scene = near("SceneSfx")
	local bed, rise, song = under(film, beat), Sound.RISE[film] and Sound.RISE[film][beat], Sound.SONG[film]
	if Scene and bed and beat ~= "start" then
		pcall(Scene.floor, bed, if beat == "burst" or beat == "erupt" or beat == "crash" then 0.12 else 0.45)
	end
	local hold = Sound.HOLD[film] and Sound.HOLD[film][beat]
	if hold and hold > 0 then
		local World, Music = near("WorldSfx"), near("Music")
		if Scene then
			pcall(Scene.floor, {}, 0.05)
		end
		if World then
			task.delay(0.07, function() -- (the small sound of it is still heard)
				pcall(World.breath, hold - 0.07)
			end)
		end
		if Music then
			pcall(Music.duck, 0.65, hold * 2.2)
		end
	end
	if Scene and rise then
		pcall(Scene.rise, rise[1], { volume = rise.volume })
	end
	local up = Score.RISE[film] and Score.RISE[film][beat]
	if Scene and up then
		pcall(Scene.rise, up[1], { sound = up[2], volume = up[3] })
	end
	-- the cinema: gone with the film if it is skipped
	local Movie, on = near("MovieSfx"), Scene and Scene.on()
	for _, s in (Movie and Score.OF[film] and Score.OF[film][beat]) or {} do
		pcall(Movie.play, s[1], { volume = s[2], pitch = s[3], delay = s[4], side = s[5], alive = function()
			return begun and Scene.on() == on
		end })
	end
	if song and song.at == beat then
		local Music = near("Music")
		if Music then
			pcall(Music.build, song.cue, song.lands, 30)
		end
	end
	local list = Sound.OF[film] and Sound.OF[film][beat]
	if not list then
		return
	end
	G = G or (require(script.Parent.Parent:WaitForChild("ReignFx")) :: any).tools()
	local function play(s: any)
		local cam = Workspace.CurrentCamera
		G.sound(s[1], cam.CFrame.Position + cam.CFrame.LookVector * 6, s[2], s[3])
	end
	for _, s in list do
		if s[4] then
			task.delay(s[4], function() -- (skipped in between: it stays silent)
				if begun and (not Scene or Scene.on() == on) then
					play(s)
				end
			end)
		else
			play(s)
		end
	end
end
return Sound
