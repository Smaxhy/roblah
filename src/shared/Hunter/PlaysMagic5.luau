--[[
	PLAYS OF SHOT AND SPELL, a third part (BitLeveling, ORIGINAL): what the last plain spells and shots
	became. Joined by Hunter/PlaysMagic; what each does is in server/HunterLive/PlaysMagic5, how it looks in
	client/PlayFxMagic5.
]]
local PLAYS: { [string]: any } = {}

-- ══ at a run ══
PLAYS.tread = {
	name = "At a run", like = "haste", dmg = 1.1, timing = "again", ask = "run",
	def = {},
	forms = {
		boom = { like = "shockwave", ask = "run up", def = { radius = 14, duration = 4 }, words = "You run faster and faster, and sound piles up in front of you. Press: it breaks, the louder the faster you were, and everything flies off." },
		lances = { like = "storm", timing = "lasts", ask = "run sides", def = { range = 22, width = 2.4, duration = 3.6 }, words = "Run, and lances of wind fly out on both sides of you, two at every few steps, at whoever is there. Stand still and they go where you look." },
	},
}
-- ══ tied together ══
PLAYS.bundle = {
	name = "Tied together", like = "chain", dmg = 1.15, timing = "again", ask = "tied",
	def = {},
	forms = {
		cord = { ask = "tied drag", def = { range = 34, radius = 13, duration = 2.6 }, words = "The cord wraps one foe, then pulls in the next one beside it, and the next. Press: the whole bundle is dragged to you." },
	},
}
-- ══ set alight ══
PLAYS.kindle = {
	name = "Set alight", like = "projectile", dmg = 1.05, timing = "press", ask = "alight twice",
	def = {},
	forms = {
		ball = { def = { range = 60, splash = 6.5, speed = 95 }, words = "It bursts and sets them alight. Hit one that burns already: it blows up, and lights everyone round it." },
	},
}
-- ══ two sounds that cross ══
PLAYS.crossing = {
	name = "Where they cross", like = "wave", dmg = 1.1, timing = "lasts", ask = "stand opposite",
	def = {},
	forms = {
		notes = { def = { range = 36, radius = 17, duration = 2.6 }, words = "A second note stands behind your foe. Three times rings go out from it and from you; where they meet it grinds. Keep the foe between the two." },
	},
}
-- ══ pushed off, and called back ══
PLAYS.shove = {
	name = "Push and pull", like = "cone", dmg = 1.1, timing = "again", ask = "push pull",
	def = {},
	forms = {
		push = { def = { range = 17, radius = 7, duration = 2.6 }, words = "Everything in front of you flies back; into a wall or each other it hurts again. Press: they all come back, into one heap." },
	},
}
-- ══ a weak spot shows ══
PLAYS.weakspot = {
	name = "A weak spot shows", like = "curse", dmg = 1.15, timing = "lasts", ask = "blow on lit",
	def = {},
	forms = {
		eye = { def = { range = 34, radius = 26, duration = 7, buffs = "dmg", buffMul = 0.45 }, words = "Everything slows down. A light shows one foe's weak spot: hit that foe and it is struck there too, and the light jumps on." },
	},
}
-- ══ round and round ══
PLAYS.circler = {
	name = "Round and round", like = "orbit", dmg = 1.1, timing = "again", ask = "send on",
	def = {},
	forms = {
		ring = { def = { range = 40, radius = 22, duration = 2.6 }, words = "The ring circles the foe it hits, cutting all the while. Press: it goes on to the next. At the end it comes back to you." },
	},
}
-- ══ tap, tap, and all of them ══
PLAYS.taps = {
	name = "Tap, tap, all of them", like = "smite", dmg = 1.0, timing = "press", ask = "third tap",
	def = {},
	forms = {
		rod = { def = { range = 34, radius = 5, duration = 7 }, words = "Tap the ground: light falls on one foe and stays over it. Tap again: on the next one. The third tap lights all of them once more." },
	},
}
-- ══ on your knees ══
PLAYS.kneel = {
	name = "On your knees", like = "curse", dmg = 1.1, timing = "again", ask = "point three",
	def = {},
	forms = {
		decree = { def = { range = 36, radius = 6, duration = 3 }, words = "Point at a foe: it kneels. Press and point at the next, and one more. Then the great sceptre comes down on all who kneel." },
	},
}
-- ══ a glass of sand ══
PLAYS.turnover = {
	name = "A glass of sand", like = "storm", dmg = 1.05, timing = "again", ask = "turn late",
	def = {},
	forms = {
		glass = { def = { range = 40, radius = 7, duration = 2.6 }, words = "A great glass stands over them, and sand runs down and buries their legs. Press to turn it: all that ran through falls on them at once. The later, the more." },
	},
}

return {
	plays = PLAYS,
	short = {
		["tread.boom"] = "Run: you go faster and faster. Press: it breaks.",
		["tread.lances"] = "Run: lances of wind fly out on both sides.",
		["bundle.cord"] = "Ties them together one by one. Press: drags them to you.",
		["kindle.ball"] = "Sets alight. Hit one that burns: it blows up.",
		["crossing.notes"] = "Rings from you and from behind them. Where they meet it grinds.",
		["shove.push"] = "All before you fly back. Press: back they come, in a heap.",
		["weakspot.eye"] = "All slow down. Hit the lit one: it hurts far more.",
		["circler.ring"] = "The ring circles one foe. Press: on to the next.",
		["taps.rod"] = "Lights one foe. The third tap lights all of them.",
		["kneel.decree"] = "Point: a foe kneels. Up to three. Then the sceptre falls.",
		["turnover.glass"] = "Sand buries them. Press late: it all falls at once.",
	},
	carry = {},
	-- which moves are which
	moves = {
		sonic_boom = "tread boom",
		mo_sky_gale_lances = "tread lances",
		wx_bolas_tangle = "bundle cord",
		fireball = "kindle ball",
		dissonance = "crossing notes",
		hand_of_command_push = "shove push",
		eagle_eye = "weakspot eye",
		wa_chakram_ring = "circler ring",
		wa_rod_tap = "taps rod",
		wx_scepter_royal_decree = "kneel decree",
		wx_hourglass_falling_sand = "turnover glass",
	},
}
