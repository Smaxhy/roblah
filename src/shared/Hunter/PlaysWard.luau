--[[
	PLAYS THAT STAND BEFORE OTHERS (BitLeveling, ORIGINAL): a wall that turns with you, a round to walk, a move
	made of your last three, and what hangs over a team or fills in your hand. Joined by Hunter/PlaysMagic4;
	what each does is in server/HunterLive/PlaysWard, how it looks in client/PlayFxWard.
]]
local PLAYS: { [string]: any } = {}

PLAYS.signature = {
	name = "All that you are", like = "nova", dmg = 1.05, timing = "lasts", ask = "after three skills",
	def = {},
	forms = {
		three = { def = { duration = 3, radius = 20, count = 3 }, words = "Your last three skills step out of you as three shapes of light, and each strikes once more. Then all of it goes outward at once. Press: now." },
	},
}

return {
	plays = PLAYS,
	forms = {
		["poise.front"] = { like = "taunt", timing = "again", ask = "stay behind it", def = { shelter = true, guards = true, allies = true, duration = 6, radius = 15, width = 7, range = 17 }, words = "A wall of shields stands in front of you and turns with you. Foes near come at you; whoever is behind it takes far less. Press: the wall runs forward and shoves them all." },
		["street.rounds"] = { like = "renew", timing = "again", ask = "pass each of them", def = { mercy = true, heals = true, duration = 9, radius = 6 }, words = "Walk your round. Every friend you pass is healed, and again a moment later; every foe you pass is burned, and again a moment later. Press: all you passed, at once." },
		["dome.rain"] = { like = "dome", timing = "lasts", ask = "let it fall", def = { shelter = true, guards = true, allies = true, duration = 10, radius = 11.5 }, words = "A dome of falling rain over a whole square. Under it blows are soft, fires go out and foes wade. Press: the rain turns to a wave and sweeps them out." },
		["dome.feathers"] = { like = "dome", timing = "lasts", ask = "answer blows", def = { shelter = true, guards = true, allies = true, mercy = true, heals = true, duration = 8.5, radius = 15, count = 12 }, words = "A ring of great feathers turns round your team. Each blow on one of you takes a feather, and that feather flies at whoever struck. Press: all that are left fly out." },
		["dome.parasol"] = { like = "dome", timing = "lasts", ask = "spin it", def = { shelter = true, guards = true, allies = true, mercy = true, heals = true, duration = 8.5, radius = 15, count = 6 }, words = "A parasol as big as a house opens over your team and catches what falls on it. Press: it spins, and all it caught flies out." },
		["chalice.dew"] = { like = "cleanse", timing = "again", ask = "don't get hit", def = { mercy = true, heals = true, duration = 8, radius = 14, count = 6 }, words = "Drops of dew gather over you, one after another. A blow costs you a drop, but the drop takes most of it. Press: they fall on everyone near, heal and wash them clean." },
		["chalice.cup"] = { like = "smite", timing = "again", ask = "fill it", def = { mercy = true, heals = true, healMul = 0.55, duration = 7, range = 25, radius = 5.5, count = 4 }, words = "A bonk of light, and a cup in your hand. Your blows fill it. Press while hurt: you drink. Aim at a friend or a foe: you pour it out there." },
		["mercy.flash"] = { like = "smite", timing = "press", ask = "let it strike you", def = { mercy = true, heals = true, healMul = 0.6, duration = 5, range = 25, radius = 5.5 }, words = "A flash from your mirror. The foe sees only itself: its next blow doesn't hurt you, it heals you, and comes back at it." },
	} :: { [string]: any },
	short = {
		["poise.front"] = "A wall that turns with you. Press: it runs forward.",
		["street.rounds"] = "Pass friends to heal, foes to burn. Press: all at once.",
		["signature.three"] = "Your last three skills strike once more, then all of it.",
		["dome.rain"] = "Under the rain blows are soft. Press: it sweeps foes out.",
		["dome.feathers"] = "Each blow takes a feather, and it flies back. Press: all fly.",
		["dome.parasol"] = "It catches what falls on you. Press: it flies out.",
		["chalice.dew"] = "Drops gather while nobody hits you. Press: they heal.",
		["chalice.cup"] = "Your blows fill a cup. Press: drink it, or pour it out.",
		["mercy.flash"] = "Dazzle a foe: its next blow heals you.",
	} :: { [string]: string },
	moves = {
		tq_standing_order = "poise front",
		tq_rounds = "street rounds",
		tq_signature = "signature three",
		ward_magic_rain_canopy = "dome rain",
		wt_dewwand_clear_light = "chalice dew",
		wt_featherfan_sanctum = "dome feathers",
		wt_mirror_bright_bonk = "mercy flash",
		wt_parasol_sanctum = "dome parasol",
		wt_vessel_bright_bonk = "chalice cup",
	} :: { [string]: string },
}
