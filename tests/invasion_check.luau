--[[
	THE HOURLY MONARCH INVASION, PLAYED ON THE SERVER (server/HunterLive/Invasion).
		lune run tests/invasion_check
	  1. the clock: the same minute on every server, each Monarch in turn, nothing big shortly before it
	  2. one of them from start to end: every state, what each player is told, somebody who comes late,
	     somebody who leaves and comes back; and whoever is in a Gate, out on an island, at home or in their
	     life is not pulled into any of it
	  3. the mod menu: start one, the next part, end it, a named Monarch
	  4. ten in a row, ended in ten different places: the city afterwards is the city before
]]
local Rig = require("./work_rig")

-- (Lune has no Model:ScaleTo: the Monarch is a whole house tall only with it)
do
	local roblox = require("@lune/roblox") :: any
	local CF = roblox.CFrame
	pcall(roblox.implementMethod, "Model", "ScaleTo", function(self, k)
		local pivot = self.PrimaryPart.CFrame.Position
		for _, d in self:GetDescendants() do
			if d:IsA("BasePart") then
				local at = d.CFrame
				d.Size = d.Size * k
				d.CFrame = CF.new(pivot + (at.Position - pivot) * k) * at.Rotation
			elseif d:IsA("JointInstance") then
				d.C0 = CF.new(d.C0.Position * k) * d.C0.Rotation
				d.C1 = CF.new(d.C1.Position * k) * d.C1.Rotation
			end
		end
	end)
end

Rig.run("invasion_check", { hunters = { { "Hana", 501, 3, "fighter" }, { "Jun", 502, 3, "healer" }, { "Ari", 503, 2, "mage" }, { "Gil", 504, 6, "ranger" }, { "Isa", 505, 6, "mage" }, { "Homer", 506, 3, "tanker" }, { "Lea", 507, 6, "healer" } }, maxSeconds = 20000 }, function(t)
	local check, S = t.check, t.S
	local hana, jun, ari = t.who[1], t.who[2], t.who[3]
	local I = S.HunterLive.monarch
	local E = S.HunterLive.events
	check(I ~= nil and E.KINDS.monarch ~= nil and E.BIG.monarch == true, "the invasion is installed as one of the city's big events")
	if not I then
		return
	end
	local Config, Lords = I.cfg, I.lords
	print("1. the clock")
	do
		local a = Config.nextAt(3600 * 100)
		check(a == 3600 * 100 + Config.minute * 60, "it comes at one minute of the hour", a)
		check(Config.nextAt(a) == a + 3600 and Config.nextAt(a - 1) == a, "and then an hour later")
		local seen, n = {}, 0
		for h = 0, 7 do
			local l = Lords.at(3600 * (100 + h) + 1800)
			if not seen[l.id] then
				seen[l.id] = true
				n += 1
			end
		end
		check(n == 4 and Lords.at(3600 * 100) == Lords.at(3600 * 104), "the four of them come in turn")
		check(I.auto == false, "(a check turns it off by itself, as every event)")
		I.auto = true
		I.shift = 0
		I.dueAt = I.now() + 120
		check(E.bigWait(os.clock()) > 100 and not E.bigFree(os.clock()), "nothing else that is big starts in the minutes before it")
		I.auto = false
		check(E.bigWait(os.clock()) == 0 or E.bigFree(os.clock()), "and it asks nothing of anybody when it is turned off")
	end
	for _, w in { hana, jun, ari } do
		t.walk(w)
	end
	-- FOUR WHO ARE SOMEWHERE ELSE: Gil in a Gate, Isa out on an island, Homer at home in his room, Lea in her life
	-- (not walking). An S-rank in a Gate or at sea doesn't make it harder for the street either
	local gil, isa, homer, lea = t.who[4], t.who[5], t.who[6], t.who[7]
	for _, w in { gil, isa, homer } do
		t.walk(w)
	end
	local dungeonOf, awayOf = I.L.dungeons.of, E.away
	I.L.dungeons.of = function(p: any)
		return if p == gil.p then { players = {}, ended = {}, fake = true } else dungeonOf(p)
	end
	E.away = function(p: any): boolean
		return p == isa.p or (awayOf ~= nil and awayOf(p))
	end
	local roomAt = t.rootPos(homer.p)
	-- (Ari goes home again: she is the one who comes late)
	ari.call("hwWalk", { on = false })
	t.wait(1)
	-- the city, counted: everything in the world but what lies there for the taking, and the people who live
	-- in it (its own NPC Hunters come and go by themselves; none of them may be the invasion's: `ours`)
	local function ours(): number
		local n = 0
		for _, r in I.L.Npcs.responders do
			if r.tag == "monarch" then
				n += 1
			end
		end
		return n
	end
	local function census(): { [string]: number }
		local out: { [string]: number } = {}
		for _, list in { I.L.Npcs.responders, I.L.Npcs.civilians } do
			for _, r in list do
				r.model:SetAttribute("LivesHere", true)
			end
		end
		for _, w in t.who do
			if w.p.Character then
				w.p.Character:SetAttribute("LivesHere", true)
			end
		end
		-- (what is not the invasion's: loot on the street, the rooms of the Hunters' own homes and who is in
		-- them, the city's lost things, the one folder every monster's feet use)
		local function others(c: any): boolean
			return c.Name == "Crystals" or c.Name == "ManaCrystal" or c.Name == "WeaponCache" or c.Name == "Places" or string.sub(c.Name, 1, 5) == "Lost_" or (c.Name == "MonsterFootings" and #c:GetChildren() == 0) or c:GetAttribute("LivesHere") == true
		end
		local function walk(x: any)
			for _, c in x:GetChildren() do
				if not others(c) then
					local key = c.ClassName .. " " .. c.Name
					out[key] = (out[key] or 0) + 1
					walk(c)
				end
			end
		end
		walk(t.h.dm:GetService("Workspace"))
		return out
	end
	local function diff(a: any, b: any): string?
		local said = {}
		for k, n in b do
			if n ~= (a[k] or 0) then
				table.insert(said, k .. " " .. (a[k] or 0) .. " > " .. n)
			end
		end
		for k, n in a do
			if b[k] == nil then
				table.insert(said, k .. " " .. n .. " > 0")
			end
		end
		table.sort(said)
		return if #said > 0 then table.concat(said, ", ", 1, math.min(12, #said)) else nil
	end
	local Map = I.L.Map
	local function buildings(): number
		local n = 0
		for _, b in Map.buildings do
			if b.model.Parent and not b.repairing then
				n += 1
			end
		end
		return n
	end
	local function killWave(ev: any)
		for _, m in table.clone(ev.out or {}) do
			if m.hum.Health > 0 then
				local hp = m.hum.Health
				m.hum.Health = 0
				E.hurt(m, hp, hana.life)
			end
		end
	end
	local function strike(ev: any, share: number, w: any)
		local n = ev.hum.MaxHealth * share
		local through = ev.proxy.guard(ev.proxy, n)
		if through > 0 then
			ev.hum:TakeDamage(through)
			E.hurt(ev.proxy, through, w.life)
		end
	end
	local function states(p: any, since: number): { string }
		local out = {}
		for _, d in t.fxTo(p, "monarch", since) do
			local s = d.monarch and d.monarch.state
			if s then
				table.insert(out, s.name)
			end
		end
		return out
	end
	-- (Hana and Jun are out in the street; a walk begins at home)
	t.put(hana.p, t.Vector3.new(0, 5, 0))
	t.put(jun.p, t.Vector3.new(20, 5, 0))
	t.wait(2)
	local before, stood = census(), buildings()
	-- (its request has a name of its own: "hwMonarch" is the class ladder's, server/HunterLive/CrownPaths)
	do
		local ask, crown = hana.call("hwInvasion", {}), hana.call("hwMonarch", { path = "original" })
		check(type(ask) == "table" and ask.ok == true and type(ask.lord) == "string", "a page can ask when the next one comes, and who", ask and ask.lord)
		check(type(crown) == "table" and crown.lord == nil and crown.minute == nil, "and Switch Monarch still belongs to the class ladder", crown and crown.error)
	end
	print("2. from start to end")
	-- (this once, whoever helps finds something of the Monarch's own)
	local rare = Config.spoils.own
	Config.spoils.own = { 1 }
	local m0 = t.mark()
	local ev = I.start({ lord = "corrow" })
	check(ev ~= nil and ev.phase == "warning", "it starts with a warning")
	if not ev then
		return
	end
	check(ev.crowd == 3 and ev.rank == 4, "three C-ranks whose city it is: one rank above them, and the S-ranks elsewhere don't count", ev.rank)
	t.put(hana.p, ev.home + t.Vector3.new(30, 4, 0))
	t.put(jun.p, ev.home + t.Vector3.new(-30, 4, 10))
	check(I.start({}) == nil, "never two at once")
	check(#ev.gates >= 4 and #ev.gates <= 7, "four to seven Gates are marked in the sky", #ev.gates)
	t.wait(Config.time.warning + 1)
	check(ev.phase == "waves" and ev.wave == 1, "a minute later the Gates open", ev.phase)
	-- somebody comes late
	local m1 = t.mark()
	t.walk(ari)
	t.wait(1)
	check(#states(ari.p, m1) == 0, "a walk begins at home: nothing of it is in her room")
	t.put(ari.p, ev.home + t.Vector3.new(60, 4, 60))
	t.wait(1)
	local late = states(ari.p, m1)
	check(late[1] == "waves" and #late == 1, "somebody who walks in late is told at once where it stands", table.concat(late, ","))
	local seenWaves, outMost = {}, 0
	for _ = 1, 400 do
		if ev.phase ~= "waves" then
			break
		end
		seenWaves[ev.wave] = ev.of
		outMost = math.max(outMost, #ev.out)
		killWave(ev)
		t.wait(0.5)
	end
	check(seenWaves[1] ~= nil and seenWaves[2] ~= nil and seenWaves[3] ~= nil, "three waves", tostring(seenWaves[1]) .. " " .. tostring(seenWaves[2]) .. " " .. tostring(seenWaves[3]))
	check(outMost <= Config.alive and outMost > 0, "never more of them out at once than a laptop can carry", outMost)
	check(ev.phase == "hush", "the last one falls: it goes quiet", ev.phase)
	t.wait(Config.time.hush + 0.5)
	check(ev.phase == "arrival" and ev.model ~= nil and ev.model.Parent ~= nil, "the Monarch comes down", ev.phase)
	t.wait(Config.time.arrival + 0.5)
	check(ev.phase == "stage1" and ev.active == true, "and fights", ev.phase)
	check(ev.height > 30, "it is as tall as a house", ev.height)
	check(I.Ruin.standing() >= 1 and buildings() < stood, "buildings fell as it landed", I.Ruin.standing())
	check(#(ev.folder:GetChildren()) >= 2, "a hole in the street, and ruins")
	-- (nobody burns it down in half a minute, whatever they have: Config.monarch.burn. So they need longer)
	for _ = 1, 200 do
		if ev.phase ~= "stage1" then
			break
		end
		strike(ev, 0.02, hana)
		strike(ev, 0.008, jun)
		t.wait(0.5)
	end
	check(ev.phase == "scene", "at half its Health: the scene", ev.phase)
	check(ev.lead ~= nil and ev.lead.name == "Hana", "with whoever hit it hardest", ev.lead and ev.lead.name)
	local sc = t.fxTo(ari.p, "monarch", m1)
	local sawScene = false
	for _, d in sc do
		if d.monarch.scene then
			sawScene = true
		end
	end
	check(sawScene, "everybody in the city is shown it")
	local hp0 = ev.hum.Health
	strike(ev, 0.05, hana)
	check(ev.hum.Health == hp0 and math.abs(hp0 / ev.hum.MaxHealth - 0.5) < 0.02, "nothing hurts it meanwhile, and no blow took it past half", hp0 / ev.hum.MaxHealth)
	t.wait(Config.time.scene + 0.6)
	check(ev.phase == "stage2" and ev.model:GetAttribute("Phase") == 2, "its second form", ev.phase)
	for _ = 1, 260 do
		if ev.phase ~= "stage2" then
			break
		end
		strike(ev, 0.02, jun)
		t.wait(0.5)
	end
	check(ev.phase == "ending" and ev.outcome == "won", "and it falls", ev.phase)
	t.wait(Config.time.ending + 1)
	check(I.ev == nil, "it is over")
	local res = nil
	for _, d in t.fxTo(hana.p, "monarch", m0) do
		res = d.monarch.result or res
	end
	check(res ~= nil and res.won == true and res.place ~= nil and (res.money or 0) > 0 and (res.xp or 0) > 0, "a plate says what Hana did and got", res and res.money)
	-- what was found is on the plate, in the bag, and opens the Monarch's moves
	Config.spoils.own = rare
	local Regalia = t.h.require(t.h.sharedRoot.Hunter.Invasion.Regalia)
	local mine = nil
	for _, it in (res and res.items) or {} do
		if string.find(it.id, "corrow", 1, true) then
			mine = it.id
		end
	end
	local bag = {}
	for _, list in { hana.life.stash or {}, hana.life.wardrobe or {}, hana.life.gear or {} } do
		for _, id in list do
			bag[id] = true
		end
	end
	check(mine ~= nil and bag[mine] == true, "something of Corrow's is on the plate, and it is really in the bag", mine)
	local held = hana.life.gear.weapon
	hana.life.gear.weapon = t.h.require(t.h.sharedRoot.Hunter.Weapons).gearId(Regalia.ARM.corrow.fighter, 3, false)
	local with = hana.call("hwSkillBar", {})
	hana.life.gear.weapon = held
	local without = hana.call("hwSkillBar", {})
	local function knows(r: any): boolean
		return type(r) == "table" and t.findText(r, "reg_falling_bells") ~= nil and t.findText(r, "reg_falling_bells") ~= false
	end
	check(knows(with) and not knows(without), "with its weapon in hand its moves are there to choose, without it they are not", tostring(knows(with)) .. " " .. tostring(knows(without)))
	local all = states(hana.p, m0)
	check(table.concat(all, " ") == "warning waves hush arrival stage1 scene stage2 ending", "every part, once", table.concat(all, " "))
	local offs = 0
	for _, d in t.fxTo(hana.p, "monarch", m0) do
		offs += if d.monarch.off then 1 else 0
	end
	check(offs == 1, "and the screens are told that it is over, once", offs)
	do
		local function heard(p: any): (number, number, string?)
			local all, lines, text = 0, 0, nil
			all = #t.fxTo(p, "monarch", m0)
			for _, d in t.fxTo(p, "notice", m0) do
				if d.notice.key == "monarch" then
					lines += 1
					text = d.notice.text
				end
			end
			return all, lines, text
		end
		for _, row in { { gil, "in a Gate", 0 }, { isa, "out on an island", 1 }, { homer, "at home in his room", 1 }, { lea, "in her life", 0 } } do
			local w = row[1]
			local all, lines, text = heard(w.p)
			check(all == 0 and lines <= row[3], w.name .. " " .. row[2] .. ": no bar, no letters, no scene, no plate; at most one small line", all .. " messages, " .. lines .. " lines: " .. tostring(text))
		end
		local _, lines = heard(homer.p)
		check(lines == 1, "and whoever is at home is told that one line", lines)
		local still = t.rootPos(homer.p)
		check(roomAt and still and (still - roomAt).Magnitude < 30, "nobody was moved", still)
		check(hana.life.alive and homer.life.alive and lea.life.alive, "and every life goes on")
	end
	t.wait(3)
	check(diff(before, census()) == nil, "nothing is left of it in the world", diff(before, census()))
	check(buildings() == stood and I.last.left == 0, "every building stands again", buildings() - stood)
	print("3. the mod menu")
	local a1 = E.start("saverne", { rank = 2 })
	check(I.ev ~= nil and I.ev.lord.id == "saverne" and I.ev.rank == 2 and type(a1.said) == "string", "a named one, at a rank")
	local b1 = E.start("monarch", {})
	check(type(b1.said) == "string" and I.ev == a1, "a second one is refused, and says why", b1 and b1.said)
	E.start("monarchNext", {})
	t.wait(0.6)
	check(I.ev.phase == "waves", "the next part", I.ev.phase)
	E.start("monarchNext", {})
	t.wait(0.6)
	check(I.ev.phase == "hush", "and the next", I.ev.phase)
	E.start("monarchEnd", {})
	check(I.ev == nil, "and it ends at a press")
	t.wait(2)
	check(diff(before, census()) == nil, "nothing left", diff(before, census()))
	print("4. ten in a row")
	local stops = { "warning", "waves", "hush", "arrival", "stage1", "scene", "stage2", "ending", "stage1", "scene" }
	for i, where in stops do
		local e2 = I.start({ lord = Lords.LIST[(i - 1) % 4 + 1].id })
		check(e2 ~= nil, i .. ": it starts")
		if e2 then
			t.put(hana.p, e2.home + t.Vector3.new(34, 4, 0))
			t.wait(1)
			if where ~= "warning" then
				I.jump(where)
			end
			t.wait(if where == "arrival" then 7 elseif where == "stage1" or where == "stage2" then 9 else 3)
			if where == "stage1" and i == 9 then
				-- (a part of it breaks in the middle)
				local step = I.Monarch.step
				I.Monarch.step = function()
					error("broken on purpose")
				end
				t.wait(1)
				I.Monarch.step = step
				check(I.ev == nil, "one whose own code breaks ends by itself")
			else
				local got = e2.phase
				check(got == where or i == 9, "stopped in: " .. where, got)
				I.stop()
			end
			t.wait(2.5)
			local d = diff(before, census())
			check(d == nil and buildings() == stood and I.ev == nil and ours() == 0, i .. ": the city is as it was", d)
			check(#(I.L.Npcs.monsters) == 0, i .. ": and none of its monsters is left", #(I.L.Npcs.monsters))
		end
	end
end)
