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
	anvil = { "anvil", { 0, "anvil", { at = { 0, 3, -24 }, radius = 40, time = 3 } }, { 0.35, "set", { at = { 0, 3, -24 }, radius = 28 } }, { 0.5, "raise", { at = { 0, 3, -24 }, k = 1 } }, { 0.8, "strike", { at = { 0, 3, -24 }, radius = 40, k = 1 } }, { 1.3, "raise", { at = { 0, 3, -24 }, k = 2 } }, { 1.6, "strike", { at = { 0, 3, -24 }, radius = 48, k = 2 } }, { 2.1, "raise", { at = { 0, 3, -24 }, k = 3 } }, { 2.4, "strike", { at = { 0, 3, -24 }, radius = 56, k = 3 } } },
	wilds = { "wilds", { 0, "herd", { at = { 0, 3, 14 }, to = { 0, 3, -97 }, dir = { 0, 0, -1 }, radius = 22, k = 1, time = 0.7 } }, { 0.8, "herd", { at = { 0, 3, 14 }, to = { 0, 3, -97 }, dir = { 0, 0, -1 }, radius = 22, k = 2, time = 0.7 } } },
	codex = { "codex", { 0, "write", { at = { 0, 3, -30 }, radius = 49, time = 2, k = 7 } }, { 0.22, "line", { at = { 49, 3, -30 }, to = { -44, 3, -9 }, k = 1 } }, { 0.44, "line", { at = { -44, 3, -9 }, to = { 31, 3, -68 }, k = 2 } }, { 0.66, "line", { at = { 31, 3, -68 }, to = { -11, 3, 18 }, k = 3 } }, { 1.6, "shut", { at = { 0, 3, -30 }, radius = 49 } } },
	storm = { "storm", { 0, "eye", { radius = 53, time = 2.6 } }, { 0.5, "strike", { at = { 12, 3, -34 }, to = { 24, 3, -26 }, k = 1 } }, { 0.75, "strike", { at = { -14, 3, -30 }, k = 2 } }, { 1, "strike", { at = { 6, 3, -22 }, to = { -8, 3, -28 }, k = 4 } }, { 2.6, "break", { radius = 53, spots = { { 12, 3, -34 }, { -14, 3, -30 }, { 6, 3, -22 } } } } },
	veil = { "veil", { 0, "dark", { radius = 49, time = 2 } }, { 0.6, "mark", { at = { 5, 3, -9 }, k = 2 } }, { 0.9, "mark", { at = { -7, 3, -8 }, k = 3 } }, { 2, "cutall", { radius = 49, n = 3, spots = { { 5, 3, -9 }, { -7, 3, -8 }, { 2, 3, -18 } } } } },
	venoms = { "venoms", { 0, "pour", { at = { 0, 3, -24 }, radius = 49, time = 2.4 } }, { 0.8, "rise", { at = { 0, 3, -24 }, radius = 30, k = 2 } }, { 1.6, "rise", { at = { 0, 3, -24 }, radius = 42, k = 4 } }, { 2.4, "bloomout", { at = { 0, 3, -24 }, radius = 49 } } },
	bastion = { "bastion", { 0, "gate", { at = { 0, 3, -7 }, dir = { 0, 0, -1 }, radius = 26, time = 1.2 } }, { 0.7, "held", { at = { 0, 3, -14 }, k = 2 } }, { 1.2, "push", { at = { 0, 3, -5 }, to = { 0, 3, -90 }, dir = { 0, 0, -1 }, radius = 26, time = 1.2, k = 3 } }, { 2.4, "ram", { at = { 0, 3, -90 }, dir = { 0, 0, -1 }, radius = 36 } } },
	tide = { "tide", { 0, "ebb", { dir = { 0, 0, -1 }, to = { 0, 3, -97 }, radius = 28, time = 1.2 } }, { 1.2, "wall", { at = { 0, 3, 6 }, to = { 0, 3, -91 }, dir = { 0, 0, -1 }, radius = 28, time = 1.4, k = 1 } }, { 3, "wall", { at = { 0, 3, -97 }, to = { 0, 3, 0 }, dir = { 0, 0, 1 }, radius = 28, time = 1.4, k = 2 } } },
	horizon = { "horizon", { 0, "eyes", { k = 5, time = 3 } }, { 0.1, "call", { at = { 0, 3, -30 }, k = 1, radius = 18, time = 0.45 } }, { 0.55, "land", { at = { 0, 3, -30 }, k = 1, radius = 18 } }, { 1.4, "call", { at = { 6, 3, -34 }, k = 5, radius = 18, time = 0.45 } }, { 1.85, "land", { at = { 6, 3, -34 }, k = 5, radius = 18 } } },
	host = { "host", { 0, "horn", { dir = { 0, 0, -1 } } }, { 0.35, "ride", { at = { 0, 3, 12 }, to = { 0, 3, -97 }, dir = { 0, 0, -1 }, radius = 28, time = 1.5, k = 1 } }, { 2.4, "ride", { at = { 0, 3, -100 }, to = { 0, 3, 8 }, dir = { 0, 0, 1 }, radius = 28, time = 1.5, k = 2 } } },
	bloom = { "bloom", { 0, "tree", { radius = 49, time = 2.6 } }, { 1, "roots", { k = 1, spots = { { 12, 3, -20 }, { -14, 3, -18 } } } }, { 2.6, "fruit", { radius = 49 } } },
	grave = { "grave", { 0, "hands", { at = { 0, 3, -26 }, dir = { 0, 0, -1 }, radius = 26, time = 4 } }, { 0.7, "tear", { at = { 0, 3, -26 }, k = 1, targets = { { 4, 3, -22 }, { -5, 3, -28 } } } }, { 1.2, "tear", { at = { 0, 3, -26 }, k = 2, targets = { { 4, 3, -22 }, { -5, 3, -28 } } } }, { 1.7, "tear", { at = { 0, 3, -26 }, k = 3, targets = { { 4, 3, -22 }, { -5, 3, -28 } } } }, { 2.1, "shut", { at = { 0, 3, -26 }, radius = 26, time = 0.35 } }, { 2.45, "clap", { at = { 0, 3, -26 }, radius = 26 } } },
	choir = { "choir", { 0, "verse", { radius = 53, time = 2.8, k = 4 } }, { 0.7, "sung", { k = 1 } }, { 0.84, "beat", { radius = 29, k = 1, n = 1 } }, { 1.54, "beat", { radius = 37, k = 2, n = 0 } }, { 2.24, "beat", { radius = 45, k = 3, n = 1 } }, { 2.94, "beat", { radius = 53, k = 4, n = 1 } } },
	dawn = { "dawn", { 0, "noonup", { radius = 44, left = 3 } }, { 2.6, "noonburn", { radius = 44, k = 12 } }, { 3, "noonend", { radius = 44 } } },
}
B.CLASS_OF = { edges = "fighter", anvil = "fighter", wilds = "fighter", codex = "mage", storm = "mage", furnace = "mage", grave = "mage", veil = "assassin", venoms = "assassin", winter = "assassin", mountain = "tanker", bastion = "tanker", tide = "tanker", horizon = "ranger", sky = "ranger", host = "ranger", bloom = "healer", dawn = "healer", choir = "healer" }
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
