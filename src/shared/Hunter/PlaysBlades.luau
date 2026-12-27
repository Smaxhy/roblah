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
		["catch.spear"] = "It sticks behind them. Pull it out: the floor bursts up.",
	} :: { [string]: string },
	carry = { opening = true, stowaway = true, catch = true } :: { [string]: boolean },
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
	} :: { [string]: string },
}
