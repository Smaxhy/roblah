--[[
	AFTER THE CROWN (BitLeveling, ORIGINAL GAME CONTENT): what a Monarch does next.

	  weeks[n]      THE CROWN GATE: one Gate a week for everyone who wears a crown, four that take
	                turns. Walked in one go against the clock, and the best times go on a board
	                (server/HunterLive/AfterCrown). Each asks for one of the things the trials taught,
	                harder, and each has an OATH: something you go in without.
	  rivals[class] THE RIVAL: another Monarch who comes to see whose crown is real. One fight.

	Both are read like a class's trials (Games/BitLeveling/ClassTrials says how).
	oath = { id, line }: "potions" (none), "still" (no mending yourself between halls), "time"
	(foes grow fiercer every minute), "crowd" (two more at a time)
]]
local SEO = "Warden Seo"

local weeks: { any } = {
	{
		theme = "throne",
		title = "The Crown Gate: The Empty Court",
		bossName = "The Regent",
		bossTitle = "It has kept the chair warm for somebody else",
		bossKind = "glass_sovereign",
		bossScale = 2.2,
		oath = { id = "potions", line = "No potions." },
		stages = {
			{ name = "The Petitioners", goal = "chain", count = 22, gap = 5, alive = 7, hp = 1.6, dmg = 2.4, say = "Twenty-two in a row, five seconds apart.", tip = "Hurt three before you finish one." },
			{ name = "The Bodyguard", goal = "duel", foes = { 1, 1, 1 }, hp = 4.8, dmg = 2.9, kind = "dragonkin_knight", rule = "mix", rules = { "answer", "string", "heavy" }, each = true, say = "Three of the court's best, and each guards differently.", tip = "Read the line at the top before you move." },
			{ name = "The Empty Chair" },
		},
		keeper = {
			{ rule = "answer", say = "It bows first. It wants you to do the same.", tip = "First: slip its blow, then strike." },
			{ rule = "seal", say = "It fights from inside the carpet's light. So must you.", tip = "Second: only inside the lit ring." },
			{ rule = "mix", rules = { "heavy", "answer", "string" }, every = 10, say = "It has stopped being polite.", tip = "Third: it changes every ten seconds." },
		},
		beats = { boss = { { who = "{boss}", line = "*it stands up from a chair that isn't its own*", tone = "boss" } }, won = { { who = SEO, line = "The chair's empty again. It suits you less than you'd think, {you}." } } },
	},
	{
		theme = "ridge",
		title = "The Crown Gate: The Storm Season",
		bossName = "The Front",
		bossTitle = "Four seasons of bad weather, walking",
		bossKind = "sky_totem",
		bossScale = 2.2,
		oath = { id = "time", line = "Everything in here grows fiercer every minute." },
		stages = {
			{ name = "Low Pressure", goal = "seals", count = 14, radius = 9, alive = 7, hp = 1.6, dmg = 2.3, say = "Fourteen, inside the lit ring.", tip = "Fight at the ring's edge. Let them fall inside it." },
			{ name = "The Lightning Rods", goal = "marks", count = 12, gap = 9, alive = 7, hp = 1.6, dmg = 2.3, say = "Only the marked ones. The rest are bait.", tip = "Keep your wide moves in your pocket." },
			{ name = "The Eye of It" },
		},
		keeper = {
			{ rule = "string", say = "Gusts slide off it. Finish what you start.", tip = "First: only the ends of strings count." },
			{ rule = "seal", say = "The eye is moving. Keep it inside the ring.", tip = "Second: only inside the lit ring." },
			{ rule = "none", say = "The wind has dropped. Now, before it turns.", tip = "Third: nothing guards it, and it hits its hardest." },
		},
		beats = { boss = { { who = "{boss}", line = "*the rain stops falling, and hangs there*", tone = "boss" } }, won = { { who = SEO, line = "Clear skies over the whole country, {you}. The weather people are furious." } } },
	},
	{
		theme = "street",
		title = "The Crown Gate: The Last Bus",
		bossName = "The Terminus",
		bossTitle = "Everybody gets off here",
		bossKind = "furnace_walker",
		bossScale = 2.6,
		oath = { id = "crowd", line = "Two more of them at a time." },
		stages = {
			{ name = "The Stop", goal = "guard", thing = "shelter", what = "The shelter", time = 60, alive = 5, bite = 3, dmg = 2.4, say = "Eleven people in there, waiting for a bus.", tip = "Hit each one once, so that they come for you." },
			{ name = "The Crossing", goal = "hold", time = 55, radius = 12, alive = 5, dmg = 2.4, say = "Hold the crossing until the lights change.", tip = "Dodge along the ring, not out of it." },
			{ name = "End of the Line" },
		},
		keeper = {
			{ rule = "hand", hand = "minotaur_champion", handName = "The Conductor", say = "The Conductor keeps it running. Put that one down first.", tip = "First: drop the Conductor, then you have twelve seconds." },
			{ rule = "heavy", say = "Its doors are shut. Knock hard.", tip = "Second: only heavy blows get through." },
			{ rule = "mix", rules = { "answer", "heavy" }, every = 10, say = "It isn't stopping for anybody now.", tip = "Third: it changes every ten seconds." },
		},
		beats = { boss = { { who = "{boss}", line = "*a bell rings twice, and the street lamps go out one by one*", tone = "boss" } }, won = { { who = SEO, line = "Eleven people got home tonight. They're telling everyone the bus was late, {you}." } } },
	},
	{
		theme = "crypt",
		title = "The Crown Gate: The Long Table",
		bossName = "The Host of the House",
		bossTitle = "It has laid one place too many",
		bossKind = "masque_of_the_court",
		bossScale = 2.4,
		oath = { id = "still", line = "You don't mend between halls." },
		stages = {
			{ name = "The Candles", goal = "lamps", count = 6, sweeps = 3, alive = 4, hp = 1.3, dmg = 2.3, say = "Put out six lamps. Stay out of the moving light.", tip = "A dash goes through the light unseen." },
			{ name = "The Two Butlers", goal = "duel", foes = { 2 }, hp = 5, dmg = 2.8, kind = "dark_elf_inquisitor", rule = "turn", say = "One serves while the other watches.", tip = "Only the marked one can be hurt." },
			{ name = "The Head of the Table" },
		},
		keeper = {
			{ rule = "quiet", say = "It is a good host. It listens. Let it finish.", tip = "First: two seconds of quiet, then strike." },
			{ rule = "answer", say = "It has picked up the carving knife.", tip = "Second: slip its blow, then strike." },
			{ rule = "mix", rules = { "dash", "answer", "quiet" }, every = 10, say = "It would like you to stay for ever.", tip = "Third: it changes every ten seconds." },
		},
		beats = { boss = { { who = "{boss}", line = "*it pulls out the last chair for you*", tone = "boss" } }, won = { { who = SEO, line = "You left before pudding, {you}. Nobody ever has." } } },
	},
}
for i, w in weeks do
	w.trial = { tier = 3, hp = 1.2, dmg = 1.85, lead = 5.8, line = w.oath.line }
	w.crownGate = i
	w.beats.enter = { { who = SEO, line = "One Gate a week for people like you, {you}. No warden is coming in after you to help. " .. w.oath.line } }
	w.beats.lost = { { who = SEO, line = "We've got you. It's there until the week turns." } }
	w.beats.fled = { { who = SEO, line = "Out. The clock doesn't mind. Come back and beat it." } }
end

-- ── the rivals: each class meets the one who fights least like it ──
local function rival(d: any): any
	return {
		theme = d.theme,
		title = "The Rival",
		bossName = d.name,
		bossTitle = d.title,
		bossKind = "minotaur_champion", -- (if their own body can't be made)
		bossScale = 1,
		hunter = { class = d.class, sub = d.sub, tier = 3, name = d.name, reign = d.reign },
		rival = true,
		trial = { tier = 3, hp = 1.1, dmg = 1.7, lead = 5.4, line = "Two crowns, one city." },
		stages = { { name = d.place } },
		keeper = d.keeper,
		beats = {
			enter = { { who = d.name, line = d.enter } },
			boss = { { who = "{boss}", line = d.boss, tone = "boss" } },
			won = { { who = d.name, line = d.won } },
			lost = { { who = d.name, line = d.lost } },
			fled = { { who = d.name, line = "Go home, then. I know the way." } },
		},
		crown = nil,
	}
end
local rivals: { [string]: any } = {
	fighter = rival({ theme = "ridge", place = "The Bare Hill", name = "Sunniva Orre", class = "ranger", sub = "marksman", reign = "horizon", title = "Monarch of the Far Horizon, she says",
		enter = "They told me you win up close. So I brought a hill.", boss = "*she hasn't drawn the bow yet, and you are already in her way*", won = "You walked through all of it. I counted. Keep the crown.", lost = "Too slow. Come and find me when you aren't.",
		keeper = { { rule = "dash", say = "She keeps you at arrow's length. Come in fast.", tip = "First: strike out of a dash." }, { rule = "answer", say = "She has put the bow down and drawn a knife.", tip = "Second: slip her blow, then strike." }, { rule = "none", say = "No more tricks from either of you.", tip = "Last: nothing guards her, and she hits her hardest." } } }),
	mage = rival({ theme = "crypt", place = "The Dark Hall", name = "Corvin Sallow", class = "assassin", sub = "phantom", reign = "veil", title = "Monarch of the Silent Veil, he says",
		enter = "You need a moment to cast. I need less than that.", boss = "*you can hear his voice, but not where it is coming from*", won = "You waited for me. Nobody ever waits. Well played.", lost = "You were looking where I'd been.",
		keeper = { { rule = "cast", say = "He slips through bolts like rain. Use whole moves.", tip = "First: a move, then three seconds." }, { rule = "seal", say = "There's one lit place in this hall. Make him cross it.", tip = "Second: only inside the lit ring." }, { rule = "none", say = "He has stopped hiding.", tip = "Last: nothing guards him, and he hits his hardest." } } }),
	assassin = rival({ theme = "fort", place = "The Courtyard", name = "Halvard Brome", class = "tanker", sub = "bulwark", reign = "bastion", title = "Monarch of the Last Bastion, he says",
		enter = "Take your time. I'm not going anywhere. I never do.", boss = "*he plants his shield, sits down behind it, and waits*", won = "Behind me. Of course. In thirty years, you're the first.", lost = "You came from the front in the end. They all do.",
		keeper = { { rule = "back", say = "There's no way through that shield. Go round.", tip = "First: from behind." }, { rule = "quiet", say = "He braces for as long as you keep hitting him.", tip = "Second: two seconds of quiet, then strike." }, { rule = "none", say = "The shield has split.", tip = "Last: nothing guards him, and he hits his hardest." } } }),
	tanker = rival({ theme = "forge", place = "The Foundry Floor", name = "Ilse Kadar", class = "mage", sub = "emberwright", reign = "furnace", title = "Monarch of the Crimson Furnace, she says",
		enter = "Everything melts. Walls too. I've checked.", boss = "*the floor round her feet begins to run*", won = "You're still standing there. How are you still standing there?", lost = "See? Walls too.",
		keeper = { { rule = "block", say = "Let her burn your guard. Then answer.", tip = "First: take it on your guard, then strike." }, { rule = "heavy", say = "She has wrapped herself in slag. Break it.", tip = "Second: only heavy blows get through." }, { rule = "none", say = "The fire's going out.", tip = "Last: nothing guards her, and she hits her hardest." } } }),
	ranger = rival({ theme = "throne", place = "The Old Arena", name = "Dagny Voss", class = "fighter", sub = "blade_master", reign = "edges", title = "Monarch of the Thousand Edges, she says",
		enter = "I've never missed either. I just stand closer.", boss = "*eleven swords come out of the floor, and she takes none of them*", won = "I never got within ten paces of you. I hated every minute.", lost = "You let me get close. Don't do that.",
		keeper = { { rule = "far", say = "She wants you close. Don't give her that.", tip = "First: from twenty paces or more." }, { rule = "still", say = "She has begun to circle. Let her, and breathe.", tip = "Second: a second of standing still, then strike." }, { rule = "none", say = "She has thrown the last sword away.", tip = "Last: nothing guards her, and she hits her hardest." } } }),
	healer = rival({ theme = "grove", place = "The Concert Lawn", name = "Emeric Thale", class = "healer", sub = "choirwarden", reign = "choir", title = "Monarch of the Resounding Choir, he says",
		enter = "Two of us, and neither will fall down. This could take all night.", boss = "*somewhere behind him, sixty people breathe in*", won = "You kept going longer than the song did. Nobody has.", lost = "You stopped for breath. A choir takes turns.",
		keeper = { { rule = "gift", say = "He mends himself with every note. Mend more.", tip = "First: heal, then strike." }, { rule = "answer", say = "He's conducting. Break the beat.", tip = "Second: slip his blow, then strike." }, { rule = "none", say = "The choir has stopped singing.", tip = "Last: nothing guards him, and he hits his hardest." } } }),
}

local CrownGates = { weeks = weeks, rivals = rivals }
-- which week it is, and whose turn (the same on every server: Mondays, UTC)
function CrownGates.week(t: number): (number, number, number)
	local since = t - 4 * 86400 -- (the epoch was a Thursday)
	local n = math.floor(since / 604800)
	return n, n % #weeks + 1, 604800 - since % 604800
end

-- the doors, for the walked dungeon (Spec.storyDungeons): what is behind them is picked above
CrownGates.gates = {
	crown_gate = { safe = true, theme = "throne", title = "The Crown Gate", bossName = "The Regent", bossTitle = weeks[1].bossTitle, bossKind = "glass_sovereign", bossScale = 2.2, trial = weeks[1].trial, rooms = { { name = "One" }, { name = "Two" }, { name = "Three" } }, beats = weeks[1].beats },
	crown_rival = { safe = true, theme = "ridge", title = "The Rival", bossName = "The Rival", bossTitle = "Another crown", bossKind = "minotaur_champion", bossScale = 1, trial = rivals.fighter.trial, rooms = { { name = "One" } }, beats = {} },
}

return CrownGates
