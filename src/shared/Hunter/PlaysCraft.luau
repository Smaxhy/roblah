--[[
	PLAYS EVERY HUNTER CAN LEARN (BitLeveling, ORIGINAL): quick heels, mana over the skin, a dare, stone that
	grows while you stand, a bubble to give away, a hammer to keep the beat of, a long walk. Joined by
	Hunter/PlaysMagic4; what each does is in server/HunterLive/PlaysCraft, how it looks in client/PlayFxCraft.
]]
local PLAYS: { [string]: any } = {}

PLAYS.heels = {
	name = "Quick heels", like = "blink", dmg = 1.2, timing = "again", ask = "as a blow comes",
	def = {},
	forms = {
		nick = { def = { duration = 1.3, range = 21, radius = 6 }, words = "You are gone, and there where you aim. A blow that comes in that moment hits air: you get MP back, and your next blow lands twice. Press: back again." },
		far = { like = "haste", ask = "run first", def = { duration = 7, range = 15, width = 4, radius = 6, count = 5 }, words = "You run far faster. The farther you run, the harder your next blow: up to five gusts of wind. Press: one burst of speed, through whoever is ahead." },
	},
}

return {
	plays = PLAYS,
	forms = {
		["poise.skin"] = { like = "ward", timing = "again", ask = "mind your MP", def = { shelter = true, guards = true, duration = 8, radius = 9, count = 4 }, words = "Your mana lies over your skin: blows cost MP, not Health. Press: it bursts off you, harder for every blow it took." },
		["poise.dare"] = { like = "taunt", timing = "again", ask = "at low Health", def = { shelter = true, guards = true, duration = 5.5, radius = 14 }, words = "You dare every foe near to come at you. The less Health you have left, the less their blows take, and the harder you hit back. Press: a roar throws them off." },
		["poise.calm"] = { like = "ward", timing = "again", ask = "stand still", def = { shelter = true, guards = true, duration = 10, radius = 8, count = 5 }, words = "Stand still, and stone grows over you, layer by layer. Each layer takes a blow. Press: all of it flies off, at everyone near." },
		["dome.bubble"] = { like = "dome", timing = "again", ask = "friend or foe", def = { shelter = true, guards = true, allies = true, duration = 6, range = 26, radius = 7, count = 2 }, words = "A bubble for whoever you aim at. A friend is safe in it for three blows; a foe is shut in. At its end it bursts. Press: one more." },
		["pace.forge"] = { like = "smite", timing = "lasts", ask = "hammer", def = { duration = 5, range = 34, radius = 12, count = 3 }, words = "An anvil of light under your foe, and a huge hammer over it. Press as the ring closes, three times. The better you keep the beat, the harder the master blow." },
		["pace.walk"] = { like = "renew", timing = "again", ask = "don't stop", def = { mercy = true, heals = true, duration = 10, radius = 10, count = 10 }, words = "Keep walking: every few steps close your wounds a bit more, and those of whoever walks near you. Stand still and you start over. Press: rest, and take it all at once." },
	} :: { [string]: any },
	short = {
		["heels.nick"] = "Gone, and there. A blow in that moment hits air.",
		["heels.far"] = "The farther you run, the harder your next blow.",
		["poise.skin"] = "Blows cost MP, not Health. Press: it bursts off you.",
		["poise.dare"] = "All come at you. The lower your Health, the harder you hit back.",
		["poise.calm"] = "Stand still: stone grows over you. Press: it flies off.",
		["dome.bubble"] = "A friend is safe in it, a foe is shut in. Press: one more.",
		["pace.forge"] = "Three hammer strokes on the beat, then the master blow.",
		["pace.walk"] = "Keep walking and your wounds close. Press: rest.",
	} :: { [string]: string },
	carry = { heels = true } :: { [string]: boolean },
	moves = {
		blink = "heels nick",
		swift_feet = "heels far",
		mana_armour = "poise skin",
		challenge = "poise dare",
		tq_unhurried = "poise calm",
		mana_barrier = "dome bubble",
		forge_dance_masterwork = "pace forge",
		tq_shift_workers_pace = "pace walk",
	} :: { [string]: string },
}
