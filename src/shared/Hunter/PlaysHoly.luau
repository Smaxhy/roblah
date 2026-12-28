--[[
	PLAYS OF LIGHT (BitLeveling, ORIGINAL): lanterns, a sun, wings, a seed, an orchard. Joined by
	Hunter/PlaysMagic4; what each does is in server/HunterLive/PlaysHoly, how it looks in client/PlayFxHoly.
	Each of them stands somewhere and holds something: go there, stand under it, take it, or let it all go.
]]
local PLAYS: { [string]: any } = {}

PLAYS.lantern = {
	name = "Lanterns", like = "field", dmg = 1, timing = "again", ask = "walk under it",
	def = { mercy = true, heals = true },
	forms = {
		stand = { def = { healMul = 0.75, duration = 8, range = 32, radius = 12, count = 3 }, words = "A tall lantern stands where you aim and burns the foes round it. Walk under it to take a flame: it mends, and your next blows burn. Press: all it has left goes out at once." },
		road = { like = "dash", ask = "walk back", def = { healMul = 0.7, duration = 6, range = 25, radius = 5, count = 5 }, words = "You run, and lanterns light up behind you. Whoever walks through one takes its light: friends heal, foes burn. Press: all that still burn go off together." },
	},
}
PLAYS.sun = {
	name = "The sun", like = "field", dmg = 1.1, timing = "again", ask = "keep it on them",
	def = {},
	forms = {
		noon = { def = { duration = 5, range = 42, radius = 9, speed = 13 }, words = "A small sun hangs where you aim, and follows your aim. The longer a foe stands under it, the hotter it gets. Press: it falls on them." },
		dawn = { timing = "lasts", ask = "press at noon", def = { mercy = true, heals = true, healMul = 0.6, duration = 6, radius = 52, range = 70 }, words = "The sun comes up over the whole field. Its first light burns foes and mends friends. Press as the ring closes: noon, and all of it is far stronger." },
		hymn = { like = "renew", timing = "again", ask = "don't strike", def = { mercy = true, heals = true, duration = 8, range = 40, radius = 14 }, words = "A little sun grows over you while you don't strike, and mends your team. Your first blow sends it at that foe: the longer you waited, the harder." },
	},
}
PLAYS.grace = {
	name = "Wings over you all", like = "renew", dmg = 0.8, timing = "lasts", ask = "fold them",
	def = { mercy = true, heals = true },
	forms = {
		wings = { def = { duration = 6, radius = 22 }, words = "Huge wings open over your team. While they are open, no blow can bring anyone under them down. Press: they beat once, throw foes off and mend everyone." },
	},
}
PLAYS.rebirth = {
	name = "A seed of light", like = "renew", dmg = 0.9, timing = "lasts", ask = "wait inside",
	def = { mercy = true, heals = true },
	forms = {
		seed = { def = { duration = 3.4, radius = 22 }, words = "You fold into a seed of light, and blows only feed it. Wait inside, then press: you rise with wings, the fallen get up, and everyone heals. The longer, the more." },
	},
}
PLAYS.orchard = {
	name = "An orchard", like = "field", dmg = 0.9, timing = "lasts", ask = "pick the fruit",
	def = { mercy = true, heals = true },
	forms = {
		grove = { def = { guards = true, shelter = true, duration = 10, radius = 19, count = 7 }, words = "An orchard grows round you, and softens blows. Its fruit turns gold: walk to one and eat, whoever is there first. Press: every ripe fruit falls, to the hurt and onto foes." },
	},
}

return {
	plays = PLAYS,
	short = {
		["lantern.stand"] = "Walk under it: it mends, and your blows burn. Press: it bursts.",
		["lantern.road"] = "Lanterns behind you. Walk through one to take its light.",
		["sun.noon"] = "A sun follows your aim, hotter all the time. Press: it falls.",
		["sun.dawn"] = "The sun comes up over the field. Press at noon.",
		["sun.hymn"] = "It grows while you don't strike. Your first blow sends it.",
		["grace.wings"] = "Under these wings nobody falls. Press: they beat once.",
		["rebirth.seed"] = "Wait inside the seed, then rise. The longer, the more.",
		["orchard.grove"] = "Fruit turns gold: walk to one. Press: it all falls.",
	} :: { [string]: string },
	carry = { sun = true, lantern = true } :: { [string]: boolean },
	moves = {
		sc_exorcist_sanctum_field = "lantern stand",
		sc_exorcist_noon = "sun noon",
		sc_exorcist_radiant_dawn = "sun dawn",
		sc_exorcist_dawn_hymn = "sun hymn",
		grace = "grace wings",
		rebirth = "rebirth seed",
		evergreen_sanctum = "orchard grove",
		wx_censer_lantern_road = "lantern road",
	} :: { [string]: string },
}
