--[[
	THE HUNTER ASSOCIATION MATTERS (Games/BitLeveling/Association, server/HunterEstate,
	server/HunterLive/Association), on the real server with the walked city up.
		lune run tests/association_check
	  1. the rules: six tiers that each gate real things; a branch, a head and a rule for every
	     country; original people only
	  2. the life screen: the Association's screen and the standing on the profile
	  3. the HQ in the city: the desk and the bench; services need you at the desk
	  4. Gate permits by standing: the rank cap, the fee, the slots a year, the Gate that opens
	  5. bounty slips, and crystals kept whole when picked up
	  6. the crystal exchange (a price that moves) and appraisal of monster cores
	  7. crystal quests: handed in for pay and merit, once
	  8. fines, strikes and a suspended licence (the missions board refuses); legal cover
	  9. the yearly report: the levy by standing and branch, the pension, renewals, a lapsed
	     licence, unpaid fines, medals, emergencies
	 10. the story cards, and that it all saves
]]
local serde = require("@lune/serde")
local Rig = require("./work_rig")

local finished = false
Rig.run("association_check", { hunters = { { "Hana", 501, 3, "fighter" }, { "Jun", 502, 2, "mage" } } }, function(t)
	local check, S, sim, h = t.check, t.S, t.sim, t.h
	local hana, jun = t.who[1], t.who[2]
	-- (the server asks a player not to send too fast: a breath between calls)
	for _, w in t.who do
		local raw = w.call
		w.call = function(...)
			t.wait(0.35)
			return raw(...)
		end
	end
	local Estate = sim.pack.estate
	check(Estate ~= nil and S.HunterEstate ~= nil, "the estate is installed (pack.estate, server/HunterEstate)")
	if not Estate then
		return
	end
	local A, C, Assets = Estate.Association, Estate.Crafting, Estate.Assets
	local Forge = h.require(h.sharedRoot.Hunter.Forge)
	local W = t.W

	print("1. the rules")
	do
		check(#A.TIERS == 6, "six tiers of standing")
		local falling, more = true, true
		for i = 2, #A.TIERS do
			local a, b = A.TIERS[i - 1], A.TIERS[i]
			if not (b.tax < a.tax and b.at > a.at) then
				falling = false
			end
			if not (b.slots >= a.slots and b.over >= a.over and b.cover >= a.cover and b.pension >= a.pension and b.call >= a.call) then
				more = false
			end
		end
		check(falling, "every tier pays a lower levy than the one before")
		check(more and A.TIERS[6].cover == 1 and A.TIERS[1].pension == 0, "and gets more: permits, slots, legal cover, pension, call priority")
		local n, heads = 0, {}
		for _, id in A.BRANCH_ORDER do
			local b = A.BRANCHES[id]
			if b and b.head ~= "" and b.rule ~= "" and not heads[b.head] then
				n += 1
				heads[b.head] = true
			end
		end
		local countries = sim.pack.countries
		local all = true
		for _, id in sim.pack.districts.order do
			local d = sim.pack.districts[id]
			if d.country and not A.BRANCHES[d.country] then
				all = false
			end
		end
		check(n == 11 and all and countries ~= nil, "a branch with its own head and rule for every country a life can be born in")
		local canon = false
		local names = { A.PEOPLE.chair.name, A.PEOPLE.inspector.name, A.PEOPLE.registrar.name }
		for head in heads do
			table.insert(names, head)
		end
		for _, name in names do
			for _, bad in { "Go Gun", "Gunhee", "Woo Jin", "Jinchul", "Sung", "Jinwoo", "Cha Hae", "Baek Yoon", "Choi Jong" } do
				if string.find(name, bad, 1, true) then
					canon = true
				end
			end
		end
		check(not canon, "its chair, inspector, registrar and branch heads are the game's own people")
		local usa, korea = A.BRANCHES.usa, A.BRANCHES.korea
		local l = { flags = { licensed = true }, age = 30 }
		check(A.taxRate(l, usa, nil) < A.taxRate(l, korea, nil) and A.renewFee(nil, l, usa) > A.renewFee(nil, l, korea), "branches differ: the States take a lower levy and charge more to renew")
	end

	print("2. the life screen")
	local a = A.state(hana.life)
	do
		local r = hana.call("hqView", {})
		local v = r and r.assoc
		check(r and r.ok and v and v.tier == "Registered" and v.tax == 20 and v.at == true, "from the life screen: the Association's screen, as a visit to the branch office", r and r.error)
		check(v and v.branch and v.branch.head ~= nil and #v.tiers == 6 and #v.quests >= 3 and #v.permits == 3, "it shows the branch and its head, the tiers, this year's quests and the permits you can ask for")
		local lv = sim:view(hana.life)
		check(lv.estate and lv.estate.assoc and lv.estate.assoc.tier == "Registered" and lv.estate.assoc.tax == 20, "the profile carries the standing (view.estate.assoc)")
		local civ = sim:newLife({ seed = 99, difficulty = "normal" })
		check(sim:view(civ).estate == nil, "a life with no licence and nothing owned has none")
	end

	print("3. the HQ in the city")
	t.walk(hana)
	t.walk(jun)
	local desk = t.named("AssociationDesk")[1]
	local bench = t.named("AssociationBench")[1]
	check(desk ~= nil and bench ~= nil and #t.named("MissionBoard") == 1, "the desk and the crafting bench stand at the HQ, by the missions board")
	if not desk then
		return
	end
	t.put(hana.p, desk.CFrame.Position + t.Vector3.new(300, 0, 300))
	do
		local r = hana.call("hqDo", { op = "slips" })
		check(r and r.ok == false and string.find(tostring(r.error), "desk", 1, true), "away from the desk, the services wait for you there", r and r.error)
		check(r.assoc and r.assoc.away ~= nil, "and the screen says where to go")
	end
	t.put(hana.p, desk.CFrame.Position + t.Vector3.new(0, 0, 6))
	check(S.assocDeskAt(hana.p) == true, "at the desk")

	print("4. Gate permits")
	do
		local money0 = hana.life.money
		local r = hana.call("hqDo", { op = "permit", rank = 4 })
		check(r and r.ok == false and string.find(tostring(r.error), "standing", 1, true), "a new Hunter can't get a permit over their own rank", r and r.error)
		A.merit(hana.life, 150) -- Trusted Member
		local _, tierN = A.standing(hana.life)
		check(tierN == 3 and A.permitMax(sim, hana.life) == 4, "a Trusted Member can: one rank over")
		local before = #S.HunterLive.incidents
		r = hana.call("hqDo", { op = "permit", rank = 4 })
		check(r and r.ok and a.permit and a.permit.rank == 4 and hana.life.money == money0 - A.permitFee(4, A.branchOf(sim, hana.life)), "the permit is signed and the fee paid", r and r.error)
		check(#S.HunterLive.incidents == before + 1 and string.find(tostring(r.toast), "open at", 1, true), "the Association assigns the Gate: it really opens in the city")
		check(A.allowedRank(sim, hana.life) == 4, "that rank is within her rights this year")
		hana.call("hqDo", { op = "permit", rank = 3 })
		hana.call("hqDo", { op = "permit", rank = 3 })
		r = hana.call("hqDo", { op = "permit", rank = 3 })
		check(r and r.ok == false and A.permitsLeft(hana.life) == 0, "three permits a year at her standing, and no more", r and r.error)
	end

	print("5. bounty slips and crystals kept")
	do
		for _ = 1, 11 do
			for _, fn in S.HunterLive.killHooks do
				fn({ rank = 3 }, hana.life)
			end
		end
		local slips, pay = A.slipsReady(hana.life)
		check(slips == 2 and pay == 2 * A.RULES.slipPay[3], "every five monsters put down is a bounty slip")
		local money0, merit0 = hana.life.money, a.merit
		local r = hana.call("hqDo", { op = "slips" })
		check(r and r.ok and hana.life.money == money0 + pay and a.merit == merit0 + 2 and a.kills[3] == 1, "handed in at the desk for pay and merit", r and r.error)
		local total0, earned0 = C.total(hana.life), a.earned
		for _, fn in S.HunterLive.pickHooks do
			fn(hana.p, hana.life, 3, 4)
		end
		check(C.total(hana.life) == total0 + 1 and C.have(hana.life, "any", 3) >= 1, "a mana crystal picked up is also kept whole, with its grade")
		check(a.earned == earned0 + 4, "and what it sold for counts toward the year's levy")
	end

	print("6. the exchange and appraisal")
	do
		local kinds, moves = {}, 0
		for y = 1, 30 do
			if C.price("ember", 3, y) ~= C.price("ember", 3, y + 1) then
				moves += 1
			end
			kinds[C.price("frost", 2, y)] = true
		end
		check(moves >= 20, "the exchange's price moves from year to year")
		C.bag(hana.life).ember[3] = 5
		local price = C.price("ember", 3, hana.life.year)
		local money0 = hana.life.money
		local r = hana.call("hqDo", { op = "sell", kind = "ember", grade = 3, n = 5 })
		local pay = math.floor(price * 5 * (1 + A.branchOf(sim, hana.life).exchange) + 0.5)
		check(r and r.ok and hana.life.money == money0 + pay and C.count(hana.life, "ember", 3) == 0, "crystals sell at this year's price (and the branch's rule)", r and r.error)
		r = hana.call("hqDo", { op = "sell", kind = "ember", grade = 3, n = 1 })
		check(r and r.ok == false, "you can't sell what you don't have")
		r = hana.call("hqDo", { op = "buy", kind = "frost", grade = 6 })
		check(r and r.ok == false, "the exchange sells only up to your own rank")
		r = hana.call("hqDo", { op = "buy", kind = "frost", grade = 2 })
		check(r and r.ok and C.count(hana.life, "frost", 2) == 1, "and sells, dearer than it buys", r and r.error)
		Forge.gain(hana.life, 0, 3, 2)
		money0 = hana.life.money
		r = hana.call("hqDo", { op = "appraise", grade = 3, n = 2 })
		check(r and r.ok and hana.life.money == money0 + 2 * A.corePrice(3) and Forge.mats(hana.life).cores[3] == 0, "monster cores are appraised and bought", r and r.error)
	end

	print("7. crystal quests")
	do
		local qs = A.quests(sim, hana.life)
		local q = qs[1]
		local r = hana.call("hqDo", { op = "handIn", id = q.id })
		check(r and r.ok == false and string.find(tostring(r.error), "drop in", 1, true), "a quest you can't fill says what's missing and where it drops", r and r.error)
		C.gain(hana.life, q.kind, q.grade, q.n)
		local money0, merit0 = hana.life.money, a.merit
		r = hana.call("hqDo", { op = "handIn", id = q.id })
		check(r and r.ok and hana.life.money == money0 + q.pay and a.merit == merit0 + q.merit, "handed in: pay and merit", r and r.error)
		check(q.pay > C.price(q.kind, q.grade, hana.life.year) * q.n, "a quest pays more than the exchange would")
		C.gain(hana.life, q.kind, q.grade, q.n)
		r = hana.call("hqDo", { op = "handIn", id = q.id })
		check(r and r.ok == false, "once each")
		hana.life.gd = { guild = "test_guild" }
		check(#A.quests(sim, hana.life) == 4 and A.quests(sim, hana.life)[4].guild, "a guild adds a quest of its own")
		hana.life.gd = nil
	end

	print("8. fines, strikes, suspension")
	do
		local ja = A.state(jun.life)
		local m0 = t.mark()
		local inst = { rank = 5, kind = "gate", players = { [jun.p] = "in" }, carried = {} }
		for _, fn in S.HunterLive.gateEndHooks do
			fn(inst, "won")
		end
		local full = math.floor(W.MISSION_PAY[5] * A.FINES.unlicensed.mult * A.branchOf(sim, jun.life).fines + 0.5)
		check(ja.strikes == 1 and ja.owed == full and t.said(jun.p, m0, "FINED"), "walking alone into a Gate over your rank with no permit: a fine and a strike", ja.owed)
		check(jun.life.flags.assoc_fined == true, "the life remembers it (a story card)")
		-- with someone of the Gate's rank along, or carried, there is no fine
		local strikes = ja.strikes
		for _, fn in S.HunterLive.gateEndHooks do
			fn({ rank = 3, kind = "gate", players = { [jun.p] = "in", [hana.p] = "in" }, carried = {} }, "won")
		end
		check(ja.strikes == strikes, "going in with a Hunter of the Gate's rank is within the rules")
		-- legal cover: a Senior Member's fine is half
		local l = { flags = { licensed = true }, age = 30, work = { rep = 300 } }
		local amount = A.fine(l, "unlicensed", 5, A.BRANCHES.korea)
		check(amount == math.floor(W.MISSION_PAY[5] * A.FINES.unlicensed.mult * 0.5 + 0.5), "the Association's lawyers cover half of a Senior Member's fine")
		check(A.fine({ flags = { licensed = true }, age = 30, work = { rep = 2000 } }, "unlicensed", 5, A.BRANCHES.korea) == 0, "and all of a Pillar's")
		for _ = 1, 2 do
			for _, fn in S.HunterLive.gateEndHooks do
				fn(inst, "lost")
			end
		end
		check(ja.suspendedTo == jun.life.age + 1 and A.blocked(jun.life) ~= nil and jun.life.flags.assoc_suspended, "three strikes: the licence is suspended for a year")
		local r = jun.call("hwWork", { op = "take", id = "anything" })
		check(r and r.ok == false and string.find(tostring(r.error), "suspended", 1, true), "the missions board won't give a suspended Hunter a job", r and r.error)
		r = jun.call("hwWork", { op = "view" })
		check(r and r.workBoard ~= nil, "(they can still read it)")
		t.put(jun.p, desk.CFrame.Position + t.Vector3.new(0, 0, 6))
		r = jun.call("hqDo", { op = "permit", rank = 2 })
		check(r and r.ok == false, "and no permits")
		jun.life.money = 10
		r = jun.call("hqDo", { op = "payFine" })
		check(r and r.ok == false, "a fine you can't pay stays owed")
		jun.life.money = 100000
		r = jun.call("hqDo", { op = "payFine" })
		check(r and r.ok and ja.owed == 0, "paid at the desk", r and r.error)
	end

	print("9. the yearly report")
	do
		local function hunter(rep: number, age: number, country: string?): any
			local l = sim:newLife({ seed = 700 + rep + age, difficulty = "normal" })
			l.age, l.form = age, "hunter_c"
			l.flags.awakened, l.flags.licensed = true, true
			l.pending, l.queue, l.scheduled = nil, {}, {}
			l.money = 10000
			l.work = { rep = rep, grade = 0, done = 0, kinds = {} }
			if country then
				for _, id in sim.pack.districts.order do
					if sim.pack.districts[id].country == country then
						l.district = id
						break
					end
				end
			end
			A.state(l).renewedAge = age
			return l
		end
		local low, high = hunter(0, 30), hunter(800, 30)
		A.earn(low, 1000)
		A.earn(high, 1000)
		local rl, rh = sim.newReport(), sim.newReport()
		A.year(sim, low, rl, Assets.fx(low))
		A.year(sim, high, rh, Assets.fx(high))
		local bl, bh = A.branchOf(sim, low), A.branchOf(sim, high)
		check(low.money == 10000 - math.floor(1000 * A.taxRate(low, bl) + 0.5) and high.money > low.money, string.format("the levy on Gate income is lower for better standing (%d against %d)", 10000 - low.money, 10000 - high.money))
		check(A.state(low).earned == 0 and A.state(low).lastLevy.levy > 0, "the count starts again each year")
		local said = false
		for _, e in rl.entries or rl.events or {} do
			if type(e) == "table" and type(e.text) == "string" and string.find(e.text, "yearly report", 1, true) then
				said = true
			end
		end
		check(said, "the life's log carries the yearly report")
		-- a spoils card in the life sim counts toward the levy too
		local sp = hunter(0, 30)
		local extra = {}
		t.HW.loot(sim, sp, { rank = 3, chance = 1 }, extra)
		check(A.state(sp).earned == Forge.INCOME.raid[3] and C.total(sp) >= Estate.SPOILS[3], "a raid's spoils on a card count toward the levy, and carry crystals to keep")
		-- the pension
		local old = hunter(800, 61)
		local m0 = old.money
		A.year(sim, old, sim.newReport(), Assets.fx(old))
		local _, _, tier = A.standing(old)
		check(old.money == m0 + math.floor(W.MISSION_PAY[3] * tier.pension + 0.5), "from 60, a member in good standing draws a pension")
		local young = hunter(800, 40)
		m0 = young.money
		A.year(sim, young, sim.newReport(), Assets.fx(young))
		check(young.money == m0, "not before")
		-- renewal
		local due = hunter(0, 30)
		A.state(due).renewedAge = 20
		m0 = due.money
		A.year(sim, due, sim.newReport(), Assets.fx(due))
		check(due.money == m0 - A.renewFee(sim, due, A.branchOf(sim, due)) and A.state(due).renewedAge == 30, "a licence is renewed every ten years, for a fee")
		local broke = hunter(0, 30)
		A.state(broke).renewedAge = 20
		broke.money = 0
		A.year(sim, broke, sim.newReport(), Assets.fx(broke))
		check(A.state(broke).lapsed == true and A.blocked(broke) ~= nil and broke.flags.assoc_lapsed, "with no money for it the licence lapses, and the Association won't deal with you")
		broke.money = 50
		check(A.renew(sim, broke, A.branchOf(sim, broke)) ~= nil and A.blocked(broke) == nil, "until it's renewed at the desk")
		-- unpaid fines
		local debtor = hunter(0, 30)
		debtor.money = 0
		A.fine(debtor, "unlicensed", 3, A.BRANCHES.korea)
		local owed = A.state(debtor).owed
		A.year(sim, debtor, sim.newReport(), Assets.fx(debtor))
		check(A.state(debtor).owed > owed and A.state(debtor).strikes == 2, "a fine left unpaid grows and is another strike")
		A.year(sim, debtor, sim.newReport(), Assets.fx(debtor))
		check(A.state(debtor).suspendedTo ~= nil, "and in the end a suspension")
		-- medals, tiers and emergencies
		local star = hunter(800, 30)
		A.year(sim, star, sim.newReport(), Assets.fx(star))
		check(#A.state(star).medals == 3 and star.flags.assoc_medal_gold and star.flags.assoc_tier_5 and star.flags.title_gold_star, "medals and titles come with standing")
		local calls = 0
		local caller = hunter(200, 20)
		for age = 20, 60 do
			caller.age = age
			A.state(caller).renewedAge = age
			A.year(sim, caller, sim.newReport(), Assets.fx(caller))
		end
		for i = 1, 3 do
			if caller.flags["assoc_call_" .. i] then
				calls += 1
			end
		end
		check(calls >= 2, "the Association posts national emergencies over a career")
		caller.flags.assoc_answered = true
		local merit0 = A.state(caller).merit
		A.year(sim, caller, sim.newReport(), Assets.fx(caller))
		check(A.state(caller).merit == merit0 + 20 and A.state(caller).calls == 1, "answering one is remembered (merit)")
		-- a whole year through the engine
		local whole = hunter(100, 30)
		A.earn(whole, 500)
		whole.pending = nil
		sim:ageUp(whole)
		check(A.state(whole).lastLevy and A.state(whole).lastLevy.age == whole.age and A.state(whole).lastLevy.levy > 0, "AGE UP runs it (Sim:ageUp -> pack.estate.year)")
	end

	print("10. cards, and saving")
	do
		local need = { "as_chair_letter", "as_inspection", "as_wreck", "as_mediation", "as_fined", "as_suspended", "as_call_flood", "as_call_blackout", "as_call_storm", "as_medal_gold" }
		local missing = {}
		for _, id in need do
			if not sim.eventsById[id] then
				table.insert(missing, id)
			end
		end
		check(#missing == 0, "the Association's story cards are in the game", table.concat(missing, ", "))
		local ok, text = pcall(serde.encode, "json", { assoc = hana.life.assoc, mats = hana.life.mats, jun = jun.life.assoc })
		local back = ok and serde.decode("json", text)
		check(ok and back and back.assoc.merit == a.merit and back.assoc.permit.rank == 4 and back.jun.suspendedTo == jun.life.assoc.suspendedTo, "the standing, permits, strikes and crystals save and load as plain data", text)
	end
	finished = true
end)
-- (a check that stopped half way must not read as a pass)
if not finished then
	print("association_check: DID NOT FINISH")
	require("@lune/process").exit(1)
end
