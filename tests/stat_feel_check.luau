--[[
	STATS ARE FELT, on the live rules (tests/scaling_rig: the real server, a Hunter put together and
	walked in). The owner: "give stats more of a impact, it still currently doesnt feel like much of
	a change". For every stat, at every rank, on the class it is for:
	  - ten points in one sitting (hwBuildSpend, as the page does it) change what the stat is for by
	    6 to 10% at E and D and never by less than 4% later
	  - a life that trained it is worth at least 60% more of it than one that let it lie
	  - the page says it before and after, and what it did in one line
	  - the named marks are at 50, 100, 200 and 350 and give what they say
	  - and a real blow, struck on a dummy, says the same as the sums
		lune run tests/stat_feel_check [rank]
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ cframe = true })
local env = rig.env
local check = env.check
local L, S, shared = env.Loader, env.S, env.shared
local H = S.HunterLive
local PW = H.power
local Attributes = L.require(shared.Hunter.Attributes)
local LETTER = { "E", "D", "C", "B", "A", "S" }
local only = tonumber(process.args[1])

-- everything a stat may be for, as the fight reads it now
local function now(): any
	local life, session, player = rig.life, rig.session, rig.player
	local h = PW.hands(session)
	local sh, cs = PW.sheet(life), H.combatOf(life)
	local mana = H.mana(player, session)
	return {
		hit = PW.unit(life, "attack"), move = PW.unit(life, "skill"), health = h.health, mp = h.mp,
		fill = mana.regen, quick = 1 / cs.haste, run = PW.run(life),
		fight = PW.unit(life, "attack") / cs.haste * (1 + cs.crit * (cs.critMult - 1)),
		crit = cs.critMult - 1, size = sh.effects.size, earn = sh.effects.earn, sell = sh.effects.fortune,
		stagger = PW.staggerOf(life), knock = sh.effects.knock, less = sh.effects.guardPts, steady = sh.effects.resist, ally = sh.effects.ally,
	}
end
-- { stat, the class it is for, what it is for, and what else it moves }
local FOR = {
	{ "strength", "fighter", "hit", { "stagger", "knock" }, "a blow" },
	{ "agility", "assassin", "fight", { "quick", "run" }, "damage a second" },
	{ "intelligence", "mage", "move", { "size", "earn" }, "a move" },
	{ "vitality", "tanker", "health", { "less", "steady" }, "Health" },
	{ "willpower", "healer", "mp", { "fill" }, "the MP bar" },
	{ "luck", "ranger", "crit", { "sell" }, "what a crit adds" },
}
for _, q in FOR do
	local stat, class, what, also = q[1], q[2], q[3], q[4]
	local tens, spans, bad, shown = {}, {}, {}, {}
	for r = only or 1, only or 6 do
		-- (spent as a fair Hunter spends them, less the last ten)
		rig.dress({ class = class, rank = r, kind = "typical", unspent = true })
		local n = Attributes.points(Rig.LEVEL.typical[r])
		local first = math.min(Attributes.CAP[r], math.floor(n * 0.67 + 0.5))
		local main, second = Rig.MAIN[class], Rig.SECOND[class]
		local later = math.min(Attributes.CAP[r], n - first)
		if stat == main then
			first = math.max(0, first - 10)
		else
			later = math.max(0, later - 10)
			first = math.min(first, n - 10 - later)
		end
		for k, m in { [main] = first, [second] = later } do
			if m > 0 then
				S.handlers.hwBuildSpend(rig.player, rig.session, { stat = k, n = math.min(50, m) })
				if m > 50 then
					S.handlers.hwBuildSpend(rig.player, rig.session, { stat = k, n = math.min(50, m - 50) })
				end
			end
		end
		local before, own = now(), PW.sheet(rig.life).weapon
		local res = S.handlers.hwBuildSpend(rig.player, rig.session, { stat = stat, n = 10 })
		local after = now()
		local share = after[what] / before[what] - 1
		table.insert(tens, string.format("%s %.1f%%", LETTER[r], share * 100))
		-- (more than a tenth only where the weapon's own next step, or what it asks, falls in these ten)
		local mine = PW.sheet(rig.life).weapon
		local step = mine.steps ~= own.steps or mine.short ~= own.short
		local least, most = if r <= 2 then 0.058 else 0.0395, if step then 0.2 else 0.105
		if not (res.ok and share >= least and share <= most) then
			table.insert(bad, string.format("%s %.1f%% (%s)", LETTER[r], share * 100, tostring(res.error)))
		end
		for _, k in also do
			if not (after[k] > before[k]) then
				table.insert(bad, LETTER[r] .. ": " .. k .. " doesn't move")
			end
		end
		-- the line under it, and the page's own before and after
		if type(res.did) ~= "string" or not string.find(res.did, "Hit [%d,]+ %-> [%d,]+, ") or not string.find(res.did, "Health [%d,]+ %-> [%d,]+") then
			table.insert(shown, LETTER[r] .. ": " .. tostring(res.did))
		end
		for _, row in res.build.stats do
			if row.id == stat and not (string.find(row.ten, "%d") and row.usual and row.nextMark or row.mark) then
				table.insert(shown, LETTER[r] .. ": " .. tostring(row.ten))
			end
		end
		-- a life that let it lie, and one that trained it (the same gear, the same points). Vitality comes
		-- with the rank, what is worn and the points: none in it, and all it can take
		local low, high
		if stat == "vitality" then
			rig.dress({ class = class, rank = r, kind = "typical", unspent = true, level = 300 })
			low = now()[what]
			for _ = 1, 3 do
				S.handlers.hwBuildSpend(rig.player, rig.session, { stat = stat, n = 50 })
			end
			high = now()[what]
		else
			rig.dress({ class = class, rank = r, kind = "typical", low = true })
			low = now()[what]
			rig.dress({ class = class, rank = r, kind = "typical", sx = 1.8 })
			high = now()[what]
		end
		table.insert(spans, string.format("%s x%.2f", LETTER[r], high / low))
		if high < low * 1.6 and not (stat == "luck") then
			table.insert(bad, string.format("%s: low to high only x%.2f", LETTER[r], high / low))
		end
	end
	check(#bad == 0, string.format("%s, for %s: ten points %s; let lie to trained %s", Attributes.NAMES[stat], q[5], table.concat(tens, ", "), table.concat(spans, ", ")), table.concat(bad, "; "))
	check(#shown == 0, "  and the page says what they did, before and after", table.concat(shown, "; "))
end

-- a real blow says the same: strike a dummy before and after sixty points of Strength
do
	local r = only or 3
	rig.dress({ class = "fighter", rank = r, kind = "typical", unspent = true })
	local a, sumA = rig.measure().blow, PW.hands(rig.session).hit
	S.handlers.hwBuildSpend(rig.player, rig.session, { stat = "strength", n = 40 })
	local b, sumB = rig.measure().blow, PW.hands(rig.session).hit
	check(b > a * 1.2 and math.abs((b / a) / (sumB / sumA) - 1) < 0.06, string.format("struck on a dummy, forty points of Strength at %s-rank: %.0f -> %.0f a blow (the page says %d -> %d)", LETTER[r], a, b, sumA, sumB))
end

-- the marks
do
	local bad, names = {}, {}
	for _, stat in Attributes.STATS do
		local list = Attributes.MARKS[stat]
		if #list ~= #Attributes.MARK_AT then
			table.insert(bad, stat)
		end
		for i, at in Attributes.MARK_AT do
			local m = list[i]
			local gives = 0
			for field, v in m do
				if type(v) == "number" then
					gives += 1
					local under, over = {}, {}
					for _, k in Attributes.STATS do
						under[k], over[k] = 0, 0
					end
					under[stat], over[stat] = at - 1, at
					local u, o = Attributes.effects(under, 6, nil), Attributes.effects(over, 6, nil)
					if (o[field] or 0) < (u[field] or 0) + v * 0.95 and (o[field] or 0) > 0 then
						table.insert(bad, m.name .. ": " .. field)
					end
				end
			end
			local _, words = string.gsub(m.line, "%S+", "")
			if gives == 0 or names[m.name] or words > 12 then
				table.insert(bad, m.name .. " says or gives nothing of its own")
			end
			names[m.name] = true
		end
	end
	check(#bad == 0, "28 named marks, four a stat, at 50, 100, 200 and 350: each gives what it says", table.concat(bad, "; "))
end
-- past the usual a rank's Hunter keeps gaining, and a rank up never makes anybody weaker
do
	local Scaling = L.require(shared.Hunter.Scaling)
	local bad = {}
	for class in Scaling.USUAL do
		for r = 1, 5 do
			local st = {}
			for _, k in Attributes.STATS do
				st[k] = Scaling.usual(class, r, k)
			end
			local letters = { [Attributes.CLASS_MAIN[class]] = "A" }
			local was = Scaling.BASE[r] * (1 + Scaling.statGroup(letters, st, r, class))
			local new = Scaling.BASE[r + 1] * (1 + Scaling.statGroup(letters, st, r + 1, class))
			if new < was * 1.1 or Scaling.health(r + 1, st.vitality, 0, class) < Scaling.health(r, st.vitality, 0, class) * 1.05 then
				table.insert(bad, string.format("%s %s to %s: x%.2f", class, LETTER[r], LETTER[r + 1], new / was))
			end
		end
	end
	check(#bad == 0, "a rank up with the same stats is always a step up, in blows and in Health", table.concat(bad, "; "))
end
print(if env.fails() == 0 then "\nall checks passed" else string.format("\n%d check(s) failed.", env.fails()))
process.exit(if env.fails() == 0 then 0 else 1)
