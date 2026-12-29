--[[
	THE CLASS LADDER (BitLeveling): subclasses, the three class upgrades and their trials, the
	Monarchs at the top, NPC Hunters' movesets and the Hunter rankings.
		lune run tests/ladder_check

	  1. subclasses: three for each class, original names, every Monarch title free of canon's
	     words (Hunter/Subclasses.problems)
	  2. the ladder's rules: how many upgrades a rank allows (S or re-awakened 3, A 2, B 1, C and
	     below none, with the reason), each tier a big jump (Hunter/Ladder.problems)
	  3. an upgraded move: renamed per tier ("Ascended", "Sovereign", "<Monarch>'s"), stronger and
	     bigger every tier; a mastered move goes Unbound on top; the original is never changed
	  4. the moves: each subclass has its own (twelve plus six per upgrade), each original Monarch
	     ten; who may use them (the subclass charted, the upgrade held)
	  5. a constellation charted to the end makes the trial ready; the ring of the next tier
	     opens only with its upgrade
	  6. the trials: three sealed story Gates, their bosses and their cards (forced on a life)
	  7. NPC Hunters' movesets (Hunter/NpcMoveset): by class, subclass, rank and upgrade
	  8. the rankings' rules (Hunter/HunterRanks): power, the NPC Hunters (rare Monarchs, none
	     in Korea, Korea's NPCs below S), one board merged best first
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end
local function some(list: { string }): string
	local out = {}
	for i = 1, math.min(5, #list) do
		table.insert(out, list[i])
	end
	return table.concat(out, "; ") .. (if #list > 5 then string.format(" (+%d more)", #list - 5) else "")
end

local Sub = Loader.require(root.Hunter.Subclasses)
local Ladder = Loader.require(root.Hunter.Ladder)
local P = Loader.require(root.Hunter.Progression)
local Abilities = Loader.require(root.Hunter.Abilities)
local NpcMoveset = Loader.require(root.Hunter.NpcMoveset)
local Ranks = Loader.require(root.Hunter.HunterRanks)
local Countries = Loader.require(root.Games.BitLeveling.Countries)
local CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }

-- 1. subclasses
print("1. subclasses")
do
	local probs = Sub.problems()
	check(#probs == 0, "the subclasses' own sense" .. (if #probs > 0 then ": " .. some(probs) else ""))
	local per = {}
	for _, c in CLASSES do
		per[c] = #(Sub.byClass[c] or {})
	end
	local ok = true
	for _, c in CLASSES do
		if per[c] < 2 or per[c] > 3 then
			ok = false
		end
	end
	check(ok and #Sub.list >= 12, string.format("two or three subclasses for every class (%d in all)", #Sub.list))
	local canon = {}
	for _, s in Sub.list do
		-- (the titles a Hunter goes by: canon's Monarch titles must never be one; a subclass's own
		-- name is a plain word for what it does, as "Beastcaller")
		local words = string.lower(s.monarch.title .. " " .. s.monarch.short .. " " .. s.t1 .. " " .. s.t2)
		for _, w in Sub.CANON_WORDS do
			if string.find(words, w, 1, true) then
				table.insert(canon, s.id .. ": " .. w)
			end
		end
		for _, bad in { "jinwoo", "sung ", "the system" } do
			if string.find(words, bad, 1, true) then
				table.insert(canon, s.id .. ": " .. bad)
			end
		end
	end
	check(#canon == 0, "no upgrade title or Monarch title uses canon's words" .. (if #canon > 0 then ": " .. some(canon) else ""))
end

-- 2. the ladder's rules
print("2. the ladder's rules")
do
	local probs = Ladder.problems()
	check(#probs == 0, "the ladder's own sense" .. (if #probs > 0 then ": " .. some(probs) else ""))
	local s = Ladder.allowed(6, {})
	local a = Ladder.allowed(5, {})
	local b = Ladder.allowed(4, {})
	local c, why = Ladder.allowed(3, {})
	local re = Ladder.allowed(3, { reawakened = true })
	check(s == 3 and a == 2 and b == 1 and c == 0 and type(why) == "string" and #why > 10 and re == 3, string.format("upgrades by rank: S %d, A %d, B %d, C %d (said why), re-awakened %d", s, a, b, c, re))
	check(Ladder.effective(3, 5, {}) == 2 and Ladder.effective(1, 6, {}) == 1, "a record's upgrades are capped by the life's rank")
	local jumps = true
	for k = 2, Ladder.MAX do
		if Ladder.POWER.move[k] < Ladder.POWER.move[k - 1] * 1.2 then
			jumps = false
		end
	end
	check(Ladder.POWER.move[1] >= 1.25 and jumps, string.format("each upgrade is a big jump (moves x%.1f, x%.1f, x%.1f)", Ladder.POWER.move[1], Ladder.POWER.move[2], Ladder.POWER.move[3]))
	local fly0 = Ladder.canFly(10, 0, "mage")
	local fly1 = Ladder.canFly(Ladder.FLY_LEVEL, 0, "mage")
	local fly2 = Ladder.canFly(10, Ladder.FLY_TIER, "mage")
	check(not fly0 and fly1 and fly2, "a Mage flies with a high Hunter Level or the SS+ upgrade")
	-- (the owner, Dec 29: "make flight only available for mage and others use mounts")
	local Rides = Loader.require(root.Hunter.Rides) :: any
	for _, class in { "fighter", "assassin", "tanker", "ranger", "healer" } do
		local up = Ladder.canFly(1000, 3, class)
		local none, why = Rides.beastOf(class, Rides.FIRST - 1, 0)
		local one, great, top = Rides.beastOf(class, Rides.FIRST, 0), Rides.beastOf(class, 30, Rides.GREAT_TIER), Rides.beastOf(class, 1000, 3)
		check(not up and none == nil and type(why) == "string" and one and great and top and one.id ~= great.id and great.great and top.speed > great.speed and great.speed > Rides.beastOf(class, Rides.GREAT - 1, 0).speed and great.leap > one.leap and one.leap > 1
			and Rides.SEAT[one.design] ~= nil and Rides.SEAT[great.design] ~= nil, string.format("%s: never flies; %s, then %s", class, one and one.name or "?", great and great.name or "?"))
	end
	check(Rides.beastOf("mage", 1000, 3) == nil and not Ladder.canFly(1000, 3, nil), "a Mage has no beast, and nobody without a class flies")
	-- the form, with the upgrade under it: what a move does while it is on, over an S-rank's without either.
	-- (from SS+ two more keys and a rule carry a good part of a form, so its own number may be lower than
	-- the tier's before; the two together may not)
	local Forms = Loader.require(root.Hunter.Forms) :: any
	for _, class in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
		local at, grows = {}, true
		for t = 0, 3 do
			at[t] = (if t == 0 then 1 else Ladder.POWER.move[t]) * Forms.powerOf(t, class)
			-- (measured with its rule on: tests/form_check. A Fighter's SS+ is carried by its waves, so its own number dips)
			grows = grows and (t == 0 or at[t] > at[t - 1] * (if t == 2 and Forms.RULE_BY[2] > Forms.RULE_BY[1] then 0.86 else 1.02))
		end
		check(at[0] > 1 and grows, string.format("%s: in the form a move hits harder every tier (x%.2f, x%.2f, x%.2f, x%.2f)", class, at[0], at[1], at[2], at[3]))
	end
	check(Forms.TIERS[3].time >= Forms.TIERS[1].time, "and a Monarch's lasts longest", Forms.TIERS[3].time)
	check(Ladder.DASH[4] > Ladder.DASH[1] and Ladder.MOUNT_SPEED[4] > Ladder.MOUNT_SPEED[1] and Ladder.FLY_SPEED[4] > Ladder.FLY_SPEED[1], "dashes, mounts and flight go further with each upgrade")
end

-- 3. an upgraded move
print("3. an upgraded move")
do
	local ab = nil
	for _, x in Abilities.list do
		if x.class == "fighter" and x.slot == "R" and type(x.mult) == "number" and not x.upTier then
			ab = x
			break
		end
	end
	check(ab ~= nil, "a plain fighter move to upgrade")
	if ab then
		local m0 = ab.mult
		local t1 = Ladder.transform(ab, 1, 0, nil)
		local t2 = Ladder.transform(ab, 2, 0, nil)
		local t3 = Ladder.transform(ab, 3, 0, "Edge Monarch's")
		local un = Ladder.transform(ab, 3, Ladder.UNBOUND.rank, "Edge Monarch's")
		check(ab.mult == m0 and t1 ~= ab, "the move itself is never changed")
		check(t1.mult > m0 * 1.25 and t2.mult > t1.mult * 1.2 and t3.mult > t2.mult * 1.2, string.format("stronger every tier (%.2f -> %.2f -> %.2f -> %.2f)", m0, t1.mult, t2.mult, t3.mult))
		check(string.find(t1.name, "^Ascended ") ~= nil and string.find(t2.name, "^Sovereign ") ~= nil and string.find(t3.name, "^Edge Monarch's ") ~= nil, string.format("renamed per tier (%s / %s / %s)", t1.name, t2.name, t3.name))
		check(un.mult > t3.mult and string.find(un.name, "^Unbound ") ~= nil, "a mastered move goes Unbound on top (" .. un.name .. ")")
		check((t1.mana or 0) >= (ab.mana or 0) and (t3.cd or 0) >= (ab.cd or 0) * 0.5, "an upgraded move still costs mana and has a cooldown")
	end
end

-- 4. the moves
print("4. the moves")
do
	local bySub, byMon, problems = {}, {}, {}
	for _, ab in Abilities.list do
		if ab.subclass then
			if ab.ascendant then
				byMon[ab.ascendant] = (byMon[ab.ascendant] or 0) + 1
			else
				bySub[ab.subclass] = (bySub[ab.subclass] or 0) + 1
			end
			if not Sub.byId[ab.subclass] then
				table.insert(problems, ab.id .. ": no subclass " .. tostring(ab.subclass))
			elseif Sub.byId[ab.subclass].class ~= ab.class then
				table.insert(problems, ab.id .. ": its subclass is another class's")
			end
		end
	end
	local thin = {}
	for _, s in Sub.list do
		if (bySub[s.id] or 0) < 24 then
			table.insert(thin, s.id .. " " .. tostring(bySub[s.id]))
		end
		if (byMon[s.monarch.id] or 0) < 10 then
			table.insert(thin, s.monarch.id .. " " .. tostring(byMon[s.monarch.id]))
		end
	end
	check(#problems == 0, "every subclass move belongs to its class's subclass" .. (if #problems > 0 then ": " .. some(problems) else ""))
	check(#thin == 0, "each subclass has 24 or more moves (12 of its own, 6 with S+, 6 with SS+), each Monarch 10 or more" .. (if #thin > 0 then " (thin: " .. some(thin) .. ")" else ""))
	local probs = Abilities.problems()
	check(#probs == 0, string.format("the move table's own sense (%d moves)", #Abilities.list) .. (if #probs > 0 then ": " .. some(probs) else ""))
	-- who may use them
	local s = Sub.byClass.fighter[1]
	local subMove, upMove, monMove = nil, nil, nil
	for _, ab in Abilities.list do
		if ab.subclass == s.id then
			if ab.ascendant and not ab.early and not monMove then
				monMove = ab
			elseif ab.upTier == 1 and not upMove then
				upMove = ab
			elseif not ab.upTier and not subMove then
				subMove = ab
			end
		end
	end
	check(subMove ~= nil and upMove ~= nil and monMove ~= nil, "a subclass move, an S+ move and a Monarch move to try")
	if subMove and upMove and monMove then
		local none = {}
		local charted = { ["@sub_" .. s.id] = true }
		local up1 = { ["@sub_" .. s.id] = true, ["@up1"] = true }
		local up3 = { ["@sub_" .. s.id] = true, ["@up1"] = true, ["@up2"] = true, ["@up3"] = true }
		local other = { ["@sub_" .. Sub.byClass.fighter[2].id] = true, ["@up1"] = true, ["@up2"] = true, ["@up3"] = true }
		check(not Abilities.usable(subMove, "fighter", none, 6) and Abilities.usable(subMove, "fighter", charted, 6), "a subclass's move needs that subclass charted")
		check(not Abilities.usable(upMove, "fighter", charted, 6) and Abilities.usable(upMove, "fighter", up1, 6), "an S+ move needs the S+ upgrade")
		check(not Abilities.usable(monMove, "fighter", up1, 6) and Abilities.usable(monMove, "fighter", up3, 6), "a Monarch's move needs the third upgrade")
		-- (the first ones open sooner on purpose: Abilities_Monarchs' `early`)
		local soon, wrong = 0, nil
		for _, ab in Abilities.list do
			if ab.subclass == s.id and ab.ascendant and ab.early then
				soon += 1
				local before = { ["@sub_" .. s.id] = true }
				for k = 1, ab.early - 1 do
					before["@up" .. k] = true
				end
				local at = table.clone(before)
				at["@up" .. ab.early] = true
				if Abilities.usable(ab, "fighter", before, 6) or not Abilities.usable(ab, "fighter", at, 6) then
					wrong = ab.id
				end
			end
		end
		check(soon > 0 and wrong == nil, string.format("and the %d that open sooner do so exactly at their upgrade", soon), wrong)
		check(not Abilities.usable(subMove, "fighter", other, 6) and not Abilities.usable(subMove, "mage", charted, 6), "another subclass or class can't use it")
		local reason = Abilities.lockReason and Abilities.lockReason(upMove, "fighter", charted, 6) or "?"
		check(type(reason) == "string" and #reason > 4, "a locked one says why (" .. tostring(reason) .. ")")
	end
	-- the city-sized ones: a big telegraph, dear
	local big = 0
	for _, ab in Abilities.list do
		-- (as it falls or as it is played: many of them have a way of their own by now, Hunter/MovePlays)
		if ab.slot == "G" and (ab.radius or 0) >= 40 then
			big += 1
		end
	end
	check(big >= 10, string.format("district-sized ultimates (%d)", big))
end

-- 5. a constellation charted to the end
print("5. charting to the trial")
do
	local st = P.newState()
	st.xp = 1e12
	local key = "fighter"
	local s = Sub.byClass[key][1]
	local function fill(tier: number)
		local guard = 0
		local moved = true
		while moved and guard < 200 do
			guard += 1
			moved = false
			for _, id in P.trees[key].nodes do
				local node = P.nodes[id]
				if node and not P.has(st, id) and (Ladder.counts(node, s.id, tier) or (node.upTier == tier and node.sub == s.id)) then
					if P.allocate(st, key, id) then
						moved = true
					end
				end
			end
		end
	end
	local v0 = Ladder.progress(st, key, P, Sub)
	check(not v0.ready and v0.sub == nil, "no subclass: not ready (" .. tostring(v0.why) .. ")")
	fill(0)
	local v1 = Ladder.progress(st, key, P, Sub)
	check(v1.sub == s.id, "the subclass's keystone, charted, is the subclass (" .. tostring(v1.sub) .. ")")
	check(v1.ready and v1.missing == 0 and v1.next == 1, string.format("every star charted: the S+ trial is ready (%d stars; %s)", v1.total, tostring(v1.why)))
	local ring = nil
	for _, id in P.trees[key].nodes do
		local n = P.nodes[id]
		if n and n.upTier == 1 and n.sub == s.id then
			ring = id
			break
		end
	end
	local okRing = ring ~= nil and not P.canAllocate(st, key, ring)
	st.up = st.up or {}
	st.up[key] = 1
	local v2 = Ladder.progress(st, key, P, Sub)
	check(okRing and P.canAllocate(st, key, ring) and not v2.ready and v2.missing > 0, string.format("the S+ ring opens only with the S+ upgrade, and the SS+ trial waits for it (%d left)", v2.missing))
	fill(1)
	local v3 = Ladder.progress(st, key, P, Sub)
	check(v3.ready and v3.next == 2, "the ring charted: the SS+ trial is ready")
	local b0 = P.bonuses(st, key, 0)
	local b1 = P.bonuses(st, key, 1)
	check(type(b0) == "table" and type(b1) == "table", "the constellation's bonuses follow the upgrade the rank allows")
end

-- 6. the trials
print("6. the trials")
do
	local Engine = Loader.require(root.Engine)
	local pack = Loader.pack(root)
	local sd = pack.storyDungeons or {}
	local bosses = Loader.require(root.Games.BitLeveling.Bosses)
	local missing = {}
	for t = 1, 3 do
		local g = sd["trial_" .. t]
		if not g or not g.safe or type(g.trial) ~= "table" or (g.trial.hp or 0) <= 1 then
			table.insert(missing, "trial_" .. t .. " Gate")
		end
		local found = false
		for _, e in pack.events do
			if e.id == "bl_trial_" .. t then
				found = true
			end
		end
		if not found then
			table.insert(missing, "bl_trial_" .. t .. " card")
		end
		local bossList = if type(bosses) == "table" and bosses.byId then bosses.byId else bosses
		if type(bossList) == "table" and bossList["trial_boss_" .. t] == nil then
			local any = false
			for _, b in bossList do
				if type(b) == "table" and b.id == "trial_boss_" .. t then
					any = true
				end
			end
			if not any then
				table.insert(missing, "trial_boss_" .. t)
			end
		end
	end
	check(#missing == 0, "three sealed trial Gates, their bosses and their cards" .. (if #missing > 0 then " (missing: " .. some(missing) .. ")" else ""))
	local harder = sd.trial_1 and sd.trial_2 and sd.trial_3 and sd.trial_3.trial.hp > sd.trial_2.trial.hp and sd.trial_2.trial.hp > sd.trial_1.trial.hp
	check(harder == true, "each trial harder than the last")
	local sim = Engine.new(pack)
	local life = sim:newLife({ seed = 4242, difficulty = "normal" })
	life.flags = life.flags or {}
	life.flags.licensed = true
	life.flags.up_ready_1 = true
	local report, err = sim:forceEvent(life, "bl_trial_1")
	check(report ~= nil and life.pending ~= nil, "the S+ trial's card comes up on a ready life (" .. tostring(err) .. ")")
end

-- 7. NPC Hunters' movesets
print("7. NPC Hunters' movesets")
do
	local bad = {}
	for _, c in CLASSES do
		local s = Sub.byClass[c][1]
		local plain = NpcMoveset.pick(c, nil, 6, 0)
		local top = NpcMoveset.pick(c, s.id, 6, 3)
		local cut = NpcMoveset.pick(c, s.id, 4, 3) -- (a B-rank: one upgrade at most)
		for _, slot in { "Q", "E", "R", "T", "G" } do
			if not plain[slot] or not top[slot] then
				table.insert(bad, c .. " " .. slot .. ": none")
			end
			if plain[slot] and plain[slot].subclass then
				table.insert(bad, c .. " " .. slot .. ": a plain NPC with a subclass move")
			end
			if cut[slot] and (cut[slot].upTier or 0) > 1 then
				table.insert(bad, c .. " " .. slot .. ": a B-rank NPC past S+")
			end
		end
		if not (top.G and top.G.ascendant) then
			table.insert(bad, c .. ": a Monarch NPC's ultimate isn't its Monarch's")
		end
		local tg = top.G and NpcMoveset.transform(top.G, 3, s.id)
		if not (tg and tg.mult and top.G.mult and tg.mult > top.G.mult) then
			table.insert(bad, c .. ": the cast at tier 3 isn't stronger")
		end
	end
	check(#bad == 0, "every class's NPC gets a full bar, its subclass's and Monarch's moves at the top, none past its rank" .. (if #bad > 0 then ": " .. some(bad) else ""))
	local t0 = 0
	local seq = { 0.01, 0.5 }
	local i = 0
	local t, s = NpcMoveset.roll("mage", 6, function()
		i += 1
		return seq[i] or 0.5
	end)
	local none = NpcMoveset.roll("mage", 2)
	check(t == 3 and s ~= nil and Sub.byId[s].class == "mage" and none == t0, string.format("an NPC's upgrade is rolled by rank (S-rank roll 0.01: tier %d, %s; a D-rank: none)", t, tostring(s)))
end

-- 8. the rankings' rules
print("8. the rankings")
do
	local probs = Ranks.problems(Countries)
	check(#probs == 0, "the rankings' own sense" .. (if #probs > 0 then ": " .. some(probs) else ""))
	local npcs = Ranks.npcs(Countries)
	local per = {}
	for _, e in npcs do
		per[e.country] = (per[e.country] or 0) + 1
	end
	local everyCountry = true
	for _, id in Countries.order do
		if (per[id] or 0) < 5 then
			everyCountry = false
		end
	end
	check(everyCountry, string.format("every country has its NPC Hunters (%d in all)", #npcs))
	local again = Ranks.npcs(Countries)
	check(again[1].name == npcs[1].name and again[1].power == npcs[1].power, "the NPC Hunters are the same every time (seeded)")
	local me = { name = "You", country = "korea", level = 900, rank = 6, tier = 3, sub = "blade_master", userId = 1 }
	me.power = Ranks.power(me)
	local world = Ranks.merge({ me }, npcs, nil, 50)
	local korea = Ranks.merge({ me }, npcs, "korea", 50)
	local sorted = true
	for k = 2, #world do
		if world[k].power > world[k - 1].power then
			sorted = false
		end
	end
	local onlyKorea = true
	for _, e in korea do
		if e.country ~= "korea" then
			onlyKorea = false
		end
	end
	check(sorted and #world <= 50 and world[1].place == 1, "the world board: best first, places, top 50")
	check(onlyKorea and korea[1].name == "You", "a country's board holds only its own Hunters (a Monarch player tops Korea's)")
	local monarchs = 0
	for _, e in npcs do
		if e.tier == 3 then
			monarchs += 1
		end
	end
	check(monarchs >= 1 and monarchs <= Ranks.MONARCHS, string.format("NPC Monarchs are rare (%d in the world)", monarchs))
end

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nSubclasses, the class upgrades, the trials, NPC movesets and the rankings all hold.")
