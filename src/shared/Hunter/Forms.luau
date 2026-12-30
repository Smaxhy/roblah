--[[
	THE FORM (BitLeveling, ORIGINAL game content): an S-rank's awakened mode, and what a class upgrade
	and a crown make of it. Plain data, no Roblox globals. server/HunterLive/Forms does it,
	client/FormFx draws it.

	  Z     a gauge fills while you fight well: blows, the end of a string, moves, a dodge at the last
	        moment, a parry. Full, Z takes the form.
	  G     while it lasts G is another ultimate: a second one for each class (S+ and SS+), and one each
	        Monarch has only here (SSS+)
	  Z     again ends it early in one big blow: the sooner, the bigger
	It SLEEPS until a small quest wakes it (Forms.QUEST): three things done in fights, in this order, once a life.

		Forms.TIERS[0..3]      0 is an S-rank with no class upgrade yet: G stays what it was
		Forms.CLASS[class]     { name, ult = move id }
		Forms.RULE[class]      what that class can do only in it, and the one line that says so
		Forms.REIGN[id]        the same, for each Monarch (Hunter/Reign ids)
		Forms.ultOf(class, reign, tier) -> move id?
		Forms.step(at, class) -> { key, n, say, tip }?     what the quest asks at step 1..3; nil past the last
		Forms.quest(life, class?) -> { at, of, k, n, say, tip, share }?     where a life is in it; nil: awake
		Forms.sets             the moves' rows, as Hunter/Abilities takes them (through MonarchMoves)
		Forms.join(MovePlay, MovePlays)   their plays (Hunter/Reign.join calls it)
]]
local Forms = {}
local Arch = require(script.Parent:WaitForChild("ArchMonarch")) :: any
Forms.ARCH = Arch

-- (power: what every blow and move is worth for its time, on MOMENT in Hunter/Scaling, which softens
-- past 0.4: 0.9 there comes to x1.62. cool: how much sooner moves are ready. mp: what it gives back)
Forms.TIERS = {
	[0] = { mark = "S", word = "AWAKENING", time = 20, power = 1.6, cool = 0.3, cost = 0.75, mp = 0.5, by = { fighter = 1.78, mage = 1.25, tanker = 1.75, ranger = 1.2, healer = 1.46, assassin = 1.6 } },
	{ mark = "S+", word = "S+ FORM", time = 20, power = 1.35, cool = 0.2, coolBy = { assassin = 0.05 }, mp = 0.35, by = { fighter = 1.4, mage = 1.25, ranger = 1.15, healer = 1.15, assassin = 1.26, tanker = 1.38 } },
	{ mark = "SS+", word = "SS+ FORM", time = 22, power = 1.15, cool = 0.15, mp = 0.35, by = { fighter = 1, healer = 1.2, assassin = 1.08, mage = 1.25, ranger = 1.18 } },
	{ mark = "SSS+", word = "MONARCH", time = 26, power = 1.35, cool = 0.25, mp = 0.35, by = { fighter = 1.6, tanker = 1.5, mage = 1.4, assassin = 1.3 } },
	Arch.FORM, -- (Hunter/ArchMonarch: six wings, one of every element)
}
-- (power: x every hit while it lasts. From SS+ two more keys change, and those and the crown's own rule
-- carry most of it, so the number itself is lower. `by`: a class whose own rule gives it more or less
-- than the others. `cost`: what a move asks of its MP while it lasts, so that an S-rank, who has the
-- smallest pool, isn't left dry by moves that come back sooner. All of it is measured: one form, one boss of their own rank, 25 to 40 of a hundred
-- sooner, tests/form_check 6)
function Forms.powerOf(tier: number, class: string?): number
	local t = Forms.TIERS[tier]
	return t.by and t.by[class or ""] or t.power
end
-- (how much sooner moves are ready while it lasts; coolBy: a class for whom it is something else)
function Forms.coolOf(tier: number, class: string?): number
	local t = Forms.TIERS[tier]
	return t.coolBy and t.coolBy[class or ""] or t.cool
end
-- (what a move asks of its MP while it lasts; costBy: a class for whom it is something else)
function Forms.costOf(tier: number, class: string?): number
	local t = Forms.TIERS[tier]
	return t.costBy and t.costBy[class or ""] or t.cost or 1
end
-- what fills it (of 100). A blow is counted once however many it lands on; moves at most twice a second
Forms.FILL = { blow = 0.35, ender = 1.6, move = 1.3, slip = 6, parry = 6, kill = 0.6, big = 6 }
-- the coming of it: seconds nothing can hurt you, when the ground answers, how far it throws them
Forms.COMING = { safe = 1.5, burst = 0.8, reach = { [0] = 14, 18, 22, 28, 40 }, knock = 62, stun = 0.8 }
function Forms.burstOf(tier: number): number
	return if tier >= 4 then Arch.BURST else Forms.COMING.burst
end
Forms.WOKE = 5 -- (seconds after they grow into one: the rank's own moment first, then this)

-- ══ THE QUEST THAT WAKES IT (the owner: "make it unlockable with a small quest") ══
-- An S-rank's form sleeps at first. Three small things, one after the other, in any fight with monsters:
-- a string, what their class is good at, and a boss. It wakes at the third, in the middle of that boss's
-- fight, and full: they finish it in the form. Kept with the life: life.hlForm = { at, k, class } or { open }
-- (`key` is what server/HunterLive/Forms counts)
Forms.QUEST = {
	{ key = "string", n = 8, say = "Finish strings of blows", tip = "Land three blows or more in a row: the last one ends the string." },
	{
		fighter = { key = "slip", n = 3, say = "Dodge or parry just in time", tip = "Wait for the blow. Dodge or raise your guard just before it lands." },
		mage = { key = "move", n = 12, say = "Hit with your moves", tip = "Any move on your bar counts, each time it hits." },
		assassin = { key = "dash", n = 6, say = "Strike out of a dash", tip = "Dash, then strike at once." },
		tanker = { key = "guard", n = 8, say = "Take blows on your guard", tip = "Hold your guard up and let them hit it." },
		ranger = { key = "far", n = 12, say = "Hit from far away", tip = "Twenty steps back or more." },
		healer = { key = "mend", n = 5, say = "Heal somebody, or yourself", tip = "Any healing move counts." },
	},
	{ key = "boss", n = 1, say = "Get a boss to half Health", tip = "A guardian or the boss of any Gate. Your form wakes right there." },
} :: { any }
Forms.HALF = 0.5 -- (of its Health: where a boss wakes it)
Forms.FAR = 20 -- (studs, for the Ranger's)
function Forms.step(at: number, class: string?): any
	local s = Forms.QUEST[at]
	return if s == nil or s.key then s else s[class or "fighter"] or s.fighter
end
function Forms.quest(life: any, class: string?): any
	local q = type(life) == "table" and type(life.hlForm) == "table" and life.hlForm or { at = 1, k = 0 }
	if q.open then
		return nil
	end
	local at = math.clamp(tonumber(q.at) or 1, 1, #Forms.QUEST)
	local s = Forms.step(at, class or q.class)
	local k = math.clamp(tonumber(q.k) or 0, 0, s.n)
	return { at = at, of = #Forms.QUEST, k = k, n = s.n, key = s.key, say = s.say, tip = s.tip, share = (at - 1 + k / s.n) / #Forms.QUEST }
end
-- ONE RULE A CLASS, there from the first second (server/HunterLive/FormRules; the line is all the HUD
-- says of it). `worth`: plain blows, times RULE_BY for the tier; the rest is reach and time
Forms.RULE_BY = { [0] = 1, 1, 1.2, 1.5, 1.7 }
Forms.RULE = {
	fighter = { line = "The end of a string throws a wave", worth = 1.3, range = 26, width = 5.5, speed = 110, wait = 0.22 },
	mage = { line = "Every move strikes again and leaps on", worth = 0.55, second = 0.55, leap = 22, wait = 0.45, gap = 0.6, most = 4 },
	assassin = { line = "A dash cuts. A kill gives it back", worth = 0.7, width = 5, wait = 0.16 },
	tanker = { line = "Your guard covers everyone near you", worth = 0.8, range = 13, wait = 0.24, shield = 26, guard = 0.7 },
	ranger = { line = "Every hit goes on into two more", worth = 0.45, alone = 0.7, n = 2, leap = 26, wait = 0.14, gap = 0.3 },
	healer = { line = "Every hit on a foe mends everyone near", heal = 0.012, range = 32, gap = 0.4 },
}
-- Z again: not before `after` seconds of it; what it is worth of the form's ultimate, all of it left
Forms.FINISH = { after = 2, worth = 0.55, least = 0.4, reach = { [0] = 18, 24, 28, 36, 52 }, at = 0.45 }
-- (in the ring against another Hunter: half its power, a third of a second of safety, no blast, half a
-- finish; it takes at most `most` of the other's Health in all, and a blow past that counts `past`)
Forms.DUEL = { power = 0.5, safe = 0.35, finish = 0.5, most = 0.45, past = 0.25, start = 40 }
Forms.ULT_COST = 0.15 -- (the form's own ultimate asks next to nothing: whoever spent their MP on the way in still gets it)

local V = "form_"
Forms.CLASS = {
	fighter = { name = "Skyline Cut", ult = V .. "skyline_cut" },
	mage = { name = "Every Star at Once", ult = V .. "sky_down" },
	assassin = { name = "Nine Doors", ult = V .. "nine_doors" },
	tanker = { name = "Here I Stand", ult = V .. "here_i_stand" },
	ranger = { name = "One Long Arrow", ult = V .. "one_arrow" },
	healer = { name = "First Light", ult = V .. "first_light" },
}
Forms.REIGN = {
	edges = { name = "All of Them, One", ult = V .. "edges" },
	furnace = { name = "The Walking Sun", ult = V .. "furnace" },
	winter = { name = "The Street Holds Its Breath", ult = V .. "winter" },
	mountain = { name = "The Peaks Close In", ult = V .. "mountain" },
	sky = { name = "Down From the Clouds", ult = V .. "sky" },
	dawn = { name = "Noon", ult = V .. "dawn" },
	anvil = { name = "The Last Hammer", ult = V .. "anvil" },
	wilds = { name = "Five Herds", ult = V .. "wilds" },
	codex = { name = "Seven Stars, One Page", ult = V .. "codex" },
	storm = { name = "The Eye of It", ult = V .. "storm" },
	veil = { name = "Lights Out", ult = V .. "veil" },
	venoms = { name = "Three Cups in One", ult = V .. "venoms" },
	bastion = { name = "The Gate Walks", ult = V .. "bastion" },
	tide = { name = "The Sea Comes Back", ult = V .. "tide" },
	horizon = { name = "Five From the Edge", ult = V .. "horizon" },
	host = { name = "All Who March", ult = V .. "host" },
	grave = { name = "Nobody Rests", ult = V .. "grave" },
	bloom = { name = "The Tree", ult = V .. "bloom" },
	choir = { name = "The Last Verse", ult = V .. "choir" },
}
function Forms.ultOf(class: string?, reign: string?, tier: number): string?
	if tier >= 3 and reign and Forms.REIGN[reign] then
		return Forms.REIGN[reign].ult
	end
	local c = tier >= 1 and Forms.CLASS[class or ""]
	return if c then c.ult else nil
end
-- TWO MORE KEYS CHANGE from SS+ on, each to a move the class has nothing like (their plays are
-- Hunter/MovePlay's own). A Monarch keeps their crown's R, which its own rule feeds on, and takes E
-- (the number, where there is one: x what it hits for, so that no form's key does less to one foe than
-- the key it takes the place of; measured cast against cast)
Forms.KEYS = {
	fighter = { E = { "form_three_strides", "Three Strides", "flow three", 1.6 }, R = { "form_loose_wheel", "The Loose Wheel", "roller wheel held", 1.4 } },
	mage = { E = { "form_three_stars", "Three Stars, Marked", "called stones" }, R = { "form_long_ray", "The Long Ray", "sweep beam eaten" } },
	assassin = { E = { "form_already_there", "Already There", "flow behind", 1.5 }, R = { "form_held_breath", "Between Two Breaths", "hush still", 1.2 } },
	tanker = { E = { "form_come_here", "Come Here", "hook from called" }, R = { "form_give_back", "All of It Back", "riposte store" } },
	ranger = { E = { "form_from_above", "From Above", "skyfall volley" }, R = { "form_five_ready", "Five on the String", "loose rain", 2 } },
	healer = { E = { "form_stand_here", "A Light to Stand By", "turret lantern" }, R = { "form_breathe_in", "Breathe In", "inout self held" } },
}
-- the keys that change, at that tier: { G = id, E = id?, R = id? }
function Forms.movesOf(class: string?, reign: string?, tier: number): { [string]: string }
	if tier >= 4 then
		return Arch.movesOf(Forms.ultOf(class, reign, tier))
	end
	local out: { [string]: string } = { G = Forms.ultOf(class, reign, tier) :: string }
	local keys = tier >= 2 and Forms.KEYS[class or ""]
	if keys then
		out.E = keys.E[1]
		if tier == 2 then
			out.R = keys.R[1]
		end
	end
	return out
end
function Forms.unlock(id: string): string
	return "@" .. id -- (the server's trait set holds it only while the form is on)
end

-- ══ the six classes' second ultimates ════════════════════════════════════════
-- (sizes as Hunter/MovePlay takes them: Abilities.ULT and the upgrade make them three to four times this)
local PLAYS: { [string]: any } = {
	form_class = {
		name = "In the form", like = "cataclysm", dmg = 1.6, timing = "press", ask = "aim",
		def = { heals = false },
		forms = {
			skyline = { like = "slash", timing = "again", def = { range = 26, width = 3.5, radius = 8.5, presses = 3, window = 2.6 }, words = "Your blade grows three floors long. It falls on the street in front of you. Press again: it sweeps everything round you. Press again: you jump, and come down with all of it." },
			skydown = { timing = "lasts", ask = "steer", def = { range = 45, radius = 4.5, duration = 4, tick = 0.25 }, words = "A pillar of light comes down where you aim, and follows your aim for four seconds. Walk it over them. When it ends it bursts." },
			doors = { like = "dash", timing = "press", ask = "aim", def = { range = 18, radius = 2.6, count = 9 }, words = "Nine cuts, each on a different foe near you, faster than they can turn round. Nothing touches you till the ninth, and that one is for the foe you aimed at." },
			stand = { like = "ward", timing = "lasts", ask = "read", def = { radius = 7.5, duration = 5 }, words = "Plant your feet. Everything near is dragged to you and has to hit you, and little of it gets through. After five seconds all of it goes back at once: more, the more they hit you." },
			arrow = { like = "lance", timing = "hold", ask = "aim", def = { range = 50, width = 3, hold = 1.4 }, words = "Hold to draw one arrow as long as a street. Let go: it goes through everything in its line, and a rain of smaller ones comes down along its way." },
			light = { timing = "wait", ask = "place", def = { radius = 11, tick = 0.7, count = 3 }, words = "Three rings of morning light go out from you, each wider than the last. They burn foes and mend everyone of yours they pass." },
		},
	},
	-- ══ and what only a Monarch has, only here ══
	form_reign = {
		name = "The crown, awake", like = "cataclysm", dmg = 1.75, timing = "wait", ask = "aim",
		def = { heals = false },
		forms = {
			edges = { like = "lance", ask = "aim", def = { range = 26, width = 3.2, delay = 0.9 }, words = "Every blade you have standing flies up and becomes one sword as long as the street. It falls where you aim, harder for each blade in it, and ten new ones stand along the cut." },
			furnace = { timing = "again", ask = "place", def = { radius = 5, duration = 6, tick = 0.5, range = 30 }, words = "A small sun rises over your head and walks with you for six seconds, burning everything near. Press again to throw it where you aim." },
			winter = { timing = "again", ask = "place", def = { radius = 14, duration = 3.5 }, words = "The whole street freezes where it stands, for three and a half seconds. Only you move. Press again, or wait: all the ice breaks at once, with whoever is in it." },
			mountain = { timing = "wait", ask = "place", def = { radius = 14, delay = 1.8 }, words = "A ring of peaks rises far around you and closes in, pushing every foe to the middle. Then the peaks fall on them." },
			sky = { like = "leap", timing = "again", ask = "aim", def = { range = 30, radius = 9, duration = 2.2 }, words = "You go up out of sight. Nothing can touch you there. Aim, press again, and you come down through the clouds onto that spot, with a storm of feathers behind you." },
			anvil = { timing = "again", ask = "place", def = { range = 28, radius = 9, window = 1 }, words = "An anvil the size of a house falls where you aim. The hammer falls on it three times, harder each time: press for each, or wait." },
			wilds = { like = "wave", timing = "lasts", ask = "steer", def = { range = 28, width = 5, duration = 3.2, tick = 0.8 }, words = "Herds of great beasts run past you and over everything in front, one behind the other. They go where you point." },
			codex = { ask = "place", def = { range = 28, radius = 11, count = 7, tick = 0.22 }, words = "Seven stars open round the place you aim at. Lines join them, and cut whatever they cross. Then the page shuts on all of it." },
			storm = { timing = "lasts", ask = "near", def = { radius = 12, duration = 5, tick = 0.25 }, words = "For five seconds you are the eye of a storm that walks with you. It strikes the farthest first and jumps to the next. Then all of it breaks." },
			veil = { timing = "again", ask = "move", def = { radius = 11, duration = 4 }, words = "The lights go out. For four seconds nobody finds you, and whoever you pass or cut carries your mark. Press again: every mark is cut at once." },
			venoms = { timing = "lasts", ask = "place", def = { range = 28, radius = 11, duration = 5, tick = 0.5 }, words = "Three venoms in one pool, and it grows. The longer they stand in it, the more it hurts. When it ends, it goes off in whoever stayed." },
			bastion = { like = "wave", timing = "again", ask = "aim", def = { range = 26, width = 6, radius = 8, duration = 3.5 }, words = "A city's gate stands in front of you, and almost nothing gets past it. Press again, or wait: it runs down the street, harder for every blow it took." },
			tide = { like = "wave", ask = "aim", def = { range = 28, width = 6.5, delay = 1.2 }, words = "The sea goes out and takes their footing with it. Then it comes back down the whole street, and once more on its way home." },
			horizon = { timing = "again", ask = "aim", def = { range = 34, radius = 4, presses = 5, window = 1.1 }, words = "Five arrows, shot from past the edge of sight. Aim and press for each. The last one hits hardest." },
			host = { like = "wave", ask = "aim", def = { range = 28, width = 6.5 }, words = "The whole host rides from behind you, through everything in front, turns round at the end of the street and rides back." },
			grave = { timing = "again", ask = "place", def = { range = 28, radius = 10, duration = 4 }, words = "Two hands as big as houses come up on both sides of the place you aim at, and everyone you raised climbs out between them and strikes for four seconds. Press again, or wait: the hands clap shut." },
			bloom = { timing = "lasts", ask = "place", def = { radius = 11, duration = 6, tick = 0.5 }, words = "A tree as tall as a tower grows where you stand. Its shade mends your people, its roots hold your foes, and at the end all its fruit falls." },
			choir = { timing = "again", ask = "beat", def = { radius = 12, beats = 4, beat = 0.7 }, words = "Four beats, each wider than the last. Press on the beat: that one is sung by everyone, hits harder and mends." },
			dawn = { timing = "lasts", ask = "place", def = { radius = 10, duration = 6, tick = 0.5 }, words = "The sun stands still over you for six seconds. In its light your people can't fall, and their wounds close. Foes in it burn, and the last second burns most." },
		},
	},
}
local FORM_OF = {
	[V .. "skyline_cut"] = "form_class skyline", [V .. "sky_down"] = "form_class skydown", [V .. "nine_doors"] = "form_class doors",
	[V .. "here_i_stand"] = "form_class stand", [V .. "one_arrow"] = "form_class arrow", [V .. "first_light"] = "form_class light",
}
for id, r in Forms.REIGN do
	FORM_OF[r.ult] = "form_reign " .. id
end
for _, keys in Forms.KEYS do
	for _, k in keys do
		FORM_OF[k[1]] = k[3]
	end
end
-- (each measured on one S Gate's boss, tests/form_check 3: about a sixth of its Health at S+, a fifth at
-- SS+, a quarter for a crown's, against 5 to 20 of a hundred for an everyday one)
local POWER = {
	skyline = 0.58, skydown = 0.6, doors = 0.52, stand = 1.15, arrow = 1.05, light = 0.54,
	edges = 0.8, furnace = 0.44, winter = 0.52, mountain = 0.41, sky = 0.43, dawn = 0.44,
	anvil = 0.38, wilds = 0.4, codex = 0.45, storm = 0.36, veil = 0.48, venoms = 0.345, bastion = 0.42, tide = 0.4, horizon = 0.38, host = 0.45, grave = 0.45, bloom = 0.6, choir = 0.55,
}
-- (and what only the Arch Monarch has: Hunter/ArchMonarch)
PLAYS.arch = Arch.PLAY
for _, r in Arch.ROWS do
	FORM_OF[r[1]] = "arch " .. r[5]
end
for _, p in PLAYS do
	for form, f in p.forms do
		f.def.power = POWER[form] or Arch.POWER[form]
	end
end
Forms.PLAYS = PLAYS
Forms.FORM_OF = FORM_OF
function Forms.join(MovePlay: any, MovePlays: any)
	for name, p in PLAYS do
		MovePlay.PLAYS[name] = p
	end
	for id, spec in FORM_OF do
		MovePlays[id] = spec
	end
end

-- ══ their rows (Hunter/Abilities finishes them like any other move) ══════════
-- `unlock` is there only while the form is on, so no list shows them and no bar keeps one
Forms.sets = {}
local function row(id: string, name: string, classes: { string }?, up: number, element: string, slot: string?, power: number?)
	table.insert(Forms.sets, {
		base = { class = "any", classes = classes, group = "form", element = element, unlock = Forms.unlock(id), monarch = "form", inForm = true },
		rows = { { id, name, slot or "G", 6, "cataclysm", "Only while the form is on.", { upTier = up, manaMul = 1, keyHit = power } } },
	})
end
for class, c in Forms.CLASS do
	local element = if class == "healer" then "holy" elseif class == "mage" then "mana" else "physical"
	row(c.ult, c.name, { class }, 1, element)
	for slot, k in Forms.KEYS[class] do
		row(k[1], k[2], { class }, 2, element, slot, k[4])
	end
end
local ELEMENT = { edges = "physical", furnace = "fire", winter = "frost", mountain = "earth", sky = "wind", dawn = "holy",
	anvil = "earth", wilds = "physical", codex = "mana", storm = "lightning", veil = "void", venoms = "venom", bastion = "holy", tide = "water", horizon = "physical", host = "mana", grave = "grave", bloom = "life", choir = "sound" }
for id, r in Forms.REIGN do
	row(r.ult, r.name, nil, 3, ELEMENT[id])
end
for _, r in Arch.ROWS do
	row(r[1], r[2], nil, 3, r[4], r[3], r[6])
end

return Forms
