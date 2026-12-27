--[[
	BONDS THAT DO SOMETHING (Games/BitLeveling/Bonds.luau, pack.bonds), on the real server.
		lune run tests/bonds_check
	1. THE WORDS: five steps, each says what it gives, short; everybody in a life gives something, and
	   not all the same thing
	2. EACH STEP GIVES WHAT IT SAYS: prices, pay and training in the life; blows, Health, Mana, blows
	   taken and moves in a Gate (server/HunterLive/Power), at every step; two alike don't add up
	3. NEWS ONLY AT A STEP: one line, once; and a bond left alone falls slowly, and stops
	4. TRUSTED: a move of theirs on your bar, a job, a shop, money when there's none, once each
	5. A BOUND PERSON DIES: a card, three ways; and one thing goes to the next life
	6. IN A REAL GATE: nobody comes unasked; who you can ask; somebody close is stronger beside you,
	   does one move with you, once; a Bound one steps in, once; and can be hurt, or lost, for real
	7. THE WHOLE WAY: the Gate's card in the city lists a Close Hunter under BRING; nobody picked, nobody
	   comes; picked, they stand beside you; and the first time, one line says how
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local serde = require("@lune/serde")
local Harness = require("./harness")

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		fails += 1
		if detail ~= nil then
			print("        " .. tostring(detail))
		end
	end
end
local h = Harness.boot({ name = "pc", width = 1280, height = 720, inset = 36, touch = false, keyboard = true, mouse = true, gamepad = false }, { seed = 31, live = true })
local hl = h.Config.hunterLive
hl.civilians, hl.traffic, hl.cityLife, hl.opening, hl.firstDelay, hl.events = 0, false, false, false, 1e9, { enabled = false }
local Live = h.require(h.serverRoot.HunterLive)
local S: any = nil
do
	local install = Live.install
	Live.install = function(s, ...)
		S = s
		return install(s, ...)
	end
end
local Dungeon = h.require(h.serverRoot.HunterLive.Dungeon)
Dungeon.TUNING.ENTRY_WAIT, Dungeon.TUNING.APPROACH_WAIT = 0, 0
local wait = Harness.task.wait


local function driver()
	h.require(h.serverRoot).start()
	local sim, HW, PW = S.sim, S.Engine.HunterWorld, S.HunterLive.power
	local pack = sim.pack
	local bonds = pack.bonds
	local function grown(seed: number, age: number?): any
		local life = sim:newLife({ seed = seed, birthEra = "under" })
		life.first, life.age, life.year, life.form = "Hana", age or 30, 20, "hunter_b"
		life.flags.awakened, life.flags.licensed, life.flags.class_fighter = true, true, true
		life.pending, life.queue, life.scheduled, life.relations = nil, {}, {}, {}
		HW.state(life).mode = "normal"
		if pack.lifeLoops then
			pack.lifeLoops.join(sim, life)
		end
		return life
	end
	local function person(life: any, o: any): any
		local rel = sim:addRelation(life, { kind = o.kind or "friend", bond = o.bond or 50, age = 30 })
		for k, v in o do
			rel[k] = v
		end
		rel.age, rel.rank, rel.prof = o.age or 30, o.rank or 0, 1
		return rel
	end
	local function lines(report: any): { string }
		local out = {}
		for _, e in report.entries do
			table.insert(out, tostring(e.text or e.title))
		end
		return out
	end

	print("1. the words")
	do
		local bad, kinds = {}, {}
		local life = grown(4)
		local all = {}
		for class in bonds.JOINT do
			table.insert(all, person(life, { rank = 3, class = class }))
		end
		for _, t in bonds.TRADES do
			table.insert(all, person(life, { bnG = t.id }))
		end
		for _, k in { "mother", "rival", "mentor", "grandparent", "child" } do
			table.insert(all, person(life, { kind = k, age = if k == "child" then 8 else 50 }))
		end
		for _, rel in all do
			local page = bonds.page(sim, life, rel)
			kinds[bonds.giftOf(life, rel)] = true
			if #page.rows ~= 5 then
				table.insert(bad, rel.kind .. ": " .. #page.rows .. " steps")
			end
			for i, row in page.rows do
				if #row.gives == 0 or #row.gives > 3 then
					table.insert(bad, rel.kind .. " " .. row.word .. ": " .. #row.gives .. " lines")
				end
				for _, t in row.gives do
					if #t > 68 or string.find(t, "[%.{}]$") or string.find(t, "nil", 1, true) then
						table.insert(bad, row.word .. ": " .. t)
					end
				end
				local _ = i
			end
		end
		local n = 0
		for _ in kinds do
			n += 1
		end
		check(#bad == 0, string.format("%d kinds of people, five steps each, and every step says what it gives", #all), table.concat(bad, "; "))
		check(n >= 11, n .. " different things people give")
		-- (a life as it comes: the people round you don't all do the same)
		local least = 9
		for seed = 1, 6 do
			local l = sim:newLife({ seed = 100 + seed, birthEra = "under" })
			for _ = 1, 6 do
				sim:addRelation(l, { kind = "friend", bond = 60, age = 30 })
			end
			local seen, count = {}, 0
			for _, rel in l.relations do
				rel.age = 30
				local g = bonds.giftOf(l, rel)
				if not seen[g] then
					seen[g] = true
					count += 1
				end
			end
			least = math.min(least, count)
		end
		check(least >= 5, "six friends and a family: at least " .. least .. " different things between them")
	end

	print("2. each step gives what it says")
	do
		local at = { 40, 60, 80, 95 }
		local wrong = {}
		-- in the life
		for i, b in at do
			for _, t in { "shop", "clerk", "teacher" } do
				local life = grown(7)
				life.stats.charisma = 0
				local p0, w0 = sim:priceFor(life, 10000), sim:salaryFor(life, "office", 1)
				local t0 = sim:workCtx(life).training or 0
				local rel = person(life, { bnG = t, bond = b })
				local want = bonds.size(bonds.giftOf(life, rel), i + 1)
				local got = if t == "shop" then 1 - sim:priceFor(life, 10000) / p0 elseif t == "clerk" then sim:salaryFor(life, "office", 1) / w0 - 1 else (sim:workCtx(life).training or 0) - t0
				-- (pay is in whole millions)
				if math.abs(got - want) > (if t == "clerk" then 1.01 / w0 else 0.005) then
					table.insert(wrong, string.format("%s at %d: %.3f, not %.3f", t, b, got, want))
				end
			end
		end
		check(#wrong == 0, "in the life: a price, your pay, what training gives, at four steps", table.concat(wrong, "; "))
		-- in a Gate: this life's own numbers, with and without them
		local function sheet(rel: any?): any
			local life = grown(9)
			life.stats.strength, life.stats.vitality = 60, 40
			if rel then
				person(life, rel)
			end
			local out: any = { live = PW.sheet(life).live }
			out.through = PW.taken(life, {})
			return out
		end
		local none = sheet(nil)
		local bad = {}
		local KEY = { fighter = "dmg", mage = "mana", healer = "heal", assassin = "crit", ranger = "haste" }
		for i, b in at do
			for class, key in KEY do
				local got = (sheet({ rank = 3, class = class, bond = b }).live[key] or 0) - (none.live[key] or 0)
				local want = bonds.size(bonds.CLASS[class], i + 1)
				if math.abs(got - want) > 0.001 then
					table.insert(bad, string.format("%s %s at %d: %.3f, not %.3f", class, key, b, got, want))
				end
			end
			local less = 1 - sheet({ rank = 3, class = "tanker", bond = b }).through / none.through
			if math.abs(less - bonds.size("guard", i + 1)) > 0.012 then
				table.insert(bad, string.format("tanker at %d: %.3f", b, less))
			end
			for _, r in { { "cook", "hp" }, { "reporter", "fortune" } } do
				local got = (sheet({ bnG = r[1], bond = b }).live[r[2]] or 0) - (none.live[r[2]] or 0)
				if math.abs(got - bonds.size(r[2], i + 1)) > 0.001 then
					table.insert(bad, string.format("%s at %d: %.3f", r[1], b, got))
				end
			end
		end
		check(#bad == 0, "in a Gate: blows, Health, Mana, what's found, what gets through, at four steps", table.concat(bad, "; "))
		local life = grown(9)
		person(life, { rank = 3, class = "fighter", bond = 95 })
		person(life, { rank = 3, class = "fighter", bond = 95 })
		check(math.abs(bonds.gate(life).dmg - 0.15) < 0.001, "two alike don't add up")
		local stranger = grown(9)
		person(stranger, { rank = 5, class = "fighter", bond = 20 })
		check(next(bonds.gate(stranger)) == nil, "a stranger gives nothing")
	end

	print("3. news only at a step")
	do
		local life = grown(11)
		local rel = person(life, { bnG = "cook", bond = 50 })
		bonds.check(sim, life, sim.newReport())
		local said = 0
		for b = 51, 100 do
			rel.bond = b
			local rep = sim.newReport()
			bonds.check(sim, life, rep)
			bonds.check(sim, life, rep)
			said += #rep.entries
		end
		check(said == 3, "from 50 to 100: three steps, three lines", said)
		-- left alone
		local l = grown(12, 25)
		local quiet = person(l, { bnG = "cook", bond = 88 })
		local kept = person(l, { bnG = "shop", bond = 60 })
		local path = {}
		for _ = 1, 30 do
			l.age += 1
			kept.bond = math.min(100, kept.bond + 1)
			l.scheduled = {}
			bonds.year(sim, l, sim.newReport())
			table.insert(path, quiet.bond)
		end
		check(path[2] == 88 and path[4] < 88 and path[8] > 60, "nothing for two years; then it goes slowly", table.concat(path, " "))
		check(path[30] == 25 and kept.bond > 85, "it stops at " .. path[30] .. ", and somebody you see doesn't fall")
	end

	print("4. what Trusted opens")
	do
		local life = grown(21)
		local mage = person(life, { rank = 4, class = "mage", bond = 80 })
		local rep = sim.newReport()
		bonds.year(sim, life, rep)
		local id = next(life.bn.moves)
		check(id ~= nil and mage.bnDoor == 30, "a Mage taught a Fighter a move", table.concat(lines(rep), " / "))
		local A = h.require(h.sharedRoot.Hunter.Abilities)
		local ab = id and A.byId[id]
		if ab then
			local has = { ["@taught_" .. id] = true }
			check(A.usable(ab, "fighter", has, 4, nil) and not A.usable(ab, "fighter", {}, 4, nil), ab.name .. ": theirs to teach, yours to use, and nobody else's")
			local bar = A.resolveBar("fighter", nil, has, 4, nil)
			local mine = A.resolveBar("fighter", { [ab.slot] = id }, has, 4, nil)
			check(bar[ab.slot] ~= id and mine[ab.slot] == id, "it goes on the bar when you put it there, never by itself")
		end
		local l = grown(22)
		person(l, { bnG = "nurse", bond = 80 })
		person(l, { bnG = "shop", bond = 78 })
		bonds.year(sim, l, sim.newReport())
		l.age += 1
		bonds.year(sim, l, sim.newReport())
		local job, shop = pack.ways.door(l, "job", { id = "paramedic" }), pack.ways.door(l, "shop")
		check(job and job.open and shop and shop.open, "a nurse gets you hired, a shopkeeper lets you pay later")
		local poor = grown(23)
		local mum = person(poor, { kind = "mother", age = 58, bond = 80 })
		poor.money = 0
		bonds.year(sim, poor, sim.newReport())
		local once = poor.money
		poor.money = 0
		poor.age += 1
		bonds.year(sim, poor, sim.newReport())
		check(once > 0 and poor.money == 0 and mum.bnPaid == 30, "your mother pays once, when there's nothing", once .. " " .. poor.money)
	end

	print("5. a Bound person dies")
	do
		local function lose(n: number): (any, any, any)
			local life = grown(31)
			local rel = person(life, { bnG = "cook", bond = 96, first = "Mina", last = "Oh", metAt = 12 })
			local other = person(life, { bnG = "shop", bond = 50, first = "Joon" })
			sim:relationDied(life, rel, {})
			local due = life.scheduled[1] and life.scheduled[1].event
			life.scheduled = {}
			life.pending = "bn_lost"
			local text = sim:render(life, sim.eventsById.bn_lost.text)
			local rep = sim:choose(life, n)
			return life, { rel = rel, other = other, due = due, text = text }, rep
		end
		local a, x = lose(1)
		check(x.due == "bn_lost" and string.find(x.text, "Mina", 1, true) and string.find(x.text, "soup pot", 1, true), "it's a card, with their name and what they left", x.text)
		check(math.abs((bonds.gate(a).hp or 0) - 0.075) < 0.001, "kept: half of what they gave stays, for good", bonds.gate(a).hp)
		local b, y = lose(2)
		check(bonds.gate(b).hp == nil and y.other.bond >= 65, "given away: somebody else grows closer", y.other.bond)
		local c, z = lose(3)
		check(bonds.gate(c).hp == nil and z.other.bond == 50, "left with them: neither, and you're at peace")
		-- a card about them that was still in line doesn't come after they've died (family's too: those
		-- deaths are Family.luau's, and Dad once sat outside the examiners' room two years after his own)
		for i, kind in { "mentor", "father" } do
			local d = grown(32 + i)
			local gone = person(d, { kind = kind, bnG = "cook", bond = 80, first = "Mina", last = "Oh", metAt = 12 })
			bonds.state(d).now = gone.id
			d.scheduled, d.queue = { { event = "bn_cover", age = d.age + 2 }, { event = "ws_isle_1", age = d.age + 1 } }, { "bn_cover" }
			sim:relationDied(d, gone, {})
			local left = {}
			for _, s in d.scheduled do
				table.insert(left, s.event)
			end
			check(#d.queue == 0 and not table.find(left, "bn_cover") and table.find(left, "ws_isle_1"), "nobody who has died comes and says it was them (" .. kind .. ")", table.concat(left, ", "))
		end
		-- and the next life
		local data = S.Profile and S.Profile.template and {} or {}
		local ok, err = pcall(function()
			pack.legacy.onLifeEnd(sim, a, data)
		end)
		check(ok and data.bondLeft and data.bondLeft.who == "Mina Oh", "one of them goes on to the next life", err or (data.bondLeft and data.bondLeft.who))
		local nxt = sim:newLife({ seed = 77, birthEra = "under" })
		local rep = sim.newReport()
		pcall(function()
			pack.legacy.onLifeStart(sim, nxt, data, rep)
		end)
		nxt.relations = {}
		local told = false
		for _, t in lines(rep) do
			told = told or string.find(t, "Mina Oh", 1, true) ~= nil
		end
		check(told and math.abs((bonds.gate(nxt).hp or 0) - 0.05) < 0.001 and data.bondLeft == nil, "a parcel in the hall, and five in the hundred", table.concat(lines(rep), " / "))
	end

	print("6. in a real Gate")
	do
		local D, Party = S.HunterLive.dungeons, h.require(h.sharedRoot.Engine.Party)
		D.SOLO_PARTNER = false
		local call, p = h.addPlayer("Hana", 501)
		wait(0.2)
		call("hello", { openingFinished = true })
		local session = S.sessions[p]
		local life = grown(4)
		life.stats.vitality = sim:maxHealthOf(life)
		local mina = person(life, { first = "Mina", last = "Oh", rank = 3, class = "assassin", bond = 95 })
		local joon = person(life, { first = "Joon", last = "Ha", rank = 3, class = "fighter", bond = 40 })
		person(life, { first = "Far", rank = 5, class = "mage", bond = 10 })
		person(life, { first = "Cook", bnG = "cook", bond = 95 })
		person(life, { first = "Kid", rank = 0, age = 9, bond = 95 })
		session.profile.Data.life = life
		local _, mode = HW.modeOf(sim, life)
		local inc = HW.spawn(life, { cfg = HW.config(S.Content), mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = 3 })
		inc.n = (HW.state(life).serial or 0) + 1
		inc.rank, inc.readRank, inc.kind, inc.dungeon = 3, 3, "gate", "crypt"
		HW.queueCard(sim, life, "hw_raid_C", inc, "raider")
		sim:advance(life, sim.newReport())
		local go = nil
		for i, c in sim.eventsById.hw_raid_C.choices do
			go = if c.go then i else go
		end
		local r = call("choose", { index = go })
		wait(0.3)
		local inst = D.of(p)
		check(inst ~= nil, "the Gate opens", r and r.error)
		if not inst then
			return
		end
		check(#(inst.allies or {}) == 0, "nobody came unasked", #(inst.allies or {}))
		local list = bonds.canBring(life, 3)
		check(#list == 2 and list[1].rel == mina.id and list[2].rel == joon.id, "you can ask the two friends who hunt, the closest first; not a stranger, a cook or a kid", #list)
		check(list[1] and list[1].joint == "Crossed Knives" and list[2].joint == nil, "Mina and you have a move together; Joon isn't close enough yet")
		-- (the Gate card's picker puts them in the raid: GuildPeople.allies; here by hand)
		local b = life.battle
		b.allies = {}
		for _, x in list do
			table.insert(b.allies, { key = x.key, rel = x.rel, name = x.name, rank = x.rank, class = x.class, power = 1, hp = 100, maxHp = 100, look = x.look })
		end
		inst.alliesIn = nil
		D.bringAllies(inst)
		local one, two = inst.allies[1], inst.allies[2]
		check(one and two and math.abs((one.blade or 1) - 1.15) < 0.001 and math.abs((two.blade or 1) - 1.05) < 0.001, "they fight better beside you, by how close you are: 15 and 5 in the hundred", one and one.blade)
		-- the move together
		local root = p.Character.HumanoidRootPart
		local foe = S.HunterLive.npcs.spawnMonster(3, (root.CFrame * h.roblox.CFrame.new(0, 0, -8)).Position, 0)
		foe.dungeon = inst.id
		foe.hum.MaxHealth, foe.hum.Health = 1e6, 1e6
		one.model:PivotTo(root.CFrame * h.roblox.CFrame.new(6, 0, 0))
		two.model:PivotTo(root.CFrame * h.roblox.CFrame.new(-6, 0, 0))
		local had = foe and foe.hum.Health or 0
		D.noteCast(p, { slot = "R" })
		wait(0.6)
		local early = inst.jointHit
		D.noteCast(p, { slot = "G" })
		wait(0.6)
		local hitN = inst.jointHit
		inst.jointHit = nil
		D.noteCast(p, { slot = "G" })
		wait(0.6)
		check(early == nil and hitN ~= nil and inst.jointHit == nil, "your ultimate, and Mina does it with you: once a Gate", tostring(hitN))
		check(foe ~= nil and hitN >= 1 and foe.hum.Health < had, "and what stands there takes it", string.format("%s hit, %s to %s", tostring(hitN), tostring(had), tostring(foe and foe.hum.Health)))
		-- the blow that would end it
		local w = S.walking and S.walking[p] or (D.walkingOf and D.walkingOf(p))
		if w then
			w.potions = 0
		end
		local hum = p.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = 5
		local saved = D.lethal(p, 9999)
		if saved and not one.knocked then
			hum.Health = 5 -- (a potion went first)
			saved = D.lethal(p, 9999)
		end
		local up = hum.Health
		check(saved and one.knocked and up >= hum.MaxHealth * 0.2 and not two.knocked, "Mina, who is Bound, takes the blow and goes down", string.format("%s %s %d", tostring(saved), tostring(one.knocked), up))
		hum.Health = 5
		check(not D.lethal(p, 9999), "once a Gate")
		hum.Health = hum.MaxHealth
		-- and it's for real
		local hurt, lost = 0, 0
		for seed = 1, 40 do
			local l = grown(200 + seed)
			local who = person(l, { first = "Mina", rank = 3, class = "assassin", bond = 95 })
			local rep = sim.newReport()
			Party.afterBattle(sim, l, { boss = b.boss, allies = { { rel = who.id, hp = 0, maxHp = 100, down = true } } }, "won", rep)
			if not who.alive then
				lost += 1
				hurt += if l.scheduled[1] and l.scheduled[1].event == "bn_lost" then 0 else 100
			elseif who.bnHurt == l.age and #bonds.canBring(l, 3) == 0 then
				hurt += 1
			end
		end
		check(lost > 0 and hurt + lost == 40, "nobody got them up: hurt, and at home for the year, or gone, and it's a card", string.format("%d hurt, %d lost", hurt, lost))
		D.abandon(inst)
		wait(1)
	end

	print("7. the whole way: the Gate's card, BRING, and beside you")
	do
		local D, Map = S.HunterLive.dungeons, h.require(h.serverRoot.HunterLive.Map)
		local V3, CF = h.roblox.Vector3, h.roblox.CFrame
		local call, p = h.addPlayer("Sora", 502)
		wait(0.2)
		call("hello", { openingFinished = true })
		wait(0.5)
		local session = S.sessions[p]
		local function toGate(bring: any): (any, any)
			local life = grown(61)
			life.first, life.money = "Sora", 5000
			life.stats.vitality = sim:maxHealthOf(life)
			local mina = person(life, { first = "Mina", last = "Oh", rank = 3, class = "assassin", bond = 54 })
			-- (a year with nobody told anything; then one meal closer)
			bonds.check(sim, life, sim.newReport())
			mina.bond = 58
			local rep = sim.newReport()
			bonds.check(sim, life, rep)
			bonds.check(sim, life, rep)
			local told, news = 0, lines(rep)
			for _, t in news do
				told += if string.find(t, "BRING", 1, true) then 1 else 0
			end
			session.profile.Data.life, session.openingFinished = life, true
			call("hwWalk", { on = true })
			wait(0.5)
			S.HunterLive.homes.leave(p)
			wait(0.3)
			local inc = S.HunterLive.spawn({ kind = "gate", rank = 3 })
			wait(1.5)
			p.Character:PivotTo(CF.new(inc.pos + V3.new(6, 3, 6)))
			local since = #h.pushes
			call("hwRespond", { id = inc.id })
			wait(0.6)
			local card = nil
			for i = since + 1, #h.pushes do
				local e = h.pushes[i]
				if e.player == p and type(e.payload) == "table" and e.payload.raidChoice then
					card = e.payload
				end
			end
			local list = card and card.bring and card.bring.list or {}
			local r = call("raidChoice", { mode = "solo", bring = if bring then { list[1] and list[1].key } else {} })
			wait(1.5)
			local inst = D.of(p)
			local out = { told = told, news = news, list = list, now = card and card.bring and card.bring.now, inst = inst, r = r, mina = mina, allies = inst and inst.allies or {} }
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local a = out.allies[1]
			out.near = if a and a.model.PrimaryPart and root then (a.model.PrimaryPart.Position - root.Position).Magnitude else nil
			if inst then
				D.abandon(inst)
				wait(1)
			end
			call("hwWalk", { on = false })
			wait(0.5)
			return out
		end
		local _ = Map
		local no = toGate(false)
		check(no.told == 1 and #no.news == 1, "the first time a Hunter is Close, one line says how to bring them, once", no.told)
		print("        " .. tostring(no.news[1]))
		check(no.list[1] and no.list[1].name == "Mina Oh" and string.find(no.list[1].role, "Crossed Knives", 1, true) and #(no.now or {}) == 0, "the Gate's card has her under BRING, with your move, and nobody ticked", no.list[1] and no.list[1].role)
		check(no.inst ~= nil and #no.allies == 0, "nobody picked: you go in alone", string.format("%s, %d came", tostring(no.r and no.r.error), #no.allies))
		local yes = toGate(true)
		check(yes.inst ~= nil and #yes.allies == 1 and yes.allies[1].ally.rel == yes.mina.id, "picked: she comes in, and only she", string.format("%s, %d came", tostring(yes.r and yes.r.error), #yes.allies))
		check(yes.near ~= nil and yes.near < 30 and math.abs((yes.allies[1].blade or 1) - 1.08) < 0.001, "and stands beside you, as good as Close makes her", tostring(yes.near))
	end
end

Harness.run(driver, h, nil, 20000)
for _, e in h.errors do
	if not string.find(tostring(e), "EditableMesh", 1, true) then
		check(false, "(harness) " .. tostring(e))
	end
end
if fails > 0 then
	print(string.format("\nbonds_check: %d FAILED", fails))
	process.exit(1)
end
print("\nbonds_check: all ok")
