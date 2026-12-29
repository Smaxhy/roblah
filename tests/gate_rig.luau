--[[
	THREE FRIENDS AND A C-RANK GATE, for the tests that play one hall by hall on the whole server
	(tests/gate_leader_check, tests/gate_back_check). On tests/work_rig.

		local GateRig = require("./gate_rig")         at the top of the file: nothing can be required once the clock runs
		local R = GateRig(t)                          t: work_rig's; hunters { Mina, Kai, Jun }
		local inst, before = R.start(host, friends)   new lives, into a Gate together, and up to hall 2
		R.toHall(inst, n, players)  R.toEnd(inst, players)   every hall by the monsters' own Health
		R.books(w)                                    what a life and an account have to show for it
		R.paid(inst, players, before)                 each of them has the clear, once
		R.free(w)                                     nothing of a fight that is over is left on them
		R.home(inst, players)                         everybody out, and it closes
		R.again(w)                                    back on the server: a new Player, the same save
]]
return function(t: any): any
	local check, S, h, sim, HW = t.check, t.S, t.h, t.sim, t.HW
	local D = S.HunterLive.dungeons
	local G = D.group
	D.forceGoal = "clear" -- (this check is about who is in it; the goals: tests/gate_goals_check)
	local Prog = S.HunterLive.progress
	local XP = t.h.require(t.h.sharedRoot.Hunter.Progression).XP
	local Vector3 = t.Vector3
	local three = { t.who[1], t.who[2], t.who[3] }
	local CARD = "hw_raid_C"

	-- (a guild's deed for a Gate cleared: whoever it is counted for)
	local deeds: { [number]: number } = {}
	do
		local inner = S.guildDeed
		S.guildDeed = function(p: any, n: any, ...)
			deeds[p.UserId] = (deeds[p.UserId] or 0) + 1
			return inner and inner(p, n, ...)
		end
	end

	-- ── a Hunter, new for each Gate ──
	local seed = 0
	local function begin(w: any, difficulty: string?)
		seed += 1
		local life = sim:newLife({ seed = 7000 + seed, difficulty = difficulty or "normal" })
		life.first = w.name
		life.age, life.year, life.form = 26, 8, "hunter_c"
		life.flags.awakened, life.flags.licensed = true, true
		life.flags["class_" .. w.class] = true
		life.pending, life.queue, life.scheduled = nil, {}, {}
		for _, key in { "strength", "agility", "intelligence", "willpower", "charisma" } do
			life.stats[key] = math.floor(sim:statCap(life, key) * 0.5)
		end
		life.stats[sim.vital] = sim:maxHealthOf(life)
		life.money = 5000
		HW.state(life).mode = "normal"
		w.session.profile.Data.life = life
		w.life = life
		return life
	end
	-- (back on the server: a new Player, the same save)
	local function again(w: any)
		local call, p = h.addPlayer(w.name, w.p.UserId)
		w.call, w.p = call, p
		t.wait(0.2)
		call("hello", { openingFinished = true })
		for _ = 1, 50 do
			if S.sessions[p] then
				break
			end
			t.wait(0.2)
		end
		w.session = S.sessions[p]
		w.session.openingFinished = true
		w.life = w.session.profile.Data.life
	end

	-- ── what a life and an account have to show for it ──
	local function books(w: any): any
		local c = HW.state(w.life).counts
		local st = Prog.stateOf(w.session)
		return {
			raids = c.raids or 0, won = c.won or c.raids or 0, gates = st.stats.gates or 0, xp = st.xp, deeds = deeds[w.p.UserId] or 0,
			crystals = w.life.mats and w.life.mats.crystals or 0, wins = tonumber(w.life.flags.raidWins) or 0, money = w.life.money,
		}
	end
	local function same(a: any, b: any): boolean
		for k, v in a do
			if b[k] ~= v then
				return false
			end
		end
		return true
	end
	local function said(b: any): string
		return string.format("raids %d won %d gates %d xp %d deeds %d crystals %d wins %d", b.raids, b.won, b.gates, b.xp, b.deeds, b.crystals, b.wins)
	end
	local function lines(w: any, since: number, words: string): number
		local n = 0
		for _, d in t.pushesTo(w.p, since) do
			if type(d) == "table" and d.fx == "story" and type(d.line) == "string" and string.find(d.line, words, 1, true) then
				n += 1
			end
		end
		return n
	end
	-- (nothing of a fight that is over on a life, in its save, or in the server's list)
	local function free(w: any): (boolean, string)
		local bad = {}
		local save = h.saved["Player_" .. w.p.UserId]
		for name, life in { life = w.life, save = save and save.life or nil } do
			if life then
				if life.battle then table.insert(bad, name .. ".battle") end
				if life.battleWith then table.insert(bad, name .. ".battleWith") end
				if life.flags and life.flags["hw_on_" .. CARD] then table.insert(bad, name .. " card flag") end
				if life.gw and life.gw.byEvent and life.gw.byEvent[CARD] then table.insert(bad, name .. " card") end
			end
		end
		return #bad == 0, table.concat(bad, ", ")
	end

	-- ── into a Gate, and through it ──
	local function enter(host: any, friends: { any }): any
		local life = host.life
		local cfg = HW.config(S.Content)
		local _, mode = HW.modeOf(sim, life)
		local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = 3 })
		inc.n = (HW.state(life).serial or 0) + 1
		HW.state(life).serial = inc.n
		inc.rank, inc.readRank, inc.kind = 3, 3, nil
		HW.queueCard(sim, life, CARD, inc, "raider")
		sim:advance(life, sim.newReport(), true)
		local go = nil
		for i, c in sim.eventsById[CARD].choices do
			if c.go then
				go = i
			end
		end
		local r = host.call("choose", { index = go })
		local inst = D.of(host.p)
		if not inst then
			check(false, host.name .. " walks into a C-rank Gate", r and r.error)
			return nil
		end
		for _, w in friends do
			S.raidOffers[w.p] = { host = host.p.UserId, battle = host.life.battle, untilTime = os.clock() + 60 }
			local rj = w.call("battleJoin", { host = host.p.UserId, carried = true })
			if D.of(w.p) ~= inst then
				check(false, w.name .. " goes in after " .. host.name, rj and rj.error)
				return nil
			end
		end
		t.wait(0.5)
		return inst
	end
	local function clear(inst: any, index: number, players: { any }): boolean
		local room = inst.rooms[index]
		for _ = 1, 400 do
			if room.state == "cleared" or inst.done then
				return true
			end
			for k, w in players do
				t.put(w.p, room.layout.center + Vector3.new((k - 2) * 3, 3, 0))
			end
			for _, list in { room.monsters or {}, room.side and room.side.monsters or {} } do
				for _, m in list do
					if D.hpOf(m) > 0 then
						m.hum.Health = 0
					end
				end
			end
			t.wait(0.5)
		end
		return room.state == "cleared"
	end
	local function toHall(inst: any, index: number, players: { any }): boolean
		for i = inst.at, index - 1 do
			if not clear(inst, i, players) then
				return false
			end
		end
		return inst.at == index and not inst.done
	end
	local function toEnd(inst: any, players: { any }): boolean
		for i = inst.at, #inst.rooms do
			if not clear(inst, i, players) then
				return false
			end
		end
		t.wait(0.5)
		return inst.done
	end
	local function fall(w: any)
		local hum = w.p.Character:FindFirstChildOfClass("Humanoid")
		hum.Health = 0
		D.onDown(w.p)
	end
	-- (everybody home: the ones still in it walk out, and it is gone)
	local function home(inst: any, players: { any })
		local shut = {}
		for _, chest in inst.chests or {} do
			for _, w in players do
				if chest.big and inst.state == "won" and D.of(w.p) == inst and not chest.opened[w.p] then
					shut[w] = w.life.money
				end
			end
		end
		for _, w in players do
			if D.of(w.p) then
				D.leave(w.p)
			end
		end
		for w, was in shut do
			check(w.life.money > was, w.name .. " goes home with the boss's hoard, though they walked past it")
		end
		t.wait(0.5)
		check(D.instances[inst.id] == nil, "the last one out closes the Gate")
		local bad = ""
		for _, w in players do
			local ok, why = free(w)
			if not ok then
				bad ..= w.name .. ": " .. why .. "  "
			end
		end
		check(bad == "", "and nobody is left in a fight that is over", bad)
	end

	-- each of them still in it when the boss fell: a win on the life and the account, the crystals, the guild's deed
	local function paid(inst: any, players: { any }, before: any, with: string?)
		check(inst.state == "won", "they clear every hall and the boss is down", tostring(inst.state) .. " at " .. tostring(inst.at) .. " of " .. #inst.rooms)
		for _, w in players do
			local b, a = before[w], books(w)
			local hist = HW.state(w.life).history
			local last = hist[#hist] or {}
			check(a.raids == b.raids + 1 and a.won == b.won + 1 and last.won == true and a.gates == b.gates + 1 and a.deeds == b.deeds + 1 and a.wins == b.wins + 1 and a.crystals > b.crystals and a.xp >= b.xp + XP.gate[3],
				w.name .. " has it on the record once, the crystals, the XP and the guild's deed", said(b) .. "  ->  " .. said(a))
			if with then
				check(last.with == with, w.name .. "'s record says who it was with", last.with)
			end
		end
		local plate = nil
		for _, d in t.pushesTo(players[1].p) do
			plate = if type(d) == "table" and type(d.dungeon) == "table" and d.dungeon.results then d.dungeon.results else plate
		end
		return plate or {}
	end
	local function row(plate: any, w: any): any
		for _, r in plate do
			if r.userId == w.p.UserId then
				return r
			end
		end
		return {}
	end

	local function start(host: any, friends: { any }, easy: any?): (any, any)
		for _, w in three do
			begin(w, if w == easy then "easy" else "normal")
			t.walk(w)
		end
		local inst = enter(host, friends)
		if not inst then
			return nil, nil
		end
		local all = { host }
		for _, w in friends do
			table.insert(all, w)
		end
		check(toHall(inst, 2, all), "hall 1 is cleared, and they are in hall 2")
		local before = {}
		for _, w in all do
			before[w] = books(w)
		end
		return inst, before
	end

	return {
		CARD = CARD, XP = XP, deeds = deeds, begin = begin, again = again, books = books, same = same, said = said, lines = lines, free = free,
		enter = enter, clear = clear, toHall = toHall, toEnd = toEnd, fall = fall, home = home, paid = paid, row = row, start = start,
	}
end
