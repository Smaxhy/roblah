--[[
	PLAYS OF SHOT AND SPELL, the third part (BitLeveling, ORIGINAL). Joined by Hunter/PlaysMagic; what
	each does is in server/HunterLive/PlaysMagic3, how it looks in client/PlayFxMagic3.
]]
local PLAYS: { [string]: any } = {}

-- ══ a stream along the floor: it takes them with it, and you run in it ══
PLAYS.current = {
	name = "A stream", like = "wave", dmg = 1.1, timing = "again", ask = "stream",
	def = { tick = 0.2 },
	forms = {
		lash = { ask = "stream turn", def = { range = 40, width = 4.6, duration = 3.2 }, words = "A stream carries them off, and you run fast in it. Press: it turns and brings them all back to you." },
		road = { like = "haste", timing = "lasts", ask = "stream friend", def = { range = 44, width = 5, duration = 7, allies = true }, words = "A fast road for seven seconds. You and your friends race along it; foes on it are swept to its end." },
	},
}
-- ══ up they go: what matters is the moment they come down ══
PLAYS.upturn = {
	name = "Up, then down", like = "eruption", dmg = 1.15, timing = "again", ask = "top",
	def = { duration = 1.5 },
	forms = {
		drop = { ask = "top aim", def = { range = 40, radius = 6.5 }, words = "They weigh nothing and rise. Press just as the ring shuts: they come down far harder." },
		all = { like = "nova", ask = "top all", def = { radius = 15, duration = 3.4 }, words = "Everything round you floats up, stones and all. Press to let it drop: the higher, the harder." },
		wind = { ask = "top join", def = { range = 44, radius = 9, duration = 1.9 }, words = "The wind falls on them, then throws them up. Press as the ring shuts: up you go, and strike them all down." },
	},
}
-- ══ half out of the world ══
PLAYS.phase = {
	name = "Out of the world", like = "blink", dmg = 1.1, timing = "again", ask = "keep moving",
	def = {},
	forms = {
		walk = { def = { range = 18, radius = 6.5, duration = 2.4 }, words = "Keep moving and nothing can touch you; whoever you walk through is cut. Press to step back in with a burst." },
	},
}
-- ══ the longer on one, the hotter ══
PLAYS.burnin = {
	name = "Burn through", like = "needle", dmg = 1.15, timing = "hold", ask = "stay on",
	def = { tick = 0.16 },
	forms = {
		stare = { def = { range = 52, splash = 8.5, hold = 1.6 }, words = "Hold it on one foe: red, gold, then white, and it bursts wide. On another it starts to cool." },
	},
}
-- ══ a cloud ══
PLAYS.weather = {
	name = "A cloud", like = "storm", dmg = 1.15, timing = "lasts", ask = "cloud",
	def = { tick = 0.5 },
	forms = {
		thunder = { ask = "cloud blows", def = { range = 48, radius = 13, duration = 6 }, words = "A black cloud hangs over them. Strike anything under it and its lightning strikes there too." },
		fog = { like = "field", ask = "cloud one", def = { range = 42, radius = 5, duration = 6, slow = 0.7 }, words = "A green cloud sticks to one foe and eats at it. Whoever comes close catches it too." },
	},
}
-- ══ two blades of light that close ══
PLAYS.scissor = {
	name = "They close", like = "cone", dmg = 1.15, timing = "press", ask = "meet",
	def = {},
	forms = {
		chord = { def = { range = 20, width = 3 }, words = "Two blades of light close from both sides. Whoever stands where they meet is cut twice, and its armor cracks." },
	},
}
-- ══ the floor under them gives way ══
PLAYS.pitfall = {
	name = "The floor gives way", like = "eruption", dmg = 1.15, timing = "again", ask = "sink",
	def = { duration = 4 },
	forms = {
		mire = { ask = "sink set", def = { range = 42, radius = 8 }, words = "The floor goes soft as mud and they sink. Press: it sets like stone, then breaks. The deeper they are, the harder." },
		well = { ask = "sink flip", def = { range = 42, radius = 8 }, words = "Everything there is far too heavy to move. Press to turn it over: they fall up, then down." },
		crack = { like = "nova", ask = "knock open", def = { radius = 14, duration = 1.7 }, words = "Stamp: cracks run to all near you and knock them down. Press while they lie there: the ground opens under them." },
	},
}
-- ══ what is sent at you goes back ══
PLAYS.catcher = {
	name = "Caught, and thrown back", like = "nova", dmg = 1.1, timing = "again", ask = "catch",
	def = {},
	forms = {
		hand = { ask = "catch throw", def = { range = 44, radius = 11, duration = 2.6 }, words = "Everything near flies away. Then your open hand stops what is shot at you. Press to throw it all where you aim." },
		gust = { timing = "lasts", ask = "catch turn", def = { radius = 11, duration = 3 }, words = "Wind throws all near you back and stays round you: shots turn round and hit whoever sent them." },
	},
}
-- ══ it hangs over them ══
PLAYS.overhead = {
	name = "It hangs there", like = "meteor", dmg = 1.15, timing = "again", ask = "hang",
	def = {},
	forms = {
		weight = { ask = "hang stack", def = { range = 42, radius = 5, duration = 3 }, words = "A weight falls on one foe. Press again, and again: each is heavier, and the third flattens it." },
		stone = { like = "projectile", ask = "hang cover", def = { range = 60, radius = 7, width = 4.5, duration = 3 }, words = "A great stone turns before you and stops what comes from there. Press to fire it where you aim." },
		arrow = { ask = "hang blow", def = { range = 55, radius = 8, duration = 5 }, words = "It stays up in the sky. The next foe you hit calls it down; or press, and it falls where you aim. Later is harder." },
		rock = { ask = "hang grow", def = { range = 60, radius = 13, duration = 3.1 }, words = "It hangs in the sky and grows for two seconds and a half. Aim, and press to let it fall. The bigger, the harder." },
	},
}
-- ══ shut in ══
PLAYS.cell = {
	name = "Shut in", like = "field", dmg = 1.15, timing = "again", ask = "cell",
	def = { duration = 3.4 },
	forms = {
		ice = { ask = "cell crush", def = { range = 42, radius = 10 }, words = "Walls of ice close in and push them all together. Press once they are shut: it shatters." },
		water = { ask = "cell carry", def = { range = 42, radius = 6.5, duration = 4 }, words = "A ball of water swallows them and floats where you aim, with them in it. Press to burst it." },
		crystal = { like = "eruption", ask = "cell feed", def = { range = 42, radius = 8, duration = 4 }, words = "Crystal grows over one foe. It keeps every blow you land on it, then bursts with all of them." },
	},
}
-- ══ stand in the calm ══
PLAYS.stormeye = {
	name = "The calm in the middle", like = "storm", dmg = 1.15, timing = "lasts", ask = "eye",
	def = { tick = 0.5 },
	forms = {
		calm = { like = "field", ask = "eye calm", def = { radius = 14, duration = 5, mercy = true, heals = true, healMul = 0.8, hot = true }, words = "A ring of light round you: friends inside mend and are washed clean, foes at its edge burn and are thrown out." },
		fire = { timing = "again", ask = "eye fire", def = { radius = 13, duration = 4 }, words = "Fire turns round you, wider and wider; where you stand it is calm. Press to blow it all out at once." },
		arrows = { ask = "eye walk", def = { radius = 14, duration = 6 }, words = "They rain down all round you for six seconds, never where you stand. Walk, and the storm walks with you." },
	},
}

return {
	plays = PLAYS,
	short = {
		["current.lash"] = "A stream carries them off. Press: it brings them back.",
		["current.road"] = "A fast road: friends race on it, foes are swept off.",
		["upturn.drop"] = "They float up. Press as the ring shuts: down, far harder.",
		["upturn.all"] = "All near you floats up. Press: the higher, the harder.",
		["upturn.wind"] = "Thrown up high. Press as the ring shuts: strike them down.",
		["phase.walk"] = "Keep moving: nothing touches you, all you cross is cut.",
		["burnin.stare"] = "Hold it on one foe till it burns white and bursts.",
		["weather.thunder"] = "A black cloud. Strike under it: lightning strikes there too.",
		["weather.fog"] = "A cloud sticks to one foe. Whoever comes near catches it.",
		["scissor.chord"] = "Two blades close. Where they meet, it cuts twice.",
		["pitfall.mire"] = "They sink in. Press: it sets, then breaks. Deeper is harder.",
		["pitfall.well"] = "Far too heavy to move. Press: they fall up, then down.",
		["pitfall.crack"] = "Cracks knock down all near. Press: the ground opens under them.",
		["catcher.hand"] = "All near fly off. Shots stop at your hand: throw them.",
		["catcher.gust"] = "Wind throws them back, and turns shots round for 3 seconds.",
		["overhead.weight"] = "Three weights on one foe, a press each. The third flattens.",
		["overhead.stone"] = "A great stone covers you. Press to fire it.",
		["overhead.arrow"] = "It stays in the sky. Your next hit calls it down.",
		["overhead.rock"] = "It grows up in the sky. Press to let it fall.",
		["cell.ice"] = "Ice closes in on them. Press once it is shut: it shatters.",
		["cell.water"] = "A ball of water carries them where you aim. Press: it bursts.",
		["cell.crystal"] = "Crystal round one foe. Hit it: it keeps all, then bursts.",
		["stormeye.calm"] = "Friends in the ring mend. Foes at its edge burn.",
		["stormeye.fire"] = "Fire all round you, never on you. Press to blow it out.",
		["stormeye.arrows"] = "They rain down all round you, and walk with you.",
	} :: { [string]: string },
	carry = { phase = true } :: { [string]: boolean },
	moves = {
		riptide_lash = "current lash",
		tailwind = "current road",
		weight_magic_lift = "upturn drop",
		hand_of_command_levitate_all = "upturn all",
		mo_sky_falling_wind = "upturn wind",
		phase_step = "phase walk",
		sc_emberwright_furnace_bolt = "burnin stare",
		sc_tempest_weaver_thunderhead = "weather thunder",
		miasma = "weather fog",
		shatter_chord = "scissor chord",
		stone_shaping_mire = "pitfall mire",
		gravity_well = "pitfall well",
		tremor = "pitfall crack",
		hand_of_command_hurl_away = "catcher hand",
		gust_burst = "catcher gust",
		weight_magic_press = "overhead weight",
		stone_shaping_great_stone_shot = "overhead stone",
		sc_marksman_meteor_shot = "overhead arrow",
		meteor = "overhead rock",
		frozen_prison = "cell ice",
		water_prison = "cell water",
		crystal_magic_prison = "cell crystal",
		wt_rod_clear_light = "stormeye calm",
		inferno = "stormeye fire",
		arrow_storm = "stormeye arrows",
	} :: { [string]: string },
}
