--[[
	HOW A MOVE PLAYS (BitLeveling, ORIGINAL game content). Plain data and functions, no Roblox globals.

	A shape (Hunter/Abilities.SHAPES) says where a move lands. A PLAY says what the Hunter DOES with
	it: hold it, press again, set it down and lure them in, catch it on the way back, turn with it.
	A move with a play (ab.play, ab.form) is run by server/HunterLive/Plays and drawn by
	client/PlayFx; one without is run by its shape as before. Which move has which: Hunter/MovePlays.

		MovePlay.PLAYS[id]        { name, like, dmg, timing, ask, def?, forms = { [form] = {...} } }
		  like      the shape it borrows for its icon, sound and numbers' defaults
		  dmg       all of its damage against slot x tier, as SHAPES' dmg is (all of a play's hits on
		            one foe come to this, played well; let go of or left alone it still does most of it)
		  timing    press | hold | again | wait | lasts     when its damage happens
		  ask       what it asks of the Hunter: aim, near, turn, move, place, press, read, lure...
		  forms     its versions; each says its words, and what of the above it changes
		MovePlay.apply(row)       puts a play's defaults on a move's row (Abilities, as the list is made)
		MovePlay.words(ab)        the move's description, from its play, form and what it does to foes
		MovePlay.sig(ab)          { b, form, timing, ask, foe, own }: how it plays
		MovePlay.apart(a, b)      how many of those differ (another behaviour: 9)
		MovePlay.alike(a, b)      too close: the same behaviour with fewer than two differences

	Damage: a play has no multiplier of its own on top of the groups (Hunter/Scaling). `dmg` is a
	shape's share, the same thing every move has always had.
]]
local MovePlay = {}

-- every form: words (what to do, and what happens). `n` and friends are the form's own numbers
local PLAYS: { [string]: any } = {}
MovePlay.PLAYS = PLAYS

-- ══ held, and pressed again ══
PLAYS.charge = {
	name = "Hold to charge", like = "slash", dmg = 1.15, timing = "hold", ask = "hold",
	def = { hold = 1.2 },
	forms = {
		cut = { like = "slash", def = { range = 13, arc = 0.1 }, words = "Hold for a longer cut. Three stages." },
		shot = { like = "lance", ask = "aim", def = { range = 46, width = 3 }, words = "Hold to draw. Fully drawn, it goes through them all." },
		quake = { like = "nova", ask = "near", def = { radius = 9 }, words = "Hold it: the longer, the wider the ground breaks." },
	},
}
PLAYS.string = {
	name = "Three presses", like = "slash", dmg = 1.2, timing = "again", ask = "press",
	def = { presses = 3, window = 1.6 },
	forms = {
		cuts = { like = "slash", def = { range = 13, arc = 0.1 }, words = "Press three times. The last cut lifts them." },
		thrusts = { like = "lance", ask = "aim", def = { range = 20, width = 3 }, words = "Press three times: each thrust reaches further." },
		steps = { like = "dash", ask = "move", def = { range = 9, width = 5 }, words = "Press three times: each press cuts and steps on." },
	},
}
PLAYS.called = {
	name = "Called strikes", like = "smite", dmg = 1.2, timing = "again", ask = "aim",
	def = { presses = 3, window = 4 },
	forms = {
		bolts = { def = { range = 60, radius = 7 }, words = "Three strikes: aim and press for each." },
		lines = { like = "spikes", ask = "turn", def = { range = 40, width = 4 }, words = "Three lines, a press each, wherever you face." },
		stones = { like = "meteor", timing = "wait", def = { range = 55, radius = 10 }, words = "Mark three spots, a press each. All fall together." },
	},
}
PLAYS.plant = {
	name = "Plant, then set off", like = "projectile", dmg = 1.2, timing = "again", ask = "press",
	def = { fuse = 4 },
	forms = {
		deep = { ask = "aim", def = { range = 45, splash = 8 }, words = "Sink one into a foe. Press again to burst it." },
		fan = { like = "volley", ask = "near", def = { range = 34, splash = 6, count = 3 }, words = "Three stick in. Press again to burst them together." },
		ground = { like = "pillar", ask = "lure", def = { range = 40, radius = 11 }, words = "Seed the ground, lead them over it, press again." },
	},
}
PLAYS.boomerang = {
	name = "Out and back", like = "slash", dmg = 1.15, timing = "lasts", ask = "move",
	def = { speed = 48 },
	forms = {
		straight = { like = "wave", def = { range = 36, width = 4 }, words = "Throw it. It cuts out and back to you." },
		wide = { ask = "near", def = { range = 22, width = 5 }, words = "It circles out wide and cuts all round you." },
		twin = { like = "volley", ask = "aim", def = { range = 34, width = 3.5 }, words = "Two at once. They cross where you aim, twice." },
	},
}

-- ══ shots that change on the way ══
PLAYS.bounce = {
	name = "Bouncing", like = "chain", dmg = 1.0, timing = "lasts", ask = "aim",
	def = { bounces = 4 },
	forms = {
		foes = { like = "chain", ask = "group", def = { range = 45, jump = 20 }, words = "Bounces from foe to foe, harder each time." },
		ground = { like = "wave", def = { range = 40, width = 5 }, words = "Four hops along the ground. The last hits hardest." },
		home = { ask = "press", timing = "again", def = { range = 34, splash = 5 }, words = "Press as it comes back to send it again." },
	},
}
PLAYS.split = {
	name = "Splitting", like = "projectile", dmg = 1.0, timing = "press", ask = "aim",
	def = {},
	forms = {
		behind = { def = { range = 50, splash = 24 }, words = "Hits one foe, then three fan out behind it." },
		burst = { like = "volley", ask = "space", def = { range = 34, radius = 13 }, words = "Flies where you aim, then breaks into six." },
		fork = { like = "wave", ask = "group", def = { range = 44, width = 3 }, words = "One splits into two, two into four." },
	},
}
PLAYS.lob = {
	name = "Lobbed", like = "meteor", dmg = 1.1, timing = "wait", ask = "aim",
	def = {},
	forms = {
		high = { def = { range = 48, radius = 9, delay = 0.8 }, words = "Throw it high. It lands where you aim." },
		skip = { like = "eruption", ask = "space", def = { range = 14, radius = 7, delay = 0.35 }, words = "Three landings, each further from you." },
		cluster = { like = "rain", ask = "group", def = { range = 46, radius = 13, delay = 0.6 }, words = "Breaks up in the air: six small landings." },
	},
}
PLAYS.sweep = {
	name = "Turns with you", like = "wave", dmg = 1.15, timing = "lasts", ask = "turn",
	def = { duration = 1.2, tick = 0.2 },
	forms = {
		beam = { like = "lance", def = { range = 40, width = 3 }, words = "A line that stays lit. Turn, and it turns." },
		breath = { like = "cone", ask = "near", def = { range = 17, arc = 0.6 }, words = "Pours out in front. Turn to spread it." },
		wheel = { like = "orbit", ask = "group", def = { range = 20, width = 3.5 }, words = "Swings all the way round you, once." },
	},
}
PLAYS.pulse = {
	name = "On the beat", like = "shockwave", dmg = 1.25, timing = "again", ask = "beat",
	def = { beat = 0.7, beats = 3 },
	forms = {
		rings = { def = { radius = 13 }, words = "Three beats round you. Press on each beat." },
		columns = { like = "spikes", ask = "aim", def = { range = 34, width = 6 }, words = "Three beats down a line. Press on each beat." },
	},
}

-- ══ marks, and blows that change ══
PLAYS.brand = {
	name = "Mark and cash in", like = "smite", dmg = 1.2, timing = "again", ask = "blows",
	def = { duration = 6 },
	forms = {
		stacks = { def = { range = 30 }, words = "Mark a foe, hit it, press again to cash in." },
		spreads = { ask = "group", timing = "wait", def = { range = 30, jump = 18 }, words = "Mark a foe. When it falls, the mark spreads." },
		doom = { ask = "burst", timing = "wait", def = { range = 34, duration = 3.5 }, words = "All you do to it for three seconds lands again." },
	},
}
PLAYS.stance = {
	name = "Stance", like = "aura", dmg = 1.3, timing = "lasts", ask = "blows",
	def = { duration = 7, uses = 7 },
	forms = {
		wave = { ask = "aim", def = { range = 26, width = 4 }, words = "Throws a cutting wave now, and with each blow for seven seconds." },
		echo = { def = { delay = 0.35 }, words = "Strikes now. For seven seconds each basic blow lands twice." },
		blast = { ask = "group", def = { radius = 10 }, words = "Bursts now, then on every third blow for seven seconds." },
		leech = { ask = "hurt", def = { leech = 0.012 }, words = "Strikes now. For seven seconds your blows give Health back." },
	},
}
PLAYS.focus = {
	name = "Changes with Focus", like = "slash", dmg = 1.1, timing = "press", ask = "focus",
	def = {},
	forms = {
		blade = { def = { range = 14, radius = 12 }, words = "More Focus, bigger cut: thrust, cross-cut, whirl." },
		bolt = { like = "projectile", ask = "focus aim", def = { range = 55, radius = 12 }, words = "More Focus, more shots: one, three, a rain." },
	},
}
PLAYS.facing = {
	name = "Changes with your step", like = "dash", dmg = 1.0, timing = "press", ask = "direction",
	def = {},
	forms = {
		blade = { def = { range = 18, width = 5, radius = 9 }, words = "Lunge, leap back, spin or chop, by how you move." },
		shot = { like = "projectile", ask = "direction aim", def = { range = 40, width = 4, radius = 8 }, words = "Slide, leap back or sidestep, by how you move." },
	},
}
PLAYS.height = {
	name = "Changes in the air", like = "leap", dmg = 1.1, timing = "press", ask = "height",
	def = {},
	forms = {
		slam = { def = { range = 12, radius = 12 }, words = "On the ground, up. In the air, a slam." },
		volley = { like = "volley", ask = "height aim", def = { range = 36, radius = 11 }, words = "On the ground, up. In the air, a rain." },
	},
}

-- ══ set down, and walked round ══
PLAYS.turret = {
	name = "Turret", like = "construct", dmg = 1.25, timing = "lasts", ask = "place",
	def = { duration = 7, tick = 0.7 },
	forms = {
		bolt = { def = { range = 34 }, words = "Set it down. It shoots the nearest foe." },
		spray = { like = "cone", ask = "place near", def = { range = 14, radius = 14 }, words = "Set it among them. It beats out all ways." },
		lantern = { like = "renew", ask = "place stay", def = { range = 26, radius = 13, healing = 0.4 }, words = "Stay by its light: it mends you and strikes foes." },
	},
}
PLAYS.trap = {
	name = "Trap", like = "field", dmg = 1.1, timing = "wait", ask = "lure",
	def = { duration = 14, arm = 0.5 },
	forms = {
		snare = { ask = "lure aim", def = { range = 34, radius = 6, count = 1, stun = 1.4 }, words = "Set a trap. The first foe in it is held." },
		row = { like = "wall", def = { range = 9, radius = 5, count = 4 }, words = "Four traps across your path." },
		foot = { like = "blink", ask = "lure retreat", def = { range = 18, radius = 9, count = 1 }, words = "Drop a trap and spring back." },
	},
}
PLAYS.fence = {
	name = "Fence", like = "wall", dmg = 1.05, timing = "lasts", ask = "place",
	def = { duration = 6, tick = 0.3 },
	forms = {
		posts = { def = { range = 12, width = 13 }, words = "A line between two posts cuts whoever crosses it." },
		triangle = { like = "field", ask = "place aim", def = { range = 40, radius = 13 }, words = "Three posts. It bites what stays, cuts what leaves, then closes." },
	},
}
PLAYS.shatter = {
	name = "Wall you can break", like = "wall", dmg = 1.15, timing = "again", ask = "place",
	def = { duration = 5 },
	forms = {
		front = { def = { range = 8, width = 9, reach = 30 }, words = "Raise a wall. Press again to break it over them." },
		ring = { like = "nova", ask = "near", def = { radius = 9, reach = 20 }, words = "A wall round you. Press again to burst it." },
		march = { like = "wave", ask = "aim", timing = "lasts", def = { range = 6, width = 8, reach = 34 }, words = "A wall walks forward and pushes. Press to break it." },
	},
}
PLAYS.roller = {
	name = "Rolls on", like = "wave", dmg = 1.1, timing = "lasts", ask = "aim",
	def = { tick = 0.15 },
	forms = {
		boulder = { ask = "group", def = { range = 50, width = 5, speed = 36 }, words = "Rolls through them, faster and faster." },
		wheel = { like = "orbit", ask = "place aim", def = { range = 28, width = 6, speed = 44, duration = 2.2 }, words = "Runs out to where you aim, and spins there." },
		tide = { like = "shockwave", ask = "push", def = { range = 34, width = 11, speed = 22 }, words = "A slow wide wave that carries small foes along." },
	},
}
PLAYS.loose = {
	name = "Circle, then loose", like = "orbit", dmg = 1.2, timing = "again", ask = "near",
	def = { duration = 6, tick = 0.4, radius = 7, count = 5 },
	forms = {
		one = { ask = "near aim", def = { range = 40 }, words = "Five circle you. Press again to send them at one." },
		out = { def = { range = 26 }, words = "Five circle you. Press again to fling them out." },
		rain = { ask = "aim", def = { range = 46, splash = 9 }, words = "Five circle you. Press again: they fall where you aim." },
	},
}

-- ══ hands on the foe ══
PLAYS.hook = {
	name = "Hook", like = "dash", dmg = 0.95, timing = "press", ask = "aim",
	def = {},
	forms = {
		to = { ask = "aim close", def = { range = 40 }, words = "Hook a foe and fly to it, feet first." },
		from = { like = "implode", ask = "aim away", def = { range = 38 }, words = "Hook a foe and drag it to you." },
		swing = { like = "leap", ask = "place aim", def = { range = 44, radius = 9 }, words = "Hook the ground and swing over to it." },
	},
}
PLAYS.seize = {
	name = "Grab", like = "strike", dmg = 1.25, timing = "press", ask = "near",
	def = { range = 11 },
	forms = {
		throw = { ask = "near aim", def = { radius = 9 }, words = "Grab the nearest foe and throw it." },
		slam = { ask = "near group", def = { radius = 11 }, words = "Grab it, lift it, put it through the floor." },
		shield = { like = "shockwave", timing = "again", ask = "hold up", def = { duration = 1.8, radius = 10 }, words = "Hold a foe as a shield. Press to throw it." },
	},
}
PLAYS.tether = {
	name = "Tether", like = "bind", dmg = 1.1, timing = "lasts", ask = "distance",
	def = { duration = 4.5, tick = 0.3 },
	forms = {
		leash = { ask = "distance away", def = { range = 34, leash = 13 }, words = "Tie a foe down. Pulling away hurts it." },
		drag = { timing = "again", ask = "press", def = { range = 38 }, words = "Tie a foe to you. Press to haul it in." },
		pair = { ask = "group", def = { range = 36, jump = 22 }, words = "Tie two foes: hurt one and you hurt both." },
	},
}
PLAYS.drain = {
	name = "Drain", like = "chain", dmg = 1.1, timing = "lasts", ask = "stay close",
	def = { duration = 2.4, tick = 0.3, leech = 0.012 },
	forms = {
		leash = { def = { range = 20 }, words = "Drains one foe into you while you stay close." },
		all = { like = "nova", ask = "stay close group", def = { radius = 13 }, words = "Drains everything near you while it stays near." },
	},
}
PLAYS.link = {
	name = "Shared wounds", like = "chain", dmg = 0.95, timing = "lasts", ask = "blows",
	def = { duration = 6 },
	forms = {
		web = { ask = "group", def = { range = 36, jump = 18, chains = 4 }, words = "Ties up to five foes. They share each blow." },
	},
}
PLAYS.swap = {
	name = "Swap places", like = "blink", dmg = 0.85, timing = "press", ask = "aim",
	def = {},
	forms = {
		foe = { def = { range = 38, radius = 8 }, words = "You and the foe change places." },
		double = { timing = "again", ask = "place", def = { range = 6, radius = 9, duration = 6 }, words = "Leave a double. Press again to change places with it." },
	},
}

-- ══ copies and things left behind ══
PLAYS.echo = {
	name = "Delayed copies", like = "slash", dmg = 1.1, timing = "wait", ask = "place",
	def = {},
	forms = {
		shade = { ask = "move", def = { range = 14, arc = 0.1, gap = 0.55, copies = 2 }, words = "You strike, then a shade strikes twice more." },
		mirror = { like = "strike", ask = "near", def = { range = 14, radius = 7 }, words = "You strike one side, your double the other." },
		chorus = { like = "strike", ask = "aim", def = { range = 34, copies = 4, gap = 0.18, radius = 5 }, words = "Four doubles strike it, one after another." },
	},
}
PLAYS.decoy = {
	name = "Decoy", like = "blink", dmg = 0.95, timing = "wait", ask = "retreat",
	def = { duration = 2.2 },
	forms = {
		burst = { def = { range = 18, radius = 10 }, words = "Slip away. Your double draws them, then bursts." },
		dummy = { like = "taunt", timing = "lasts", ask = "place aim", def = { range = 20, radius = 20, duration = 5 }, words = "Stand a double. They go for it, not you." },
	},
}
PLAYS.trail = {
	name = "Leaves a trail", like = "haste", dmg = 1.1, timing = "lasts", ask = "run",
	def = { duration = 3, tick = 0.25, speed = 1.35 },
	forms = {
		fire = { def = { radius = 5, stays = 3 }, words = "Run faster and leave a trail that hurts." },
		seeds = { ask = "run lure", timing = "wait", def = { radius = 6, stays = 1.4 }, words = "Run and drop seeds that go off behind you." },
	},
}
PLAYS.anchor = {
	name = "Snap back", like = "blink", dmg = 1.0, timing = "again", ask = "return",
	def = { duration = 4 },
	forms = {
		line = { like = "dash", def = { range = 20, width = 5 }, words = "Dash out. Press again to snap back through them." },
		burst = { ask = "return place", def = { range = 0, radius = 11 }, words = "Set an anchor. Press again to burst back to it." },
		mend = { like = "renew", ask = "return hurt", def = { range = 14, radius = 7, restore = 0.12 }, words = "Set an anchor. Press again for the Health you had." },
	},
}

-- ══ going places ══
PLAYS.ride = {
	name = "Ride it", like = "dash", dmg = 1.05, timing = "lasts", ask = "steer",
	def = { duration = 1.4, tick = 0.12, width = 5 },
	forms = {
		wave = { like = "wave", ask = "steer push", def = { speed = 34 }, words = "It carries you along. Look where to steer." },
		bull = { ask = "steer stop", timing = "again", def = { speed = 38, radius = 11 }, words = "Charge and steer. Press again to end it." },
	},
}
PLAYS.flow = {
	name = "Goes again", like = "dash", dmg = 1.05, timing = "again", ask = "chain",
	def = { presses = 3, window = 1.4 },
	forms = {
		three = { def = { range = 16, width = 5 }, words = "Dash through a foe to dash again, three times." },
		behind = { like = "blink", ask = "chain aim", def = { range = 26 }, words = "Step behind a foe and cut. Again, up to three." },
	},
}
PLAYS.veil = {
	name = "Slip under", like = "blink", dmg = 0.95, timing = "wait", ask = "move",
	def = { duration = 0.9 },
	forms = {
		smoke = { def = { radius = 9, speed = 1.7 }, words = "Untouchable and fast, then you strike." },
		burrow = { like = "eruption", ask = "aim", def = { radius = 9, range = 32 }, words = "Under the ground, and up where you aim." },
	},
}
PLAYS.skyfall = {
	name = "Up, and down", like = "leap", dmg = 1.2, timing = "wait", ask = "aim",
	def = { duration = 1 },
	forms = {
		dive = { ask = "turn aim", def = { range = 34, radius = 13 }, words = "Go up. Come down where the ring is." },
		volley = { like = "rain", ask = "aim group", def = { range = 26, radius = 13 }, words = "Hang in the air and rain it all down." },
	},
}
PLAYS.gates = {
	name = "Two doors", like = "blink", dmg = 0.7, timing = "lasts", ask = "place aim",
	def = { duration = 7, tick = 0.15 },
	forms = {
		pair = { def = { range = 44, radius = 4 }, words = "Two doors, seven seconds. Friends may walk through." },
	},
}

-- ══ keeping your feet ══
PLAYS.riposte = {
	name = "Counter", like = "ward", dmg = 1.3, timing = "wait", ask = "read",
	def = { duration = 1.1 },
	forms = {
		cut = { like = "strike", def = { radius = 9 }, words = "Turn the next blow and land yours." },
		vanish = { like = "blink", ask = "read near", def = { radius = 7 }, words = "Let a blow miss, then stand behind them." },
		store = { like = "nova", ask = "endure", timing = "again", def = { duration = 2.4, radius = 12 }, words = "Take blows at half, then press to give them back." },
	},
}
PLAYS.shell = {
	name = "Shell", like = "ward", dmg = 0.8, timing = "again", ask = "endure",
	def = { duration = 6, soak = 0.22 },
	forms = {
		burst = { like = "dome", def = { radius = 11 }, words = "A shell. Press again: what it took flies outward." },
		mend = { like = "renew", ask = "spare", def = { radius = 4 }, words = "A shell. Press again: what's left becomes Health." },
	},
}
PLAYS.lives = {
	name = "Blows that miss", like = "ward", dmg = 0.8, timing = "wait", ask = "count",
	def = { duration = 9, count = 3 },
	forms = {
		plates = { def = {}, words = "Three plates. Each takes one whole blow." },
		answer = { like = "orbit", ask = "count near", def = { count = 2, range = 40 }, words = "Two lights. Each sends one blow back." },
	},
}
PLAYS.banner = {
	name = "Banner", like = "aura", dmg = 0, timing = "again", ask = "stay",
	def = { duration = 12, tick = 0.5, radius = 15 },
	forms = {
		might = { def = { might = true, buffs = "dmg" }, words = "Plant it: everyone by it hits harder." },
		shelter = { like = "dome", ask = "stay group", def = { shelter = true, guards = true }, words = "Plant it: everyone by it is hurt less." },
		mercy = { like = "renew", ask = "stay hurt", def = { mercy = true, heals = true, healMul = 0.55, hot = true }, words = "Plant it: everyone by it mends slowly." },
	},
}
PLAYS.lend = {
	name = "Send it", like = "dome", dmg = 0.6, timing = "lasts", ask = "aim friend",
	def = { duration = 6, tick = 0.5, guards = true },
	forms = {
		friend = { def = { range = 44, radius = 8 }, words = "Guards the friend you aim at, or you." },
		spot = { like = "field", ask = "place aim", def = { range = 34, radius = 9 }, words = "Guards whoever stands where you aim." },
	},
}
PLAYS.vow = {
	name = "Pay for it", like = "aura", dmg = 0, timing = "lasts", ask = "risk",
	def = { duration = 9, price = 0.12 },
	forms = {
		blood = { def = { buffs = "dmg" }, words = "Give an eighth of your Health to hit harder." },
		stand = { like = "ward", ask = "risk stay", def = { price = 0, guards = true, guardMul = 1.15 }, words = "Stand firm: slow, but hard to hurt." },
	},
}
PLAYS.pack = {
	name = "Command them", like = "construct", dmg = 1.35, timing = "again", ask = "command",
	def = { duration = 10, tick = 0.4 },
	forms = {
		hunt = { ask = "command aim", def = { range = 34, count = 2 }, words = "Two fight with you. Press again to send both." },
		guard = { like = "legion", ask = "command stay", def = { count = 2, radius = 10 }, words = "Two take blows for you. Press again to charge." },
		blast = { like = "legion", ask = "command group", def = { count = 3, radius = 9 }, words = "Three run at them. Press again to burst them." },
	},
}
PLAYS.hush = {
	name = "Held breath", like = "bind", dmg = 1.15, timing = "wait", ask = "burst",
	def = { duration = 1.5 },
	forms = {
		still = { like = "nova", ask = "burst near", def = { radius = 14 }, words = "Time stops near you. Your blows land again after." },
	},
}
PLAYS.inout = {
	name = "In, then out", like = "implode", dmg = 1.05, timing = "wait", ask = "group",
	def = { delay = 0.7 },
	forms = {
		spot = { ask = "group aim", def = { range = 42, radius = 13 }, words = "Drags them together, then throws them out." },
		self = { like = "nova", ask = "group near", def = { radius = 15 }, words = "Drags them all to you, then throws them out." },
	},
}

-- ══ what it does to a foe ══
-- the marks a move leaves, in the order they're said. on(ab): does it?
MovePlay.FOE = {
	{ id = "held", on = function(ab) return (ab.stun or 0) > 0 end, word = "Stuns." },
	{ id = "lifted", on = function(ab) return ab.launch == true end, word = "Launches them." },
	{ id = "drawn", on = function(ab) return ab.pull ~= nil and ab.pull ~= false end, word = "Pulls them." },
	{ id = "shoved", on = function(ab) return (ab.knock or 0) ~= 0 end, word = "Shoves them." },
	{ id = "slowed", on = function(ab) return ab.slow ~= nil end, word = "Slows them." },
	{ id = "eaten", on = function(ab) return ab.burn ~= nil end, word = "Burns them." },
	{ id = "opened", on = function(ab) return ab.expose ~= nil end, word = "Exposes them." },
	{ id = "blunted", on = function(ab) return ab.weaken ~= nil end, word = "Weakens them." },
	{ id = "called", on = function(ab) return ab.taunt ~= nil or ab.kind == "taunt" end, word = "Taunts them." },
}
local FOE_OF: { [string]: any } = {}
for _, f in MovePlay.FOE do
	FOE_OF[f.id] = f
end
-- what a play or an old shape's defaults already do is part of the behaviour, not a difference
local function truthy(x: any): boolean
	return x ~= nil and x ~= false and x ~= 0
end
function MovePlay.foeOf(ab: any): string
	local out = {}
	for _, f in MovePlay.FOE do
		local ok = f.on({ stun = if truthy(ab.stun) then ab.stun else nil, launch = ab.launch or nil, pull = if truthy(ab.pull) then true else nil, knock = if truthy(ab.knock) then ab.knock else 0, slow = if truthy(ab.slow) then ab.slow else nil, burn = if truthy(ab.burn) then ab.burn else nil, expose = if truthy(ab.expose) then ab.expose else nil, weaken = if truthy(ab.weaken) then ab.weaken else nil, taunt = if truthy(ab.taunt) then ab.taunt else nil, kind = ab.kind })
		if ok then
			table.insert(out, f.id)
		end
	end
	return table.concat(out, "+")
end
function MovePlay.ownOf(ab: any): string
	local out = {}
	if truthy(ab.heal) or ab.heals then
		table.insert(out, "mends")
	end
	if truthy(ab.guard) or ab.guards then
		table.insert(out, "guards")
	end
	if ab.revive then
		table.insert(out, "lifts")
	end
	if truthy(ab.allies) then
		table.insert(out, "party")
	end
	return table.concat(out, "+")
end

-- ══ the old shapes, said the same way ══
-- b: the behaviour. Shapes that ask the same thing and do the same thing are one behaviour, whatever
-- they look like: a lance, a wave and a needle are all "a line"
MovePlay.OLD = {
	projectile = { b = "shot", form = "one", timing = "press", ask = "aim" },
	volley = { b = "shot", form = "fan", timing = "press", ask = "aim" },
	barrage = { b = "shot", form = "fan", timing = "press", ask = "aim" },
	wave = { b = "line", form = "line", timing = "press", ask = "aim" },
	lance = { b = "line", form = "line", timing = "press", ask = "aim" },
	needle = { b = "line", form = "line", timing = "press", ask = "aim" },
	piercer = { b = "line", form = "line", timing = "press", ask = "aim" },
	spikes = { b = "line", form = "line", timing = "press", ask = "aim" },
	slash = { b = "arc", form = "short", timing = "press", ask = "near" },
	cone = { b = "arc", form = "long", timing = "press", ask = "near" },
	strike = { b = "strike", form = "one", timing = "press", ask = "near" },
	nova = { b = "ring", form = "ring", timing = "press", ask = "near" },
	shockwave = { b = "ring", form = "ring", timing = "press", ask = "near" },
	pillar = { b = "drop", form = "spot", timing = "press", ask = "aim" },
	smite = { b = "drop", form = "foe", timing = "press", ask = "aim" },
	eruption = { b = "drop", form = "spot", timing = "press", ask = "aim" },
	meteor = { b = "drop", form = "spot", timing = "wait", ask = "aim" },
	cataclysm = { b = "drop", form = "district", timing = "wait", ask = "aim" },
	implode = { b = "drop", form = "spot", timing = "wait", ask = "aim" },
	curse = { b = "drop", form = "spot", timing = "press", ask = "aim" },
	bind = { b = "drop", form = "foe", timing = "press", ask = "aim" },
	rain = { b = "zone", form = "short", timing = "lasts", ask = "aim" },
	field = { b = "zone", form = "long", timing = "lasts", ask = "aim" },
	storm = { b = "zone", form = "wide", timing = "lasts", ask = "aim" },
	wall = { b = "zone", form = "front", timing = "lasts", ask = "near" },
	orbit = { b = "zone", form = "round", timing = "lasts", ask = "near" },
	chain = { b = "jump", form = "chain", timing = "press", ask = "group" },
	dash = { b = "dash", form = "through", timing = "press", ask = "aim" },
	leap = { b = "dash", form = "land", timing = "press", ask = "aim" },
	blink = { b = "dash", form = "vanish", timing = "press", ask = "aim" },
	dome = { b = "guard", form = "party", timing = "lasts", ask = "near" },
	ward = { b = "guard", form = "self", timing = "lasts", ask = "" },
	aura = { b = "buff", form = "might", timing = "lasts", ask = "" },
	haste = { b = "buff", form = "speed", timing = "lasts", ask = "" },
	motes = { b = "heal", form = "once", timing = "press", ask = "near" },
	renew = { b = "heal", form = "slow", timing = "lasts", ask = "near" },
	cleanse = { b = "heal", form = "clean", timing = "press", ask = "near" },
	taunt = { b = "call", form = "call", timing = "press", ask = "near" },
	construct = { b = "ally", form = "one", timing = "lasts", ask = "" },
	legion = { b = "ally", form = "many", timing = "lasts", ask = "" },
}
-- (what a shape always does isn't a way it differs from another of its own shape, but it is one
-- from another shape of the same behaviour: spikes stun where a wave doesn't)

function MovePlay.sig(ab: any): any
	if ab.play then
		local p = PLAYS[ab.play]
		local f = p.forms[ab.form]
		return { b = ab.play, form = ab.form, timing = f.timing or p.timing, ask = f.ask or p.ask, foe = MovePlay.foeOf(ab), own = MovePlay.ownOf(ab) }
	end
	local o = MovePlay.OLD[ab.shape] or { b = ab.shape, form = "", timing = "press", ask = "" }
	local form = o.form
	if ab.back then
		form ..= " back"
	elseif (ab.shape == "dash" or ab.shape == "leap") and ab.center == "target" then
		form ..= " to a foe"
	elseif ab.shape == "projectile" and truthy(ab.splash) then
		form ..= " bursting"
	end
	return { b = o.b, form = form, timing = o.timing, ask = o.ask, foe = MovePlay.foeOf(ab), own = MovePlay.ownOf(ab) }
end
-- (worked out once for each move)
local sigs: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
function MovePlay.sigOf(ab: any): any
	local s = sigs[ab]
	if not s then
		s = MovePlay.sig(ab)
		sigs[ab] = s
	end
	return s
end
local AXES = { "form", "timing", "ask", "foe", "own" }
function MovePlay.apart(a: any, b: any): number
	local x, y = MovePlay.sigOf(a), MovePlay.sigOf(b)
	if x.b ~= y.b then
		return 9
	end
	local n = 0
	for _, k in AXES do
		if x[k] ~= y[k] then
			n += 1
		end
	end
	return n
end
MovePlay.NEAR = 2
function MovePlay.alike(a: any, b: any): boolean
	return MovePlay.apart(a, b) < MovePlay.NEAR
end
function MovePlay.key(ab: any): string
	local s = MovePlay.sigOf(ab)
	return table.concat({ s.b, s.form, s.timing, s.ask, s.foe, s.own }, "|")
end

-- ══ putting a play on a move ══
-- what a play leaves on a foe when the move had nothing of its own: a light one, by element
MovePlay.TOUCH = {
	held = { stun = 0.5 },
	lifted = { launch = true },
	drawn = { pull = true },
	shoved = { knock = 32 },
	slowed = { slow = 0.6, slowFor = 2 },
	eaten = { burn = 0.18 },
	opened = { expose = true, duration = 5 },
	blunted = { weaken = true, duration = 5 },
	called = { taunt = 3 },
	-- (what it does for you: moves that mended or covered before still do)
	mends = { heals = true, healMul = 0.5, allies = true },
	covers = { guards = true },
}
-- what a move is to a string of blows it comes out of (Hunter/ComboStrings, "skills in a string"):
-- a step, a stance or a guard carries the string on; anything that strikes ends it. One that ends a
-- string of three reaches further (MovePlay.STRUNG; server/HunterLive/Plays): no more damage of its own
MovePlay.CARRY = { swap = true, stance = true, banner = true, vow = true, lives = true, lend = true, facing = true, focus = true, riposte = true, veil = true, decoy = true, anchor = true, gates = true, hook = true, shell = true }
MovePlay.STRUNG = { blows = 3, reach = 1.2, charge = 0.45, stacks = 2 }
local GEOM = { range = true, radius = true, width = true, splash = true, jump = true }
-- row: a move's row before Abilities finishes it. spec: "play form touch" (Hunter/MovePlays).
-- grow: how its reach grows with its tier (Abilities.TIER.size)
-- (`old`: what the move's own shape dealt, before it played some way of its own)
function MovePlay.apply(row: any, spec: string, grow: number, old: number?)
	local parts = string.split(spec, " ")
	local play, form, touch = parts[1], parts[2], parts[3]
	local p = PLAYS[play]
	assert(p, "move " .. tostring(row.id) .. ": no play " .. tostring(play))
	local f = p.forms[form]
	assert(f, "move " .. tostring(row.id) .. ": " .. play .. " has no form " .. tostring(form))
	row.play, row.form = play, form
	row.shape = f.like or p.like
	-- (a weapon's own technique is fitted to its length: a thrust never stops short of the pole's tip)
	local reach = if string.sub(tostring(row.id), 1, 3) == "wt_" and row.shape == "lance" then row.range else nil
	-- (its old shape's own geometry goes: a play has its own)
	for _, k in { "range", "radius", "width", "splash", "jump", "duration", "tick", "delay", "count", "arc", "speed", "chains", "hits", "back", "center", "follow", "army", "construct", "kind", "stun", "launch", "pull", "knock", "slow", "slowFor", "burn", "expose", "weaken", "taunt", "power", "buffs" } do
		row[k] = nil
	end
	for _, set in { p.def or {}, f.def or {} } do
		for k, v in set do
			row[k] = if GEOM[k] then math.floor(v * grow * 10 + 0.5) / 10 else v
		end
	end
	if reach and row.range then
		row.range = math.max(row.range, reach)
	end
	if touch and touch ~= "" then
		assert(MovePlay.TOUCH[touch], "move " .. tostring(row.id) .. ": no touch " .. touch)
		for k, v in MovePlay.TOUCH[touch] do
			if k ~= "duration" or row.duration == nil then
				row[k] = v
			end
		end
		row.touch = touch
	end
	-- (a move that also heals or guards you hits for half of its play's worth; one that did no damage
	-- before, a little over half: support stays support)
	row.hit = p.dmg * (if touch == "mends" or touch == "covers" then 0.5 elseif old == 0 then 0.6 else 1)
	if row.monarch and row.slot == "G" then
		row.hit *= 1.25 -- (a crown's ultimate never lands softer than an ordinary one: tests/monarch_check)
	end
	row.hit *= row.keyHit or 1 -- (a form's own key: Hunter/Forms.KEYS; or one move that would land over what its rank may)
	-- (what is held, pressed again or read off a foe goes at once: a wait before it would spoil it)
	local timing = f.timing or p.timing
	row.string = if row.slot ~= "G" and (row.slot == "E" or MovePlay.CARRY[play]) then "carry" else "end"
	row.instant = timing == "hold" or timing == "again" or p.instant == true or f.instant == true or play == "riposte" or play == "facing" or play == "height" or nil
end

-- the short line of a form, for a slot, a list and the tree: twelve words at most. A form not here has
-- words short enough already. (The whole of it is MovePlay.words, on the move's own page.)
local SHORT: { [string]: string } = {
	["anchor.burst"] = "Set an anchor. Press again: back to it, with a burst.",
	["anchor.line"] = "Dash out. Press again: snapped back through whatever stands between.",
	["anchor.mend"] = "Set an anchor. Press again: back to it, some Health restored.",
	["banner.mercy"] = "Plant it: everyone by it mends. Press again to call it.",
	["banner.might"] = "Plant it: everyone by it hits harder. Press again to call it.",
	["banner.shelter"] = "Plant it: everyone by it is hurt less. Press to call it.",
	["boomerang.straight"] = "Cuts going out, and again coming back to your hand.",
	["boomerang.twin"] = "Two at once. They cross where you aim, there and back.",
	["boomerang.wide"] = "A wide circle out and home, cutting all the way.",
	["bounce.foes"] = "Bounces from foe to foe, harder each time.",
	["bounce.ground"] = "Four hops along the ground. The far ones hit hardest.",
	["bounce.home"] = "It comes back. Press as it reaches you to send it again.",
	["brand.doom"] = "For three seconds your damage is counted. Then part lands again.",
	["brand.spreads"] = "Mark a foe. If it falls, the mark jumps on.",
	["brand.stacks"] = "Mark a foe; your blows feed it. Press again to cash in.",
	["called.lines"] = "Three lines, one a press, wherever you face by then.",
	["charge.cut"] = "Hold, then let go: a longer cut each stage.",
	["charge.quake"] = "Hold, then let go: the ground breaks wider each stage.",
	["charge.shot"] = "Hold to draw. Full, it goes through everything in line.",
	["decoy.burst"] = "Slip away and leave a double. It bursts among them.",
	["decoy.dummy"] = "Stand a double where you aim. They turn on it instead.",
	["drain.all"] = "Draws a little from everything that stays near you.",
	["drain.leash"] = "Draws one foe's strength into you while you stay close.",
	["echo.chorus"] = "Four doubles strike the foe, one after another.",
	["echo.mirror"] = "You strike; your double strikes from the other side.",
	["echo.shade"] = "You strike. A shade strikes the same blow twice more.",
	["facing.blade"] = "Forward a lunge, back a leap, sideways a spin, still a chop.",
	["facing.shot"] = "Forward a piercing shot, back a blast, sideways three quick ones.",
	["fence.posts"] = "Two posts and a line between. Whatever crosses is cut.",
	["fence.triangle"] = "Three posts. It bites what stays, cuts what leaves, then closes.",
	["flow.behind"] = "Step behind a foe and cut. Again for the next, three times.",
	["flow.three"] = "Dash through a foe and dash again, three times. Don't miss.",
	["focus.blade"] = "Grows with your Focus: a thrust, a cross-cut, a whirl.",
	["focus.bolt"] = "Grows with your Focus: one shot, three, or a rain.",
	["gates.pair"] = "Two doors: here, and where you aim. Your side walks through.",
	["height.slam"] = "Grounded, it throws them up. In the air, it slams down.",
	["height.volley"] = "Grounded, a spring up. In the air, shots rain down.",
	["hook.from"] = "Hook a foe and drag it to you. Big ones drag you.",
	["hook.swing"] = "Swing to where you aim and land on what's there.",
	["hush.still"] = "Everything near stops for a breath. Your hits then land again.",
	["inout.spot"] = "Drags them all to one point, then throws them out.",
	["lend.friend"] = "Your guard goes to the friend you aim at, through foes.",
	["lend.spot"] = "Throw your guard down where you aim. Stand on it: covered.",
	["link.web"] = "Ties up to five foes. Each feels blows on the rest.",
	["lives.answer"] = "Two lights. Each takes a blow for you and strikes back.",
	["lives.plates"] = "Three plates. Each takes one whole blow for you.",
	["lob.cluster"] = "Breaks up in the air: six small landings round the spot.",
	["lob.high"] = "Throw it high. It lands where you aimed: lead them.",
	["loose.one"] = "Five circle you. Press again to send them at one foe.",
	["loose.out"] = "Five circle you. Press again to fling them out all ways.",
	["loose.rain"] = "Five circle you. Press again: they fall where you aim.",
	["pack.blast"] = "Three run at your foes. Press again and they burst.",
	["pack.guard"] = "Two guard you. Press again and they charge.",
	["pack.hunt"] = "Two fight beside you. Press again to send both at one.",
	["plant.deep"] = "Sink one into a foe. Press again to burst it.",
	["plant.fan"] = "Three land in your foes. Press again to burst them.",
	["plant.ground"] = "Seed the ground. Lead them over it, then press again.",
	["pulse.columns"] = "Three beats run out ahead. Press on each for full force.",
	["pulse.rings"] = "Three rings roll out. Press on each beat for full force.",
	["ride.bull"] = "Run, and only steer. Press again to end with a crash.",
	["ride.wave"] = "It carries you. Steer with your eyes; small foes are swept up.",
	["riposte.cut"] = "Set yourself. The next blow is turned, and yours lands.",
	["riposte.store"] = "Take blows at half and keep them. Press again: give back.",
	["riposte.vanish"] = "Wait. The blow hits air, and you are behind them.",
	["roller.boulder"] = "Rolls on through them, faster and faster. The last takes most.",
	["seize.shield"] = "Hold a foe up as a shield. Press again to shove it.",
	["seize.slam"] = "Grab a foe, lift it, and put it through the floor.",
	["seize.throw"] = "Grab the nearest foe and throw it where you aim.",
	["shatter.front"] = "Raise a wall. Press again to break it over them.",
	["shatter.march"] = "A wall walks forward, shoving them. Press again to break it.",
	["shell.burst"] = "Soaks up blows. Press again: thrown back, harder for each.",
	["shell.mend"] = "Soaks up blows. Press again: what's left becomes Health.",
	["skyfall.dive"] = "Up out of reach, then down where you look.",
	["skyfall.volley"] = "Up out of reach, while everything falls on them.",
	["split.behind"] = "Hits one foe, then splits into three behind it.",
	["split.fork"] = "One becomes two, then four. Best from far off.",
	["stance.blast"] = "Bursts now, then on every third blow for seven seconds.",
	["stance.echo"] = "Strikes now. For seven seconds each basic blow lands twice.",
	["stance.leech"] = "Strikes now. For seven seconds your blows heal you.",
	["stance.wave"] = "Throws a cutting wave now, and with each blow for seven seconds.",
	["string.steps"] = "Press three times: a step and a cut with each.",
	["swap.double"] = "Leave a double. Press again to change places with it.",
	["sweep.beam"] = "A lit line for a second. Turn, and it turns too.",
	["sweep.breath"] = "Pours out ahead for a second. Turn to spread it.",
	["sweep.wheel"] = "Swings once round you, like the hand of a clock.",
	["tether.leash"] = "Tie a foe to the ground. It can't get out.",
	["tether.pair"] = "Tie two foes together. Both feel every blow, then they meet.",
	["trail.fire"] = "Run faster and leave a burning trail. Draw rings round them.",
	["trail.seeds"] = "Drop seeds as you run. Each goes off behind you.",
	["trap.foot"] = "Leave it at your feet and spring back.",
	["trap.snare"] = "Set one where you aim. The first foe in is held.",
	["turret.bolt"] = "Set it down. It shoots the nearest foe for seven seconds.",
	["turret.lantern"] = "Set it down: it strikes foes and mends whoever's near.",
	["turret.spray"] = "Set it among them. It beats out in all directions.",
	["veil.burrow"] = "Go under. Come up where you aimed, floor and all.",
	["veil.smoke"] = "Nothing can touch you for a breath. Strike as you leave.",
	["vow.blood"] = "Give an eighth of your Health to hit much harder.",
	["vow.stand"] = "Plant your feet: hard to hurt, but slow. Running ends it.",
}
MovePlay.SHORT = SHORT
-- a move that brings a beast says which (client/CalledBodies draws it): its play's own words are about you
local BEAST: { [string]: string } = {
	grove_guardian = "A guardian tree strikes the nearest foe for seven seconds.",
	sun_shower = "Draw a line with your aim. Warm light falls all along it.",
	life_wave = "A wave of life sweeps them off. Press: it breaks.",
	sc_exorcist_exorcism = "Point: a foe kneels. Up to six. Then a sceptre of light falls.",
	mo_mountain_stone_host = "Five of stone drive foes into one heap. Press to run with them.",
	sc_phantom_walker_shade = "Your shade strikes with your skills. Press: it leaps where you aim.",
	wt_throwingaxes_storm_volley = "Axes whirl over you and fall on all near. They walk with you.",
	mon_querehsha_living_hive = "A wasp queen among them beats out in all directions.",
	mon_rakan_mana_wolf = "Two wolves run in from both sides. Press as they meet.",
	sc_beastcaller_call_bear = "A bear rears up behind a foe and brings it down.",
	sc_beastcaller_hawk_flight = "A hawk dives at the nearest foe for seven seconds.",
	sc_beastcaller_pack_circle = "Two small beasts run in from both sides. Press as they meet.",
	sc_beastcaller_war_pack = "Two wolves stand where you aim. Foes go for them instead.",
	sc_beastcaller_whistle_hawk = "A hawk among them beats out in all directions.",
	sc_wildheart_great_herd = "Two beasts run in from both sides. Press as they meet.",
}
MovePlay.BEAST = BEAST
function MovePlay.short(ab: any): string
	return BEAST[ab.id] or SHORT[ab.play .. "." .. ab.form] or PLAYS[ab.play].forms[ab.form].words
end
function MovePlay.words(ab: any): string
	local p = PLAYS[ab.play]
	local out = BEAST[ab.id] or p.forms[ab.form].words
	for _, id in string.split(MovePlay.foeOf(ab), "+") do
		local f = FOE_OF[id]
		-- (said once: a snare's words already say it holds)
		if f and not (p.forms[ab.form].def or {}).stun then
			out ..= " " .. (if id == "eaten" and ab.element == "venom" then "Poisons." elseif id == "eaten" and ab.element ~= "fire" then "Bleeds them." else f.word)
		end
	end
	return out
end

return MovePlay
