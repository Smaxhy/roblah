--[[
	PLAYS OF SHOT AND SPELL: the great ones of the subclasses and the Monarchs' pupils (BitLeveling, ORIGINAL).
	Each for a name that promised more than it did: a mountain that falls and stays, a sky that strikes whoever
	moves, an arrow that goes once round the world. Joined by Hunter/PlaysMagic; what each does is in
	server/HunterLive/PlaysMagic8, how it looks in client/PlayFxMagic8 and client/UltFx.
]]
local PLAYS: { [string]: any } = {}

-- ══ a mountain ══
PLAYS.mountain = {
	name = "A mountain", like = "meteor", dmg = 1.05, timing = "again", ask = "drop, then break",
	def = {},
	forms = {
		falls = { def = { range = 42, radius = 8.5, duration = 4 }, words = "A mountain hangs in the sky and its shadow goes where you aim. Press: it falls, and stands there. Press again: it breaks apart over everyone round it." },
	},
}
-- ══ whoever moves is struck ══
PLAYS.whitesky = {
	name = "Whoever moves is struck", like = "pillar", dmg = 1.05, timing = "again", ask = "keep them moving",
	def = {},
	forms = {
		movers = { def = { range = 40, radius = 10, duration = 4.5 }, words = "The sky turns white. It strikes every foe that moves, and every foe you hit. Press: all of it comes down at once." },
	},
}
-- ══ drawn from star to star ══
PLAYS.constellation = {
	name = "Drawn from star to star", like = "barrage", dmg = 1.05, timing = "again", ask = "place five stars",
	def = {},
	forms = {
		draw = { def = { range = 42, radius = 9, count = 5, duration = 4.5 }, words = "Each press puts a star where you aim, five in all. Lines join them, and the whole picture falls on everyone inside it. The more it holds, the better you drew." },
	},
}
-- ══ a page as big as a house ══
PLAYS.leafpage = {
	name = "A page as big as a house", like = "meteor", dmg = 1.05, timing = "again", ask = "steer it down",
	def = {},
	forms = {
		falls = { def = { range = 42, radius = 8.5, duration = 1.9 }, words = "A page of light floats down like a leaf; steer it with your aim. Whoever it lands on is stuck to it. Press: the page turns, and throws them all where you look." },
	},
}
-- ══ two suns ══
PLAYS.twinsuns = {
	name = "Two suns", like = "meteor", dmg = 1.05, timing = "again", ask = "press as they meet",
	def = {},
	forms = {
		meet = { def = { range = 42, radius = 8.5, width = 4.5, duration = 2.2 }, words = "Two suns roll in from both sides and push everyone together between them. Press just as they meet: they burst far harder." },
	},
}
-- ══ pump ══
PLAYS.bellows = {
	name = "Pump the bellows", like = "cone", dmg = 1.05, timing = "again", ask = "pump five times",
	def = {},
	forms = {
		pump = { def = { range = 26, width = 7, count = 5, duration = 5 }, words = "Great bellows stand behind you. Every press blows fire down your aim, each longer and hotter than the last. The fifth is white." },
	},
}
-- ══ once round the world ══
PLAYS.horizon = {
	name = "Once round the world", like = "piercer", dmg = 1.05, timing = "again", ask = "wait, and line up",
	def = {},
	forms = {
		crosses = { def = { range = 60, width = 4, duration = 2.4 }, words = "Your arrow flies past the horizon and once round the world. It comes back from behind you, as long as a street, and goes where you look. Press to call it sooner; the longer it flew, the harder." },
	},
}
-- ══ the sky cracks ══
PLAYS.skycrack = {
	name = "The sky cracks", like = "volley", dmg = 1.05, timing = "again", ask = "three into the sky",
	def = {},
	forms = {
		shards = { def = { range = 42, radius = 9, count = 3, duration = 4 }, words = "You shoot at the sky, and it cracks. Lightning falls through the crack where you aim. The third shot breaks the sky, and its pieces come down on all of them." },
	},
}
-- ══ eight, and the ninth ══
PLAYS.ninth = {
	name = "Eight, and the ninth", like = "piercer", dmg = 1.05, timing = "again", ask = "aim all eight",
	def = {},
	forms = {
		spear = { def = { range = 46, radius = 7, count = 8, duration = 4 }, words = "Eight spears of lightning fly where you aim, and stay stuck. The ninth sets off every one of them. The more a foe carries, the harder it is hit." },
	},
}
-- ══ a crown that closes ══
PLAYS.icecrown = {
	name = "A crown that closes", like = "nova", dmg = 1.05, timing = "again", ask = "press: tighter",
	def = {},
	forms = {
		closes = { def = { radius = 9.5, count = 2, duration = 5 }, words = "Points of ice stand up all round, and nobody gets out. Press: the crown closes in, twice. Press again: it bursts, and throws them all away." },
	},
}
-- ══ you lead the wind ══
PLAYS.gusts = {
	name = "You lead the wind", like = "wave", dmg = 1.05, timing = "again", ask = "press: a new way",
	def = {},
	forms = {
		turn = { def = { range = 40, radius = 9.5, count = 4, duration = 5 }, words = "A great gust throws all of them where you look. Press: another, the way you look now, four in all. Thrown into a wall or into each other hurts more." },
	},
}
-- ══ between you and the spear ══
PLAYS.spearline = {
	name = "Between you and the spear", like = "piercer", dmg = 1.05, timing = "again", ask = "keep them between",
	def = {},
	forms = {
		between = { def = { range = 42, width = 2.6, radius = 4, duration = 5 }, words = "The spear stands where you threw it, and lightning runs between it and you. Move so that they are in it. Press: it flies back to your hand, through all of them." },
	},
}

return {
	plays = PLAYS,
	short = {
		["mountain.falls"] = "A mountain follows your aim. Press: it falls. Again: it breaks.",
		["whitesky.movers"] = "The sky strikes whoever moves or is hit. Press: all at once.",
		["constellation.draw"] = "Each press sets a star. Five make a picture, and it falls.",
		["leafpage.falls"] = "Steer a page down on them. Press: it turns and throws them.",
		["twinsuns.meet"] = "Two suns roll together. Press just as they meet.",
		["bellows.pump"] = "Every press blows fire, each longer. The fifth is white.",
		["horizon.crosses"] = "It flies round the world and comes from behind you.",
		["skycrack.shards"] = "Three shots at the sky. The third breaks it over them.",
		["ninth.spear"] = "Eight spears stick where you aim. The ninth sets them off.",
		["icecrown.closes"] = "Ice shuts them in. Press: tighter, tighter, then it bursts.",
		["gusts.turn"] = "Four gusts, one a press. Each throws them where you look.",
		["spearline.between"] = "Lightning runs from you to your spear. Press: it comes back.",
	},
	carry = {},
	-- (which moves are which: Hunter/MovePlays)
	moves = {},
}
