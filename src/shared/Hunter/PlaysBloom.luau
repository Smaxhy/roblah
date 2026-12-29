--[[
	PLAYS OF WHAT GROWS (BitLeveling, ORIGINAL): the Lifebinder's, and the great heals of every Healer.
	Joined by Hunter/PlaysMagic4; what each does is in server/HunterLive/PlaysBloom, how it looks in
	client/PlayFxBloom. An ultimate here is one long thing with a build-up, a peak and what it leaves, and
	you have a hand in when the peak comes.
]]
local PLAYS: { [string]: any } = {}

-- ══ beds of flowers: each new one sets off all that stand ══
PLAYS.bed = {
	name = "Beds of flowers", like = "nova", dmg = 1.15, timing = "press", ask = "lay out",
	def = { mercy = true, heals = true, healMul = 0.85 },
	forms = {
		again = { def = { range = 30, radius = 7, duration = 9 }, words = "Flowers burst out where you aim and stay there as a bed. Do it again and every bed you have, three at most, bursts once more." },
	},
}
-- ══ a road that takes you along ══
PLAYS.grove = {
	name = "A road of flowers", like = "wave", dmg = 1.2, timing = "again", ask = "ride and wait",
	def = { mercy = true, heals = true },
	forms = {
		road = { def = { range = 34, width = 5, duration = 6, healMul = 0.9 }, words = "A road of flowers runs out and takes you to its end. Friends on it run, and mend with every step; foes on it are tangled. Press: the whole road blooms." },
	},
}
-- ══ winter, thaw, spring ══
PLAYS.season = {
	name = "The year goes by", like = "cleanse", dmg = 1.5, timing = "lasts", ask = "three times",
	def = { mercy = true, heals = true },
	forms = {
		year = { def = { radius = 24, duration = 7.4 }, words = "Winter falls over the whole field and holds them fast. Then the thaw washes them off, and spring comes: everything blooms, everyone mends, whoever fell gets up. Press to bring on the next." },
	},
}
-- ══ a bud as tall as a house ══
PLAYS.bud = {
	name = "One great bud", like = "cataclysm", dmg = 1, timing = "lasts", ask = "feed it",
	def = { mercy = true, heals = true },
	forms = {
		world = { def = { range = 40, radius = 25, duration = 5.5, healMul = 1 }, words = "A bud as tall as a house comes up, and its roots hold everyone round it. It drinks from them, and from every blow you land there. Press, or let it open by itself: the fuller, the greater the flower." },
	},
}
-- ══ three trees, and what is between them ══
PLAYS.forest = {
	name = "Three trees", like = "renew", dmg = 1.5, timing = "lasts", ask = "close it in",
	def = { mercy = true, heals = true, healMul = 0.75 },
	forms = {
		wake = { def = { range = 34, radius = 12, duration = 10 }, words = "A great tree stands up where you aim. Press twice more for two others: when three stand, all the ground between them wakes. Friends by a tree keep mending." },
	},
}
-- ══ in, and out ══
PLAYS.gale = {
	name = "One great breath", like = "cleanse", dmg = 1.6, timing = "lasts", ask = "hold breath",
	def = { mercy = true, heals = true },
	forms = {
		breath = { def = { radius = 28, duration = 7.5 }, words = "You breathe in, and everything leans toward you. Hold it as long as you dare, then press and breathe out: a gale of petals over the whole field. Friends mend and get up, foes are blown away." },
	},
}
-- ══ a place to come back to ══
PLAYS.second = {
	name = "Back to where you stood", like = "motes", dmg = 1.2, timing = "lasts", ask = "undo",
	def = { mercy = true, heals = true },
	forms = {
		chance = { def = { radius = 27, duration = 8 }, words = "Everyone near leaves a light where they stand. Whoever would fall in the next eight seconds is back at their light instead, once. Press: you go back to yours, and all of you mend." },
	},
}
-- ══ a cup over the field ══
PLAYS.chalice = {
	name = "The cup", like = "motes", dmg = 1.6, timing = "lasts", ask = "fill it",
	def = { mercy = true, heals = true },
	forms = {
		font = { def = { radius = 21, duration = 7 }, words = "A cup of light as big as a room hangs over you. Every blow you land fills it. Press and it tips over: light pours out over everyone, and the fallen stand up. The fuller, the more." },
	},
}

return {
	plays = PLAYS,
	short = {
		["bed.again"] = "A bed of flowers. Each new one sets off all that stand.",
		["grove.road"] = "A road takes you along, and mends friends. Press: it blooms.",
		["season.year"] = "Winter, thaw, spring: held, washed off, and all of you mend.",
		["bud.world"] = "A great bud drinks from foes and your blows. Press: it opens.",
		["forest.wake"] = "Press for each of three trees. Between them the ground wakes.",
		["gale.breath"] = "Breathe in, hold it, press: a gale of petals mends all.",
		["second.chance"] = "Whoever would fall is back at their light instead. Once.",
		["chalice.font"] = "Your blows fill a great cup. Press: it pours over all.",
	} :: { [string]: string },
	carry = {} :: { [string]: boolean },
	moves = {
		sc_lifebinder_bloom_burst = "bed again",
		sc_lifebinder_grove_road = "grove road",
		sc_lifebinder_second_spring = "season year",
		sc_lifebinder_world_bloom = "bud world",
		sc_lifebinder_forest_wakes = "forest wake",
		mo_bloom_breath_of_spring = "gale breath",
		second_chance = "second chance",
		mending_arts_second_life = "chalice font",
	} :: { [string]: string },
}
