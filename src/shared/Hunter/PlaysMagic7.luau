--[[
	PLAYS OF SHOT AND SPELL: the great spells of the schools (BitLeveling, ORIGINAL). A flood that floods, a
	storm of snow you turn, a mountain of ice to stand on: each for one name everybody knows, that had been a
	small skill made bigger. Joined by Hunter/PlaysMagic; what each does is in server/HunterLive/PlaysMagic7,
	how it looks in client/PlayFxMagic7 and client/UltFx.
]]
local PLAYS: { [string]: any } = {}

-- ══ the water rises ══
PLAYS.flood = {
	name = "The water rises", like = "wave", dmg = 1.05, timing = "again", ask = "let it rise",
	def = {},
	forms = {
		drain = { def = { range = 40, radius = 8, duration = 4.5 }, words = "The water rises over the whole field. Foes float and can't walk, you swim fast. Press: it all runs down one hole where you aim, and takes them with it. The higher the water, the harder." },
	},
}
-- ══ a storm of snow ══
PLAYS.whiteout = {
	name = "A storm that freezes", like = "storm", dmg = 1.05, timing = "again", ask = "turn the wind",
	def = {},
	forms = {
		drift = { def = { range = 38, radius = 8.5, duration = 5 }, words = "The snow blows where you look, and pushes them along. Whoever is in it long enough freezes solid. Press: one great gust breaks all the ice." },
	},
}
-- ══ up on the ice ══
PLAYS.icepeak = {
	name = "Up on the ice", like = "nova", dmg = 1.05, timing = "again", ask = "aim down",
	def = {},
	forms = {
		slides = { def = { radius = 10, width = 4, duration = 5, count = 3 }, words = "A peak of ice lifts you out of reach. Press, three times: an avalanche rolls down where you look and buries them. Then the whole peak breaks." },
	},
}
-- ══ one sets off the next ══
PLAYS.runes = {
	name = "One sets off the next", like = "smite", dmg = 1.05, timing = "again", ask = "strike one",
	def = {},
	forms = {
		chain = { def = { range = 40, radius = 8.5, jump = 11, duration = 6 }, words = "A rune burns over every foe there. Hit one: it goes off and sets off those near it, each harder than the last. Press: all of them, now." },
	},
}
-- ══ three circles behind you ══
PLAYS.circles = {
	name = "Three circles behind you", like = "lance", dmg = 1.05, timing = "again", ask = "use skills",
	def = {},
	forms = {
		behind = { def = { range = 44, width = 3, radius = 5, duration = 6 }, words = "Three great circles open behind you. Every blow and every skill of yours comes out of them as well. Press: all three fire as one." },
	},
}
-- ══ on thin ice ══
PLAYS.rink = {
	name = "On thin ice", like = "field", dmg = 1.05, timing = "again", ask = "skate past",
	def = {},
	forms = {
		skate = { def = { radius = 8, duration = 5.5 }, words = "The floor turns to ice. You skate, they slip. Skate past one and it slides off, into the others. Press: the ice breaks under them all." },
	},
}
-- ══ it strikes you, and you don't mind ══
PLAYS.liverod = {
	name = "It strikes you, and leaps on", like = "nova", dmg = 1.05, timing = "again", ask = "run at them",
	def = {},
	forms = {
		storm = { def = { radius = 7.5, duration = 5 }, words = "Lightning strikes you again and again. It does you no harm: it leaps on to all who are near. Run into them. Press: the great bolt." },
	},
}
-- ══ what falls stays, and joins ══
PLAYS.pools = {
	name = "Pools that join", like = "rain", dmg = 1.05, timing = "again", ask = "let them join",
	def = {},
	forms = {
		join = { def = { range = 36, radius = 8.5, duration = 5 }, words = "Green rain falls on them, and every drop leaves a pool. Pools that touch become one, and a big one bites harder. Press: all of them boil over." },
	},
}

return {
	plays = PLAYS,
	short = {
		["flood.drain"] = "The water lifts them. Press: down the drain they go.",
		["whiteout.drift"] = "Snow blows where you look and freezes them. Press: a gust.",
		["icepeak.slides"] = "Up on a peak of ice. Press: an avalanche, three times.",
		["runes.chain"] = "A rune on each. Hit one: it sets off the others.",
		["circles.behind"] = "Three circles copy your blows and skills. Press: fire.",
		["rink.skate"] = "The floor is ice. Skate past them: they slide off.",
		["liverod.storm"] = "Lightning strikes you and leaps to all near. Run in.",
		["pools.join"] = "Each drop leaves a pool. Press: all of them boil over.",
	},
	carry = {},
	-- (which moves are which: Hunter/MovePlays)
	moves = {},
}
