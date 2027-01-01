--[[
	THE FIGHT WITH THE SYSTEM, FOUGHT (docs/DUNGEON_BENEATH.md; server/HunterLive/Beneath/Fight), on the live server code,
	by Hunters who see only what a player's client is sent (tests/beneath_bot).
	  four      (only when asked for) four who read
	  alone     one who reads the marks wins; how long each part took; every power came; nothing is left over
	  two       the same with two
	  blind     one who walks straight at it and reads nothing loses
	  leave     gone in the middle of every part, and of every power: nothing is left
	Run: lune run tests/beneath_fight_check [part=alone,two,blind,leave] [dps=83600] [seed=23]
]]
local process = require("@lune/process")
local Rig = require("./work_rig")
local Bot = require("./beneath_bot")
local args: { [string]: string } = {}
for _, a in process.args do
	local k, v = string.match(a, "^(%w+)=(.*)$")
	if k then
		args[k] = v
	end
end
local function want(part: string): boolean
	return not args.part or string.find("," .. args.part .. ",", "," .. part .. ",", 1, true) ~= nil
end
local DPS = tonumber(args.dps) or 83600

Rig.run("beneath_fight_check", { seed = tonumber(args.seed) or 23, maxSeconds = 90000, hunters = { { "Kai", 941, 6, "fighter" }, { "Mira", 942, 6, "mage" }, if want("four") then { "Juno", 943, 6, "assassin" } else nil :: any, if want("four") then { "Otto", 944, 6, "tanker" } else nil :: any } }, function(t)
	local check, S = t.check, t.S
	local V = t.Vector3
	local D = S.HunterLive.dungeons
	local B = D.beneath
	local kai, mira = t.who[1], t.who[2]
	local now = t.h.now
	S.HunterLive.upgrades.levelOf = function()
		return 1000
	end
	local function W_line(inst: any): string
		return tostring(D.classTrial.measure.line(inst))
	end
	local function begin(who: { any }): any
		local others = {}
		for k = 2, #who do
			table.insert(others, who[k].p)
		end
		for _, w in who do
			w.life.flags = w.life.flags or {}
			local h = w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
			if h then
				h.Health = h.MaxHealth
			end
		end
		local err = B.way.enter(who[1].p, others)
		check(err == nil, "down", err)
		t.wait(1.5)
		local inst = D.of(who[1].p)
		for i = 1, 3 do
			inst.rooms[i].state = "cleared"
		end
		inst.at = 4
		B.drop(inst, inst.rooms[4])
		for _ = 1, 80 do
			t.wait(0.1)
			if inst.boss and inst.bnFilm then
				break
			end
		end
		check(inst.boss ~= nil and inst.bnFilm ~= nil, "it is there, and the film plays")
		for _, w in who do
			S.handlers.hwBeneath(w.p, S.sessions[w.p], { n = inst.bnFilm and inst.bnFilm.n })
		end
		t.wait(1)
		return inst
	end
	-- what may not be there once it is over
	local function left(inst: any): string?
		local out = {}
		local world = t.h.dm:GetService("Workspace")
		for _, name in { "Stone", "Corner Stone", "Thread", "Wall", "Column", "Bridge" } do
			for _, d in world:GetDescendants() do
				if d.Name == name and d:IsA("Model") and d:HasTag("SysStone") or d.Name == "Bridge" and d:HasTag("SysBridge") then
					table.insert(out, name)
				end
			end
		end
		for _, m in D.npcs and D.npcs.monsters or t.S.HunterLive.npcs and t.S.HunterLive.npcs.monsters or {} do
			if m.dungeon == inst.id and m.hum.Health > 0 then
				table.insert(out, m.kind or "?")
			end
		end
		for _ in inst.teles or {} do
			table.insert(out, "a mark")
		end
		for w in B.X.L.walking do
			if (B.X.L.walking[w].hushUntil or 0) > os.clock() + 1 then
				table.insert(out, "silence")
			end
		end
		return if #out > 0 then table.concat(out, ", ") else nil
	end
	local function out(who: { any }, inst: any)
		for _, w in who do
			if D.of(w.p) then
				D.leave(w.p)
			end
		end
		t.wait(3)
		check(D.of(who[1].p) == nil, "  and out again")
		local _ = inst
	end
	-- it is fought, till it is over or `most` seconds are
	local function fight(who: { any }, o: any): any
		local inst = begin(who)
		local boss = inst.boss
		local g = boss.system
		print(string.format("        its Health %.1f M, a blow of its body %d; a Hunter has %d, walks at %.0f", boss.maxHp / 1e6, boss.m.def.dmg, who[1].p.Character:FindFirstChildOfClass("Humanoid").MaxHealth, who[1].p.Character:FindFirstChildOfClass("Humanoid").WalkSpeed))
		local bots = {}
		for k, w in who do
			table.insert(bots, Bot.new(t, w, inst, { dps = (o.dps or DPS), reach = if k % 2 == 0 then 45 else 11, reads = o.reads ~= false, speed = o.speed or tonumber(args.speed) or 30, same = o.same, react = tonumber(args.react), slip = tonumber(args.slip), trace = args.trace, says = args.say ~= nil }))
		end
		local from, last = now(), now()
		local r: any = { inst = inst, g = g, bots = bots, parts = { 0, 0, 0 }, hits = {} }
		-- (how long before each blow that hit somebody its mark was there)
		local strike, mark, zone = g.F.strike, g.F.mark, g.F.zone
		local told_: { [string]: { any } } = {}
		r.least = {}
		local function tell(id: string, secs: number)
			told_[id] = told_[id] or {}
			table.insert(told_[id], { from = now(), land = now() + secs })
		end
		g.F.mark = function(id: string, m: any, o: any): number
			local secs = mark(id, m, o)
			tell(id, secs)
			return secs
		end
		g.F.zone = function(id: string, m: any, secs: number, test: any, done: any)
			tell(id, secs)
			return zone(id, m, secs, test, done)
		end
		g.F.strike = function(id: string, m: any, player: any, k: any): number
			local took = strike(id, m, player, k)
			if took > 0 then
				-- (the youngest mark that is through by now; for what stays and burns, the one that is there)
				local lead = 0
				for _, e in told_[id] or {} do
					if e.land <= now() + 0.06 and now() - e.land < 9 then
						lead = e.land - e.from
					end
				end
				r.least[id] = math.min(r.least[id] or 99, lead)
				r.hits[id] = (r.hits[id] or 0) + 1
				if args.say then
					print(string.format("          %.1f s: %s struck for %d", now() - from, id, took))
				end
			end
			return took
		end
		local cpu, told = os.clock(), 0
		while now() - from < (tonumber(args.most) or o.most or 1200) and not inst.done do
			t.wait(0.1)
			if args.say and now() - from > told then
				told += 20
				local names = {}
				for _, q in g.G.up() do
					table.insert(names, string.format("%s %.0f%%", q.who, q.m.hum.Health / q.m.hum.MaxHealth * 100))
				end
				print(string.format("        %4.0f s (%.0f s of work): part %d, %.1f%%, %s; %s; %s", now() - from, os.clock() - cpu, g.part, boss.m.hum.Health / boss.maxHp * 100, table.concat(names, " "), W_line(inst), table.concat((function()
					local out = {}
					for _, b in bots do
						local h = b.hum()
						table.insert(out, string.format("%.0f%%", h and h.Health / h.MaxHealth * 100 or -1))
					end
					return out
				end)(), " ")))
			end
			local dt = now() - last
			last = now()
			if not inst.rooms[4].holdUntil then
				r.parts[g.part] += dt
			end
			for _, b in bots do
				b.tick(dt)
				-- (the potions this Gate gives each of them, by the game's own rule)
				local h = b.hum()
				if h and h.Health <= 0 and inst.players[b.w.p] == "in" then
					D.onDown(b.w.p)
				end
				if h and h.Health > 0 and h.Health < h.MaxHealth * 0.5 and D.potion(b.w.p) then
					b.stats.drank = (b.stats.drank or 0) + 1
				end
			end
			if o.each and o.each(r) then
				break
			end
			if boss.m.hum.Health <= 0 and not r.fellAt then
				r.fellAt = now()
			end
			if r.fellAt and inst.bnFilm then
				for _, w in who do
					S.handlers.hwBeneath(w.p, S.sessions[w.p], { n = inst.bnFilm and inst.bnFilm.n })
				end
			end
		end
		r.took = now() - from
		r.won = inst.state == "won"
		if args.say then
			local told: { [string]: boolean } = {}
			for _, q in t.h.pushes do
				if q.player == who[1].p and type(q.payload) == "table" and q.payload.line and not told[q.payload.line] then
					told[q.payload.line] = true
					print("        > " .. tostring(q.payload.line))
				end
			end
		end
		for k, b in bots do
			local s = b.stats
			print(string.format("        %s: struck %d times, lost %.1f bars in all, lowest %.0f%%, fell %d times, drank %d; %s", who[k].name, s.struck, s.lost or 0, s.lowest * 100, s.fell, s.drank or 0, if b.dead() then "down" else "up"))
		end
		print(string.format("        %s after %.0f s (%.1f min): guardians %.0f s, administrator %.0f s, failure %.0f s; its Health %.1f%%; %d marks; blows go %.2f times as deep", if r.won then "won" else "not won (" .. tostring(inst.state) .. ")", r.took, r.took / 60, r.parts[1], r.parts[2], r.parts[3], boss.m.hum.Health / boss.maxHp * 100, g.F.marks, g.takes or 1))
		return r
	end
	local function counts(r: any)
		local list = {}
		for id, n in r.g.G.done do
			table.insert(list, id .. " " .. n)
		end
		if r.g.P then
			for id, n in r.g.P.count do
				table.insert(list, id .. " " .. n)
			end
		end
		if r.g.S then
			for id, n in r.g.S.count do
				table.insert(list, "3:" .. id .. " " .. n)
			end
		end
		table.sort(list)
		print("        " .. table.concat(list, ", "))
		list = {}
		for id, n in r.hits do
			table.insert(list, id .. " " .. n)
		end
		table.sort(list)
		print("        what struck them: " .. table.concat(list, ", "))
		local short, which = 99, "none"
		for id, secs in r.least do
			if secs < short then
				short, which = secs, id
			end
		end
		check(short >= 0.6, string.format("no blow landed without a warning of at least 0.6 s (the shortest: %.2f s, %s)", if short > 90 then 0 else short, which))
	end
	local function seen(r: any)
		for _, id in { "authority", "nullify", "execution", "fracture", "replicate", "correct", "command" } do
			check(r.g.P and r.g.P.seen[id], "  " .. id .. " came")
		end
	end
	if want("alone") then
		print("  -- one who reads")
		local r = fight({ kai }, {})
		counts(r)
		check(r.won, "one who reads what it shows wins alone", r.inst.state)
		seen(r)
		check(left(r.inst) == nil, "  nothing is left over", left(r.inst))
		out({ kai }, r.inst)
	end
	if want("two") then
		print("  -- two who read")
		local r = fight({ kai, mira }, {})
		counts(r)
		check(r.won, "two win", r.inst.state)
		seen(r)
		check(left(r.inst) == nil, "  nothing is left over", left(r.inst))
		out({ kai, mira }, r.inst)
	end
	if args.part and want("four") then
		print("  -- four who read")
		local who = { kai, mira, t.who[3], t.who[4] }
		local r = fight(who, {})
		counts(r)
		check(r.won, "four win", r.inst.state)
		seen(r)
		check(left(r.inst) == nil, "  nothing is left over", left(r.inst))
		out(who, r.inst)
	end
	if want("blind") then
		print("  -- one who reads nothing")
		local r = fight({ kai }, { reads = false })
		counts(r)
		check(not r.won, "who ignores it all loses", r.inst.state)
		t.wait(1)
		check(left(r.inst) == nil, "  nothing is left over", left(r.inst))
		out({ kai }, r.inst)
	end
	if want("leave") then
		-- gone in the middle of it: nothing of it stays, not even for the next one who comes
		local function on(part: number): any
			local inst = begin({ kai })
			local g = inst.boss.system
			t.wait(1.5)
			if part >= 2 then
				g.fell = true
				for _ = 1, 100 do
					t.wait(0.1)
					if g.began and not inst.rooms[4].holdUntil then
						break
					end
				end
				check(g.part == 2 and g.began == true, "  its second part")
			end
			if part == 3 then
				for _, id in B.Words.POWERS and { "authority", "nullify", "execution", "fracture", "replicate", "correct", "command" } or {} do
					g.P.seen[id] = true
				end
				g.P.seenAll, g.P.now = true, nil
				inst.boss.m.hum.Health = inst.boss.maxHp * 0.199
				for _ = 1, 100 do
					t.wait(0.1)
					if g.part == 3 and not inst.rooms[4].holdUntil then
						break
					end
				end
				check(g.part == 3, "  its third part")
			end
			return inst, g
		end
		local function gone(inst: any, what: string)
			D.leave(kai.p)
			t.wait(0.3)
			local one = left(inst)
			t.wait(4)
			check(D.of(kai.p) == nil and one == nil and left(inst) == nil, "gone in the middle of " .. what .. ": nothing is left", one or left(inst))
			local w = B.X.L.walking[kai.p]
			check(not w or (w.hushUntil or 0) <= os.clock() + 0.5, "  and their skills are theirs")
			local n = #t.h.pushes
			t.wait(3)
			local more = 0
			for i = n + 1, #t.h.pushes do
				local q = t.h.pushes[i].payload
				more += if type(q) == "table" and (q.fx == "beneath" or q.own == "system") then 1 else 0
			end
			check(more == 0, "  and nothing of it goes on", more)
		end
		local function still(secs: number, inst: any)
			for _ = 1, math.floor(secs / 0.1) do
				t.wait(0.1)
				local h = kai.p.Character and kai.p.Character:FindFirstChildOfClass("Humanoid")
				if h then
					h.Health = h.MaxHealth
				end
			end
			local _ = inst
		end
		print("  -- gone in the middle")
		do
			local inst, g = on(1)
			still(6, inst)
			check(#g.G.up() == 2, "  two of them come first", #g.G.up())
			gone(inst, "the guardians")
		end
		for _, id in { "authority", "nullify", "correct", "replicate", "command", "fracture" } do
			local inst, g = on(2)
			g.P.plainLeft, g.P.nextAt = 99, os.clock() + 99
			g.P.cast(id, g.F.people())
			still(3.2, inst)
			gone(inst, id)
		end
		for _, what in { "fail_gather", "sphere" } do
			local inst, g = on(3)
			still(2.5, inst)
			if what == "sphere" then
				g.S.cast(os.clock())
			else
				g.S.DO[what](g.F.people())
			end
			still(2, inst)
			gone(inst, what)
		end
	end
end)
