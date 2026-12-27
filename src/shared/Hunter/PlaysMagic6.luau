--[[
	PLAYS OF SHOT AND SPELL, the last part (BitLeveling, ORIGINAL): the great ones, each for one ultimate.
	Joined by Hunter/PlaysMagic; what each does is in server/HunterLive/PlaysMagic6, how it looks in
	client/PlayFxMagic6 (the thing itself) and client/UltFx (what the whole place does).
]]
local PLAYS: { [string]: any } = {}

-- ══ the great book ══
PLAYS.encore = {
	name = "Your last three again", like = "storm", dmg = 1.05, timing = "again", ask = "skills first",
	def = {},
	forms = {
		book = { def = { range = 42, radius = 8, duration = 4 }, words = "A great book opens over them. On its pages stand the last three skills you used: each comes again. An empty page is three beams. Then it slams shut. Press to turn a page." },
	},
}
-- ══ seven colours ══
PLAYS.prism = {
	name = "Seven colours", like = "lance", dmg = 1.05, timing = "hold", ask = "narrow it",
	def = {},
	forms = {
		fan = { def = { range = 40, radius = 5, width = 3, hold = 2.6 }, words = "Seven beams, wide as a fan. Hold, and they close on the point you aim at, hotter and hotter. Let go: all seven are one white flash." },
	},
}
-- ══ a storm you steer ══
PLAYS.cyclone = {
	name = "A storm you steer", like = "storm", dmg = 1.1, timing = "again", ask = "steer crowd",
	def = {},
	forms = {
		drag = { def = { range = 34, radius = 7, duration = 5 }, words = "A cyclone goes where you look, and takes everyone it meets up into itself. Press: it hurls them all at the place you aim at." },
	},
}
-- ══ it swallows, and gives back ══
PLAYS.swallow = {
	name = "It swallows, and gives back", like = "implode", dmg = 1.1, timing = "again", ask = "feed it",
	def = {},
	forms = {
		point = { def = { range = 40, radius = 7.5, duration = 4.5 }, words = "A point of nothing pulls them all in and holds them. It keeps every blow you land on them. Press: it lets go of all of it at once." },
	},
}
-- ══ a bell ══
PLAYS.toll = {
	name = "A bell that tolls", like = "nova", dmg = 1.1, timing = "again", ask = "in time",
	def = {},
	forms = {
		bell = { def = { range = 40, radius = 8.5 }, words = "A giant bell swings over them, and tolls four times. Press as it swings through the middle: it tolls far louder." },
	},
}
-- ══ stars round you ══
PLAYS.orbits = {
	name = "Stars round you", like = "orbit", dmg = 1.05, timing = "again", ask = "line them up",
	def = {},
	forms = {
		orrery = { def = { range = 44, radius = 7, width = 2, duration = 6 }, words = "Three stars circle you, near, further and far, and burn what they touch. Each time they stand in one line they fire where you look. Press: they line up now." },
	},
}
-- ══ from one to the next, and a roof over all ══
PLAYS.arcway = {
	name = "Eight leaps, one roof", like = "chain", dmg = 1.05, timing = "again", ask = "drop roof",
	def = {},
	forms = {
		vault = { def = { range = 42, radius = 7, jump = 10, duration = 2.6 }, words = "Lightning leaps from foe to foe, eight times, harder each time. Where it lands a pillar stands, and arches join them. Press: the whole roof comes down." },
	},
}
-- ══ the sun comes up ══
PLAYS.sunrise = {
	name = "The sun comes up", like = "wave", dmg = 1.05, timing = "again", ask = "wait for noon",
	def = {},
	forms = {
		dawn = { def = { range = 34, radius = 7, width = 14, duration = 4.2 }, words = "The sun comes up where you look. Its light crosses the field and sets all it touches alight. The higher it climbs, the hotter. Press: all that burn burst." },
	},
}
-- ══ as many as you can loose ══
PLAYS.flights = {
	name = "As many as you can loose", like = "rain", dmg = 1.05, timing = "again", ask = "press fast",
	def = {},
	forms = {
		arrows = { def = { range = 44, radius = 8.5, duration = 2.6 }, words = "Shoot into the sky, as fast as you can: each press sends up another flight, eight at most. Then all of them come down, one after another." },
	},
}
-- ══ a sky you load ══
PLAYS.overcast = {
	name = "A sky you load", like = "smite", dmg = 1.05, timing = "again", ask = "blows load it",
	def = {},
	forms = {
		skies = { def = { range = 40, radius = 9, duration = 5 }, words = "The clouds go black. Every blow you land loads them, and calls one bolt. Press: the sky drops all of its lightning at once." },
	},
}
-- ══ a wall of wind ══
PLAYS.windwall = {
	name = "A wall of wind", like = "wave", dmg = 1.05, timing = "again", ask = "run with it",
	def = {},
	forms = {
		front = { def = { range = 36, radius = 6, width = 12 }, words = "A wall of wind comes from behind you and sweeps all of them before it. Run with it: you are fast. Press, or let it run out: it breaks, and they fall." },
	},
}

return {
	plays = PLAYS,
	short = {
		["encore.book"] = "Your last three skills come again. Then the book slams shut.",
		["prism.fan"] = "Hold: seven beams close on one point. Let go: a flash.",
		["cyclone.drag"] = "Steer it: it takes them up. Press: it hurls them.",
		["swallow.point"] = "Holds them and keeps your blows. Press: all of it back.",
		["toll.bell"] = "A giant bell. Press as it swings through the middle.",
		["orbits.orrery"] = "Stars circle you. In one line they fire. Press: now.",
		["arcway.vault"] = "Eight leaps. Press: the roof of lightning comes down.",
		["sunrise.dawn"] = "The sun sets them alight. Press late: all of them burst.",
		["flights.arrows"] = "Press fast: every press is one more flight of arrows.",
		["overcast.skies"] = "Your blows load the sky. Press: all its bolts fall.",
		["windwall.front"] = "A wall of wind sweeps them off. Press: it breaks.",
	},
	carry = {},
	-- which moves are which
	moves = {
		wx_tome_closing_chapter = "encore book",
		wx_prism_spectrum = "prism fan",
		tempest = "cyclone drag",
		singularity = "swallow point",
		tolling_bell = "toll bell",
		sc_arcanist_orrery = "orbits orrery",
		thunder_vault = "arcway vault",
		sc_emberwright_red_dawn = "sunrise dawn",
		sc_marksman_thousand_arrows = "flights arrows",
		sc_tempest_weaver_sky_falls = "overcast skies",
		sc_pathfinder_endless_gale = "windwall front",
	},
}
