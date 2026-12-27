--[[
	PLAYS OF SHOT AND SPELL, the third part (BitLeveling, ORIGINAL). Joined by Hunter/PlaysMagic; what
	each does is in server/HunterLive/PlaysMagic3, how it looks in client/PlayFxMagic3.
]]
local PLAYS: { [string]: any } = {}

-- ══ a stream along the floor: it takes them with it, and you run in it ══
PLAYS.current = {
	name = "A stream", like = "wave", dmg = 1.1, timing = "again", ask = "stream",
	def = { tick = 0.2 },
	forms = {
		lash = { ask = "stream turn", def = { range = 40, width = 4.6, duration = 3.2 }, words = "A stream carries them off, and you run fast in it. Press: it turns and brings them all back to you." },
		road = { like = "haste", timing = "lasts", ask = "stream friend", def = { range = 44, width = 5, duration = 7, allies = true }, words = "A road of wind for seven seconds. You and your friends race along it; foes on it are swept to its end." },
	},
}
-- ══ up they go: what matters is the moment they come down ══
PLAYS.upturn = {
	name = "Up, then down", like = "eruption", dmg = 1.15, timing = "again", ask = "top",
	def = { duration = 1.5 },
	forms = {
		drop = { ask = "top aim", def = { range = 40, radius = 6.5 }, words = "They weigh nothing and rise. Press just as the ring shuts: they come down far harder." },
		all = { like = "nova", ask = "top all", def = { radius = 24, duration = 3.4 }, words = "Everything round you floats up, stones and all. Press to let it drop: the higher, the harder." },
		wind = { ask = "top join", def = { range = 44, radius = 9, duration = 1.9 }, words = "The wind falls on them, then throws them up. Press as the ring shuts: up you go, and strike them all down." },
	},
}
-- ══ half out of the world ══
PLAYS.phase = {
	name = "Out of the world", like = "blink", dmg = 1.1, timing = "again", ask = "keep moving",
	def = {},
	forms = {
		walk = { def = { range = 18, radius = 6.5, duration = 2.4 }, words = "Keep moving and nothing can touch you; whoever you walk through is cut. Press to step back in with a burst." },
	},
}
-- ══ the longer on one, the hotter ══
PLAYS.burnin = {
	name = "Burn through", like = "needle", dmg = 1.15, timing = "hold", ask = "stay on",
	def = { tick = 0.16 },
	forms = {
		stare = { def = { range = 52, splash = 8.5, hold = 1.6 }, words = "Hold it on one foe: red, gold, then white, and it bursts wide. On another it starts to cool." },
	},
}
-- ══ a cloud ══
PLAYS.weather = {
	name = "A cloud", like = "storm", dmg = 1.15, timing = "lasts", ask = "cloud",
	def = { tick = 0.5 },
	forms = {
		thunder = { ask = "cloud blows", def = { range = 48, radius = 13, duration = 6 }, words = "A black cloud hangs over them. Strike anything under it and its lightning strikes there too." },
		fog = { like = "field", ask = "cloud one", def = { range = 42, radius = 5, duration = 6, slow = 0.7 }, words = "A green cloud sticks to one foe and eats at it. Whoever comes close catches it too." },
	},
}
-- ══ two blades of light that close ══
PLAYS.scissor = {
	name = "They close", like = "cone", dmg = 1.15, timing = "press", ask = "meet",
	def = {},
	forms = {
		chord = { def = { range = 20, width = 3 }, words = "Two blades of light close from both sides. Whoever stands where they meet is cut twice, and its armor cracks." },
	},
}

return {
	plays = PLAYS,
	short = {
		["current.lash"] = "A stream carries them off. Press: it brings them back.",
		["current.road"] = "A road of wind: friends race on it, foes are swept off.",
		["upturn.drop"] = "They float up. Press as the ring shuts: down, far harder.",
		["upturn.all"] = "All near you floats up. Press: the higher, the harder.",
		["upturn.wind"] = "Thrown up high. Press as the ring shuts: strike them down.",
		["phase.walk"] = "Keep moving: nothing touches you, all you cross is cut.",
		["burnin.stare"] = "Hold it on one foe till it burns white and bursts.",
		["weather.thunder"] = "A black cloud. Strike under it: lightning strikes there too.",
		["weather.fog"] = "A cloud sticks to one foe. Whoever comes near catches it.",
		["scissor.chord"] = "Two blades close. Where they meet, it cuts twice.",
	} :: { [string]: string },
	carry = { phase = true } :: { [string]: boolean },
	moves = {
		riptide_lash = "current lash",
		tailwind = "current road",
		weight_magic_lift = "upturn drop",
		hand_of_command_levitate_all = "upturn all",
		mo_sky_falling_wind = "upturn wind",
		phase_step = "phase walk",
		sc_emberwright_furnace_bolt = "burnin stare",
		sc_tempest_weaver_thunderhead = "weather thunder",
		miasma = "weather fog",
		shatter_chord = "scissor chord",
	} :: { [string]: string },
}
