--[[
	PLAYS OF SONG (BitLeveling, ORIGINAL): the Choir Warden's, and those of the paths behind them. Joined by
	Hunter/PlaysMagic4; what each does is in server/HunterLive/PlaysSongs, how it looks in client/PlayFxSongs.
	A song is something you play: you hold it, let it go at the right moment, press on the beat, walk it.
]]
local PLAYS: { [string]: any } = {}

-- ══ sung to sleep ══
PLAYS.lull = {
	name = "Sung to sleep", like = "curse", dmg = 1.1, timing = "hold", ask = "sing to them",
	def = { mercy = true, heals = true, healMul = 0.6 },
	forms = {
		song = { def = { hold = 3, range = 22, duration = 6.5 }, words = "Hold it and sing: whoever hears it ahead of you grows drowsy, then sleeps. Your blow on a sleeper lands far harder, and wakes only that one. Friends who hear it mend." },
	},
}
-- ══ one note ══
PLAYS.note = {
	name = "One note", like = "chain", dmg = 1.2, timing = "again", ask = "a note",
	def = {},
	forms = {
		carry = { like = "chain", ask = "let it ring", def = { mercy = true, heals = true, healMul = 0.5, range = 26, radius = 14, duration = 5, count = 5 }, words = "A note jumps from foe to foe, louder each time, and back over you. Whoever it touched keeps humming. Press: all of them ring at once." },
		glass = { like = "cone", timing = "hold", ask = "the right pitch", def = { hold = 1.9, range = 22, stun = 0.9 }, words = "Hold it: the tone climbs, and glass grows round every foe ahead. Let go as the two rings meet and it shatters." },
		answer = { like = "wave", timing = "press", ask = "stand right", def = { mercy = true, heals = true, healMul = 0.6, range = 21, width = 6.5 }, words = "You call out. Each foe it reaches answers: a line of sound runs from them to you, through everyone between. Each answer mends you." },
		ride = { like = "chain", ask = "three leaps", def = { mercy = true, heals = true, healMul = 0.6, range = 14, radius = 6, duration = 4.4, count = 3 }, words = "You leap on a note, and it rings where you land. Three leaps: each time, every place you landed before rings again." },
	},
}
-- ══ where you walk ══
PLAYS.street = {
	name = "Where you walk", like = "storm", dmg = 1.15, timing = "lasts", ask = "walk",
	def = { mercy = true, heals = true },
	forms = {
		ring = { ask = "walk near", def = { duration = 8, radius = 6.5, healMul = 0.6 }, words = "Each step you take leaves a key on the ground, and it rings. Every fourth step, all of them ring at once, twice as wide. Foes are shaken, friends mend." },
	},
}
-- ══ a bell as big as a house ══
PLAYS.peal = {
	name = "The great bell", like = "cleanse", dmg = 1.6, timing = "lasts", ask = "strike it full",
	def = { mercy = true, heals = true },
	forms = {
		hymn = { def = { radius = 28, duration = 7.5 }, words = "A bell as big as a house hangs over you and strikes three times. Each stroke brings back more of what you all lost, and whoever fell. Blows you land before the last ring again in it." },
	},
}

return {
	plays = PLAYS,
	-- (more ways to play what is there already: Hunter/PlaysMagic4)
	forms = {
		["pace.round"] = { like = "barrage", timing = "again", ask = "keep the beat", def = { healMul = 0.6, range = 30, radius = 5, duration = 3.4 }, words = "Six notes, one to each beat. Press as the ring shuts and a second voice joins in: that note strikes twice, and mends the friend hurt most." },
	} :: { [string]: any },
	short = {
		["lull.song"] = "Hold and sing them to sleep. A sleeper takes far more.",
		["note.carry"] = "It jumps on, louder each time. Press: all it touched ring.",
		["note.glass"] = "Hold; let go as the two rings meet, and glass shatters.",
		["note.answer"] = "Each foe answers with a line to you, through all between.",
		["note.ride"] = "Three leaps. Every place you landed rings again each time.",
		["street.ring"] = "Each step rings and mends. Every fourth rings them all.",
		["peal.hymn"] = "A great bell strikes three times: all you lost comes back.",
		["pace.round"] = "Six notes. Press on the beat: each strikes twice.",
	} :: { [string]: string },
	carry = {} :: { [string]: boolean },
	moves = {
		sc_choirwarden_lullaby = "lull song",
		sc_choirwarden_keeper_canon = "pace round",
		sc_choirwarden_resonance = "note carry",
		sc_choirwarden_shatter_note = "note glass",
		sc_choirwarden_chorus_call = "note answer",
		mo_choir_echoing_round = "note ride",
		mo_choir_ringing_street = "street ring",
		mo_choir_hymn_of_return = "peal hymn",
	} :: { [string]: string },
}
