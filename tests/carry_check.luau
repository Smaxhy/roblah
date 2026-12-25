--[[
	WHAT YOU CARRY IN (Games/BitLeveling/Carry.luau, pack.carry).
		lune run tests/carry_check
	1. THE WORDS: every line is short, says whose, and says what it does
	2. HOW YOU LIVED DECIDES IT: a home that's looked after, one you walked out on, a promise kept
	   and a promise broken bring different things and different numbers; a life left alone loses nothing
	3. NO TWO ALIKE: Gate after Gate brings another thing, and a line isn't said twice in a year
	4. AND BACK: three close ones, one card at home, and each answer is what you carry from then on
	5. IN A REAL GATE: the line is said to that Hunter, and near the end it gets them up, once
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
	local D, sim, HW = S.HunterLive.dungeons, S.sim, S.Engine.HunterWorld
	local pack = sim.pack
	local carry, loops = pack.carry, pack.lifeLoops
	local function grown(seed: number, bars: any?): any
		local life = sim:newLife({ seed = seed, birthEra = "under" })
		life.first, life.age, life.year, life.form = "Hana", 30, 20, "hunter_c"
		life.flags.awakened, life.flags.licensed, life.flags.class_fighter = true, true, true
		life.pending, life.queue, life.scheduled = nil, {}, {}
		HW.state(life).mode = "normal"
		loops.join(sim, life)
		for k, v in bars or {} do
			life.loops.bar[k] = v
		end
		return life
	end
	local function number(e: any, k: string): number
		return e and tonumber(e[k]) or 0
	end

	print("1. the words")
	do
		local bad = {}
		for _, r in carry.LIST do
			if #r.door + #r.gives > 125 or (r.turn and #r.turn > 60) or not r.edge or (r.tone == "danger" and r.turn) then
				table.insert(bad, r.k .. " " .. (#r.door + #r.gives))
			end
		end
		check(#bad == 0, #carry.LIST .. " things to carry, each said in one line", table.concat(bad, ", "))
	end

	print("2. how you lived decides it")
	do
		local kept, left, alone = grown(1, { home = 80, body = 50, name = 0, trouble = 0 }), grown(1, { home = 20, body = 50, name = 0, trouble = 0 }), grown(1, { home = 38, body = 38, name = 0, trouble = 0 })
		for _, l in { kept, left, alone } do
			for _, r in l.relations do
				r.bond = 55
			end
		end
		local before = number(loops.edge(kept), "guardPts")
		local a, b, c = carry.enter(kept, 2, 3), carry.enter(left, 2, 3), carry.enter(alone, 2, 3)
		check(a and string.find(a.line, "keeping you a plate", 1, true) and number(loops.edge(kept), "guardPts") > before, "a home looked after: a plate kept warm, and blows hurt less", a and a.line)
		check(b and string.find(b.line, "in the middle of a row", 1, true) and number(loops.edge(left), "mana") < 0, "one you walked out on: a row on your mind, and slower Mana", b and b.line)
		check(c == nil and number(loops.edge(alone), "mana") >= 0 and number(loops.edge(alone), "guardPts") >= 0, "a life only left alone brings nothing, and loses nothing", c and c.line)
		carry.leave(kept)
		check(number(loops.edge(kept), "guardPts") == before, "out of the Gate, it's put down again")
	end

	print("3. no two alike")
	do
		local life = grown(2, { home = 80, body = 80, name = 60, trouble = 0 })
		local seen, n, lines = {}, 0, 0
		for _ = 1, 8 do
			lines += if carry.enter(life, 3, 3) then 1 else 0
			if not seen[life.carry.now] then
				seen[life.carry.now] = true
				n += 1
			end
			carry.leave(life)
		end
		check(n >= 3 and lines == n, string.format("eight Gates in a year brought %d things, said once each", n), lines)
	end

	print("4. and back")
	do
		local vows = {}
		for i = 1, 3 do
			local life = grown(3, { home = 50, body = 50, name = 0, trouble = 0 })
			for _ = 1, 3 do
				for _ = 1, 2 do -- (two in one year are one)
					carry.enter(life, 3, 3)
					carry.turn(life)
					carry.leave(life)
				end
				life.age += 1
			end
			check(life.carry.close == 3, "three years with a close one", life.carry.close)
			pack.lifeStory.year(sim, life, sim.newReport())
			local came = false
			for _ = 1, 6 do
				for _, x in life.scheduled do
					came = came or x.event == "rt_close"
				end
				for _, x in life.queue do
					came = came or x == "rt_close"
				end
				if came then
					break
				end
				life.age += 1
				pack.lifeStory.year(sim, life, sim.newReport())
			end
			life.queue, life.scheduled, life.pending = { "rt_close" }, {}, nil
			sim:advance(life, sim.newReport())
			local v = sim:view(life).pending
			if i == 1 then
				check(came and v and v.id == "rt_close" and not string.find(v.text, "{", 1, true), "the third time, somebody at home says so", v and v.text)
				print("        " .. tostring(v and v.text))
			end
			sim:choose(life, i)
			local under = carry.enter(life, 3, 3)
			local mild = loops.edge(life)
			carry.leave(life)
			life.carry.n = 0 -- (its turn again)
			local over = carry.enter(life, 5, 3)
			local hard = loops.edge(life)
			table.insert(vows, { vow = life.carry.vow, under = under, over = over, now = life.carry.now, mild = mild, hard = hard })
			check(pcall(serde.encode, "json", life.carry), "and it saves")
		end
		check(vows[1].vow == "promise" and vows[2].vow == "coat" and vows[3].vow == "must", "three answers, three things to carry", vows[1].vow)
		check(vows[1].now == "broke" and number(vows[1].hard, "mana") < 0 and number(vows[1].mild, "guardPts") > number(vows[2].mild, "guardPts"), "a promise helps in a Gate of your rank, and weighs in one over it", vows[1].now)
		check(vows[2].now == "coat" and vows[3].now == "must", "the coat and the word are the same in any Gate", tostring(vows[2].now) .. " " .. tostring(vows[3].now))
	end

	print("5. in a real Gate")
	do
		D.SOLO_PARTNER = false
		local call, p = h.addPlayer("Hana", 501)
		wait(0.2)
		call("hello", { openingFinished = true })
		local session = S.sessions[p]
		local life = grown(4, { home = 85, body = 50, name = 0, trouble = 0 })
		for _, r in life.relations do
			r.bond = 60
		end
		life.stats.vitality = sim:maxHealthOf(life)
		life.age = 30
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
		check(life.carry and life.carry.now ~= nil, "something of your life came in with you", life.carry and life.carry.now)
		local ch = p.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		hum.Health = hum.MaxHealth * 0.5
		D.took(p, 10)
		local still = hum.Health
		hum.Health = hum.MaxHealth * 0.2
		D.took(p, 10)
		local up = hum.Health
		hum.Health = hum.MaxHealth * 0.2
		D.took(p, 10)
		check(math.abs(still - hum.MaxHealth * 0.5) < 1 and up > hum.MaxHealth * 0.3 and hum.Health < hum.MaxHealth * 0.21, "near the end it gets you up, once a Gate", string.format("%d %d %d of %d", still, up, hum.Health, hum.MaxHealth))
		check(life.carry.close == 1, "and that was a close one")
		D.abandon(inst)
		wait(1)
		check(life.carry.now == nil, "out again, it's put down")
	end
end

Harness.run(driver, h, nil, 20000)
for _, e in h.errors do
	-- (no EditableMesh offline: the kit says so once)
	if not string.find(tostring(e), "EditableMesh", 1, true) then
		check(false, "(harness) " .. tostring(e))
	end
end
if fails > 0 then
	print(string.format("\ncarry_check: %d FAILED", fails))
	process.exit(1)
end
print("\ncarry_check: all ok")
