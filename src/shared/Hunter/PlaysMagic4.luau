--[[
	PLAYS OF HEALING, SONG, SUMMONS AND CRAFT (BitLeveling, ORIGINAL). WORK IN PROGRESS: nothing loads this yet.
	To be joined by Hunter/PlaysMagic beside PlaysMagic2, once server/HunterLive/PlaysMagic4 does each of
	these and client/PlayFxMagic4 draws it (then: PlayVoices, UltFx.BEAT for the G moves, tests/magic_scenes).

	What each is to do, in shares of the whole move (left alone at least 0.4 on one foe, played well at most
	1.3; `mercy`: the play shares out ab.heal itself, about 0.6 of it alone, 1.3 played well):
		squire   knight: strikes with each of your next skills (0.08) and every third blow (0.04), three leaps
		         where you aim (0.2 each), alone at the nearest foe (0.07 each 2.5 s). warden: steps before three
		         blows meant for you or a friend (15% gets through), hits back 0.12; roots where you aim, twice
		         (0.25). stag: four charges (0.3, 0.24, 0.2, 0.16), a press turns it, then it rears (0.35).
		         court: guards you while it waits; wolf pulls, bear stomps, hawk opens, stag and all charge
		march    riders: they drive foes into one heap; press: you are with them. column: eight walk before you,
		         who is behind them is covered; press: charge. waves: five ranks out of a gate behind you, each
		         where you aim as it leaves, the fallen make the next bigger, all weapons up at the end
		street   ring: each step (5.5 studs, at most one in 0.45 s) rings, every fourth a wide chord. flowers: a
		         road where you aim, run and mend on it; press: it blooms. rounds: whoever you pass
	Bodies: client/CalledBodies (knight, treant, stag, court, host, rider) through T.called.
]]
local PLAYS: { [string]: any } = {}

-- ══ somebody at your side ══
PLAYS.squire = {
	name = "At your side", like = "construct", dmg = 1.15, timing = "lasts", ask = "together",
	def = { duration = 12, mercy = true },
	forms = {
		knight = { timing = "again", ask = "strike together", def = { range = 34, radius = 7, count = 3 }, words = "A knight stands beside you and strikes with every skill you use. Press again: he leaps where you aim, three times." },
		warden = { timing = "again", ask = "guard together", def = { duration = 14, range = 24, radius = 9, count = 3, heals = true, healMul = 0.9 }, words = "A walking tree steps in front of three blows and hits back. Press again: its roots hold foes and mend friends where you aim." },
		stag = { ask = "turn it", def = { duration = 8, range = 46, width = 6, radius = 17, speed = 62, count = 4 }, words = "A giant stag charges where you aim. Press to turn it round. After four charges it rears, and the ground jumps." },
		court = { ask = "in order", def = { duration = 14, range = 46, width = 6, radius = 16 }, words = "Wolf, bear, hawk and stag guard you. A press each: one pulls them in, one stomps, one dives, and all charge." },
	},
}
-- ══ they march ══
PLAYS.march = {
	name = "They march", like = "legion", dmg = 1.15, timing = "lasts", ask = "lead",
	def = {},
	forms = {
		riders = { like = "wave", timing = "again", ask = "ride", def = { range = 40, width = 9, radius = 7, speed = 60 }, words = "Riders drive everything ahead into one heap. Press again to ride with them." },
		column = { ask = "walk behind", def = { duration = 9, range = 40, width = 11, radius = 11 }, words = "Eight walk in front of you and push foes back. Behind them you are safer. Press again: they charge." },
		waves = { ask = "send ranks", def = { duration = 8, range = 50, width = 13, radius = 20, count = 5 }, words = "A gate opens behind you. Rank after rank marches where you aim, more of them for every foe that falls. Press: all at once." },
	},
}
-- ══ where you walk ══
PLAYS.street = {
	name = "Where you walk", like = "field", dmg = 1.15, timing = "lasts", ask = "walk",
	def = { mercy = true, heals = true },
	forms = {
		ring = { like = "storm", ask = "walk near", def = { duration = 8, radius = 6, healMul = 0.5 }, words = "Every step you take rings the street. Foes near it are shaken, friends mend. Each fourth step rings twice as wide." },
		flowers = { like = "wave", timing = "again", ask = "walk along", def = { range = 38, width = 5, duration = 6, healMul = 0.8 }, words = "A road of flowers. On it you run faster and mend, and foes crawl. Press again: it all blooms." },
		rounds = { like = "renew", ask = "walk past", def = { duration = 8, radius = 8, healMul = 1 }, words = "A light walks with you. Every friend you pass mends, every foe you pass burns." },
	},
}

return {
	plays = PLAYS,
	short = {
		["squire.knight"] = "A knight strikes with your skills. Press: he leaps where you aim.",
		["squire.warden"] = "A tree takes three blows for you. Press: its roots mend.",
		["squire.stag"] = "A giant stag charges. Press to turn it, four times.",
		["squire.court"] = "Four beasts, a press each: pull, stomp, dive, charge.",
		["march.riders"] = "Riders drive foes into one heap. Press to ride along.",
		["march.column"] = "Eight walk before you and shield you. Press: they charge.",
		["march.waves"] = "Rank after rank marches where you aim. Press: all at once.",
		["street.ring"] = "Every step you take rings: foes shake, friends mend.",
		["street.flowers"] = "A road of flowers: run and mend. Press: it blooms.",
		["street.rounds"] = "A light walks with you. Pass friends to mend them.",
	} :: { [string]: string },
	carry = { squire = true } :: { [string]: boolean },
	moves = {
		sc_beastcaller_knight_call = "squire knight",
		mo_bloom_spring_guardian = "squire warden",
		sc_beastcaller_great_stag = "squire stag",
		sc_beastcaller_wild_court = "squire court",
		mo_host_vanguard_riders = "march riders",
		sc_beastcaller_the_host_marches = "march column",
		mo_host_marching_host = "march waves",
		mo_choir_ringing_street = "street ring",
		sc_lifebinder_grove_road = "street flowers",
		tq_rounds = "street rounds",
	} :: { [string]: string },
	--[[ still to be written, as designed (play form = move, key):
		lantern   road (wx_censer_lantern_road E): lanterns light up behind you as you run, whoever passes takes the light.
		          stand (sc_exorcist_sanctum_field R): a great lantern; pass under it for a flame of your own
		chalice   cup (wt_vessel_bright_bonk Q): your blows fill it, drink or pour. dew (wt_dewwand_clear_light T): drops
		          gather while you aren't hit, press to drink. font (mending_arts_second_life G): a cup in the sky
		          fills with everybody's blows, then tips over the whole field
		orchard   grove (evergreen_sanctum G): a ring of trees, fruit ripens for whoever is there first
		season    breath (mo_bloom_breath_of_spring G): breathe in (pull), hold, breathe out a gale. year (sc_lifebinder_second_spring G):
		          winter, thaw, spring. bloom (sc_lifebinder_world_bloom G): a bud as tall as a house, your blows open it.
		          wake (sc_lifebinder_forest_wakes G): three presses wake three trees
		sun       dawn (sc_exorcist_radiant_dawn G): it climbs, its light runs over the district, then noon. noon
		          (sc_exorcist_noon R): the longer under it the hotter. hymn (sc_exorcist_dawn_hymn T): grows while you don't
		          strike, your first blow takes all its light
		rewind    self (second_chance G): back where you stood with the Health you had. all (mo_choir_hymn_of_return G): everyone near
		          gets their best Health back. wounds (regeneration R): what you lost in six seconds flows back
		pace      breath (clear_mind T): three breaths on the closing ring. round (sc_choirwarden_keeper_canon Q): six notes,
		          doubled on the beat. walk (tq_shift_workers_pace T): keep going and it mends more. forge
		          (forge_dance_masterwork G): three strokes on the beat, then the master blow
		note      glass (sc_choirwarden_shatter_note R): let go at the right pitch. carry (sc_choirwarden_resonance R): louder from
		          foe to foe, press: all ring. answer (sc_choirwarden_chorus_call Q): each foe calls back to you. ride
		          (mo_choir_echoing_round E): jump with the note from foe to foe
		lull      song (sc_choirwarden_lullaby R): drowsy, then asleep; a blow on a sleeper counts double, wakes only it
		mercy     seal (mercy_seal E): a foe fights for you a moment, a boss is blunted. flash (wt_mirror_bright_bonk Q): its next
		          blow mends you
		harvest   burst (radiant_burst R): a mote hangs by each foe struck, walk through or call them. flowers
		          (sc_lifebinder_bloom_burst Q): patches stay and burst again with the next one
		dome      bubble (mana_barrier T): press: on a friend it guards, on a foe it shuts it in. keepout (barrier T): foes are pushed
		          out. rain (ward_magic_rain_canopy G): press: the curtain falls as a wave. feathers (wt_featherfan_sanctum G): a
		          feather takes each blow and flies back. parasol (wt_parasol_sanctum G): spin it, what it caught flies out
		poise     dare (challenge R): stronger the lower your Health. skin (mana_armour T): MP pays for blows. calm (tq_unhurried T):
		          guard thickens while you don't hurry. front (tq_standing_order T): a wall that turns with you. wrap
		          (first_aid Q): stand still, wrap after wrap
		one each  rebirth seed (rebirth G), grace wings (grace G), lifeline steady (mending_arts_mending_beam R), signature three
		          (tq_signature G: your last three skills once more), heels nick (blink E: it hits air, next blow twice),
		          heels far (swift_feet E: the farther you run the harder your next blow), tailwind lane (helping_wind E)
	]]
}
