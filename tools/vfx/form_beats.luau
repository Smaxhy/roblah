--[[
	WHAT THE SERVER SAYS WHILE A FORM'S ULTIMATE PLAYS (server/HunterLive/Reigns/FormUlts and each
	Monarch's own), written down for the offline drawings: tools/vfx/form_sheet, tests/plain_fx_check.
]]
local B: any = {}
-- { when, word, what it says }
B.ULT = {
	fighter = { "skyline", { 0, "raise", { k = 1, to = { 0, 3, -62 } } }, { 0.24, "fall", { to = { 0, 3, -62 }, radius = 13 } }, { 0.9, "raise", { k = 2, radius = 28 } }, { 1.06, "round", { radius = 28 } }, { 1.7, "leap", { to = { 0, 3, -18 }, time = 0.5, radius = 28 } }, { 2.2, "crash", { at = { 0, 3, -18 }, radius = 32 } } },
	mage = { "skydown", { 0, "open", { at = { 0, 3, -16 }, radius = 15, time = 2 } }, { 0.5, "walk", { at = { 6, 3, -18 }, radius = 15, k = 2 } }, { 1, "walk", { at = { 14, 3, -16 }, radius = 15, k = 4 } }, { 2, "close", { at = { 14, 3, -16 }, radius = 30, time = 2 } } },
	assassin = { "doors", { 0, "vanish", { time = 0.9 } }, { 0.1, "cut", { to = { 8, 3, -8 }, k = 1 } }, { 0.2, "cut", { at = { 8, 3, -8 }, to = { -9, 3, -10 }, k = 2 } }, { 0.3, "cut", { at = { -9, 3, -10 }, to = { 3, 3, -18 }, k = 3 } }, { 0.4, "cut", { at = { 3, 3, -18 }, to = { 12, 3, -20 }, k = 4 } }, { 0.5, "cut", { at = { 12, 3, -20 }, to = { -6, 3, -4 }, k = 5 } }, { 0.6, "cut", { at = { -6, 3, -4 }, to = { 9, 3, -12 }, k = 6 } }, { 1.02, "ninth", { at = { 0, 3, -12 }, to = { 0, 3, -16 }, radius = 9 } } },
	tanker = { "stand", { 0, "plant", { radius = 25, time = 2 } }, { 0.6, "took", { to = { 0, 3, -7 }, k = 2 } }, { 1, "beat", { radius = 15, k = 1 } }, { 2, "giveback", { radius = 35, k = 4 } } },
	ranger = { "arrow", { 0, "draw", { time = 1.4 } }, { 1.4, "loose", { to = { 0, 3, -110 }, stage = 3, radius = 10 } }, { 1.93, "rain", { at = { 0, 3, -70 }, radius = 9, k = 1 } }, { 2.06, "rain", { at = { 0, 3, -52 }, radius = 9, k = 2 } }, { 2.19, "rain", { at = { 0, 3, -36 }, radius = 9, k = 3 } }, { 2.32, "rain", { at = { 0, 3, -20 }, radius = 9, k = 4 } } },
	healer = { "light", { 0, "dawn", { radius = 37, time = 0.35 } }, { 0.35, "ring", { radius = 22, k = 1 } }, { 1.05, "ring", { radius = 30, k = 2 } }, { 1.75, "ring", { radius = 37, k = 3 } } },
	edges = { "edges", { 0, "one", { to = { 0, 3, -90 }, time = 0.9, had = 7, radius = 14 } }, { 0.9, "fall", { to = { 0, 3, -90 }, had = 7, radius = 14 } } },
	furnace = { "furnace", { 0, "sunup", { radius = 22, time = 6 } }, { 2.5, "throw", { to = { 0, 3, -30 }, time = 0.4, radius = 29 } } },
	winter = { "winter", { 0, "hush", { radius = 62, time = 2 } }, { 2, "crack", { radius = 62 } } },
	mountain = { "mountain", { 0, "ring", { radius = 62, time = 1.8 } }, { 1.8, "fall", { radius = 62 } } },
	sky = { "sky", { 0, "up", { radius = 40, time = 1.6 } }, { 0.4, "ring", { at = { 6, 0, -26 }, radius = 40 } }, { 1.6, "down", { at = { 6, 0, -26 }, radius = 40 } }, { 1.8, "storm", { at = { 6, 0, -26 }, radius = 40, k = 1 } }, { 2, "storm", { at = { 6, 0, -26 }, radius = 40, k = 2 } } },
	dawn = { "dawn", { 0, "noonup", { radius = 44, left = 3 } }, { 2.6, "noonburn", { radius = 44, k = 12 } }, { 3, "noonend", { radius = 44 } } },
}
B.CLASS_OF = { edges = "fighter", anvil = "fighter", wilds = "fighter", codex = "mage", storm = "mage", furnace = "mage", veil = "assassin", venoms = "assassin", winter = "assassin", mountain = "tanker", bastion = "tanker", tide = "tanker", horizon = "ranger", sky = "ranger", host = "ranger", bloom = "healer", dawn = "healer", choir = "healer" }
B.REACH = { [0] = 14, 18, 22, 28 }

-- what a class does only in its form (server/HunterLive/FormRules)
B.RULE = {
	fighter = { what = "wave", dir = { 0, 0, -1 }, range = 36, width = 5.5, time = 0.33 },
	mage = { what = "echo", at = { 0, 3, -10 }, to = { 9, 3, -17 } },
	assassin = { what = "cut", to = { 0, 3, -20 }, n = 2, spots = { { 1, 3, -8 }, { -1, 3, -15 } } },
	tanker = { what = "quake", radius = 17 },
	ranger = { what = "split", at = { 0, 3, -10 }, spots = { { 9, 3, -18 }, { -8, 3, -16 } } },
	healer = { what = "mend", at = { 0, 3, -10 }, spots = { { 0, 3, 0 }, { 8, 3, 2 } } },
}
B.RULE2 = { tanker = { what = "shield", radius = 26 }, assassin = { what = "back" }, ranger = { what = "split", at = { 0, 3, -10 }, spots = { { 0, 3, -10 } }, back = true } }
function B.ruled(who: string, d0: any, tier: number): any
	local d = table.clone(d0)
	d.fx, d.ev, d.how, d.player, d.class, d.tier, d.floor, d.at = "reign", "form", "rule", 1, who, tier, 0, d.at or { 0, 3, 0 }
	return d
end
-- one beat as the client gets it
function B.said(who: string, b: any, me: any): any
	local d = table.clone(b[3])
	local reign = B.CLASS_OF[who]
	d.at, d.dir, d.floor, d.player, d.n, d.ev = d.at or me, { 0, 0, -1 }, 0, 1, 1, b[2]
	d.play, d.form, d.slot, d.tier, d.class = if reign then "form_reign" else "form_class", B.ULT[who][1], "G", 6, reign or who
	d.ability = if reign then "form_" .. who else "form_skyline_cut"
	return d
end
return B
