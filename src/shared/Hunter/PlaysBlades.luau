--[[
	PLAYS OF BLADE AND BODY (BitLeveling, ORIGINAL): a pack of Hunter/PlaysMore. What each does is in
	server/HunterLive/PlaysBlades, how it looks in client/PlayFxBlades.
]]
local PLAYS: { [string]: any } = {}

-- a line from where you stood to where you stand: you choose both ends, and when
PLAYS.thread = {
	name = "Wire", like = "wall", dmg = 1.15, timing = "again", ask = "move",
	def = { duration = 4 },
	forms = {
		wire = { def = { range = 46, width = 3.5 }, words = "Fix a wire here. Run, then press: it cuts all between." },
	},
}

-- ══ the weapon, the size of a house ══
PLAYS.grown = {
	name = "Grown huge", like = "slash", dmg = 1.25, timing = "again", ask = "blows",
	def = {},
	forms = {
		-- (its key again: all the size that is left goes into one blow from over your head)
		blade = { def = { range = 15, duration = 6 }, words = "Your weapon grows huge. It strikes now, and with your next three blows." },
		shield = { like = "dome", timing = "again", ask = "read", def = { range = 17, width = 13, duration = 3 }, words = "Your shield grows as tall as a house. Press: it falls on them." },
	},
}

-- ══ foes sent somewhere ══
PLAYS.bowl = {
	name = "Knocked flying", like = "strike", dmg = 1.2, timing = "press", ask = "line", instant = true,
	def = {},
	forms = {
		one = { def = { range = 12, jump = 26 }, words = "Knock one flying. It bowls over all it meets. Walls stun it." },
		row = { ask = "group", def = { range = 12, jump = 10 }, words = "Knock one over. It falls on the next, and so on." },
	},
}
PLAYS.juggle = {
	name = "Kept in the air", like = "slash", dmg = 1.25, timing = "again", ask = "beat",
	def = { splash = 9 },
	forms = {
		blade = { def = { range = 12 }, words = "Cut one up. Press as it falls: higher. The third drives it down." },
		kick = { like = "strike", ask = "beat move", def = { range = 11 }, words = "Kick one up and on. Press as it falls: kick it further." },
		rise = { like = "leap", ask = "beat height", def = { range = 12 }, words = "Go up with it. Press as you fall: higher, then slam down." },
	},
}
PLAYS.carry = {
	name = "Carried off", like = "dash", dmg = 1.2, timing = "again", ask = "move",
	def = {},
	forms = {
		ram = { def = { duration = 2.4, speed = 36, width = 5 }, words = "Run them down and carry them along. A wall, or press: crash." },
		gather = { ask = "move group", def = { duration = 3, speed = 34, width = 6 }, words = "All you run past are dragged behind you. Press: whip them ahead." },
		drop = { like = "leap", ask = "aim", def = { range = 30, radius = 10, duration = 1.3 }, words = "Grab one and leap. Press at the top: come down hardest." },
	},
}

-- ══ where you stand to strike ══
PLAYS.opening = {
	name = "An opening", like = "strike", dmg = 1.25, timing = "lasts", ask = "side", instant = true,
	def = { duration = 7 },
	forms = {
		sides = { def = { range = 14, uses = 3 }, words = "Its side opens. Strike it from there: another side opens." },
		back = { ask = "behind", def = { range = 16, uses = 1 }, words = "It loses sight of you. Your first blow from behind cuts deep." },
	},
}
PLAYS.stowaway = {
	name = "In its shadow", like = "blink", dmg = 1.1, timing = "again", ask = "ride",
	def = { duration = 3 },
	forms = {
		shadow = { def = { range = 28, radius = 8 }, words = "Slip into its shadow and ride along. Press: step out cutting." },
		smoke = { ask = "ride group", def = { range = 28, radius = 11 }, words = "Ride along in it as smoke, choking all near. Press: out." },
	},
}


-- ══ slabs, posts, called blades, rings ══
PLAYS.seesaw = {
	name = "See-saw", like = "shockwave", dmg = 1.15, timing = "press", ask = "group", instant = true,
	def = {},
	forms = {
		slab = { def = { range = 14, width = 9 }, words = "Stamp on a slab: all on it fly over you, into one heap." },
		self = { like = "leap", timing = "again", ask = "place time", def = { radius = 9, duration = 0.95, speed = 42, width = 6 }, words = "A slab throws you over them. Press: you drop right there." },
	},
}
PLAYS.maypole = {
	name = "Whirled round", like = "orbit", dmg = 1.15, timing = "again", ask = "aim beat",
	def = {},
	forms = {
		you = { def = { radius = 11, duration = 2.6 }, words = "They whirl round you on chains. Press: they fly where you aim." },
		post = { like = "field", timing = "lasts", ask = "place blows", def = { range = 18, radius = 12, duration = 5 }, words = "A post whirls them round. Strike beside it: it turns faster." },
	},
}
PLAYS.callback = {
	name = "Called back", like = "volley", dmg = 1.2, timing = "again", ask = "move line",
	def = { duration = 5 },
	forms = {
		fan = { def = { range = 24 }, words = "Three blades stay standing. Press: they fly home through all between." },
		one = { like = "lance", ask = "move aim", def = { range = 32 }, words = "Your blade stays standing. Press: it drags them all home." },
		ring = { like = "nova", ask = "move place", def = { range = 14 }, words = "A ring of blades. Step out, press: all fly to you." },
	},
}
PLAYS.ringed = {
	name = "Shut in", like = "taunt", dmg = 1.15, timing = "lasts", ask = "target blows",
	def = {},
	forms = {
		duel = { def = { range = 20, radius = 11, duration = 6 }, words = "A ring shuts: you and one foe. Both of you hit harder." },
		crowd = { timing = "again", ask = "group blows", def = { radius = 14, duration = 5 }, words = "All near are shut in with you. Press: the ring closes on them." },
	},
}
PLAYS.kickable = {
	name = "Struck by your own blows", like = "wall", dmg = 1.15, timing = "lasts", ask = "blows aim",
	def = { duration = 8 },
	forms = {
		slab = { def = { range = 30, radius = 5 }, words = "A slab stands up. Strike it: it flies the way you strike." },
		bell = { like = "nova", ask = "blows place", def = { radius = 14, uses = 4 }, words = "A great bell. Each blow you strike on it hurts all near." },
		crystal = { like = "wall", ask = "blows target", def = { radius = 18, uses = 3 }, words = "A crystal grows. Strike it: splinters fly into the nearest." },
	},
}
PLAYS.catch = {
	name = "Thrown and caught", like = "strike", dmg = 1.15, timing = "press", ask = "place move", instant = true,
	def = {},
	forms = {
		axe = { def = { range = 26, splash = 6 }, words = "It springs off high. Stand where it lands: throw it again." },
		spear = { like = "lance", timing = "lasts", ask = "line move", def = { range = 30, radius = 9, duration = 5 }, words = "It sticks behind them. Pull it out: the floor bursts up." },
	},
}

-- ══ what your own feet, blows and dodges feed ══
PLAYS.slide = {
	name = "Low slide", like = "dash", dmg = 1.1, timing = "again", ask = "place group", instant = true,
	def = { width = 4.2, duration = 0.9, speed = 40 },
	forms = {
		trip = { def = { radius = 9 }, words = "Slide under every blow; small ones trip. Press: sweep all legs." },
		rise = { def = { radius = 9 }, ask = "place aim", words = "Slide under every blow. Press: come up with a rising cut." },
	},
}
PLAYS.sheathe = {
	name = "Unseen cuts", like = "dash", dmg = 1.15, timing = "wait", ask = "still",
	def = {},
	forms = {
		path = { instant = true, def = { range = 26, width = 4.4 }, words = "Cut through them, then stand still: the cuts open deep." },
		around = { like = "field", timing = "again", ask = "place group", def = { radius = 12, duration = 4 }, words = "The air stays cut. Press: it opens on all who walked in." },
		one = { like = "strike", timing = "again", ask = "target blows", def = { range = 14, duration = 6 }, words = "Each blow hangs a cut on it. Press: all open at once." },
	},
}
PLAYS.spring = {
	name = "Wound spring", like = "aura", dmg = 1.15, timing = "again", ask = "blows line",
	def = { duration = 6 },
	forms = {
		blows = { def = { range = 24, width = 4 }, words = "Your blows wind a steel fist. Press: let it fly." },
		hurt = { like = "ward", ask = "hurt group", def = { range = 15 }, words = "Blows you take wind a coil. Press: it flies open." },
	},
}
PLAYS.dodger = {
	name = "From where you dodged", like = "haste", dmg = 1.15, timing = "lasts", ask = "dodge place",
	def = { duration = 7 },
	forms = {
		cut = { def = { radius = 10 }, words = "Where you dodge from, your weapon cuts all round." },
		double = { ask = "dodge group", def = { radius = 11 }, words = "Where you dodge from, you still stand. They go for it." },
		spark = { ask = "dodge line", def = { radius = 11 }, words = "Where you dodge from, a crystal waits for a foot." },
	},
}
PLAYS.dance = {
	name = "To the beat", like = "orbit", dmg = 1.15, timing = "lasts", ask = "beat blows",
	def = { duration = 5 },
	forms = {
		blows = { def = { radius = 12 }, words = "A ring closes on your feet. Strike right on it: blades bloom." },
		steps = { ask = "beat dodge", def = { radius = 13 }, words = "A ring closes on your feet. Dodge right on it: blades bloom." },
	},
}
PLAYS.finish = {
	name = "The weakest first", like = "smite", dmg = 1.15, timing = "press", ask = "hurt target",
	def = {},
	forms = {
		fall = { def = { range = 28 }, words = "Falls on the weakest near. It dies: go again at once." },
		reap = { like = "nova", ask = "hurt group", def = { radius = 13 }, words = "One round with a scythe: whoever is nearly down, falls." },
	},
}

-- ══ where you walk, when you press ══
PLAYS.vault = {
	name = "Over its head", like = "leap", dmg = 1.15, timing = "again", ask = "target beat", instant = true,
	def = {},
	forms = {
		over = { def = { range = 20 }, words = "A foot on its head and you're behind it. Press at once." },
		off = { ask = "target place", def = { range = 24, radius = 8 }, words = "Kick off its head into the air. Press: down where you aim." },
		across = { ask = "aim group beat", def = { range = 22, radius = 8 }, words = "From head to head: press for each, then down on all." },
	},
}
PLAYS.windup = {
	name = "Wound by walking", like = "slash", dmg = 1.15, timing = "again", ask = "move aim",
	def = { duration = 6 },
	forms = {
		run = { instant = true, def = { range = 17 }, words = "Every step winds your blade tighter. Press: one great swing." },
		turn = { like = "field", ask = "move group", def = { range = 20, radius = 11 }, words = "Walk round them with a chain. Press: it draws tight." },
	},
}
PLAYS.heat = {
	name = "Hotter each time", like = "strike", dmg = 1.15, timing = "again", ask = "quick stop", instant = true,
	def = {},
	forms = {
		jabs = { def = { range = 13, radius = 7 }, words = "Press and press, each hotter; the tenth bursts. Stop early: ready sooner." },
		stomps = { like = "nova", ask = "quick group", def = { range = 10, radius = 11 }, words = "Stamp and stamp, each wider; the tenth bursts. Stop early: ready sooner." },
	},
}
PLAYS.stride = {
	name = "Every step", like = "haste", dmg = 1.15, timing = "lasts", ask = "move near",
	def = { duration = 5 },
	forms = {
		stomp = { def = { radius = 6.5 }, words = "For a while each step you take comes down like a hammer." },
		frost = { timing = "again", ask = "move group", def = { radius = 5.5 }, words = "Each step leaves ice. Press: all of it breaks." },
		bloom = { ask = "move friends", def = { radius = 6 }, words = "Each step leaves a flower: friends mend there, foes are cut." },
	},
}
PLAYS.standoff = {
	name = "Who moves first", like = "strike", dmg = 1.15, timing = "wait", ask = "beat target",
	def = {},
	forms = {
		draw = { def = { range = 24 }, words = "You both stand still. A flash comes: press right on it." },
		many = { like = "taunt", ask = "beat group", def = { radius = 16 }, words = "All near stand still. A flash on each: press right on it." },
	},
}
PLAYS.pins = {
	name = "Nailed down", like = "eruption", dmg = 1.15, timing = "lasts", ask = "aim blows",
	def = {},
	forms = {
		pins = { def = { range = 30, radius = 7, duration = 6 }, words = "Nails through their shadows: they can't leave. Knock each out." },
	},
}

-- ══ more hands than two ══
PLAYS.arsenal = {
	name = "Four weapons", like = "strike", dmg = 1.15, timing = "again", ask = "place order", instant = true,
	def = {},
	forms = {
		four = { def = { range = 20, radius = 11 }, words = "A press each: sword ahead, axe all round, spear far, hammer." },
		last = { ask = "pick beat", instant = false, def = { range = 20, radius = 11, duration = 5 }, words = "Four weapons turn over you. Press: the top one strikes twice." },
	},
}
PLAYS.pincer = {
	name = "From both sides", like = "dash", dmg = 1.05, timing = "again", ask = "aim beat", instant = true,
	def = {},
	forms = {
		pincer = { def = { range = 30, radius = 8 }, words = "Two of you run in from both sides. Press as they meet." },
	},
}
PLAYS.boost = {
	name = "A leg up", like = "leap", dmg = 1.05, timing = "again", ask = "aim friends", instant = true,
	def = {},
	forms = {
		up = { def = { range = 34, radius = 8 }, words = "Throw your double high; it lands where you aim. Press: follow." },
	},
}
PLAYS.relay = {
	name = "There and back", like = "chain", dmg = 1.05, timing = "again", ask = "place beat", instant = true,
	def = {},
	forms = {
		pass = { def = { range = 26, radius = 7 }, words = "A spark flies between you and a friend. Catch it: it grows." },
	},
}
PLAYS.copycat = {
	name = "What they did to you", like = "ward", dmg = 1.1, timing = "again", ask = "hurt aim",
	def = {},
	forms = {
		blow = { def = { radius = 9, duration = 7 }, words = "The next blow on you is halved and learned. Press: it's yours." },
	},
}
PLAYS.giant = {
	name = "What stands behind them", like = "construct", dmg = 1.15, timing = "again", ask = "blows aim",
	def = {},
	forms = {
		fist = { def = { range = 26, radius = 11, duration = 7 }, words = "A giant rises and strikes what you strike. Press: it falls on them." },
		leap = { like = "eruption", ask = "aim aim aim", instant = true, def = { range = 34, radius = 8 }, words = "Something great leaps out of the ground. A press each, three times." },
	},
}
PLAYS.thread.forms.loop = {
	ask = "place group", instant = true, def = { range = 30, duration = 5 }, words = "Two pegs and you: threads between. Press: all inside is cut.",
}

return {
	plays = PLAYS,
	short = {
		["thread.wire"] = "Fix a wire here, run, press: it cuts everything between.",
		["grown.blade"] = "Your next three blows land with a weapon six times the size.",
		["grown.shield"] = "A shield as tall as a house. Press: it falls on them.",
		["bowl.one"] = "Knock one flying: it bowls over all it meets.",
		["bowl.row"] = "Knock one over: it falls on the next, and so on.",
		["juggle.blade"] = "Cut one up. Press as it falls: higher, then down.",
		["juggle.kick"] = "Kick one up. Press as it falls: kick it further.",
		["juggle.rise"] = "Go up with it. Press as you fall: higher, then slam.",
		["carry.ram"] = "Run them down and carry them along. Press, or a wall: crash.",
		["carry.gather"] = "Drag all you run past behind you. Press: whip them ahead.",
		["carry.drop"] = "Grab one and leap. Press at the top: come down hardest.",
		["opening.sides"] = "Its side opens. Strike it from there: another opens.",
		["opening.back"] = "It loses sight of you. Your first blow from behind cuts deep.",
		["stowaway.shadow"] = "Ride along in its shadow. Press: step out cutting.",
		["stowaway.smoke"] = "Ride along in it as smoke, choking all near. Press: out.",
		["seesaw.slab"] = "Stamp: all on the slab fly over you into one heap.",
		["seesaw.self"] = "A slab throws you over them. Press: drop right there.",
		["maypole.you"] = "They whirl round you on chains. Press: they fly where you aim.",
		["maypole.post"] = "A post whirls them round. Strike beside it: faster.",
		["callback.fan"] = "Three blades stay standing. Press: they fly home through all.",
		["callback.one"] = "Your blade stays standing. Press: it drags them home.",
		["callback.ring"] = "A ring of blades. Step out, press: all fly to you.",
		["ringed.duel"] = "A ring shuts: you and one foe. Both hit harder.",
		["ringed.crowd"] = "All near are shut in with you. Press: the ring closes.",
		["kickable.slab"] = "A slab stands up. Strike it: it flies the way you strike.",
		["kickable.bell"] = "A great bell. Each blow on it hurts all near.",
		["kickable.crystal"] = "A crystal grows. Strike it: splinters find the nearest.",
		["catch.axe"] = "It springs off high. Stand where it lands: throw again.",
		["slide.trip"] = "Slide under every blow; small ones trip. Press: sweep.",
		["slide.rise"] = "Slide under every blow. Press: come up cutting.",
		["sheathe.path"] = "Cut through them, stand still: the cuts open deep.",
		["sheathe.around"] = "The air stays cut. Press: it opens on all inside.",
		["sheathe.one"] = "Each blow hangs a cut on it. Press: all open.",
		["spring.blows"] = "Your blows wind a steel fist. Press: let it fly.",
		["spring.hurt"] = "Blows you take wind a coil. Press: it flies open.",
		["dodger.cut"] = "Where you dodge from, your weapon cuts all round.",
		["dodger.double"] = "Where you dodge from, you still stand; they go for it.",
		["dodger.spark"] = "Where you dodge from, a crystal waits for a foot.",
		["dance.blows"] = "A ring closes on your feet. Strike right on it.",
		["dance.steps"] = "A ring closes on your feet. Dodge right on it.",
		["finish.fall"] = "Falls on the weakest near. It dies: go again.",
		["finish.reap"] = "One round with a scythe: the nearly down fall.",
		["vault.over"] = "Over its head, right behind it. Press at once.",
		["vault.off"] = "Kick off its head into the air. Press: down where you aim.",
		["vault.across"] = "From head to head: press for each.",
		["windup.run"] = "Every step winds your blade. Press: one great swing.",
		["windup.turn"] = "Walk round them with a chain. Press: it draws tight.",
		["heat.jabs"] = "Press and press, each hotter; the tenth bursts.",
		["heat.stomps"] = "Stamp and stamp, each wider; the tenth bursts.",
		["stride.stomp"] = "Each step you take comes down like a hammer.",
		["stride.frost"] = "Each step leaves ice. Press: all of it breaks.",
		["stride.bloom"] = "Each step leaves a flower: friends mend, foes are cut.",
		["standoff.draw"] = "You both stand still. A flash: press right on it.",
		["standoff.many"] = "All stand still. A flash on each: press right on it.",
		["pins.pins"] = "Nails through their shadows. Knock each out: it hurts more.",
		["arsenal.four"] = "A press each: sword ahead, axe round, spear far, hammer.",
		["arsenal.last"] = "Four weapons turn over you. Press: the top one, twice.",
		["pincer.pincer"] = "Two of you run in from both sides. Press as they meet.",
		["boost.up"] = "Throw your double high where you aim. Press: follow.",
		["relay.pass"] = "A spark flies there and back. Catch it: it grows.",
		["copycat.blow"] = "The next blow on you is learned. Press: it's yours.",
		["giant.fist"] = "A giant strikes what you strike. Press: it falls on them.",
		["giant.leap"] = "Something great leaps from the ground. Three times.",
		["thread.loop"] = "Two pegs and you. Press: all inside is cut.",
		["catch.spear"] = "It sticks behind them. Pull it out: the floor bursts up.",
	} :: { [string]: string },
	carry = { opening = true, stowaway = true, catch = true, spring = true, dodger = true, dance = true, stride = true, copycat = true, giant = true } :: { [string]: boolean },
	moves = {
		-- the first hour: every plain move of tier 1 and 2
		cleave = "grown blade",
		pommel_jab = "bowl one",
		rising_cut = "juggle blade",
		shoulder_charge = "carry ram",
		quick_nick = "opening sides",
		shadow_step = "stowaway shadow",
		shield_bash = "grown shield",
		slam = "seesaw slab",
		whirlwind = "maypole you",
		poison_fan = "callback fan eaten",
		provoke = "ringed crowd called",
		-- the three classes, further on
		keel_rise = "slide rise",
		iron_resolve = "spring hurt",
		war_cry = "dance blows",
		bladestorm = "sheathe around",
		world_cleaver = "windup run",
		crescent_waltz = "dance steps",
		afterimage = "dodger double",
		venom_mist = "stowaway smoke eaten",
		rampart_slam = "kickable slab called",
		iron_muster = "carry gather called",
		crushing_weight = "stride stomp",
		hero_landing = "seesaw self",
		-- the crafts of blade and shield, whoever learns them
		shield_throw = "catch axe",
		challenging_roar = "ringed duel called",
		fortress_wall = "grown shield covers",
		spear_thrust = "catch spear",
		spear_volley = "callback fan",
		impaling_drive = "carry ram opened",
		timberfall = "bowl row",
		row_breaker = "kickable bell shoved",
		palm_strike = "heat jabs",
		fist_pressure = "spring blows",
		ambush = "opening back",
		smokescreen = "stowaway smoke",
		shadow_pin = "pins pins",
		leaping_cleave = "carry drop",
		blade_wave = "sheathe path",
		sky_splitting_slash = "windup run",
		-- subclasses
		sc_iron_breaker_plate_crusher = "opening sides opened",
		sc_bulwark_last_bastion = "ringed crowd",
		sc_bulwark_city_wall = "grown shield called",
		sc_bulwark_bastion_strike = "vault off",
		sc_bulwark_lightfall = "stride bloom mends",
		sc_sentinel_mountain_falls = "seesaw slab",
		sc_sentinel_warden_fist = "juggle kick",
		sc_sentinel_mountain_stance = "spring hurt called",
		mo_mountain_mountain_road = "kickable slab shoved",
		sc_tidewall_high_water = "maypole post slowed",
		sc_tidewall_half_dome = "spring hurt covers",
		sc_phantom_the_long_hush = "sheathe around",
		sc_phantom_hushed_field = "standoff many",
		sc_rimeblade_ice_glide = "slide trip slowed",
		sc_rimeblade_frozen_hour = "kickable crystal slowed",
		sc_rimeblade_pale_winter = "pins pins slowed",
		mo_winter_glass_street = "stride frost slowed",
		sc_venom_dancer_dancing_cut = "sheathe path eaten",
		sc_venom_dancer_venom_rain = "pins pins eaten",
		sc_venom_dancer_garden_of_thorns = "stride frost eaten",
		sc_venom_dancer_saints_kiss = "finish fall eaten",
		mo_venoms_green_needle = "catch spear eaten",
		sc_wildheart_great_roar = "standoff many",
		mo_edges_falling_crescents = "callback ring",
		mo_edges_sea_of_blades = "sheathe around",
		-- weapons
		wa_spear_vault = "seesaw self",
		wx_trident_tide_thrust = "catch spear",
		wa_trident_tide = "slide rise shoved",
		wx_daggers_blade_tempest = "callback ring",
		wx_kusarigama_sickle_storm = "maypole you",
		wt_chainblade_binding_lash = "carry gather",
		wt_greatsword_wide_arc = "grown blade",
		wa_greataxe_mountain = "grown blade",
		wx_greataxe_skull_splitter = "vault off",
		wx_towershield_fortress_step = "kickable slab covers",
		wt_towershield_moving_fortress = "grown shield covers",
		wa_shield_guardup = "spring hurt covers",
		wa_warpick_plate = "opening sides",
		wx_sword_guard_break = "opening sides opened",
		wx_gauntlets_iron_rain = "heat jabs",
		wa_claws_frenzy = "heat jabs",
		wt_glaive_falling_point = "vault across",
		wa_glaive_spin = "windup run",
		wt_scythe_falling_point = "finish reap",
		wa_scythe_moon = "callback ring",
		wx_katar_spiral_drive = "carry ram",
		wt_karambit_wide_arc = "dance steps",
		wt_twinswords_wide_arc = "dance blows",
		wt_spellblade_wide_arc = "sheathe one",
		wx_tonfa_turning_blades = "dodger cut",
		-- what the trials taught
		tq_lycans_second_wind = "spring hurt",
		tq_basilisks_stare = "standoff draw",
		tq_porters_brace = "spring hurt covers",
		tq_last_one_out = "finish fall",
		tq_second_wind = "stride bloom mends",
		tq_breath_count = "dance blows covers",
		-- crowns
		mon_tarnak_body_of_iron = "kickable bell shoved",
		mon_tarnak_king_of_humanoids = "ringed crowd called",
		mon_tarnak_last_wall = "grown shield covers",
		mon_tarnak_war_march = "stride stomp",
		mon_tarnak_warlords_bellow = "dance blows shoved",
		mon_tarnak_unbreakable_body = "spring hurt covers",
		mon_sillad_glacier_lance = "callback one slowed",
		mon_sillad_endless_blizzard = "maypole post slowed",
		mon_sillad_long_stillness = "standoff many slowed",
		mon_sillad_rime_touch = "pins pins slowed",
		mon_sillad_ice_sentinel = "kickable crystal slowed",
		mon_querehsha_swarm_without_end = "stowaway smoke eaten",
		mon_querehsha_queens_plague = "sheathe around eaten",
		mon_querehsha_withering_mist = "stride frost eaten",
		mon_querehsha_drone_guard = "dodger spark eaten",
		mon_rakan_rending_claw = "heat jabs",
		mon_rakan_howl = "standoff many",
		mon_rakan_scent_of_fear = "finish fall opened",
		mon_legia_mountain_rising = "juggle rise",
		mon_legia_the_beginning = "stride bloom mends",
		mon_legia_genesis_pulse = "dance blows mends",
		mon_legia_primordial_ground = "stride bloom covers",
	} :: { [string]: string },
}
