--[[
	THE FIRST HOUR of a new life, as a new player lives it: born, twelve birthdays, Rank Day and the
	licence, the first Gate, and on up the ranks. The engine is the real one; how long a person takes is
	a model: words read at READ a second, PRESS seconds a press, and a Gate's seconds and XP as
	tests/play_pace_check walks and counts them, times SLOW (a new player is slower than its bot).
		lune run tests/first_hour_check [lives]
	Prints five minutes at a time: what is new, and the longest stretch with nothing new.
	WHAT IT HOLDS (docs/EARLY_MID.md, "A pace where each thing has its moment"): a slot a Gate, in the 1st, 2nd,
	4th and 6th; something new to see or use in every Gate up to the 25th; never four minutes without it before
	B-rank; about level 32 after an hour.
]]
local process = require("@lune/process")
local V = require("./variety_lib")
local Loader = require("./loader")
local ctx = V.boot()
local sim, pack, root = ctx.sim, ctx.pack, ctx.root
local HW = sim.HW or Loader.require(root.Engine.HunterWorld)
local Prog = Loader.require(root.Hunter.Progression)
local Miles = Loader.require(root.Hunter.Milestones)
local Slots = Loader.require(root.Hunter.Abilities)
local Ways = Loader.require(root.Hunter.WaysOn)
local LIVES = tonumber(process.args[1]) or 4
local READ, PRESS, SLOW = 4.5, 1.2, 1.6
-- (a Gate's seconds by its rank, and the way to it: out of the city and in again)
-- (E, D and C as play_pace_check's tours counted them on 30 December, after the bosses of E and C got shorter: 68 to 92 s
-- with E's two halls, 79 to 110, 161 to 277)
local GATE = { 77, 104, 225, 280, 320, 360 }
local TRIP = tonumber(process.args[2]) or 25
-- (the three moments of a childhood that are walked, not read: docs/EARLY_MID.md part 1. As tools/ingame played
-- them: seconds in the hands and seconds filmed. The hands know the way, so theirs count SLOW times, as in a
-- Gate; a film is as long for everybody. BLACK: the picture going and coming back)
local WALKED, BLACK = { street = { 24, 5 }, siren = { 26, 17 }, race = { 20, 16 } }, 4
local WALK = {}
for k, w in WALKED do
	WALK[k] = w[1] * SLOW + w[2] + BLACK
end
-- (straight on by one of the two doors: the results read, one of the two picked, and in. Every third Gate they go home
-- for a year and come back by the city)
local ON = 14
local KILLS = { 33, 64, 70, 110, 150, 200 }
-- (what tests/play_pace_check counts besides: a boss and an elite in kills; what the moves used are worth before
-- XP.share, landed ones twice; crystals. By rank)
local BIG, CASTS, CRYSTALS = { 3, 3, 7, 10, 15, 15 }, { 137, 135, 380, 480, 520, 640 }, { 4, 3, 7, 12, 14, 16 }
local LATER = 0.77 -- (of a kill's: some come in a later wave)
local function gateXp(X: any, rank: number, maiden: boolean): number
	local kills = if maiden then 14 else KILLS[rank]
	return X.kill[rank] * (kills * X.dungeonKill[rank] * LATER + (if maiden then 3 else BIG[rank])) + CASTS[rank] * X.share[rank] * (if maiden then 0.4 else 1) + CRYSTALS[rank] * X.crystal[rank]
end
-- (the Association's three bounties of the day come in by themselves: a new Hunter's in their first Gates)
local BOUNTY = { [1] = 400, [2] = 700, [4] = 1100 }

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else "  <- " .. tostring(detail)))
	fails += if ok then 0 else 1
end
local function words(s: any): number
	local n = 0
	for _ in string.gmatch(tostring(s or ""), "%S+") do
		n += 1
	end
	return n
end
local LETTER = { "E", "D", "C", "B", "A", "S" }

local function play(i: number): any
	local life = V.startLife(ctx, V.newProfile("Yoon"), 2100 + i * 37, {})
	local out: any = { at = {}, new = {}, presses = 0, cards = 0 }
	local t = 0
	local function new(kind: string, what: string)
		table.insert(out.new, { t = t, kind = kind, what = what })
	end
	-- (a rank exam is walked and fought like a Gate, and every Gate in here is won: so is the exam. Fought in turns by
	-- dice it was lost in one life of twelve or so, and the rest of that life's hour told nothing about anybody's: it
	-- stayed a rank behind, or fell in an exam whose card says that nobody dies in there)
	local function exam()
		for _ = 1, 60 do
			local b = life.battle
			if not b then
				return
			end
			b.hp = 1
			life.stats.vitality = math.max(life.stats.vitality, 60)
			local way = nil
			for _, o in (sim:battleView(life) or {}).options or {} do
				if o.action == "strike" and (way == nil or (o.odds or 0) > (way.odds or 0)) then
					way = o
				end
			end
			sim:battleAct(life, "strike", way and way.approach)
		end
	end
	local function card()
		local v = sim:view(life)
		local p = v.pending
		local n, w = nil, words(p and p.title) + words(p and p.text)
		for _, c in (p and p.choices) or {} do
			w += words(c.label)
			if c.enabled then
				n = n or c.index
			end
		end
		if p and p.walk then
			new("walk", "the walk at " .. life.age)
			out.at.walk = out.at.walk or t
			t += WALK[p.walk.moment]
		else
			t += w / READ + PRESS
			out.presses += 1
			out.cards += 1 -- (every turn of a played card is one more to read)
		end
		if not n or not sim:choose(life, n) then
			life.pending = nil
		end
		if life.battle and string.sub(tostring(life.battle.story), 1, 10) == "rank_exam_" then
			exam()
		end
		if life.battle then
			Loader.finishBattle(sim, life)
		end
		if life.run then
			Loader.finishRun(sim, life)
		end
		life.duel = nil
	end
	local function clear()
		for _ = 1, 30 do
			if not life.pending then
				break
			end
			new("card", (sim.eventsById[life.pending] or {}).title or life.pending)
			card()
		end
	end
	new("born", "born")
	clear()
	while life.alive and life.age < 12 do
		t += PRESS + 1.5
		out.presses += 1
		life.stats.vitality = math.max(life.stats.vitality, 60)
		Loader.ageUp(sim, life)
		clear()
	end
	local rank = HW.playerRank(sim, life)
	out.at.licence, out.rank = t, rank
	-- (what was read and pressed up to here: both went on counting through the hour)
	out.toLicence = { presses = out.presses, cards = out.cards }
	new("rank", LETTER[math.max(rank, 1)] .. "-rank and the license")
	-- the way in: ENTER CITY, the way to a Gate, GO IN
	t += 12
	new("place", "the city")
	t += TRIP + 6
	out.at.fight = t
	new("fight", "the first Gate")
	-- E rank is the long road: this life is read as an E
	if rank > 1 then
		life.form = "hunter_e"
		rank = 1
	end
	life.flags.licensed, life.flags.leveler = true, nil
	local xp, level, gates = 0, 1, 0
	local since = 0
	local last = 0
	out.gate = {}
	local function gain(n: number)
		xp += n
		local now = Prog.levelOf(math.floor(xp))
		for l = level + 1, now do
			local at = Miles.at(l)
			if #at > 0 then
				new("level", string.format("level %d: %s", l, at[1]))
			end
		end
		level = now
	end
	-- (the two doors at a Gate's end, as the server draws them: a kind they have never seen is something new. Who goes
	-- on takes the one they don't know, as anybody would)
	local seen: { [string]: number }, pairWas, wayWas = {}, nil, nil
	local wx = i * 7919 + 13
	local wayDice = { NextNumber = function()
		wx = (wx * 48271) % 2147483647
		return wx / 2147483647
	end }
	local function goOn()
		local two = Ways.pair({ rank = rank, rival = {}, known = {}, last = pairWas, was = wayWas, seen = seen }, wayDice)
		pairWas = two
		local id = if (seen[two[1]] or 0) <= (seen[two[2]] or 0) then two[1] else two[2]
		wayWas = id
		seen[id] = (seen[id] or 0) + 1
		if seen[id] == 1 then
			new("way", "a way on: " .. Ways.words(id, "Theo"))
		end
	end
	-- an hour, and on to the Gate the gifts are promised to
	while t < 3600 or gates < 25 do
		local maiden = gates == 0
		gates += 1
		local had = #out.new
		if gates % 3 ~= 1 then
			goOn()
		end
		out.shut = out.shut or nil
		local secs = (if maiden then 95 else GATE[rank]) * (if gates <= 6 then SLOW else 1.25)
		local pay = gateXp(Prog.XP, rank, maiden)
		-- (it comes in as it is earned: with every one that falls, HunterLive/Progress)
		for part = 1, 30 do
			t += secs / 30
			gain(pay / 30)
			for slot, n in Slots.slotGate do
				if part == 8 and n == gates then
					new("slot", string.format("the %s move (%s), and a stone one to try it on", Slots.SLOT_INFO[slot].name, slot))
					if level >= Slots.slotLevel[slot] then
						out.early = slot
					end
				end
			end
		end
		gain(Prog.XP.gate[rank])
		if BOUNTY[gates] then
			gain(BOUNTY[gates] * Prog.XP.bounty[rank])
		end
		if t <= 3600 then
			out.level, out.gates, out.endRank = level, gates, rank
		end
		local counts = HW.state(life).counts
		counts.raids = (counts.raids or 0) + 1
		since += 1
		-- (what somebody at school wanted out of this one, and the card it brings: as HunterWorld's writeGate says it)
		if pack.afterSchool then
			if pack.afterSchool.ask(sim, life) then
				pack.afterSchool.result(life, gates % 2 + 1)
				new("school", "something in a Gate for somebody at school")
			end
			pack.afterSchool.gate(sim, life, true)
		end
		-- (every Gate pays a little of the main stat, and two years pass for every five Gates)
		life.stats.strength = math.min(sim:statCap(life, "strength"), (life.stats.strength or 0) + 3)
		if HW.reassess then
			HW.reassess(sim, life)
		end
		if gates % 3 == 0 or life.flags.hw_reassess_waiting then
			t += 10
			if not life.flags.hw_reassess_waiting then
				t += PRESS
				Loader.ageUp(sim, life)
				life.stats.vitality = math.max(life.stats.vitality, 60)
				gain(if level < Prog.XP.yearTo then Prog.XP.year[rank] else 0)
			end
			sim:advance(life, sim.newReport(), true)
			clear()
			t += 8
		end
		local r = HW.playerRank(sim, life)
		if r > rank then
			new("rank", LETTER[r] .. "-rank")
			out.at[LETTER[r]] = out.at[LETTER[r]] or t
			out.at[LETTER[r] .. "gates"] = gates
			rank = r
		end
		out.gate[gates] = #out.new - had
		for i = had + 1, #out.new do
			out.gate[gates] -= if out.new[i].kind == "card" then 1 else 0
		end
		last = t
		t += if gates % 3 == 0 then TRIP else ON
	end
	out.last, out.lastLevel = last, level
	table.sort(out.new, function(a, b)
		return a.t < b.t
	end)
	return out
end

local licence, fight, d, c, n, worst = 0, 0, 0, 0, 0, 0
local firstWalk, most = 0, 0
local empty, early, low, high = "", "", 999, 0
for i = 1, LIVES do
	local o = play(i)
	n += 1
	licence += o.at.licence
	fight += o.at.fight
	d += o.at.D or 3600
	c += o.at.C or 3600
	firstWalk, most = math.max(firstWalk, o.at.walk or 3600), math.max(most, o.toLicence.cards)
	print(string.format("life %d: walking at %.0f s, license %.1f min, first Gate %.1f min, D %s, C %s; after an hour: level %d, %s-rank, %d Gates", i, o.at.walk or 0, o.at.licence / 60, o.at.fight / 60, if o.at.D then string.format("%.0f min (%d Gates)", o.at.D / 60, o.at.Dgates) else "never", if o.at.C then string.format("%.0f min (%d Gates)", o.at.C / 60, o.at.Cgates) else "never", o.level, LETTER[o.endRank], o.gates))
	if i == 1 then
		for five = 0, 11 do
			local list = {}
			for _, e in o.new do
				if math.floor(e.t / 300) == five then
					table.insert(list, if e.kind == "card" then "card" else e.what)
				end
			end
			local cards, rest = 0, {}
			for _, w in list do
				if w == "card" then
					cards += 1
				else
					table.insert(rest, w)
				end
			end
			print(string.format("  %2d-%2d min  %d cards; %s", five * 5, five * 5 + 5, cards, if #rest > 0 then table.concat(rest, " | ") else "nothing new"))
		end
	end
	local gap, last, at, from, prev = 0, 0, 0, "", ""
	for _, e in o.new do
		if e.t <= (o.at.B or o.last) and e.t - last > gap then
			gap, at, from = e.t - last, last, prev .. " > " .. e.what
		end
		last, prev = e.t, e.what
	end
	o.gap = gap
	worst = math.max(worst, o.gap)
	local none = ""
	for g = 1, 25 do
		none ..= if (o.gate[g] or 0) > 0 then "" else " " .. g
	end
	empty ..= if none ~= "" then string.format(" life %d: Gate%s;", i, none) else ""
	early ..= o.early or ""
	low, high = math.min(low, o.level), math.max(high, o.level)
	print(string.format("  the longest stretch with nothing new: %.1f min (from minute %.0f: %s); level %d at Gate 25, minute %.0f; %d presses and %d cards to the license", o.gap / 60, at / 60, from, o.lastLevel, o.last / 60, o.toLicence.presses, o.toLicence.cards))
end
-- the road to 70, and where a new life stands: what this check is for
local bare = ""
for l = 2, 70 do
	bare ..= if #Miles.at(l) > 0 then "" else " " .. l
end
check(bare == "", "every level from 2 to 70 brings something", bare)
local WW = pack.wearables.Wearables
local wrong, pieces = "", 0
for l, g in Miles.GEAR do
	local most = if l <= 10 then 1 elseif l < 30 then 2 else 4
	for _, class in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
		local id = Miles.wearFor(g, class)
		local w = id and WW.isWearable(id) and WW.find(id)
		pieces += if w then 1 else 0
		if not (g.star or g.grow or g.brew or g.weapon or (w and w.grade <= most and (not g.class or w.class == class))) then
			wrong ..= string.format(" level %d (%s, %s)", l, class, tostring(id))
		end
	end
end
check(wrong == "" and pieces >= 100, "every gift is a real piece, of a grade for its level", wrong)
	do
		local bad = {}
		for l, text in Miles.WANTS do
			-- (what the results plate promises at a level is there, and short enough for half a phone's plate)
			if #Miles.at(l) == 0 or #text > 20 or not (Miles.GEAR[l] or l % 5 == 0) then
				table.insert(bad, l)
			end
		end
		check(#bad == 0 and Miles.want(1).level == 6 and Miles.want(12).level == 15 and Miles.want(19, "mage").text ~= Miles.want(19).text and Miles.want(600) == nil, "and the next big thing on the road is a thing that comes", table.concat(bad, " "))
	end
print(string.format("mean: license %.1f min, first Gate %.1f min, D %.0f min, C %.0f min", licence / n / 60, fight / n / 60, d / n / 60, c / n / 60))
check(firstWalk <= 90, string.format("on their own feet %.0f seconds after being born, at the latest", firstWalk))
check(most <= 28, string.format("%d plain cards to the license, at most", most))
check(licence / n >= 5 * 60 and licence / n <= 8 * 60, "and the license is still about seven minutes away")
check(fight / n <= 8 * 60, "the first Gate inside eight minutes, childhood played and read")
check(d / n <= 16 * 60 and c / n > d / n + 10 * 60 and c / n <= 40 * 60, "D-rank by a quarter of an hour, C a real step later")
check(empty == "", "every Gate up to the 25th brings something you can see or use", empty)
check(early == "", "no level opens a slot before its Gate does", early)
check(worst <= 4 * 60, string.format("never more than %.1f minutes with nothing new before B-rank", worst / 60))
check(low >= 29 and high <= 35, string.format("about level 32 after an hour (%d to %d)", low, high))
print(if fails == 0 then "\nfirst_hour_check: all ok" else string.format("\nfirst_hour_check: %d FAILED", fails))
process.exit(if fails == 0 then 0 else 1)
