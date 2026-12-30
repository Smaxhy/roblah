--[[
	PLAYS OF THE GRAVECALLER (BitLeveling, ORIGINAL): what you do with those you have raised, and with old
	bones. Joined by Hunter/PlaysMagic4; what each does is in server/HunterLive/PlaysGrave, how it looks in
	client/PlayFxGrave. Whoever you raised is in server/HunterLive/Risen: they fight by themselves, and
	these are the orders. None of them needs somebody raised to be worth casting: with nobody there, old
	bones from under the floor do it, for a little less.
]]
local PLAYS: { [string]: any } = {}

-- ══ whom they go for ══
PLAYS.point = {
	name = "Point them out", like = "projectile", dmg = 1.05, timing = "cast", ask = "aim",
	def = {},
	forms = {
		one = { def = { range = 52, width = 3, duration = 6 }, words = "A splinter of bone sticks in the first foe. For six seconds everyone you raised goes for it, and it takes more from all of you." },
		rush = { like = "smite", dmg = 1.2, def = { range = 60, radius = 8, duration = 4, stun = 0.6 }, words = "Point at one foe. Everyone you raised leaves what they are at, comes up out of the floor round it, and strikes at the same time. More of them, more blows." },
	},
}
-- ══ what one of them is good for ══
PLAYS.corpse = {
	name = "One of yours", like = "eruption", dmg = 1.15, timing = "cast", ask = "with one",
	def = {},
	forms = {
		swap = { like = "blink", dmg = 0.8, def = { range = 34, radius = 8 }, words = "Trade places with one you raised, near where you aim. It stands where you were hurt, you stand where it was, and bones burst round you both. Nobody raised? Then you sink, and come up there." },
		burst = { dmg = 1.3, def = { range = 44, radius = 11, delay = 0.45 }, words = "One you raised runs in where you aim, and bursts. The bigger it is, the wider. Its bones crawl back together later." },
		drink = { like = "nova", dmg = 0.6, timing = "again", def = { radius = 18, duration = 5, heals = true, healMul = 0.9, mercy = true }, words = "Drink a little from each one you raised: you and your friends mend. Press: give it back, and they strike faster for a while." },
	},
}
-- ══ old bones ══
PLAYS.bones = {
	name = "Old bones", like = "spikes", dmg = 1.15, timing = "cast", ask = "aim",
	def = {},
	forms = {
		wall = { like = "wall", timing = "again", ask = "between you", def = { range = 14, width = 5, count = 7, duration = 7 }, words = "A fence of ribs as tall as a house comes up in front of you and holds them back. Press: it breaks, and every rib flies at them." },
		hands = { like = "field", dmg = 1.1, timing = "lasts", ask = "group", def = { range = 40, radius = 11, duration = 4 }, words = "Cold hands reach out of the floor and hold everyone there by the feet. They squeeze harder each second." },
		cage = { like = "implode", dmg = 1.25, timing = "again", ask = "group", def = { range = 42, radius = 9, duration = 3 }, words = "Ribs close round a whole group and draw it together. Press, or wait: the cage shuts." },
		coat = { like = "ward", dmg = 0.5, timing = "lasts", ask = "when hit", def = { duration = 9, count = 5, radius = 9 }, words = "Five plates of bone hang on you. Each takes most of one blow, cracks, and flies back at whoever dealt it." },
		hand = { like = "meteor", dmg = 1.35, timing = "again", ask = "press late", def = { range = 46, radius = 15, duration = 2.6, stun = 1 }, words = "A hand as big as a bus comes up under them and lifts them all. Press as it is highest: it turns over and slams. Wait, and it only closes." },
		gate = { like = "legion", dmg = 1.3, timing = "lasts", ask = "aim it", def = { range = 40, width = 7, duration = 6, count = 6 }, words = "A gate of ribs opens behind you. Six times something you have beaten runs out of it where you aim, one kind after another, and what falls to them stands up again." },
	},
}
-- ══ on your feet ══
PLAYS.wake = {
	name = "On your feet", like = "legion", dmg = 1.2, timing = "again", ask = "send them",
	def = {},
	forms = {
		all = { def = { range = 40, radius = 16, duration = 12, count = 3 }, words = "Every grave near you opens: whoever fell here gets up, and three old warriors nobody remembers come with them. Press: all of them rush where you aim." },
		stand = { def = { range = 44, radius = 22, duration = 10, count = 4 }, words = "Nobody stays down. Everyone you raised is whole again, those you lost come back, and for ten seconds all of them strike half as fast again. Press: they rush where you aim." },
	},
}

return {
	plays = PLAYS,
	short = {
		["point.one"] = "Sticks in a foe. Everyone you raised goes for it.",
		["point.rush"] = "Everyone you raised comes up round one foe and strikes.",
		["corpse.swap"] = "Trade places with one you raised. Bones burst round both.",
		["corpse.burst"] = "One you raised runs in and bursts. Bigger ones burst wider.",
		["corpse.drink"] = "Drink from your raised to mend. Press: give it back.",
		["bones.wall"] = "A fence of ribs holds them. Press: every rib flies.",
		["bones.hands"] = "Cold hands hold them by the feet and squeeze.",
		["bones.cage"] = "Ribs pull a group together. Press: the cage shuts.",
		["bones.coat"] = "Five plates. Each takes a blow and flies back.",
		["bones.hand"] = "A giant hand lifts them. Press at the top: it slams.",
		["bones.gate"] = "Six of what you have beaten run out where you aim.",
		["wake.all"] = "Everyone fallen here gets up, and three more. Press: rush.",
		["wake.stand"] = "All your raised, whole and faster. Press: they rush.",
	} :: { [string]: string },
	carry = { ["wake"] = true } :: { [string]: boolean },
	moves = {
		sc_gravecaller_bone_splinter = "point one",
		sc_gravecaller_trade_places = "corpse swap",
		sc_gravecaller_bone_wall = "bones wall",
		sc_gravecaller_cold_hands = "bones hands",
		sc_gravecaller_bone_coat = "bones coat",
		sc_gravecaller_open_graves = "wake all",
		sc_gravecaller_burst_bones = "corpse burst",
		sc_gravecaller_last_breath = "corpse drink",
		sc_gravecaller_rib_cage = "bones cage",
		sc_gravecaller_buried_hand = "bones hand",
		sc_gravecaller_point_the_way = "point rush",
		sc_gravecaller_gate_of_bones = "bones gate",
		sc_gravecaller_nobody_stays_down = "wake stand",
	} :: { [string]: string },
}
