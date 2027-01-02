--[[
	WHAT ONLY ONE MONARCH CAN DO, the rest of them (Hunter/Reign has the first two, and says what each
	field is). Plain data, no Roblox globals. ORIGINAL game content.
]]
local all: { [string]: any } = {}
local function crown(name: string, form: string, def: any, words: string, timing: string?): any
	def.radius, def.cdMul = def.radius or 60, def.cdMul or 1.5
	def.heals = false
	return { name = name, like = "cataclysm", dmg = 1.6, timing = timing or "wait", ask = "place", def = {}, forms = { [form] = { def = def, words = words } } }
end

-- ══ ASSASSIN, frost: held winter ═════════════════════════════════════════════
all.rimeblade = {
	id = "winter",
	name = "Held Winter",
	steps = {
		"The end of a light string freezes your foe. While it is frozen, part of every blow is held in the ice. The end of a heavy string breaks the ice, and all of it lands at once.",
		"Hold three foes frozen. Break one, and the cold jumps to the next.",
		"Hold six foes, and six moves that freeze, keep and break them.",
	},
	cost = "Ice doesn't wait. If it thaws before you break it, everything in it is lost.",
	how = { "Light strings freeze.", "Blows on ice are held.", "Break it before it thaws." },
	hud = { kind = "bar", label = "HELD", color = { 150, 214, 255 } },
	max = { 1, 3, 6 },
	moves = {
		mo_winter_rime_reaper_cut = "reaper",
		mo_winter_winter_road = "road",
		mo_winter_white_out = "whiteout",
		mo_winter_ice_coffin = "coffin",
		mo_winter_winter_mantle = "mantle",
	},
	crown = { mo_winter_long_pale_winter = "winter" },
	play = {
		name = "Held winter", like = "slash", dmg = 1.2, timing = "wait", ask = "read",
		def = {},
		forms = {
			reaper = { ask = "near", def = { range = 14, arc = 0.1 }, words = "One wide cut that freezes whatever it touches. The rest of its strength waits in the ice until you break it." },
			road = { like = "dash", ask = "move", def = { range = 34, width = 6, duration = 5 }, words = "Run, and the street freezes behind you. Foes you pass freeze, and so do the next ones to step on the ice." },
			whiteout = { like = "field", timing = "lasts", ask = "aim", def = { range = 42, radius = 16, duration = 6 }, words = "Snow so thick that nothing thaws in it. When it clears, everything frozen inside breaks." },
			coffin = { like = "bind", timing = "again", ask = "aim", def = { range = 42, radius = 7, duration = 6, stun = 1.5 }, words = "Close one foe in ice that holds far more. Press again to break it. Wait too long and it's gone." },
			mantle = { like = "ward", timing = "lasts", ask = "read", def = { duration = 8, radius = 10 }, words = "Cold hangs on you like a coat. Blows land softer, and whoever strikes you freezes." },
		},
	},
	crownPlay = crown("One long winter", "winter", { delay = 1.2, stun = 2, duration = 3.5 }, "The whole district freezes. For three seconds every blow you land is held in the ice. Then all of it breaks at once."),
}

-- ══ MAGE, fire: walking fires ════════════════════════════════════════════════
all.emberwright = {
	id = "furnace",
	name = "Walking Fires",
	steps = {
		"The end of a light string sets a fire that walks to your foes by itself. When two fires meet they become a bigger one. The end of a heavy string calls them all onto one foe.",
		"Up to five fires. A foe that dies burning leaves another fire behind.",
		"Up to eight fires, and six moves that set them, carry them, swallow them and breathe them out.",
	},
	cost = "Fire has no friends: stand in your own and you burn too. It never takes the last of you.",
	how = { "Light strings set fires.", "Let two of them meet.", "Don't stand in them." },
	hud = { kind = "pips", label = "FIRES", color = { 255, 132, 58 } },
	max = { 3, 5, 8 },
	moves = {
		mo_furnace_crimson_needle = "needle",
		mo_furnace_furnace_wings = "wings",
		mo_furnace_sky_forge = "embers",
		mo_furnace_bars_of_fire = "cage",
		mo_furnace_forge_heart = "heart",
	},
	crown = { mo_furnace_furnace_opens = "furnace" },
	play = {
		name = "Walking fires", like = "projectile", dmg = 1.2, timing = "lasts", ask = "place",
		def = {},
		forms = {
			needle = { like = "lance", ask = "aim", def = { range = 60, width = 3 }, words = "A thin red line through everything ahead. Where it ends, a fire stands up and starts to walk." },
			wings = { like = "leap", ask = "move", def = { range = 40, radius = 12 }, words = "Leap on wings of fire. Every fire near you comes along and lands with you as one." },
			embers = { like = "rain", ask = "aim", def = { range = 48, radius = 16, count = 4 }, words = "Four embers fall where you aim, and each one stands up as a fire." },
			cage = { like = "bind", ask = "aim", def = { range = 46, radius = 7, stun = 2.2, duration = 4 }, words = "Red-hot bars hold one foe, and every fire you have runs to it." },
			heart = { like = "ward", timing = "again", ask = "near", def = { radius = 18, duration = 6, range = 24 }, words = "Swallow the fires round you. Each gives back some Health and none can burn you. Press again to breathe them all out ahead." },
		},
	},
	crownPlay = crown("The furnace opens", "furnace", { duration = 6 }, "All your fires become one, as tall as a house. It grows for six seconds until it covers the district, then bursts. Keep out of the middle.", "lasts"),
}

-- ══ TANKER, shield: the debt ═════════════════════════════════════════════════
all.bulwark = {
	id = "bastion",
	name = "The Debt",
	steps = {
		"A quarter of every blow that lands on you goes into your shield instead. The end of a heavy string pays it all back to everything in front of you.",
		"The shield holds twice as much, and the end of a light string spends a little of it to steady your guard.",
		"The shield can hold as much as you have Health, and six moves that fill it, spend it and share it.",
	},
	cost = "A full shield cracks. Hold it full for five seconds and it breaks on you.",
	how = { "Take blows to fill it.", "Heavy strings pay it back.", "Don't sit on a full one." },
	hud = { kind = "bar", label = "OWED", color = { 255, 214, 122 } },
	max = { 1, 1, 1 },
	hold = { 0.3, 0.6, 1 }, -- (how much it holds, as a share of Health)
	moves = {
		mo_bastion_bastion_edge = "edge",
		mo_bastion_last_wall_charge = "charge",
		mo_bastion_halo_wall = "halo",
		mo_bastion_chains_of_light = "chains",
		mo_bastion_last_bastion = "roof",
	},
	crown = { mo_bastion_bastion_city = "city" },
	play = {
		name = "The debt", like = "ward", dmg = 1.2, timing = "wait", ask = "read",
		def = {},
		forms = {
			edge = { like = "slash", timing = "press", ask = "near", def = { range = 14, arc = 0 }, words = "A sweep with the shield's edge. It spends some of what is owed, and hits harder for it." },
			charge = { like = "dash", timing = "press", ask = "move", def = { range = 34, width = 7, duration = 2.5 }, words = "Run behind your shield and push them along. For a moment nothing from the front gets through, and all of it is owed." },
			halo = { timing = "lasts", ask = "turn", def = { duration = 7, radius = 9 }, words = "A wall of light stands wherever you face. Blows from that side stop there and go into the shield. Your back is open." },
			chains = { like = "bind", timing = "lasts", ask = "aim", def = { range = 40, radius = 8, duration = 6, stun = 1.6 }, words = "Chain a foe to its debt. Each time it strikes you, it feels it too." },
			roof = { timing = "lasts", ask = "place", def = { duration = 8, radius = 24 }, words = "A gold roof over everyone near. Half of what would hit them goes into your shield." },
		},
	},
	crownPlay = crown("Every debt paid", "city", { delay = 2, stun = 1.5 }, "A gold shield as wide as the district comes down on them. It lands as hard as the debt you were holding, and friends under it get Health back."),
}

-- ══ ASSASSIN, silence: unheard ═══════════════════════════════════════════════
all.phantom = {
	id = "veil",
	name = "Unheard",
	steps = {
		"Blows make noise. Stop striking for a moment and you go quiet: foes lose you, and your next blow cuts twice.",
		"Dodge while you're quiet and foes strike where you were, not where you are.",
		"A blow that kills makes no noise at all, and six moves for staying quiet.",
	},
	cost = "Loud, you're easy to find: blows hurt you 15% more.",
	how = { "Strike, then go quiet.", "The first blow cuts twice.", "Kills make no noise." },
	hud = { kind = "bar", label = "NOISE", color = { 186, 178, 214 } },
	max = { 1, 1, 1 },
	moves = {
		mo_veil_soundless_cut = "cut",
		mo_veil_through_the_veil = "through",
		mo_veil_street_of_silence = "hush",
		mo_veil_veil_chains = "gag",
		mo_veil_unseen = "unseen",
	},
	crown = { mo_veil_silent_night = "night" },
	play = {
		name = "Unheard", like = "slash", dmg = 1.2, timing = "press", ask = "read",
		def = {},
		forms = {
			cut = { ask = "near", def = { range = 16 }, words = "Step behind the nearest foe and cut once. It makes no noise, and lands in full if you were quiet." },
			through = { like = "blink", ask = "move", def = { range = 42, radius = 8 }, words = "Be somewhere else. They keep striking the place you left. Arrive quiet and you cut whoever is there twice." },
			hush = { like = "field", timing = "lasts", ask = "aim", def = { range = 40, radius = 17, duration = 7 }, words = "Sound stops in a whole street. Nothing you do in there is heard, and foes inside bleed without a cry." },
			gag = { like = "bind", timing = "lasts", ask = "aim", def = { range = 36, radius = 6, duration = 5, stun = 2.4 }, words = "Quiet closes round one foe. It can't move or call out, and blows on it make no noise and cut deeper." },
			unseen = { like = "ward", timing = "wait", ask = "read", def = { duration = 6, radius = 10 }, words = "Nobody hears you for six seconds, and blows mostly miss. Your first blow ends it, and it's a big one." },
		},
	},
	crownPlay = crown("The silent night", "night", { delay = 2.4, stun = 2 }, "Every light in the district goes out, and nothing in it can find you. Then one cut for each of them, all at the same time. Quiet hands cut deeper."),
}

-- ══ MAGE, lightning: two charges ═════════════════════════════════════════════
all.tempest_weaver = {
	id = "storm",
	name = "Two Charges",
	steps = {
		"The end of a light string leaves a charge on your foe: first a plus, next a minus. The end of a heavy string lets lightning jump between every plus and every minus.",
		"Four charges. When small foes carry opposite ones, they're dragged together.",
		"Eight charges, and six moves that hand them out, join them and call them down.",
	},
	cost = "A charge that never finds its other half comes back to you, and it stings.",
	how = { "Light strings: plus, then minus.", "Heavy strings join them.", "Don't leave one alone." },
	hud = { kind = "pips", label = "CHARGES", color = { 150, 170, 255 } },
	max = { 2, 4, 8 },
	moves = {
		mo_storm_ninefold_spark = "spark",
		mo_storm_bolt_road = "road",
		mo_storm_nine_thunderheads = "heads",
		mo_storm_static_prison = "pole",
		mo_storm_storm_crown = "coil",
	},
	crown = { mo_storm_sky_breaks = "sky" },
	play = {
		name = "Two charges", like = "chain", dmg = 1.2, timing = "wait", ask = "place",
		def = {},
		forms = {
			spark = { ask = "aim", def = { range = 46, count = 6 }, words = "One spark runs through up to six foes and charges them in turn: plus, minus, plus, minus." },
			road = { like = "dash", ask = "move", def = { range = 46, width = 9 }, words = "Become the bolt. Foes on your left are left with a plus, foes on your right with a minus." },
			heads = { like = "storm", timing = "lasts", ask = "aim", def = { range = 46, radius = 18, duration = 6 }, words = "Black clouds gather where you aim. Every second and a half they strike, and join all the charges below them." },
			pole = { like = "bind", timing = "lasts", ask = "aim", def = { range = 42, radius = 7, duration = 6, stun = 2 }, words = "One foe becomes both plus and minus at once. Every charge near it jumps to it, again and again." },
			coil = { like = "ward", timing = "lasts", ask = "near", def = { duration = 8, radius = 9 }, words = "Lightning coils round you. Each blow you land leaves a charge, and whoever strikes you takes one home." },
		},
	},
	crownPlay = crown("When the sky breaks", "sky", { delay = 1.1, stun = 1.5 }, "Every foe in the district is given a charge. The sky goes black, then white, and lightning runs from each to the next, there and back."),
}

-- ══ TANKER, earth: standing stones ═══════════════════════════════════════════
all.sentinel = {
	id = "mountain",
	name = "Standing Stones",
	steps = {
		"The end of a light string raises a stone beside your foe. The end of a heavy string kicks the nearest stones into it.",
		"Three stones. One that stands between you and a foe takes its blows for you, until it breaks.",
		"Six stones, and six moves that raise them, throw them and stand behind them.",
	},
	cost = "Your strength is in the ground. With no stone standing near, blows hurt you 10% more.",
	how = { "Light strings raise stones.", "Stand behind one.", "Heavy strings throw them." },
	hud = { kind = "pips", label = "STONES", color = { 214, 176, 126 } },
	max = { 1, 3, 6 },
	moves = {
		mo_mountain_mountain_fist = "fist",
		mo_mountain_rising_cliff = "cliff",
		mo_mountain_mountain_range = "range",
		mo_mountain_stone_shackles = "shackles",
		mo_mountain_stone_throne = "throne",
	},
	crown = { mo_mountain_throne_rises = "peak" },
	play = {
		name = "Standing stones", like = "smite", dmg = 1.2, timing = "press", ask = "place",
		def = {},
		forms = {
			fist = { ask = "aim", def = { range = 38, radius = 8, launch = true }, words = "A stone comes up hard under them and throws them. It stays standing." },
			cliff = { like = "smite", timing = "wait", ask = "place", def = { range = 24, radius = 12 }, words = "A cliff comes up under them, and two stones stay in front of you, side by side. Blows from behind them have to break them first." },
			range = { like = "spikes", ask = "turn", def = { range = 60, width = 7, stun = 1 }, words = "The street tears open ahead. Every stone in its way bursts and hits whoever is near it too." },
			shackles = { like = "bind", timing = "lasts", ask = "aim", def = { range = 40, radius = 7, duration = 4, stun = 2.4 }, words = "Stone climbs one foe's legs. While it holds, your standing stones roll in and hit it one by one." },
			throne = { like = "ward", timing = "lasts", ask = "near", def = { duration = 9, radius = 9 }, words = "Three stones stand up round you and take what comes. When it's over, those still standing are thrown outward." },
		},
	},
	crownPlay = crown("The mountain comes", "peak", { delay = 2.2, stun = 2 }, "Peaks rise all over the district and throw everything up. Then every one of them comes down. Three of them stay for you."),
}

-- ══ RANGER, distance: the long breath ════════════════════════════════════════
all.marksman = {
	id = "horizon",
	name = "The Long Breath",
	steps = {
		"Stand still and your aim settles. End a string with a settled aim, and a second arrow comes down on them out of the sky.",
		"The further away you stand, the harder that arrow lands.",
		"Settle faster, and six moves that wait for a steady hand.",
	},
	cost = "Moving loses your aim, and a foe close to you breaks it.",
	how = { "Stand still to settle.", "Then end a string.", "Keep them far away." },
	hud = { kind = "bar", label = "AIM", color = { 182, 236, 206 } },
	max = { 1, 1, 1 },
	pace = { 8, 9, 12 }, -- (how much a quarter second of stillness gives, of 100)
	moves = {
		mo_horizon_arrow_past_sight = "past",
		mo_horizon_skyline_leap = "leap",
		mo_horizon_rain_past_horizon = "rain",
		mo_horizon_pinning_volley = "pin",
		mo_horizon_horizon_eye = "eye",
	},
	crown = { mo_horizon_arrows_over_city = "over" },
	play = {
		name = "The long breath", like = "lance", dmg = 1.2, timing = "wait", ask = "read",
		def = {},
		forms = {
			past = { ask = "aim", def = { range = 110, width = 3 }, words = "One arrow, further than anyone can see. A settled aim sends another through the same line." },
			leap = { like = "dash", ask = "move", def = { range = 30, width = 6, count = 3 }, words = "Leap back, loosing three arrows as you go. Your aim stays settled." },
			rain = { like = "rain", ask = "aim", def = { range = 80, radius = 17, delay = 1.1 }, words = "Shoot straight up. A moment later it all comes down where you aimed, tighter and harder if your aim was settled." },
			pin = { like = "bind", ask = "aim", def = { range = 80, radius = 8, stun = 2.2, duration = 5 }, words = "Arrows pin one foe where it stands. Until they come loose, every arrow you loose settles your aim." },
			eye = { like = "aura", timing = "lasts", ask = "read", def = { duration = 8 }, words = "Breathe out. For eight seconds your aim can't be lost, even when you run." },
		},
	},
	crownPlay = crown("Arrows over the city", "over", { delay = 1.8 }, "Shoot once into the sky. Then one great arrow for every foe in the district, all together. The steadier your hand was, the harder they fall."),
}

-- ══ FIGHTER, beast: hunger ═══════════════════════════════════════════════════
all.wildheart = {
	id = "wilds",
	name = "Hunger",
	steps = {
		"Every blow you land feeds you. Fed full, the end of your next string is a pounce: claws in everything near, and some Health back.",
		"A kill feeds you full at once.",
		"Take the shape of the beast, and six moves that hunt, tear and feed.",
	},
	cost = "The beast must eat. In its shape you can't be fed by waiting, and an empty belly costs you Health.",
	how = { "Blows feed you.", "Full: end a string to pounce.", "In the beast's shape, keep eating." },
	hud = { kind = "bar", label = "FED", color = { 232, 150, 84 } },
	max = { 1, 1, 1 },
	moves = {
		mo_wilds_crown_claw = "claw",
		mo_wilds_sky_pounce = "pounce",
		mo_wilds_great_pack = "prey",
		mo_wilds_street_roar = "roar",
		mo_wilds_heart_of_wilds = "beast",
	},
	crown = { mo_wilds_rampage = "rampage" },
	play = {
		name = "Hunger", like = "slash", dmg = 1.2, timing = "press", ask = "near",
		def = {},
		forms = {
			claw = { timing = "wait", def = { range = 13, count = 5 }, words = "Five tearing blows, each quicker than the last. Every one that lands feeds you." },
			pounce = { like = "leap", ask = "aim", def = { range = 44, radius = 11, stun = 1 }, words = "Leap on the foe you aim at from three rooftops away. If it falls, leap again at once." },
			prey = { like = "smite", timing = "lasts", ask = "aim", def = { range = 46, radius = 8, duration = 7 }, words = "Pick your prey. For seven seconds everything you do to it tears deeper and feeds you twice." },
			roar = { like = "nova", ask = "near", def = { radius = 22, stun = 1.4 }, words = "Roar. Small foes stop dead, and you feel less for a moment. The hungrier you are, the louder it is." },
			beast = { like = "haste", timing = "lasts", ask = "near", def = { duration = 12, radius = 9 }, words = "Take the beast's shape for as long as you can feed it, twelve seconds at most. Every blow claws twice. Starve, and it eats you." },
		},
	},
	crownPlay = crown("The rampage", "rampage", { duration = 3.5, stun = 0.6 }, "The beast runs loose through the whole district, from foe to foe, faster than anyone can follow. You come back fed.", "lasts"),
}

-- ══ HEALER, light: the sun ═══════════════════════════════════════════════════
all.exorcist = {
	id = "dawn",
	name = "The Sun",
	steps = {
		"The end of a light string hangs a small sun over your foe. What stands in its light burns. The end of a heavy string brings a beam down out of it.",
		"The sun climbs while it stays in one place, and at noon it burns twice as hard. Friends in its light get Health back.",
		"The sun follows your hand, and six moves come out of it.",
	},
	cost = "Move it and the day starts over: a morning sun is a weak one.",
	how = { "Light strings hang the sun.", "Leave it, and it climbs.", "Noon burns the most." },
	hud = { kind = "bar", label = "DAY", color = { 255, 214, 128 } },
	max = { 1, 1, 1 },
	moves = {
		mo_dawn_first_light = "ray",
		mo_dawn_light_step = "step",
		mo_dawn_sunlight_barrage = "beams",
		mo_dawn_chains_of_dawn = "chains",
		mo_dawn_halo_of_morning = "halo",
	},
	crown = { mo_dawn_sun_over_city = "noon" },
	play = {
		name = "The sun", like = "pillar", dmg = 1.2, timing = "lasts", ask = "place",
		def = { heals = false },
		forms = {
			ray = { like = "lance", timing = "press", ask = "aim", def = { range = 60, width = 4 }, words = "A ray from your hand and a ray from the sun meet where you aim. With no sun up, this hangs one there." },
			step = { like = "blink", timing = "press", ask = "move", def = { range = 60, radius = 10 }, words = "Step into the sun's light, wherever it hangs. Foes there burn, and you get Health back." },
			beams = { like = "volley", timing = "wait", ask = "read", def = { range = 60, count = 6 }, words = "The sun looks at every foe in its light, one after another. The higher it stands, the harder it looks." },
			chains = { like = "bind", ask = "aim", def = { range = 46, radius = 8, duration = 5, stun = 2.2 }, words = "Chains of morning hold them, and the sun comes to stand over them without losing its height." },
			halo = { like = "ward", ask = "near", def = { duration = 8, radius = 14 }, words = "The sun comes to stand over you. Everyone in its light gets Health back, and foes who come close burn." },
		},
	},
	crownPlay = crown("The sun over the city", "noon", { delay = 1.5, duration = 5 }, "Your sun rises until it stands over the whole district at noon. For five seconds everything under it burns and friends get Health back. Then it sets, and that is the end of the day.", "lasts"),
}

-- ══ RANGER, summoner: the host ═══════════════════════════════════════════════
all.beastcaller = {
	id = "host",
	name = "The Host",
	steps = {
		"The end of a light string brings a guard of your company to your side. They march with you, and stay. The end of a heavy string sends them all at one foe.",
		"Six guards. One who has landed five blows earns a banner: it hits harder and takes two blows more.",
		"Ten guards, and six orders to give them.",
	},
	cost = "Guards can be driven off. Lose the last one, and nobody comes for eight seconds.",
	how = { "Light strings bring guards.", "Heavy strings send them.", "Keep one standing." },
	hud = { kind = "pips", label = "HOST", color = { 206, 208, 122 } },
	max = { 3, 6, 10 },
	moves = {
		mo_host_vanguard_call = "call",
		mo_host_host_charge = "charge",
		mo_host_host_horn = "horn",
		mo_host_shield_line = "line",
		mo_host_royal_mount = "banner",
	},
	crown = { mo_host_every_banner = "banners" },
	play = {
		name = "The host", like = "legion", dmg = 1.2, timing = "lasts", ask = "lure",
		def = {},
		forms = {
			call = { ask = "near", def = { range = 14, count = 2 }, words = "Two guards step up striking. They stay when they're done." },
			charge = { like = "wave", ask = "turn", timing = "press", def = { range = 50, width = 9 }, words = "The whole host runs the way you point, through everything. More guards, more blows." },
			horn = { ask = "aim", timing = "wait", def = { range = 50, radius = 12 }, words = "Blow the horn: three more come, and all of them fall on the place you aim at together." },
			line = { like = "ward", ask = "read", def = { duration = 8 }, words = "They lock shields round you. Each takes a blow meant for you, and holds." },
			banner = { like = "haste", ask = "place", def = { duration = 10, radius = 16 }, words = "Plant your banner. Guards near it strike twice as often, and none can be driven off." },
		},
	},
	crownPlay = crown("Every banner raised", "banners", { delay = 1.4, knock = 40 }, "Banners rise all over the district, and the whole host charges through it from every side. When it's done your ranks are full."),
}

-- ══ MAGE, grave: the vigil ═══════════════════════════════════════════════════
-- (those they raised are the subclass's own, from the first day: server/HunterLive/Risen. What only the
-- crown does with them is here)
all.gravecaller = {
	id = "grave",
	name = "The Vigil",
	steps = {
		"Every foe that falls near you, and the end of every light string, lights a candle. The end of a heavy string blows them all out: for each one, somebody you raised strikes your foe at once.",
		"Five candles. While two of them burn, whoever you raised can't be put down: it is up again in three seconds.",
		"Eight candles, two more places in your army, and six orders only you can give.",
	},
	cost = "Candles burn down. After ten quiet seconds the first one goes out, then the next.",
	how = { "Falls light candles.", "Heavy strings blow them out.", "Two lit: your raised get up again." },
	hud = { kind = "pips", label = "VIGIL", color = { 62, 222, 176 } },
	max = { 3, 5, 8 },
	moves = {
		mo_grave_lantern_swing = "swing",
		mo_grave_sextons_road = "road",
		mo_grave_procession = "procession",
		mo_grave_knell = "knell",
		mo_grave_the_shroud = "shroud",
	},
	crown = { mo_grave_field_stands_up = "field" },
	play = {
		name = "The vigil", like = "nova", dmg = 1.2, timing = "wait", ask = "with yours",
		def = {},
		forms = {
			swing = { like = "slash", ask = "near", def = { range = 17, arc = -0.1 }, words = "Swing the lantern wide. Whoever its light touches burns, each of yours beside you strikes along, and a candle is lit." },
			road = { like = "blink", ask = "aim", def = { range = 44, radius = 12 }, words = "You sink into the ground, and come up where you aim with everyone you raised round you. Whoever stood there is thrown in the air." },
			procession = { like = "wave", timing = "lasts", ask = "turn", def = { range = 46, width = 9, duration = 2.4 }, words = "Everyone you raised falls in, two by two, with the nameless behind them, and walks where you point. Nothing in the way stays on its feet." },
			knell = { timing = "lasts", ask = "spend", def = { radius = 15, duration = 3 }, words = "A bell of bone rings once, and once more for each candle, and they go out one by one. It rings round you and round each of yours." },
			shroud = { like = "ward", timing = "lasts", ask = "read", def = { duration = 8, radius = 12 }, words = "Blows meant for you land on those you raised, and hurt them half as much. With nobody raised, your candles take them." },
		},
	},
	crownPlay = crown("The field stands up", "field", { delay = 1.1, stun = 2 }, "Hands come up all over the district and hold every foe. Then everything that ever fell here stands up and strikes, three times. When it is done all your candles burn, and your army is whole."),
}

-- ══ FIGHTER, iron: the heat ══════════════════════════════════════════════════
all.iron_breaker = {
	id = "anvil",
	name = "The Heat",
	steps = {
		"Every blow you give or take heats you up. While you glow, the end of a string brings a hammer down with it.",
		"Dodge while you glow, and you cool off in a burst of steam that burns whoever is near.",
		"The hammer falls twice, and six moves that heat you, hold the heat and spend it.",
	},
	cost = "Iron too hot goes soft. Over ninety, blows hurt you a quarter more until you cool.",
	how = { "Blows heat you up.", "Stay between 40 and 90.", "Dodge to cool off." },
	hud = { kind = "bar", label = "HEAT", color = { 255, 138, 72 } },
	max = { 1, 1, 1 },
	moves = {
		mo_anvil_ringing_blow = "ringing",
		mo_anvil_meteor_shoulder = "shoulder",
		mo_anvil_forge_quake = "quake",
		mo_anvil_forge_chains = "chains",
		mo_anvil_unbending = "unbending",
	},
	crown = { mo_anvil_world_on_the_anvil = "world" },
	play = {
		name = "The heat", like = "slash", dmg = 1.2, timing = "wait", ask = "near",
		def = {},
		forms = {
			ringing = { def = { range = 13, count = 3, stun = 0.3 }, words = "Three slow blows, each heavier, each heating you more. The third rings out all round if you're glowing." },
			shoulder = { like = "leap", ask = "aim", def = { range = 42, radius = 11 }, words = "Jump and come down shoulder first. The hotter you are, the wider it lands." },
			quake = { like = "nova", ask = "near", def = { radius = 18, stun = 0.8 }, words = "Stamp a third of your heat into the ground. The street jumps, then burns." },
			chains = { like = "bind", timing = "lasts", ask = "aim", def = { range = 40, radius = 8, duration = 5, stun = 2.2 }, words = "Red-hot chains hold them. Your heat can't fall while they do, and every blow on them is a hammer's." },
			unbending = { like = "ward", timing = "lasts", ask = "read", def = { duration = 8 }, words = "For eight seconds you stay at the perfect heat whatever happens, and blows land softer on you." },
		},
	},
	crownPlay = crown("The world on the anvil", "world", { delay = 2.2, stun = 2 }, "The street turns to iron under you, and glows. Then a hammer as wide as a block comes down, once. The hotter you were, the harder."),
}

-- ══ MAGE, arcane: a shape of stars ═══════════════════════════════════════════
all.arcanist = {
	id = "codex",
	name = "A Shape of Stars",
	steps = {
		"The end of a light string sets a star where your foe stands. With three up, the end of a heavy string closes the shape: everything inside it burns.",
		"Four stars. Lines run between them, and a foe who crosses one is cut.",
		"Six stars, and six moves that set them, fire them and close them.",
	},
	cost = "A blow that lands on you blots out your newest star.",
	how = { "Light strings set stars.", "Three make a shape.", "Get foes inside, then a heavy string." },
	hud = { kind = "pips", label = "STARS", color = { 196, 170, 255 } },
	max = { 3, 4, 6 },
	moves = {
		mo_codex_annulment_line = "line",
		mo_codex_page_turn = "turn",
		mo_codex_hundred_lines = "volley",
		mo_codex_sealing_script = "seal",
		mo_codex_margin_of_light = "margin",
	},
	crown = { mo_codex_final_page = "page" },
	play = {
		name = "A shape of stars", like = "lance", dmg = 1.2, timing = "press", ask = "place",
		def = {},
		forms = {
			line = { ask = "aim", def = { range = 70, width = 3 }, words = "A line as thin as a hair, through everything. A star is set where it ends." },
			turn = { like = "blink", ask = "move", def = { range = 40, radius = 9 }, words = "Be somewhere else. One star stays where you were, one where you are." },
			volley = { like = "volley", timing = "wait", ask = "read", def = { range = 60, count = 4 }, words = "Every star up fires at the foe nearest to it, twice. With none up, four circles open behind you and fire instead." },
			seal = { like = "bind", timing = "wait", ask = "aim", def = { range = 42, radius = 9, stun = 2.4 }, words = "Three stars lock round one foe and hold it. The shape closes by itself a moment later." },
			margin = { like = "dome", timing = "lasts", ask = "place", def = { duration = 8, radius = 11 }, words = "Four stars round you. Inside them blows land softer, and nothing can blot them out." },
		},
	},
	crownPlay = crown("The last page", "page", { delay = 1.4, stun = 1.5 }, "Six stars rise at the edges of the district, and lines run from each to the next. When the last line is drawn, everything inside is written out."),
}

-- ══ ASSASSIN, venom: the mix ═════════════════════════════════════════════════
all.venom_dancer = {
	id = "venoms",
	name = "The Mix",
	steps = {
		"Light strings end in WILT, heavy strings in NUMB. Both on one foe mix: it's knocked out, and hurt by both at once.",
		"Dodge, and your next string ends in SCALD instead. With WILT it bursts and spreads. With NUMB it melts straight through.",
		"Three vials deep: six moves that pour, spread and mix.",
	},
	cost = "The same venom twice is a waste: it washes off what was there.",
	how = { "Light: WILT. Heavy: NUMB.", "Dodge first: SCALD.", "Never the same one twice." },
	hud = { kind = "pips", label = "VIALS", color = { 154, 214, 96 } },
	max = { 2, 3, 3 },
	moves = {
		mo_venoms_thousandth_sting = "stings",
		mo_venoms_viper_waltz = "waltz",
		mo_venoms_venom_garden = "garden",
		mo_venoms_venom_coils = "coils",
		mo_venoms_venom_blood = "blood",
	},
	crown = { mo_venoms_withering_tide = "wither" },
	play = {
		name = "The mix", like = "needle", dmg = 1.2, timing = "wait", ask = "read",
		def = {},
		forms = {
			stings = { like = "volley", ask = "aim", def = { range = 34, count = 8 }, words = "Eight stings. The last one leaves whichever venom your foe doesn't have yet." },
			waltz = { like = "dash", ask = "move", def = { range = 38, width = 8 }, words = "Dance through them. Everyone you pass is left with NUMB, or mixed if they had something else." },
			garden = { like = "field", timing = "lasts", ask = "aim", def = { range = 42, radius = 14, duration = 7 }, words = "Flowers open where you aim, one venom after another. Whoever stays in it is mixed again and again." },
			coils = { like = "bind", ask = "aim", def = { range = 40, radius = 6, stun = 2 }, words = "Coils close round one foe with two venoms in them at once. What spills goes to whoever is near." },
			blood = { like = "aura", timing = "lasts", ask = "near", def = { duration = 9 }, words = "Venom on both hands: for nine seconds every third blow pours the right vial by itself." },
		},
	},
	crownPlay = crown("The withering", "wither", { delay = 1.6, stun = 1 }, "Green mist fills the district. Three venoms fall in it, one after another, and every one of them mixes with the last."),
}

-- ══ TANKER, water: the tide ══════════════════════════════════════════════════
all.tidewall = {
	id = "tide",
	name = "The Tide",
	steps = {
		"The water round you rises and falls by itself. High: the end of a string throws a wave out. Low: it drags foes in, and blows land softer on you.",
		"Heavy strings turn the tide. Turn it at the very top or the very bottom, and it breaks over everyone near.",
		"Every one of your six moves does one thing at high water and another at low.",
	},
	cost = "At high water you're out in the open: blows can knock the tide down.",
	how = { "Watch the water rise and fall.", "High throws, low drags.", "Turn it at the top or bottom." },
	hud = { kind = "bar", label = "WATER", color = { 96, 190, 220 } },
	max = { 1, 1, 1 },
	moves = {
		mo_tide_undertow_strike = "undertow",
		mo_tide_ride_the_deep = "ride",
		mo_tide_maelstrom = "maelstrom",
		mo_tide_water_prison = "prison",
		mo_tide_tide_dome = "dome",
	},
	crown = { mo_tide_the_flood = "flood" },
	play = {
		name = "The tide", like = "cone", dmg = 1.2, timing = "press", ask = "read",
		def = {},
		forms = {
			undertow = { ask = "near", def = { range = 17 }, words = "High: a wall of water shoves them off. Low: the same water drags them to your feet and hits again." },
			ride = { like = "dash", ask = "move", def = { range = 38, width = 10 }, words = "High: ride a wave through them, further than you could run. Low: slip under them and get Health back." },
			maelstrom = { like = "storm", timing = "lasts", ask = "aim", def = { range = 40, radius = 15, duration = 6 }, words = "A whirlpool in the street. While it turns the tide stands still, and small foes are dragged in." },
			prison = { like = "bind", timing = "wait", ask = "aim", def = { range = 40, radius = 7, duration = 3, stun = 2.4 }, words = "A ball of deep water holds one foe. When it bursts, the tide turns." },
			dome = { like = "dome", timing = "lasts", ask = "place", def = { duration = 9, radius = 13 }, words = "Hold the water over your head. Under it the tide stays low for you, blows fade, and friends get Health back." },
		},
	},
	crownPlay = crown("The flood", "flood", { delay = 2, knock = 40 }, "All the water goes out of the district, and takes your foes with it to the middle. Then the sea comes back."),
}

-- ══ RANGER, wind: never still ════════════════════════════════════════════════
all.pathfinder = {
	id = "sky",
	name = "Never Still",
	steps = {
		"Running gathers wind behind you. With enough of it, the end of a string sends a blade of wind on through your foe and everyone behind it.",
		"Dodge with the wind up, and it cuts everyone you pass.",
		"The faster the wind, the faster you. Six moves that never let you stand still.",
	},
	cost = "Stand still and the wind drops within a breath. A blow that lands takes half of it.",
	how = { "Keep running.", "Then end a string.", "Dodge through them." },
	hud = { kind = "bar", label = "WIND", color = { 190, 226, 240 } },
	max = { 1, 1, 1 },
	moves = {
		mo_sky_wind_blade = "blade",
		mo_sky_sky_walk = "walk",
		mo_sky_sky_spiral = "spiral",
		mo_sky_wind_bonds = "bonds",
		mo_sky_endless_tailwind = "tailwind",
	},
	crown = { mo_sky_sky_comes_down = "fall" },
	play = {
		name = "Never still", like = "wave", dmg = 1.2, timing = "press", ask = "move",
		def = {},
		forms = {
			blade = { ask = "aim", def = { range = 48, width = 6 }, words = "One blade of wind. With the wind up, two. With all of it, three, side by side." },
			walk = { like = "blink", ask = "move", def = { range = 48, radius = 9 }, words = "Walk on the air to where you aim. You land with all the wind behind you." },
			spiral = { like = "storm", timing = "lasts", ask = "near", def = { radius = 12, duration = 7 }, words = "A spiral of wind goes with you wherever you run. Stand still and it stops turning." },
			bonds = { like = "bind", timing = "lasts", ask = "aim", def = { range = 42, radius = 7, duration = 6, stun = 2 }, words = "Ropes of wind on one foe, and you hold the end. Every quarter of the way you run round it, they pull tighter." },
			tailwind = { like = "haste", timing = "lasts", ask = "near", def = { duration = 10, radius = 30 }, words = "For ten seconds the wind can't drop, whatever you do. Friends near you run on it too." },
		},
	},
	crownPlay = crown("The sky comes down", "fall", { delay = 1.8, knock = 45 }, "You go up with all the wind in the district. Then all of it comes down at once, and you with it."),
}

-- ══ HEALER, song: on the beat ════════════════════════════════════════════════
all.choirwarden = {
	id = "choir",
	name = "On the Beat",
	steps = {
		"A slow beat runs at your feet. End a string on it, and a voice joins your song. The end of a heavy string sings them all at once.",
		"Four voices. Each one gives you and your friends a little Health, all the time.",
		"Six voices, and six moves that are bigger on the beat.",
	},
	cost = "Miss the beat, and a voice leaves. Stay silent, and they all do.",
	how = { "Watch the ring close on your feet.", "End strings when it touches you.", "Heavy strings sing them all." },
	hud = { kind = "pips", label = "VOICES", color = { 240, 196, 226 } },
	max = { 3, 4, 6 },
	moves = {
		mo_choir_stone_breaking_note = "note",
		mo_choir_song_step = "step",
		mo_choir_rising_chorus = "chorus",
		mo_choir_silencing_chord = "chord",
		mo_choir_song_of_heroes = "heroes",
	},
	crown = { mo_choir_choir_over_city = "all" },
	play = {
		name = "On the beat", like = "projectile", dmg = 1.2, timing = "press", ask = "read",
		def = {},
		forms = {
			note = { ask = "aim", def = { range = 55, radius = 8 }, words = "One note, and what it hits cracks. On the beat, a second one follows it." },
			step = { like = "blink", ask = "move", def = { range = 38, radius = 9 }, words = "Land where your song does. On the beat, you get Health back and a voice joins." },
			chorus = { like = "nova", timing = "wait", ask = "near", def = { radius = 18, knock = 24 }, words = "Rings of song, one more for every two voices, each wider than the last." },
			chord = { like = "bind", timing = "lasts", ask = "aim", def = { range = 42, radius = 7, duration = 4, stun = 2.4 }, words = "A chord holds one foe still. It rings again on each of the next four beats, louder with every voice." },
			heroes = { like = "aura", timing = "lasts", ask = "read", def = { duration = 9, radius = 24 }, words = "For nine seconds you can't miss: every string's end is on the beat, and each one gives friends Health back." },
		},
	},
	crownPlay = crown("The whole choir", "all", { stun = 1.6 }, "Four beats, and each brings more voices, out of every window in the district. On the fifth they all sing the last note.", "lasts"),
}

return all
