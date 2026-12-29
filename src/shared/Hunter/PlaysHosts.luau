--[[
	PLAYS OF WHOM YOU CALL (BitLeveling, ORIGINAL): a knight, a walking tree, a stag, four beasts, riders, a
	host. Joined by Hunter/PlaysMagic4; what each does is in server/HunterLive/PlaysHosts, how it looks in
	client/PlayFxHosts (bodies out of client/CalledBodies). None of them just stands there and hits: each does
	what you tell it, when you tell it.
]]
local PLAYS: { [string]: any } = {}

-- ══ somebody at your side ══
PLAYS.squire = {
	name = "At your side", like = "construct", dmg = 1.15, timing = "lasts", ask = "together",
	def = {},
	forms = {
		knight = { timing = "again", ask = "strike together", def = { duration = 12, range = 28, radius = 7, count = 3 }, words = "A knight walks at your side and strikes with every skill you use. Press: he leaps where you aim, three times." },
		warden = { timing = "again", ask = "guard together", def = { mercy = true, heals = true, healMul = 0.9, duration = 14, range = 20, radius = 7, count = 3 }, words = "A walking tree steps in front of three blows meant for you or a friend, and hits back. Press, twice: its roots hold foes where you aim, and mend friends." },
		stag = { ask = "turn it", def = { duration = 9, range = 40, width = 5, radius = 17, speed = 62, count = 4 }, words = "A giant stag charges and bends toward your aim. Press to wheel it round. After four charges it rears, and the ground jumps." },
		court = { ask = "in order", def = { duration = 14, range = 40, width = 6, radius = 15 }, words = "Wolf, bear, hawk and stag stand round you. A press each: the wolf drives them together, the bear stomps, the hawk dives on the strongest, and all four charge." },
	},
}
-- ══ they march ══
PLAYS.march = {
	name = "They march", like = "legion", dmg = 1.15, timing = "lasts", ask = "lead",
	def = {},
	forms = {
		riders = { like = "wave", timing = "again", ask = "ride", def = { range = 25, width = 5.5, radius = 6, duration = 1.7 }, words = "Five riders drive everything ahead of them into one heap, and ride it down. Press: you ride with them." },
		column = { ask = "walk behind", def = { duration = 9, range = 36, width = 7, radius = 9 }, words = "Eight walk in front of you and push foes back. Behind them you are safer. Press: they charge." },
		waves = { ask = "send ranks", def = { duration = 8, range = 40, width = 5, radius = 20, count = 5 }, words = "A gate opens behind you. Rank after rank marches where you aim, and strikes harder for every foe that falls. Press: the rest go all at once." },
		banner = { timing = "again", ask = "gather them", def = { duration = 12, range = 36, width = 6.5, radius = 14, count = 8, buffs = "dmg" }, words = "You plant a banner as tall as a house. Every blow you land brings one more knight to it, up to eight, and whoever stands by it hits harder. Press: all of them charge where you aim." },
	},
}

return {
	plays = PLAYS,
	short = {
		["squire.knight"] = "A knight strikes with your skills. Press: he leaps where you aim.",
		["squire.warden"] = "A tree takes three blows for you. Press: its roots mend.",
		["squire.stag"] = "A giant stag charges. Press to wheel it, four times.",
		["squire.court"] = "Four beasts, a press each: gather, stomp, dive, charge.",
		["march.riders"] = "Riders drive foes into one heap. Press to ride along.",
		["march.column"] = "Eight walk before you and shield you. Press: they charge.",
		["march.banner"] = "Each blow brings a knight to your banner. Press: all charge.",
		["march.waves"] = "Rank after rank marches where you aim. Press: all at once.",
	} :: { [string]: string },
	carry = { ["squire"] = true } :: { [string]: boolean },
	moves = {
		sc_beastcaller_knight_call = "squire knight",
		mo_bloom_spring_guardian = "squire warden",
		sc_beastcaller_great_stag = "squire stag",
		sc_beastcaller_wild_court = "squire court",
		mo_host_vanguard_riders = "march riders",
		sc_beastcaller_the_host_marches = "march column",
		mo_host_marching_host = "march waves",
	} :: { [string]: string },
}
