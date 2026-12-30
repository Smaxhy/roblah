--[[
	A POWER TO KEEP (Hunter/GatePowers KEPT FOR LIFE; server/HunterLive/KeepPower), on the live server:
	  1. the rules: which can be kept, what one is worth alone, beside its kind, and taken again
	  2. the record: saved, cleaned, by class; what was never earned doesn't stay
	  3. asked at level 15, 25, 35, 45, in a quiet moment in the streets and at no other; the same three
	     after leaving; one owed after another
	  4. in a Gate it's there from the first step and works; the stats page names it
		lune run tests/keep_power_check
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ players = 1 })
local env = rig.env
local check, L, shared, S = env.check, env.Loader, env.shared, env.S
local P = L.require(shared.Hunter.GatePowers)
local Progression = L.require(shared.Hunter.Progression)
local Milestones = L.require(shared.Hunter.Milestones)
local PW = S.HunterLive.power
local G, K, H = PW.powers, PW.keep, PW.playHelpers
local player, session = rig.player, rig.session
local CF = env.roblox.CFrame

print("1. the rules")
do
	local n, bad = 0, ""
	for _, p in P.LIST do
		if P.canKeep(p.id) then
			n += 1
			local half, one = P.v(p, P.HALF), P.v(p, 1)
			if math.abs(half - one / 2) > 1e-9 or string.find(P.words(p, P.HALF), "%%s") or P.words(p, P.HALF) == P.words(p, 1) then
				bad ..= " " .. p.id
			end
		end
	end
	check(n >= 20 and bad == "", string.format("%d of %d can be kept, each half as strong alone, and its words say the half%s", n, #P.LIST, bad))
	check(not P.canKeep("glass") and not P.canKeep("notyet") and not P.canKeep("freeze") and not P.canKeep("nothing") and not P.canKeep(nil), "no deal, nothing that only works whole, nothing unknown")
	check(P.level({}, "bolt", { "bolt" }) == 0.5 and P.level({}, "bolt", { "bolt", "orbs" }) == 1 and P.level({ "fork" }, "bolt", { "bolt" }) == 1, "alone a half; beside another of its kind, kept or picked, a whole step")
	check(P.level({ "bolt" }, "bolt", { "bolt" }) == 2 and P.level({ "bolt", "bolt" }, "bolt", { "bolt" }) == 3 and P.level({ "orbs" }, "orbs", { "bolt" }) == 2, "taken again it is a step stronger, and it makes pairs")
	check(P.level({ "bolt" }, "bolt") == 1 and P.level({ "bolt", "orbs" }, "bolt") == 2 and P.level({}, "bolt") == 0, "without one, everything as it was")
	check(P.keeps(14) == 0 and P.keeps(15) == 1 and P.keeps(34) == 2 and P.keeps(1000) == 4, "one each at levels 15, 25, 35 and 45")
	local said = 0
	for _, l in P.KEEP_AT do
		for _, t in Milestones.at(l) do
			said += if string.find(t, "keep for life", 1, true) then 1 else 0
		end
	end
	check(said == 4, "the road says so at all four")
	local rng = K.rng
	local fine, kinds = true, 0
	for _ = 1, 400 do
		local list = P.rollKeep({ class = "fighter", kept = { "bolt", "pyre" }, rng = rng })
		local seen = {}
		fine = fine and #list == 3
		for _, id in list do
			fine = fine and P.canKeep(id) and id ~= "bolt" and id ~= "pyre" and not seen[P.byId[id].kind]
			seen[P.byId[id].kind] = true
			kinds += if P.byId[id].only then 1 else 0
		end
	end
	check(fine and kinds == 0, "three of different kinds, never one they keep, never one for another class")
end

print("2. the record")
do
	local s = Progression.clean({ xp = 10, keep = { fighter = { "bolt", "bolt", "glass", "nonsense", 4, "pyre", "orbs", "mend", "wide" }, general = { "bolt" }, wizardry = { "bolt" }, mage = "bolt" }, keepOpen = { fighter = { "bolt", "pyre", "mend", "wide" } } })
	check(table.concat(s.keep.fighter or {}, " ") == "bolt pyre orbs mend" and s.keep.general == nil and s.keep.wizardry == nil and s.keep.mage == nil, "known ones, each once, four at most, by class")
	check(#s.keepOpen.fighter == 3, "three on offer at most")
	local old = Progression.clean({ xp = 10 })
	check(type(old.keep) == "table" and next(old.keep) == nil, "an old save: none, and room for them")
end

-- ── the clock (a little ahead of the server's own, which asked first while it started) ──
local now = env.now() + 100
local function wait_(seconds: number)
	for _ = 1, math.ceil(seconds / 0.5) do
		now += 0.5
		K.step(now)
	end
end
local function street()
	player.Character:PivotTo(CF.new(60, 4, 60))
	player.Character:SetAttribute("CombatUntil", 0)
end
local function level(n: number)
	local st = session.profile.Data.hlProg
	st.xp = Progression.totalFor(n)
end
local function record(): any
	return session.profile.Data.hlProg
end

print("3. asked in a quiet moment")
rig.dress({ class = "fighter", rank = 3, kind = "typical" })
level(14)
street()
do
	check(H.inStreets(player), "(they stand in the streets)")
	wait_(20)
	check(not K.asking(player), "level 14: nothing")
	level(15)
	wait_(4)
	check(not K.asking(player), "level 15: not in the same breath")
	player.Character:SetAttribute("CombatUntil", 1e6)
	wait_(20)
	check(not K.asking(player), "never in a fight")
	player.Character:SetAttribute("CombatUntil", 0)
	wait_(7)
	check(K.asking(player), "six quiet seconds in the streets: three are shown")
	local v = K.view(player)
	check(v and v.life and #v.open == 3 and v.n == 1 and v.most == 4 and v.open[1].level == 0.5, "the first of four, three to pick from")
	local before = table.concat(record().keepOpen.fighter, " ")
	-- they walk into a Gate: gone; afterwards the same three
	player.Character:PivotTo(CF.new(3000, 4, 3000))
	wait_(1)
	check(not K.asking(player), "out of the streets: they go")
	street()
	wait_(8)
	check(K.asking(player) and table.concat(record().keepOpen.fighter, " ") == before, "back in the streets: the same three")
	check(not (K.pick(player, 9)) and K.asking(player), "a card that isn't there does nothing")
	local id = record().keepOpen.fighter[2]
	check(K.pick(player, 2) and table.concat(record().keep.fighter, " ") == id and record().keepOpen.fighter == nil and not K.asking(player), "one is picked and kept")
	check(not K.pick(player, 1), "no second one")
	wait_(20)
	check(not K.asking(player), "and nothing more till level 25")
	local clean = Progression.clean(record())
	check(table.concat(clean.keep.fighter, " ") == id, "it is there after saving and loading")
	-- a Hunter who was past all four already
	level(60)
	local shown = 0
	for _ = 1, 6 do
		wait_(8)
		if K.asking(player) then
			shown += 1
			K.pick(player, 1)
		end
	end
	check(shown == 3 and #record().keep.fighter == 4, string.format("level 60, one kept: the three they are owed, one after another (%d)", shown))
	local seen, twice = {}, false
	for _, k in record().keep.fighter do
		twice = twice or seen[k] == true
		seen[k] = true
	end
	check(not twice, "four different ones")
	-- another class has its own (the rig deals a new record with every Hunter it dresses)
	local kept = record().keep
	rig.dress({ class = "mage", rank = 3, kind = "typical" })
	record().keep = kept
	level(60)
	street()
	check(#K.kept(player) == 0 and #record().keep.fighter == 4, "a mage starts with none of the fighter's")
	wait_(8)
	check(K.asking(player), "and is asked too")
end

print("4. in a Gate")
rig.dress({ class = "fighter", rank = 4, kind = "typical", grade = 4 })
do
	record().keep = { fighter = { "wide", "bolt" } }
	record().keepOpen = {}
	local rooms = {}
	for i = 1, 10 do
		rooms[i] = { index = i }
	end
	local function gate(foe: string?): any
		return { id = "test", rank = 4, rooms = rooms, at = 1, players = { [player] = "in" }, powers = true, foe = { id = foe or "medium" } }
	end
	player.Character:PivotTo(CF.new(3000, 4, 3000))
	local inst = gate()
	G.start(inst, player)
	local v = G.view(player)
	check(#v.have == 2 and v.have[1].kept and v.have[1].level == 0.5 and v.open and #v.open == 3, "there from the first step, with this Gate's own three to pick from")
	check(v.n == 1 and v.most == P.most(4), "they take no pick away")
	local r = G.runOf(player)
	r.open, r.openAt = { "bolt", "pyre", "mend" }, env.now()
	local card = G.view(player).open[1]
	check(card.kept and card.level == 2, "the one they keep, offered again: a whole step more, and the card says so")
	G.pick(player, 1)
	check(r.lv.bolt == 2 and r.lv.wide == 0.5, "and it is")
	r.open, r.openAt = { "thorn", "pyre", "mend" }, env.now()
	check(G.view(player).open[1].pair, "one of its kind makes a pair with it")
	G.pick(player, 1)
	check(r.lv.wide == 1 and r.lv.thorn == 2, "both stronger")
	-- the boss answers for half of each
	local hard = gate("hard")
	G.stop(player)
	G.start(hard, player)
	check(math.abs(G.bossHp(hard) - 1.03) < 0.0001, "Hard: two kept ones count as one")
	-- it really strikes: the last blow of a string, on everyone near the foe
	local m = rig.dummy(4, 6)
	local by = rig.dummy(4, 6, nil, true)
	for _, x in { m, by } do
		x.rank = 4
		x.hum.MaxHealth, x.hum.Health = 1e9, 1e9
	end
	PW.traits.landed(player, rig.life, m, { first = true, last = true, amount = 1000, light = true, fresh = 1 })
	env.flush()
	local got = by.hum.MaxHealth - by.hum.Health
	check(got > 0, string.format("Long Arm works at half: the foe beside takes %d of a blow of 1,000", got))
	-- a life's first Gate asks one thing at a time
	local first = gate()
	first.maiden, first.fresh, first.powers = true, 1, nil -- (as Dungeon makes it: DungeonFirst.FROM)
	G.stop(player)
	G.start(first, player)
	check(G.view(player) == nil, "a life's very first Gate has no powers in it at all")
	G.stop(player)
	local list = K.list(session)
	check(#list.have == 2 and list.have[1].name == P.byId.wide.name and type(list.have[1].words) == "string", "the stats page names them")
	local build = PW.view and PW.view(session) or nil
	check(build == nil or build.keep ~= nil, "and it's in what the page is sent")
end

if env.fails() > 0 then
	print(string.format("\n%d check(s) failed.", env.fails()))
	process.exit(1)
end
print("\nkeep_power_check: all held.")
