--[[
	THE FIRST HOUR of a new life, as a new player lives it: born, twelve birthdays, Rank Day and the
	licence, the first Gate, and on up the ranks. The engine is the real one; how long a person takes is
	a model: words read at READ a second, PRESS seconds a press, and a Gate's seconds as
	tests/play_pace_check walks them, times SLOW (a new player is slower than its bot).
		lune run tests/first_hour_check [lives]
	Prints five minutes at a time: what is new, and the longest stretch with nothing new.
]]
local process = require("@lune/process")
local V = require("./variety_lib")
local Loader = require("./loader")
local ctx = V.boot()
local sim, pack, root = ctx.sim, ctx.pack, ctx.root
local HW = sim.HW or Loader.require(root.Engine.HunterWorld)
local Prog = Loader.require(root.Hunter.Progression)
local Miles = Loader.require(root.Hunter.Milestones)
local LIVES = tonumber(process.args[1]) or 4
local READ, PRESS, SLOW = 4.5, 1.2, 1.6
-- (a Gate's seconds by its rank, and the way to it: out of the city and in again)
local GATE = { 64, 100, 149, 210, 270, 330 }
local TRIP = tonumber(process.args[2]) or 25
-- (the three moments of a childhood that are walked, not read: seconds from the birthday to the next one, as
-- tools/ingame plays them. docs/EARLY_MID.md part 1)
local WALK = { street = 60, siren = 80, race = 75 }
local KILLS = { 46, 55, 62, 90, 150, 200 }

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
			out.cards += 1
		end
		if not n or not sim:choose(life, n) then
			life.pending = nil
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
	while t < 3600 do
		local maiden = gates == 0
		t += (if maiden then 95 else GATE[rank]) * (if gates < 6 then SLOW else 1.25)
		gates += 1
		local kills = if maiden then 14 else KILLS[rank]
		xp += kills * Prog.XP.kill[rank] * Prog.XP.dungeonKill[rank] * 0.9 + Prog.XP.kill[rank] * Prog.XP.boss + Prog.XP.gate[rank]
		local now = Prog.levelOf(math.floor(xp))
		for l = level + 1, now do
			local at = Miles.at(l)
			if #at > 0 then
				new("level", string.format("level %d: %s", l, at[1]))
			end
		end
		level = now
		local counts = HW.state(life).counts
		counts.raids = (counts.raids or 0) + 1
		since += 1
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
		t += TRIP
	end
	out.level, out.gates, out.endRank = level, gates, rank
	table.sort(out.new, function(a, b)
		return a.t < b.t
	end)
	return out
end

local licence, fight, d, c, n, worst = 0, 0, 0, 0, 0, 0
local firstWalk, most = 0, 0
for i = 1, LIVES do
	local o = play(i)
	n += 1
	licence += o.at.licence
	fight += o.at.fight
	d += o.at.D or 3600
	c += o.at.C or 3600
	firstWalk, most = math.max(firstWalk, o.at.walk or 3600), math.max(most, o.cards)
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
	local gap, last = 0, 0
	for _, e in o.new do
		gap = math.max(gap, e.t - last)
		last = e.t
	end
	o.gap = math.max(gap, 3600 - last)
	worst = math.max(worst, o.gap)
	print(string.format("  the longest stretch with nothing new: %.1f min; %d presses and %d cards to the license", o.gap / 60, o.presses, o.cards))
end
-- the first ten levels, and where a new life stands: what this check is for
for l = 2, 10 do
	check(#Miles.at(l) > 0, string.format("level %d: %s", l, Miles.at(l)[1] or "nothing"))
end
local WW = pack.wearables.Wearables
for l, g in Miles.GEAR do
	local most = if l <= 10 then 1 elseif l < 30 then 2 else 4
	for _, class in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
		local id = Miles.wearFor(g, class)
		local d = id and WW.isWearable(id) and WW.find(id)
		check(g.star or (d and d.grade <= most and (not g.class or d.class == class)), "level " .. l .. "'s gift is a real piece, of a grade for its level: " .. class, id)
	end
end
print(string.format("mean: license %.1f min, first Gate %.1f min, D %.0f min, C %.0f min", licence / n / 60, fight / n / 60, d / n / 60, c / n / 60))
check(firstWalk <= 90, string.format("on their own feet %.0f seconds after being born, at the latest", firstWalk))
check(most <= 28, string.format("%d plain cards to the license, at most", most))
check(licence / n >= 5 * 60 and licence / n <= 8 * 60, "and the license is still about seven minutes away")
check(fight / n <= 8 * 60, "the first Gate inside eight minutes, childhood played and read")
check(d / n <= 16 * 60 and c / n > d / n + 10 * 60 and c / n <= 40 * 60, "D-rank by a quarter of an hour, C a real step later")
check(worst <= 7.5 * 60, string.format("never more than %.1f minutes with nothing new", worst / 60))
print(if fails == 0 then "\nfirst_hour_check: all ok" else string.format("\nfirst_hour_check: %d FAILED", fails))
process.exit(if fails == 0 then 0 else 1)
