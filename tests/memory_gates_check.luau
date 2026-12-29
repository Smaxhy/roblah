--[[
	WHO REMEMBERS YOU, IN THE GATE (Games/BitLeveling/MemoryGates, server/HunterLive/MemoryGates).
		lune run tests/memory_gates_check
	1. THE WORDS: short, whole, and every line says why
	2. HOW OFTEN: one Gate in six or so, never two at once, nobody for a life that did nothing
	3. HOME AND TRADE both count
	4. IN A REAL GATE: they stand inside the way in and say why; nobody comes along unasked; asked,
	   they fight beside you, or say what they've seen, or find a potion; a paramedic gets up once
	5. AT THE EXIT, both ways: pay, fight and win, fight and lose (alive), walk out; and the truth
	   told once before opens a third way
	6. AND BACK: what came of it is a card at home, and an answer there is somebody at the exit later
	7. THE STREET: with a police officer there, nobody stands and films it
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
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
local h = Harness.boot({ name = "pc", width = 1280, height = 720, inset = 36, touch = false, keyboard = true, mouse = true, gamepad = false }, { seed = 32, live = true })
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
local MG = h.require(h.serverRoot.HunterLive.MemoryGates)
local Npcs = h.require(h.serverRoot.HunterLive.Npcs)
local NpcHunters = h.require(h.serverRoot.HunterLive.NpcHunters)
MG.HUSH = 0
local wait = Harness.task.wait

local function driver()
	h.require(h.serverRoot).start()
	local D, sim, HW = S.HunterLive.dungeons, S.sim, S.Engine.HunterWorld
	local pack = sim.pack
	local G = pack.memoryGates
	print("1. the words")
	do
		local bad = {}
		local function word(id: string, text: string?, most: number)
			if type(text) ~= "string" or #text > most or string.find(text, "nil", 1, true) then
				table.insert(bad, id .. ": " .. tostring(text))
			end
		end
		for what, s in G.SAYS do
			word(what, s[1], 70)
		end
		for id, t in G.TRADES do
			word(id, t.does, 85)
			word(id, t.say, 100)
			if not (pack.careers[id] and string.find(pack.careers[id].desc, t.does, 1, true)) then
				table.insert(bad, id .. " isn't told where jobs are")
			end
		end
		for id, def in pack.careers do
			if def.ranks and not G.TRADES[id] and not def.hunter then
				table.insert(bad, id .. " does nothing in a Gate")
			end
		end
		local n = 0
		for _, e in pack.events do
			if string.sub(e.id, 1, 5) == "rt_g_" then
				n += 1
				word(e.id, e.text, 340)
				if #e.choices ~= 3 then
					table.insert(bad, e.id)
				end
				for _, c in e.choices do
					word(e.id, c.label, 40)
					word(e.id, c.result.log, 230)
				end
			end
		end
		check(#bad == 0 and n == 8, n .. " cards and every line short, and every trade with one thing you can see", bad[1])
	end
	local function grown(seed: number): any
		local life = sim:newLife({ seed = seed, birthEra = "under" })
		life.first, life.age, life.year, life.form = "Hana", 30, 20, "hunter_c"
		life.flags.awakened, life.flags.licensed, life.flags.class_fighter = true, true, true
		life.pending, life.queue, life.scheduled = nil, {}, {}
		HW.state(life).mode = "normal"
		pack.lifeLoops.join(sim, life)
		life.mem = nil
		pack.memory.state(life)
		life.money = 100
		return life
	end
	local function person(life: any, k: string, more: any): any
		local spec = { k = k, where = "the river market" }
		for a, b in more do
			spec[a] = b
		end
		local x = pack.memory.add(sim, life, spec)
		x.age = life.age - (more.ago or 10)
		return x
	end

	print("2. how often")
	do
		local none = grown(1)
		local any = false
		for _ = 1, 40 do
			any = any or G.draw(none, 3, 3) ~= nil
		end
		check(not any, "a life nobody remembers meets nobody")
		local life = grown(2)
		local allies, grudges, close, last = 0, 0, 99, -99
		for i = 1, 240 do
			if i % 6 == 0 then
				life.age += 1 -- (six Gates a year)
			end
			if i % 40 == 1 then
				life.mem.list = {}
				person(life, "saved", { what = "a nurse on her day off" })
				person(life, "saved", { what = "a kid with one shoe", kid = true })
				person(life, "debt", { what = "who carried you out" })
				person(life, "left", { what = "a brother" })
			end
			local d = G.draw(life, 3, 3)
			if d then
				close, last = math.min(close, i - last), i
				allies += if d.kind == "ally" then 1 else 0
				grudges += if d.kind == "grudge" then 1 else 0
			end
		end
		local n = 240 / (allies + grudges)
		check(n >= 5 and n <= 7.5 and close >= 4 and allies > 8 and grudges > 8, string.format("one Gate in %.1f: %d came in, %d waited outside, never closer than %d Gates", n, allies, grudges, close))
		local kid = grown(3)
		person(kid, "saved", { what = "a kid with one shoe", kid = true, ago = 5 })
		kid.mg = { n = 0, gap = 1, told = {}, once = {} }
		local soon = G.draw(kid, 3, 3)
		kid.age += 5
		kid.mg.gap = 1
		local later = G.draw(kid, 3, 3)
		check(soon == nil and later and later.kind == "ally", "a child you got out is grown before they come")
		if later then
			print("        " .. later.who .. ": " .. later.line .. " / Because: " .. later.because)
		end
		local told = grown(4)
		local x = person(told, "saved", { what = "a baker with flour on both hands" })
		told.mem.tape = { n = x.n, age = told.age }
		told.mg = { n = 0, gap = 9, told = {}, once = {} }
		check(G.draw(told, 3, 3) ~= nil, "and when the Gate's card said they're at the tape, they're there")
		local full = G.atDoor(told, x.n, 0)
		check(#full.choices == 2 and full.choices[1].id == "look" and #G.atDoor(told, x.n, 1).choices == 3, "no room in the party, and nobody is squeezed in: they can still say what they've seen")
	end

	print("3. home and trade")
	do
		local life = grown(5)
		life.career = { id = "police", rank = 1 }
		life.loops.bar.home, life.loops.bar.work = 90, 60
		local e, says = pack.lifeLoops.edgeOf(life)
		life.loops.bar.home = 20
		local less = pack.lifeLoops.edgeOf(life)
		check(e and less and e.guardPts > less.guardPts and string.find(says, "home", 1, true) and string.find(says, "trade", 1, true), "both count, and both are said", says)
	end

	-- a real Gate
	local call, p = h.addPlayer("Hana", 501)
	wait(0.2)
	call("hello", { openingFinished = true })
	local session = S.sessions[p]
	local function gate(life: any): any
		session.profile.Data.life = life
		life.stats.vitality = sim:maxHealthOf(life)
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
		if not inst then
			check(false, "the Gate opens", r and r.error)
		end
		return inst
	end
	local function sure(life: any, kind: string)
		life.mg = { n = 0, gap = 1, told = {}, once = {}, last = if kind == "ally" then "grudge" else "ally" }
	end

	D.SOLO_PARTNER = false
	print("4. in a real Gate")
	do
		local life = grown(6)
		person(life, "saved", { what = "a nurse on her day off", ago = 8 })
		sure(life, "ally")
		life.career = { id = "paramedic", rank = 2 }
		local inst = gate(life)
		if not inst then
			return
		end
		local W = inst.memDoor
		check(W and #(inst.allies or {}) == 0 and W.r.model.Parent and W.r.model.PrimaryPart.Anchored and inst.memDraw.kind == "ally", "the nurse stands inside, and nobody comes along unasked", inst.allies and #inst.allies)
		if not W then
			return
		end
		print("        " .. inst.memDraw.who .. ": '" .. inst.memDraw.line .. "' Because: " .. inst.memDraw.because)
		local far = (W.r.model.PrimaryPart.Position - inst.layout.entry.Position).Magnitude
		check(far < 14 and W.prompt.Parent == W.r.model.PrimaryPart, "close enough to see, and to talk to", far)
		W.talk(p)
		local r = call("lifeTalk", { key = W.key, n = 1 })
		local a = inst.allies and inst.allies[1]
		check(r and r.ok and r.text and a and #inst.allies == 1 and a.ally.mem and a.ally.class == "healer" and not a.model.PrimaryPart.Anchored and a.hum.Health > 0, "asked, they come along", serde.encode("json", r or {}))
		print("        " .. tostring(r and r.text))
		check(call("lifeTalk", { key = W.key, n = 2 }).ok == false and inst.newsEvery == nil, "one thing, and not three")
		p.Character:PivotTo(inst.layout.entry * CFrame.new(0, 0, -26))
		D.stepAllies(inst)
		check(a.follow ~= nil and a.fighter, "and they walk where you walk")
		-- (down once: straight back up. The second time is the second time)
		D.onDown(p)
		local up = inst.players[p]
		D.onDown(p)
		check(up == "in" and life.alive and inst.memUp and inst.players[p] ~= "in", "a paramedic gets up once a Gate, and only once", tostring(up) .. " " .. tostring(inst.players[p]))
		inst.players[p] = "in"
		a.ally.down = true
		D.finish(inst, "won")
		wait(0.3)
		local th = life.back and life.back.list[#life.back.list]
		check(th and th.k == "hurt" and th.who == inst.memDraw.who, "they went down in there, and you'll hear about it at home", serde.encode("json", life.back or {}))
		D.leave(p)
		wait(0.5)
		-- (and back: the ward, the grapes, and years on somebody at the exit)
		life.queue, life.pending, life.scheduled = {}, nil, {}
		life.age += 1
		pack.lifeStory.year(sim, life, sim.newReport())
		local came = false
		for _, s in life.scheduled do
			came = came or s.event == "rt_g_hurt"
		end
		life.queue, life.scheduled = { "rt_g_hurt" }, {}
		sim:advance(life, sim.newReport())
		local v = sim:view(life).pending
		check(came and v and v.id == "rt_g_hurt" and string.find(v.text, th.who, 1, true) and not string.find(v.text, "{", 1, true), "next year there's a card from the ward, by name", v and v.text)
		print("        " .. tostring(v and v.text))
		sim:choose(life, 3)
		life.age += 3
		sure(life, "grudge")
		local d = G.draw(life, 3, 3)
		local w = d and d.kind == "grudge" and G.atExit(life, d.n, 3)
		check(w and string.find(w.text, "grapes", 1, true), "you sent grapes: years later they're waiting at an exit", w and w.text)
		print("        " .. tostring(w and w.text))
	end
	for i, want in { "look", "bag", "none" } do
		local life = grown(60 + i)
		person(life, "saved", { what = "a busker who saved the guitar first", ago = 8 })
		sure(life, "ally")
		local inst = gate(life)
		local W = inst and inst.memDoor
		if not W then
			check(false, "somebody is standing inside")
			return
		end
		local had = S.HunterLive.walking and S.HunterLive.walking[p] and S.HunterLive.walking[p].potions or p.Character:GetAttribute("Potions")
		if want ~= "none" then
			call("lifeTalk", { key = W.key, n = i + 1 })
		end
		local ok = if want == "look" then inst.newsEvery == MG.STUDY elseif want == "bag" then p.Character:GetAttribute("Potions") == had + 1 else true
		D.finish(inst, "won")
		wait(0.3)
		local th = life.back and life.back.list[#life.back.list]
		check(ok and #(inst.allies or {}) == 0 and (th == nil or th.k ~= "hurt" and th.k ~= "tea"), ({ look = "or they say what they've seen: the weak point shows sooner", bag = "or it's a potion", none = "or you walk past, and that's all right" })[want], tostring(ok))
		D.leave(p)
		wait(0.5)
		check(not W.r.model.Parent, "and they're gone when the Gate is")
	end

	print("5. at the exit")
	local function exit(seed: number, more: any?): (any, any, any)
		local life = grown(seed)
		local x = person(life, "left", { what = "a brother", ago = 4 })
		for k, v in more or {} do
			x[k] = v
		end
		sure(life, "grudge")
		life.career = { id = "assoc_staff", rank = 1 }
		local inst = gate(life)
		if not inst then
			return life, nil, x
		end
		D.finish(inst, "won")
		wait(0.2)
		return life, inst, x
	end
	local function party(inst: any): any
		return D.memory.live[inst]
	end
	do
		local life, inst, x = exit(7)
		local P = inst and party(inst)
		check(P and #P.stand == 3, "three people are standing at the light", P and #P.stand)
		if not P then
			return
		end
		-- (walking off: they speak first; the second time they let you go)
		local ch = p.Character
		ch:PivotTo(CFrame.new(P.at[1] + Vector3.new(0, 0, 60)))
		D.stepLights(inst)
		ch:PivotTo(CFrame.new(inst.lights[1].at + Vector3.new(0, 3, 0)))
		for _ = 1, 20 do
			D.stepLights(inst)
			wait(0.1)
		end
		local stopped = D.of(p) == inst and P.asked and not P.over
		local before = life.money
		local r = call("lifeTalk", { key = P.key, n = 1 })
		check(stopped and r and r.ok and r.text and life.money == before - G.PRICE[3] and x.settled, "leaving, they speak first; you pay, and it's settled", serde.encode("json", r or {}))
		print("        " .. tostring(r and r.text))
		D.leave(p)
		wait(1)
		check(D.of(p) == nil and D.memory.live[inst] == nil and life.back.list[#life.back.list].k == "bench", "and out you go; there'll be a bench")
	end
	do
		local life, inst, x = exit(8)
		local P = party(inst)
		D.leave(p)
		local before = life.money
		call("lifeTalk", { key = P.key, n = 2 })
		wait(0.3)
		check(#P.foes == 2 and P.state == "fight" and #P.stand == 1, "or you fight: two hired Hunters", #P.foes)
		-- (it's a real fight: your blade lands on them, and theirs on you)
		do
			local m, ch = P.foes[1], p.Character
			local hum = ch:FindFirstChildOfClass("Humanoid")
			local full, mine = m.hum.Health, hum.Health
			local low = mine
			wait(9) -- (past the grace of having just walked in)
			for _ = 1, 24 do
				local mp = m.model.PrimaryPart.Position
				ch:PivotTo(CFrame.lookAt(mp + Vector3.new(0, 0, 4), mp))
				h.sharedRoot.Remotes.HunterLive.OnServerEvent:Fire(p, "attack", { aim = { 0, 0, -1 } })
				wait(0.3)
				low = math.min(low, hum.Health)
				hum.Health = hum.MaxHealth
			end
			check(m.hum.Health < full and low < hum.MaxHealth * 0.999, "a real fight: your blade lands on them, and theirs on you", string.format("%d of %d; %d of %d", m.hum.Health, full, low, hum.MaxHealth))
		end
		for _, m in P.foes do
			m.hum.Health = 0
		end
		wait(1)
		check(x.settled and life.money == before and life.back.list[#life.back.list].k == "film", "and win: you keep it all, and somebody filmed it")
		D.leave(p)
		wait(3)
		check(#NpcHunters.all == 0, "nobody is left standing about", #NpcHunters.all)
	end
	do
		local life, inst, x = exit(9)
		local P = party(inst)
		D.leave(p)
		local before = life.money
		call("lifeTalk", { key = P.key, n = 2 })
		wait(0.3)
		local hum = p.Character:FindFirstChildOfClass("Humanoid")
		local saved = P.foes[1].onLethal(P.foes[1], p, hum)
		check(saved and life.alive and hum.Health == 1 and life.money == before - G.PRICE[3] and x.settled, "or lose: they take their price, and you walk home", life.money)
		D.leave(p)
		wait(1)
	end
	do
		local life, inst, x = exit(10, { told = true })
		local P = party(inst)
		D.leave(p)
		local n = #P.choices
		D.leave(p)
		check(D.of(p) == inst, "(one press, twice, isn't walking past)")
		wait(1.2)
		D.leave(p)
		wait(1)
		check(n == 3 and D.of(p) == nil and x.ducked == 1 and not x.settled and life.money >= 100, "or walk past them: nothing is taken, and they'll be back", n)
		sure(life, "grudge")
		local v = G.atExit(life, x.n, 3)
		check(string.find(v.text, "walked right past", 1, true) ~= nil and v.choices[3].id == "words", "they remember that too; and the truth told once is a third way", v.text)
		local text = G.settle(sim, life, x.n, "words", v.price, sim.newReport())
		check(x.k == "kind" and text ~= nil, "said again, it's over, for nothing")
		print("        " .. tostring(text))
	end

	print("6. saved, and it saves")
	do
		local life = grown(11)
		G.freed(sim, life, "Taeo", "mage", "the salt mine")
		life.age += 1
		pack.lifeStory.year(sim, life, sim.newReport())
		life.queue, life.scheduled, life.pending = { "rt_g_letter" }, {}, nil
		sim:advance(life, sim.newReport())
		local v = sim:view(life).pending
		check(v and string.find(v.text, "Taeo", 1, true) and string.find(v.text, "salt mine", 1, true), "whoever you let out of a cage writes", v and v.text)
		sim:choose(life, 2)
		local mine = false
		for _, row in pack.carry.all(life) do
			mine = mine or (row.k == "letter" and row.who == "Taeo")
		end
		check(mine and pcall(serde.encode, "json", { life.mg, life.back, life.mem, life.carry }), "kept in your kit, it goes into Gates with you, and it all saves")
	end

	print("7. the street")
	do
		local life = grown(12)
		session.profile.Data.life = life
		local at = Vector3.new(0, 3, 0)
		local function crowd(): number
			for _, c in table.clone(Npcs.civilians) do
				c.state, c.danger = "walk", nil
				-- (past Npcs.RUN_FROM: nearer than that everybody runs first, whatever they are like)
				c.model:PivotTo(CFrame.new(at + Vector3.new(60, 0, 0)))
			end
			Npcs.react(at, 200, {}, {})
			local n = 0
			for _, c in Npcs.civilians do
				n += if c.state == "freeze" or c.state == "film" or c.state == "calm" then 1 else 0
			end
			return n
		end
		Npcs.spawnCivilians(24, { at, at + Vector3.new(20, 0, 0) })
		for i, c in Npcs.civilians do
			c.temper = if i % 3 == 0 then "film" elseif i % 3 == 1 then "freeze" else "calm"
		end
		call("hwWalk", { on = true })
		wait(0.5)
		if p.Character then
			p.Character:PivotTo(CFrame.new(at))
		end
		local without = crowd()
		life.career = { id = "police", rank = 1 }
		local with = crowd()
		check(#Npcs.civilians > 0 and without == #Npcs.civilians and with == 0, "with a police officer there, everybody runs the right way", string.format("%d of %d stood about, then %d", without, #Npcs.civilians, with))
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
	print(string.format("\nmemory_gates_check: %d FAILED", fails))
	process.exit(1)
end
print("\nmemory_gates_check: all ok")
