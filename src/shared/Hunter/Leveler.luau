--[[
	THE LEVELER'S OWN RULES (BitLeveling, ORIGINAL GAME CONTENT; docs/LEVELER.md part A). A life that is the Leveler
	(life.flags.leveler: Rank Day, or THE SYSTEM) doesn't grow like other Hunters. Plain data and pure functions, no
	Roblox globals: server/HunterLive/Leveler applies it, client/UI/LevelerPanel shows it, the tests read it.

	  EXPERIENCE  what fell is worth more the further it stood over you (GAP), and a Gate pays again for what nobody
	              else would have tried in it (FEATS)
	  WALLS       at certain levels the level stands still until one hard thing is done
	  POINTS      one with every level, and each wall's; what one stat can take grows with every wall
	  OVERCOME    a line of their own: what you beat that should have stopped you. It makes blows and Health more
	  TASKS       three a day, one a week, six standing ones

	Kept in the Hunter record as `lev` (profile.Data.hlProg.lev: this life's, like the level itself):
		{ v, walls, wall = { [deed] = n }, over, won = { [source] = n }, held, tasks = { day, list, pick, rest }, week = { id, n },
		  stand = { [id] = steps done }, count = { [what] = n }, was = { what yesterday was like }, old }
]]
local Leveler = {}

-- blue, and the pale line that only a Leveler has
Leveler.BLUE = { 84, 158, 255 }
Leveler.PALE = { 226, 238, 255 }

-- ══ 1. EXPERIENCE ══════════════════════════════════════════════════════════
-- by how many ranks the Gate (or the foe) stands over you: a mark above S counts as a rank
Leveler.GAP = { [-2] = 0.1, [-1] = 0.25, [0] = 0.6, [1] = 1.5, [2] = 2.25, [3] = 3 }
function Leveler.gap(own: number, rank: number, plus: number?): number
	return math.clamp(math.floor(rank) - math.max(1, math.floor(own)) + (if rank >= 6 then math.floor(tonumber(plus) or 0) else 0), -5, 3)
end
function Leveler.worth(gap: number): number
	return Leveler.GAP[math.clamp(gap, -2, 3)]
end
-- what has no rank to measure against
Leveler.OTHER = { crystal = 0.25, cache = 0.25, help = 0.5, respond = 0.25, watch = 0.25, held = 1, bounty = 0.25, practice = 0.25, year = 1, cast = 0.5, carry = 1 }
-- WHAT NOBODY ELSE WOULD TRY: each a share of everything that Gate paid you, before the table above
Leveler.FEATS = {
	{ id = "clean", share = 0.06, most = 5, name = "Halls without being hit", marks = 1 },
	{ id = "early", share = 0.2, name = "The boss before its time", marks = 2 },
	{ id = "alone", share = 0.2, name = "Alone", marks = 2 },
	{ id = "dry", share = 0.1, name = "No potion", marks = 1 },
	{ id = "still", share = 0.15, name = "Not one blow from the boss", marks = 3 },
	{ id = "unhurt", share = 0.4, name = "Never hit at all", marks = 6 },
	{ id = "brink", share = 0.15, name = "Won from under 15% Health", marks = 2 },
} :: { any }
Leveler.featById = {} :: { [string]: any }
for _, f in Leveler.FEATS do
	Leveler.featById[f.id] = f
end
-- a boss's time, in seconds, by rank: what a typical Hunter of that rank needs when it goes well. up: the class
-- upgrade (each hits far harder), plus: a mark above S (far more Health)
local PAR, PAR_UP, PAR_PLUS = { 90, 80, 85, 90, 90, 90 }, { [0] = 1, 0.6, 0.42, 0.3 }, { [0] = 1, 1.5, 2, 2.6 }
function Leveler.par(rank: number, up: number?, plus: number?): number
	return math.floor(PAR[math.clamp(rank, 1, 6)] * PAR_UP[math.clamp(math.floor(up or 0), 0, 3)] * PAR_PLUS[math.clamp(math.floor(plus or 0), 0, 3)] + 0.5)
end
-- what a won Gate was, for the feats: f = { gap, hit, potions, alone, clean, bossSecs, par, bossHits, low }
-- -> { { id, n } }, the share in all, and the marks it leaves on Overcome (none under your rank)
function Leveler.feats(f: any): ({ any }, number, number)
	local out, share, marks = {}, 0, 0
	local function add(id: string, n: number)
		local d = Leveler.featById[id]
		n = math.min(n, d.most or 1)
		if n > 0 then
			table.insert(out, { id = id, n = n })
			share += d.share * n
			marks += d.marks * n
		end
	end
	add("clean", tonumber(f.clean) or 0)
	add("early", if f.bossSecs and f.par and f.bossSecs <= f.par then 1 else 0)
	add("alone", if f.alone then 1 else 0)
	add("dry", if (f.potions or 0) == 0 then 1 else 0)
	add("still", if f.bossSecs and (f.bossHits or 0) == 0 then 1 else 0)
	add("unhurt", if (f.hit or 0) == 0 and (f.halls or 0) >= 2 then 1 else 0)
	add("brink", if (f.low or 1) <= 0.15 then 1 else 0)
	if f.gap < 0 then
		marks = 0
	end
	return out, share, marks
end
-- everything one Gate of a rank pays another Hunter, about (its clear, its boss, two elites, thirty others)
Leveler.GATE = { 115, 140, 860, 1750, 2750, 4500 }

-- how XP works for them, in four lines (the window says these)
Leveler.HOW = {
	"What is weaker than you is worth almost nothing. What is stronger is worth far more.",
	"A hall without being hit, a boss before its time, alone, no potion: each pays again.",
	"Your own tasks pay on top of it. Three a day count by themselves.",
	"At a wall your level stands still until you have done one hard thing.",
}

-- ══ 2. WALLS ═══════════════════════════════════════════════════════════════
-- each: the level it stands at, its name, what it says, and two deeds: one is enough.
-- on: what is counted ("gate" a Gate won, "boss" a Gate's boss brought down); want: what has to be true of it
-- (Leveler.fits); need: how many; row: in a row, one that isn't so begins again
Leveler.WALLS = {
	{ at = 50, name = "The First No", line = "So far it was only practice.", deeds = {
		{ id = "w1a", on = "gate", want = { gap = 1 }, need = 1, say = "Clear a Gate one rank above yours." },
		{ id = "w1b", on = "boss", want = { gap = 0, alone = true, dry = true }, need = 1, say = "Bring down a boss of your rank or higher alone, with no potion." },
	} },
	{ at = 100, name = "Every Hall of It", line = "Strong is not enough here. Be careful.", deeds = {
		{ id = "w2a", on = "gate", want = { gap = 0, clean = 4 }, need = 1, say = "In one Gate of your rank or higher, clear 4 halls without being hit." },
		{ id = "w2b", on = "gate", want = { gap = 0, alone = true, low = 0.15 }, need = 1, say = "Win a Gate of your rank or higher alone, from under 15% Health." },
	} },
	{ at = 200, name = "Before It Wakes", line = "It was never going to be a fair fight. Make it a short one.", deeds = {
		{ id = "w3a", on = "boss", want = { gap = 0, alone = true, early = true }, need = 2, say = "Bring down 2 bosses of your rank or higher alone, each before its time." },
		{ id = "w3b", on = "boss", want = { gap = 0, still = true }, need = 2, say = "Bring down 2 bosses of your rank or higher without one blow from them." },
	} },
	{ at = 300, name = "Two Steps Too High", line = "Nobody would let you in there. Go in.", deeds = {
		{ id = "w4a", on = "gate", want = { gap = 2 }, need = 1, say = "Clear a Gate two ranks above yours (at S: SS+)." },
		{ id = "w4b", on = "gate", want = { gap = 1, alone = true }, need = 3, say = "Clear 3 Gates above your rank, alone." },
	} },
	{ at = 450, name = "Nothing to Drink", line = "What keeps you up has to be you.", deeds = {
		{ id = "w5a", on = "gate", want = { gap = 1, dry = true }, need = 3, row = true, say = "Clear 3 Gates above your rank in a row with no potion." },
		{ id = "w5b", on = "gate", want = { gap = 0, kind = "red", alone = true, dry = true }, need = 1, say = "Clear a Red Gate of your rank or higher alone, with no potion." },
	} },
	{ at = 600, name = "Not One Scratch", line = "They all get you once. Not today.", deeds = {
		{ id = "w6a", on = "boss", want = { gap = 1, still = true }, need = 1, say = "Bring down a boss above your rank without one blow from it." },
		{ id = "w6b", on = "gate", want = { gap = 0, unhurt = true }, need = 1, say = "Clear a Gate of your rank or higher without being hit once." },
	} },
	{ at = 800, name = "The Last Ordinary One", line = "After this nobody has a word for what you are.", deeds = {
		{ id = "w7a", on = "gate", want = { gap = 3, alone = true }, need = 1, say = "Clear a Gate three ranks above yours (at S: SSS+), alone." },
		{ id = "w7b", on = "gate", want = { gap = 2, alone = true, dry = true }, need = 2, say = "Clear 2 Gates two ranks above yours (at S: SS+), alone, with no potion." },
	} },
	-- only an heir has these two (Hunter/Authority)
	{ at = 900, heir = true, name = "What Nobody Climbed", line = "It was built for the ones it chose.", deeds = {
		{ id = "w8a", on = "gate", want = { gap = 3, alone = true, high = 0.5 }, need = 1, say = "Clear an SSS+ Gate alone and never fall under half Health." },
		{ id = "w8b", on = "gate", want = { beneath = true }, need = 1, say = "Go down to THE SYSTEM again, and win." },
	} },
	{ at = 1000, heir = true, name = "Where the Count Ends", line = "There is no number after this one. Go on.", deeds = {
		{ id = "w9a", on = "gate", want = { gap = 3, alone = true, dry = true }, need = 3, row = true, say = "Clear 3 SSS+ Gates in a row, alone, with no potion." },
		{ id = "w9b", on = "gate", want = { beneath = true, noneDown = true }, need = 1, say = "Beat THE SYSTEM again with nobody going down." },
	} },
} :: { any }
Leveler.deedById = {} :: { [string]: any }
for n, w in Leveler.WALLS do
	w.n = n
	for _, d in w.deeds do
		d.wall = n
		Leveler.deedById[d.id] = d
	end
end
Leveler.ORDINARY = 7 -- (the walls every Leveler has; an heir has the rest as well)
function Leveler.wallsOf(heir: boolean?): number
	return if heir then #Leveler.WALLS else Leveler.ORDINARY
end
-- the next wall still standing, or nil
function Leveler.nextWall(lev: any, heir: boolean?): any?
	local n = (tonumber(lev and lev.walls) or 0) + 1
	return if n <= Leveler.wallsOf(heir) then Leveler.WALLS[n] else nil
end
-- is what happened what was wanted? Numbers in `want` are the least it may be, but `low` (the most Health left at
-- the worst moment), `early` (before its time) and the plain words
function Leveler.fits(want: any, f: any): boolean
	for k, v in want do
		if k == "low" then
			if (f.low or 1) > v then
				return false
			end
		elseif k == "high" then
			if (f.low or 1) < v then
				return false
			end
		elseif k == "early" then
			if not (f.bossSecs and f.par and f.bossSecs <= f.par) then
				return false
			end
		elseif k == "dry" then
			if (f.potions or 0) > 0 then
				return false
			end
		elseif k == "still" then
			if not f.bossSecs or (f.bossHits or 0) > 0 then
				return false
			end
		elseif k == "unhurt" then
			if (f.hit or 0) > 0 then
				return false
			end
		elseif k == "company" then
			if f.alone ~= false then
				return false
			end
		elseif type(v) == "number" then
			if (tonumber(f[k]) or -99) < v then
				return false
			end
		elseif f[k] ~= v then
			return false
		end
	end
	return true
end

-- ══ 3. POINTS ══════════════════════════════════════════════════════════════
Leveler.WALL_POINTS = 8
Leveler.WALL_ROOM = 40 -- (how much more one stat can take with each wall down)
-- its deeds count from so many levels before it, so that nobody has to do a hard thing twice
function Leveler.before(at: number): number
	return math.max(5, math.floor(at * 0.1))
end
Leveler.FREE_AT = 4 -- (from this wall on there is no limit but the points themselves)
function Leveler.points(level: number, lev: any): number
	local l = math.max(0, math.floor(level))
	-- (the ten first levels give two, as they do for everybody)
	return l + math.min(l, 10) + (tonumber(lev and lev.walls) or 0) * Leveler.WALL_POINTS + (tonumber(lev and lev.extra) or 0)
end
function Leveler.cap(usual: number, lev: any): number
	local w = tonumber(lev and lev.walls) or 0
	return if w >= Leveler.FREE_AT then 2000 else usual + w * Leveler.WALL_ROOM
end
-- WHAT A POINT DOES for them: all of itself up to two thirds of the ordinary limit, then less and less. So no
-- stat is ever "full", and a Leveler with a thousand points is good at everything, not ten times as strong at one thing
-- (usual: the ordinary limit of the rank, Attributes.CAP)
Leveler.FELT = { full = 0.65, bend = 16 }
function Leveler.felt(n: number?, usual: number): number
	local x, knee = math.max(0, tonumber(n) or 0), usual * Leveler.FELT.full
	return if x <= knee then x else knee + Leveler.FELT.bend * math.log(1 + (x - knee) / Leveler.FELT.bend)
end

-- ══ 4. OVERCOME ════════════════════════════════════════════════════════════
-- marks, from what was hard. It bends: twice as many marks are never twice as much
Leveler.OVER = { a = 0.14, b = 1700, health = 0.4 }
Leveler.MARKS = { above = 3, red = 2, elite = 0, day = 4, week = 15, wall = 60, stand = { 15, 40, 100 } }
Leveler.SOURCES = {
	{ id = "above", name = "Gates above your rank" }, { id = "clean", name = "Halls without being hit" }, { id = "early", name = "Bosses before their time" }, { id = "alone", name = "Gates alone" },
	{ id = "dry", name = "Gates with no potion" }, { id = "still", name = "Bosses that never hit you" }, { id = "unhurt", name = "Gates without a scratch" }, { id = "brink", name = "Won from the brink" },
	{ id = "red", name = "Red Gates" }, { id = "task", name = "Your tasks" }, { id = "wall", name = "Walls" }, { id = "old", name = "From before you counted" },
}
-- -> what it adds to a blow, and to Health, as shares
function Leveler.own(over: number?): (number, number)
	local O = Leveler.OVER
	local x = O.a * math.log(1 + math.max(0, tonumber(over) or 0) / O.b)
	return x, x * O.health
end
-- what somebody of this level has overcome, usually (an old life begins with two thirds of it)
function Leveler.usual(level: number): number
	return math.floor((math.max(0, level) / 300) ^ 2.2 * 1500 + 0.5)
end

-- ══ 5. TASKS ═══════════════════════════════════════════════════════════════
-- kind: "own" (only this class's), "hard", "way" (how you go about it). on, want: as a wall's; also "hall" (a hall cleared),
-- "foe" (something felled), and what a body did: string, slip, turn, guard, mend, help, held. need: by rank E..S.
-- (the names, the words and what they ask are this game's own)
Leveler.DAY = {
	-- a class's own
	{ id = "d_string", kind = "own", class = "fighter", on = "string", need = { 15, 20, 25, 30, 35, 40 }, name = "To the Last Blow", say = "Finish %d strings in a fight." },
	{ id = "d_pack", kind = "own", class = "mage", on = "foe", want = { move = true }, need = { 15, 20, 30, 35, 40, 50 }, name = "From Where You Stand", say = "Bring down %d foes with your moves." },
	{ id = "d_behind", kind = "own", class = "assassin", on = "foe", want = { behind = true }, need = { 6, 8, 12, 14, 16, 20 }, name = "They Never Turned Round", say = "Bring down %d foes from behind." },
	{ id = "d_guard", kind = "own", class = "tanker", on = "guard", need = { 15, 20, 30, 35, 40, 50 }, name = "Let Them Try", say = "Stop %d blows with your guard." },
	{ id = "d_far", kind = "own", class = "ranger", on = "foe", want = { far = true }, need = { 10, 14, 20, 24, 28, 34 }, name = "Before They Arrive", say = "Bring down %d foes from 20 studs or more." },
	{ id = "d_mend", kind = "own", class = "healer", on = "mend", need = { 8, 10, 14, 16, 18, 20 }, name = "On Your Feet", say = "Use %d moves that heal in a fight." },
	-- hard
	{ id = "d_above", kind = "hard", on = "gate", want = { gap = 1 }, need = { 1, 1, 1, 1, 1, 1 }, name = "One Up", say = "Clear a Gate above your rank." },
	{ id = "d_halls", kind = "hard", on = "hall", want = { gap = 0, clean = true }, need = { 2, 2, 3, 3, 4, 4 }, name = "Nobody Touched Me", say = "Clear %d halls of your rank or higher without being hit." },
	{ id = "d_early", kind = "hard", on = "boss", want = { gap = 0, early = true }, need = { 1, 1, 1, 1, 2, 2 }, name = "Over Already", one = "Bring down a boss of your rank or higher before its time.", say = "Bring down %d bosses of your rank or higher before their time." },
	{ id = "d_elite", kind = "hard", on = "foe", want = { gap = 0, elite = true }, need = { 2, 3, 3, 4, 5, 6 }, name = "The Marked Ones First", say = "Bring down %d elites of your rank or higher." },
	{ id = "d_still", kind = "hard", on = "boss", want = { gap = 0, still = true }, need = { 1, 1, 1, 1, 1, 1 }, name = "It Never Reached You", say = "Bring down a boss of your rank or higher without one blow from it." },
	{ id = "d_over", kind = "hard", on = "foe", want = { gap = 1 }, need = { 4, 6, 8, 10, 12, 15 }, name = "Bigger Than You", say = "Bring down %d foes that stand above your rank." },
	{ id = "d_slip", kind = "hard", on = "slip", need = { 4, 5, 7, 8, 10, 12 }, name = "By a Hair", say = "Dodge %d blows at the last moment." },
	-- how you go about it
	{ id = "d_alone", kind = "way", on = "gate", want = { gap = 0, alone = true }, need = { 1, 1, 1, 1, 1, 1 }, name = "Nobody Else", say = "Clear a Gate of your rank or higher alone." },
	{ id = "d_with", kind = "way", on = "gate", want = { gap = 0, company = true }, need = { 1, 1, 1, 1, 1, 1 }, name = "Bring Somebody", say = "Clear a Gate of your rank or higher with somebody beside you." },
	{ id = "d_dry", kind = "way", on = "gate", want = { gap = 0, dry = true }, need = { 1, 1, 1, 2, 2, 2 }, name = "Leave the Bottle Shut", one = "Clear a Gate of your rank or higher with no potion.", say = "Clear %d Gates of your rank or higher with no potion." },
	{ id = "d_bare", kind = "way", on = "hall", want = { gap = 0, bare = true }, need = { 1, 1, 2, 2, 2, 3 }, name = "With the Weapon Alone", one = "Clear a hall of your rank or higher without one move.", say = "Clear %d halls of your rank or higher without one move." },
	{ id = "d_turn", kind = "way", on = "turn", need = { 2, 3, 4, 5, 6, 7 }, name = "Back to Sender", say = "Turn %d blows with your guard at the last moment." },
	{ id = "d_held", kind = "way", on = "held", need = { 1, 1, 1, 1, 1, 1 }, name = "Nobody Gets Past", say = "Hold a broken Gate in the streets until it closes." },
	{ id = "d_help", kind = "way", on = "help", need = { 2, 2, 3, 3, 4, 4 }, name = "Move, All of You", say = "Get %d people who froze out of the way." },
	{ id = "d_low", kind = "way", on = "gate", want = { gap = 0, low = 0.25 }, need = { 1, 1, 1, 1, 1, 1 }, name = "Still Standing", say = "Win a Gate after falling under a quarter of your Health." },
} :: { any }
Leveler.WEEK = {
	{ id = "k_seven", on = "gate", want = { gap = 0 }, need = 7, name = "Seven Doors", say = "Clear 7 Gates, none of them below your rank." },
	{ id = "k_above", on = "gate", want = { gap = 1 }, need = 3, name = "Wrong Door, Right Hunter", say = "Clear 3 Gates above your rank." },
	{ id = "k_halls", on = "hall", want = { gap = 0, clean = true }, need = 14, name = "Fourteen Quiet Rooms", say = "Clear 14 halls of your rank or higher without being hit." },
	{ id = "k_bosses", on = "boss", want = { gap = 0, alone = true }, need = 5, name = "Just You and It", say = "Bring down 5 bosses of your rank or higher alone." },
	{ id = "k_dry", on = "gate", want = { gap = 0, dry = true }, need = 4, row = true, name = "Thirsty", say = "Clear 4 Gates of your rank or higher in a row with no potion." },
	{ id = "k_early", on = "boss", want = { gap = 0, early = true }, need = 6, name = "No Time for This", say = "Bring down 6 bosses of your rank or higher before their time." },
} :: { any }
-- for the whole life, three steps each
Leveler.STAND = {
	{ id = "s_above", on = "gate", want = { gap = 1 }, need = { 5, 25, 100 }, name = "Above Your Mark", say = "Gates above your rank cleared" },
	{ id = "s_clean", on = "hall", want = { gap = 0, clean = true }, need = { 15, 90, 400 }, name = "Untouched", say = "halls of your rank or higher without being hit" },
	{ id = "s_alone", on = "boss", want = { gap = 0, alone = true }, need = { 10, 60, 250 }, name = "One Against One", say = "bosses of your rank or higher brought down alone" },
	{ id = "s_early", on = "boss", want = { gap = 0, early = true }, need = { 10, 60, 250 }, name = "Ahead of the Clock", say = "bosses brought down before their time" },
	{ id = "s_dry", on = "gate", want = { gap = 0, dry = true }, need = { 10, 60, 250 }, name = "The Bottle Is Full", say = "Gates of your rank or higher with no potion" },
	{ id = "s_brink", on = "gate", want = { gap = 0, low = 0.15 }, need = { 3, 12, 40 }, name = "Nearly", say = "Gates won from under 15% Health" },
} :: { any }
Leveler.taskById = {} :: { [string]: any }
for _, list in { Leveler.DAY, Leveler.WEEK, Leveler.STAND } do
	for _, t in list do
		Leveler.taskById[t.id] = t
	end
end
-- what they pay, in Gates of your own rank (Leveler.GATE). picked: the one you chose today
Leveler.PAY = { day = 0.8, picked = 1.5, week = 5, stand = { 2, 6, 15 }, standPoints = { 2, 4, 8 } }
function Leveler.pay(rank: number, kind: string, n: any): number
	local base = Leveler.GATE[math.clamp(rank, 1, 6)]
	local p = Leveler.PAY
	return math.floor(base * (if kind == "day" then p.day * (if n then p.picked else 1) elseif kind == "week" then p.week else p.stand[n or 1]) + 0.5)
end
function Leveler.say(t: any, need: number): string
	return if need == 1 and t.one then t.one elseif string.find(t.say, "%%d") then string.format(t.say, need) else t.say
end

-- TODAY'S THREE. One of the class's own, one hard, one way of going about it. who: { class, rank, was }; was: what
-- their last day was like ({ tasks = { ids }, gates, alone, potions, fell }). The same all day long (seeded)
function Leveler.deal(seed: number, who: any): { any }
	local r, was = math.clamp(math.floor(tonumber(who.rank) or 1), 1, 6), who.was or {}
	local s = math.floor(math.abs(seed)) % 2147483647
	local function roll(n: number): number
		s = (s * 48271 + 11) % 2147483647
		return (math.floor(s / 7) % n) + 1
	end
	roll(3)
	local had = {}
	for _, id in was.tasks or {} do
		had[id] = true
	end
	local gates = tonumber(was.gates) or 0
	local out = {}
	local function take(kind: string)
		local bag, total = {}, 0
		for _, t in Leveler.DAY do
			local mine = t.kind == kind and (t.class == nil or t.class == who.class)
			for _, o in out do
				mine = mine and o.id ~= t.id
			end
			if mine and not had[t.id] then
				local w = 2
				if t.id == "d_with" then
					w = if gates > 0 and (was.alone or 0) >= gates then 9 else 1 -- (always alone yesterday)
				elseif t.id == "d_alone" then
					w = if gates > 0 and (was.alone or 0) == 0 then 7 else 2
				elseif t.id == "d_dry" then
					w = if (was.potions or 0) >= 2 then 7 else 2 -- (yesterday went down in bottles)
				elseif t.id == "d_slip" or t.id == "d_halls" then
					w = if (was.fell or 0) > 0 then 5 else 2 -- (went down yesterday: learn to be missed)
				end
				total += w
				table.insert(bag, { t = t, w = w })
			end
		end
		if total == 0 then
			return
		end
		local at = roll(total)
		for _, b in bag do
			at -= b.w
			if at <= 0 then
				-- (after a day without a Gate the numbers are smaller: an easy way back in)
				local need = b.t.need[r]
				if was.day and gates == 0 and need > 2 then
					need = math.ceil(need * 0.6)
				end
				table.insert(out, { id = b.t.id, need = need, have = 0 })
				return
			end
		end
	end
	take("own")
	take("hard")
	take("way")
	-- (no class yet, or the class's own was yesterday's: another hard one)
	while #out < 3 do
		local n = #out
		take(if n % 2 == 0 then "hard" else "way")
		if #out == n then
			take("way")
			if #out == n then
				break
			end
		end
	end
	return out
end
function Leveler.dealWeek(seed: number, last: string?): any
	local n = (math.floor(math.abs(seed)) * 7 + 3) % #Leveler.WEEK + 1
	if Leveler.WEEK[n].id == last then
		n = n % #Leveler.WEEK + 1
	end
	return { id = Leveler.WEEK[n].id, have = 0 }
end

-- ══ THE RECORD ═════════════════════════════════════════════════════════════
local function whole(v: any, hi: number): number
	return if type(v) == "number" and v == v then math.clamp(math.floor(v), 0, hi) else 0
end
function Leveler.new(): any
	return { v = 1, walls = 0, wall = {}, over = 0, won = {}, held = 0, stand = {}, count = {}, extra = 0 }
end
-- a life that was the Leveler before this was written, or one the mod menu set to a level: every wall under its level
-- counts as down, and what it has overcome begins with two thirds of the usual
function Leveler.begin(level: number): any
	local lev = Leveler.new()
	for _, w in Leveler.WALLS do
		if not w.heir and w.at < level then
			lev.walls += 1
		end
	end
	if level > 20 then
		lev.over = math.floor(Leveler.usual(level) * 2 / 3)
		lev.won.old = lev.over
	end
	return lev
end
function Leveler.clean(raw: any): any?
	if type(raw) ~= "table" then
		return nil
	end
	local lev = Leveler.new()
	lev.walls = whole(raw.walls, #Leveler.WALLS)
	lev.over = whole(raw.over, 1e7)
	lev.held = whole(raw.held, 1e7)
	lev.extra = whole(raw.extra, 200)
	for id, n in (if type(raw.wall) == "table" then raw.wall else {}) do
		local d = type(id) == "string" and Leveler.deedById[id] or nil
		if d then
			lev.wall[id] = whole(n, d.need)
		end
	end
	for _, s in Leveler.SOURCES do
		local n = whole(type(raw.won) == "table" and raw.won[s.id], 1e7)
		lev.won[s.id] = if n > 0 then n else nil
	end
	for _, t in Leveler.STAND do
		local n = whole(type(raw.stand) == "table" and raw.stand[t.id], 3)
		lev.stand[t.id] = if n > 0 then n else nil
		local c = whole(type(raw.count) == "table" and raw.count[t.id], 1e7)
		lev.count[t.id] = if c > 0 then c else nil
	end
	local function list(from: any): { any }
		local out = {}
		for _, e in (if type(from) == "table" then from else {}) do
			if #out < 3 and type(e) == "table" and type(e.id) == "string" and Leveler.taskById[e.id] then
				table.insert(out, { id = e.id, need = math.max(1, whole(e.need, 1000)), have = whole(e.have, 1000), done = e.done == true or nil, picked = e.picked == true or nil })
			end
		end
		return out
	end
	if type(raw.tasks) == "table" then
		lev.tasks = { day = whole(raw.tasks.day, 1e7), list = list(raw.tasks.list), pick = if type(raw.tasks.pick) == "string" and Leveler.taskById[raw.tasks.pick] then raw.tasks.pick else nil }
	end
	if type(raw.week) == "table" and type(raw.week.id) == "string" and Leveler.taskById[raw.week.id] then
		lev.week = { week = whole(raw.week.week, 1e6), id = raw.week.id, have = whole(raw.week.have, 1000), done = raw.week.done == true or nil }
	end
	for _, k in { "was", "now" } do
		local w = raw[k]
		if type(w) == "table" then
			local ids = {}
			for _, id in (if type(w.tasks) == "table" then w.tasks else {}) do
				if type(id) == "string" and Leveler.taskById[id] and #ids < 3 then
					table.insert(ids, id)
				end
			end
			lev[k] = { day = whole(w.day, 1e7), gates = whole(w.gates, 1e4), alone = whole(w.alone, 1e4), potions = whole(w.potions, 1e4), fell = whole(w.fell, 1e4), tasks = ids }
		end
	end
	return lev
end

return Leveler
