--[[
	HOW EACH CLASS PLAYS, AND WHAT MP IS FOR (BitLeveling). Two things that belong together, plain
	data and pure functions: the server applies them (server/HunterLive/Ways), the client says them.

	HANDS    what a class puts into a plain blow and into a move (Scaling.unit's `hands`). A Mage's
	         staff is light and their spells are most of what they do; a Fighter's and an Assassin's
	         day is about half and half.

	MP       a bar is about one round of moves, no more. It comes back slowly on its own, slower
	         still while you are casting; most of it is EARNED, by fighting well (EARN), and each
	         class has a way of its own (WAYS). Under LOW every string's end gives double, and a Q
	         goes off HOLLOW: for half, free, and it leaves the rest of the bar alone. So a bar that
	         ran dry grows back into an R or an E while you fight, whatever you press; an ultimate
	         is what you hold back for.

	WAYS     what each class does that nobody else can. Four steps, at Hunter rank E, D, B and S;
	         what comes after S belongs to the class upgrades (Hunter/Ladder). Shares go into the
	         groups of Hunter/Scaling (MOMENT for a move or blow about to start, TARGET for one foe);
	         strikes of their own are counted in plain blows and go through the same ceiling.
]]
local W = {}

-- ══ blows and moves ════════════════════════════════════════════════════════════════════════
-- (a move's share is by rank, E to S: a Mage's spells grow so much from tier to tier that the same
-- share would leave the others behind at the top and the Mage behind at the start)
W.HANDS = {
	fighter = { blow = 1, move = { 1.25, 1.05, 1.2, 1.08, 1, 1 } },
	assassin = { blow = { 0.75, 0.73, 0.78, 0.83, 0.88, 0.88 }, move = { 1.2, 0.95, 0.98, 0.93, 0.82, 1.08 } },
	ranger = { blow = { 0.92, 1, 1, 1, 1, 1 }, move = { 1.15, 1.2, 1, 1.15, 0.9, 0.95 } },
	tanker = { blow = { 1.01, 1.12, 1.05, 1.01, 1.1, 1.01 }, move = { 1.6, 1.85, 1.85, 1.75, 1.55, 1.4 } },
	mage = { blow = 0.82, move = { 1.5, 1.15, 0.87, 0.78, 0.71, 0.68 } },
	healer = { blow = { 1, 1, 1.1, 1.3, 1.1, 1.1 }, move = { 1.05, 1.55, 1.3, 1.15, 1.65, 1 } },
} :: { [string]: any }
function W.hands(class: string?, kind: string, rank: number?): number
	local h: any = class and W.HANDS[class]
	h = h and (if kind == "skill" then h.move else h.blow)
	return if type(h) == "table" then h[math.clamp(math.floor(rank or 1), 1, 6)] else h or 1
end

-- ══ MP ═════════════════════════════════════════════════════════════════════════════════════
-- every number is a share of the whole bar
W.EARN = {
	ender = 0.026, -- the last blow of a string of light ones, landed
	heavy = 0.043, -- the same, ended with a heavy one
	dodge = 0.04, -- a blow slipped at the last moment
	parry = 0.05,
	guard = 0.1, -- breaking a guard, for everyone near
	kill = 0.02,
	elite = 0.08,
	potion = 0.3,
}
W.EARN_WORDS = {
	ender = "a full string", heavy = "a heavy finish", dodge = "slipped it", parry = "turned it", guard = "broke its guard", kill = "a kill", elite = "a kill", potion = "potion", way = "",
}
W.LOW = 0.3 -- under this share of the bar a string's end gives double, and a Q leaves it alone
W.LOW_GAIN = 2
W.HOLLOW = 0.5 -- a Q with no MP behind it
-- A Q NEVER EATS THE LAST OF THE BAR: where it would take it under LOW it goes off hollow, for free.
-- (Pressed each time it came back, it used to take every bit the fight gave, and no other move was ever cast)
function W.hollow(cur: number, max: number, cost: number): boolean
	return cost > 0 and cur - cost < max * W.LOW
end
W.EARN_FASTER = 0.35 -- how much of "MP comes back faster" counts for what is earned
W.CAST_CALM = 4 -- seconds after a cast before MP comes back at its full pace
W.CAST_REGEN = 0.35 -- and its pace until then
-- "MP comes back x% faster" (perks, gear, stars, the Mana stat) is for what comes back by itself;
-- some of it counts for what is earned, too
function W.earned(share: number, faster: number, low: boolean?): number
	return share * (1 + W.EARN_FASTER * math.max(-0.8, faster)) * (if low then W.LOW_GAIN else 1)
end

-- STAYING ALIVE (keep): a Tanker and a Healer have their guard and their heals; the four others get a
-- little Health back for doing their own way well, so nobody has to stop fighting to live.
-- ══ the six ways ═══════════════════════════════════════════════════════════════════════════
W.STEPS = { 1, 2, 4, 6 } -- the Hunter rank each step comes at
W.LIST = {
	{
		class = "fighter", id = "follow", name = "Follow Through", stat = "strength",
		line = "Strings and moves feed each other, and the longer the fight, the greater your Fury.",
		mp = "A string's end gives half again as much MP; a Follow Through gives back 2% Health.",
		-- (fury: how much harder each of furyMost hits, furyGuard: how much less each lets hurt; gone furyFor
		-- seconds after the last one)
		v = { fury = 0.04, furyGuard = 0.01, furyMost = 4, furyFor = 6, window = 2, moment = 0.22, cheaper = 0.25, ender = 0.25, enderFor = 3.5, sooner = 3, mana = 0.12, echoEvery = 3, echo = 0.4, enderMp = 1.5, keep = 0.021 },
		steps = {
			{ "Follow Through", "A move pressed within 2 seconds of a string's last blow hits 22% harder and costs a quarter less MP. A finished string, a broken guard and every blow you take build your Fury, 4 at most: each makes you hit 4% harder, and what hits you hurts 1% less. It is gone 6 seconds after the last." },
			{ "Both Ways", "After a move lands, your next string's last blow hits 25% harder." },
			{ "Wide Open", "Breaking a guard brings your R back 3 seconds sooner and gives 12% more MP." },
			{ "Second Wave", "Every third move that follows a string strikes again, for 40%." },
		},
	},
	{
		class = "assassin", id = "rush", name = "Rush", stat = "agility",
		line = "In, behind them, gone. A blow from behind hits 60% harder.",
		mp = "A blow from behind gives 0.8% MP and 0.4% Health; a perfect dodge 5%.",
		v = { last = 3, haste = 0.12, crit = 0.15, behindMp = 0.008, back = 1, shadowEvery = 4, shadow = 0.6, keep = 0.004, slip = 0.05, gone = 1.2, goneNear = 26, goneAgain = 2.5 },
		steps = {
			{ "Rush", "Your E, or a dash through a foe's blow, starts a rush: for 3 seconds your blows come 12% quicker and crit 15% more from behind. And you vanish: for a moment common foes go for where you were." },
			{ "Nobody There", "A perfect dodge or a kill brings your E back at once." },
			{ "Cold Hands", "While rushing, a move from behind hits 20% harder." },
			{ "Two of You", "While rushing, every fourth blow from behind is struck twice, the second for 60%." },
		},
		more = { behindMove = 0.2 },
	},
	{
		class = "ranger", id = "eye", name = "Weak Spot", stat = "agility",
		line = "Keep your distance and your aim: the third hit finds it.",
		mp = "Each weak spot found gives 3% MP and 1% Health.",
		v = { far = 20, every = 3, edge = 0.45, mp = 0.03, open = 0.08, openFor = 5, pierce = 0.6, pierceRange = 26, keep = 0.0095 },
		steps = {
			{ "Weak Spot", "Every third hit in a row on one foe from 20 studs or more finds its weak spot: 45% harder." },
			{ "Step Back", "After a perfect dodge or a dash, your next hit from afar finds it at once." },
			{ "Called Out", "A weak spot stays open 5 seconds: everyone hits that foe 8% harder." },
			{ "Through and Through", "What finds a weak spot flies on into the nearest foe behind, for 60%." },
		},
	},
	{
		class = "mage", id = "weave", name = "Weave", stat = "intelligence",
		line = "Never the same spell twice: each new one hits harder, and a big one charges the ground.",
		mp = "Your staff's blows give 0.4% MP and 0.1% Health; an R or ultimate at three threads wards you for 8%.",
		v = { most = 3, each = 0.09, blowMp = 0.004, cheaper = 0.3, caught = 3, back = 0.2, echo = 0.35, lasts = 12, keep = 0.08, keepFor = 8, drink = 0.0012,
			field = 0.8, fieldFor = 6, fieldSlow = 0.6, fieldMost = 2, fieldR = { 11, 20 } }, -- (field: plain blows a second)
		steps = {
			{ "Weave", "Each move that isn't the one before adds a thread (3 at most). Each thread makes your moves hit 9% harder; the same move twice drops them." },
			{ "Full Pattern", "At three threads your next R or ultimate costs 30% less MP and charges the ground it strikes: for 6 seconds whatever stands there is hurt and slowed." },
			{ "Fed Back", "A move that catches three foes, or one already burning, frozen or marked, gives a fifth of its MP back." },
			{ "Afterimage of a Spell", "At three threads an R or an ultimate goes off again on whatever it struck, for 35%." },
		},
	},
	{
		class = "tanker", id = "grudge", name = "Grudge", stat = "vitality",
		line = "What you strike comes for you, and what it throws is yours to give back.",
		mp = "A blow stopped on your guard gives 4% MP, a parry 6% more.",
		v = { full = 0.26, most = 5, radius = 13, blockMp = 0.04, parryMp = 0.06, start = 0.25, own = 0.35, cover = 14, coverCut = 0.28, pull = 18, barrier = 0.1, barrierFor = 6, mend = 0.01, big = 5.2, hold = 4, threat = 2.5 },
		steps = {
			{ "Grudge", "What you strike comes for you for 4 seconds, and a boss minds you far more. Every blow you stop or take fills your Grudge. A string's heavy finish or an R lets it go: a shock worth up to 5 blows on everything around you." },
			{ "Stand Behind Me", "While you guard, friends within 14 studs take over a quarter less, and it fills your Grudge." },
			{ "Come Here", "Let go at full, it drags them in, turns them to you, and leaves a barrier of 10% Health on you and everyone near." },
			{ "Never Mind the Pain", "It holds up to 5.2 blows, and letting it go gives back a little Health." },
		},
	},
	{
		class = "healer", id = "light", name = "Overflow", stat = "willpower",
		line = "Your healing hurts them: what isn't needed becomes light.",
		mp = "Each mark a heal bursts gives 1.5% MP.",
		v = { own = 0.4, perShare = 14, most = 3, mostUlt = 9, least = 0.5, weary = 0.4, wearyMost = 0.8, wearyFor = 14, range = 34, marks = 3, marks4 = 5, burst = 1.3, burstMp = 0.015, markFor = 14, low = 0.3, more = 0.5, guard = 0.5, guardFor = 2.5, save = 0.2, saveRange = 28, saveCd = 90, saveOwn = 240, chain = 3 },
		steps = {
			{ "Overflow", "Healing past full Health becomes light and strikes the nearest foe. Heals on the same Hunter within 14 seconds mend 40% less each time. On yourself they mend 40% (20% against Extreme). What is lost turns to light too. The last blow of your strings leaves a mark on what it hits (3 at most); any heal of yours bursts them." },
			{ "Caught You", "Healing someone under 30% Health does half as much again and halves what hits them for 2.5 seconds." },
			{ "Not Today", "Once every 90 seconds, a blow that would fell a friend near you leaves them standing at 20%. You, once every 4 minutes." },
			{ "Morning", "The light strikes three foes at once, and a foe can carry 5 marks." },
		},
	},
} :: { any }
W.of = {} :: { [string]: any }
for _, w in W.LIST do
	W.of[w.class] = w
end
-- how many of a class's steps a Hunter of this rank has
function W.step(rank: number?): number
	local n = 0
	for i, r in W.STEPS do
		if (rank or 0) >= r then
			n = i
		end
	end
	return n
end
-- the way as a page shows it: { name, line, mp, stat, steps = { { name, line, on, rank } } }
function W.view(class: string?, rank: number?): any?
	local w = class and W.of[class]
	if not w then
		return nil
	end
	local n, steps = W.step(rank), {}
	for i, s in w.steps do
		table.insert(steps, { name = s[1], line = s[2], on = i <= n, rank = W.STEPS[i] })
	end
	return { name = w.name, line = w.line, mp = w.mp, stat = w.stat, steps = steps }
end
-- the Grudge a blow of `share` of full Health fills (0..1)
function W.grudge(share: number): number
	return math.clamp(share / W.of.tanker.v.full, 0, 1)
end
function W.problems(): { string }
	local out = {}
	for _, w in W.LIST do
		if #w.steps ~= #W.STEPS or not W.HANDS[w.class] then
			table.insert(out, w.class .. " is missing a step or its hands")
		end
	end
	return out
end
return W
