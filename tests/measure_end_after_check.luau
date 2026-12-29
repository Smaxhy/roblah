--[[
	AFTER THE MEASURE (server/HunterLive/Measure/Prize, HunterLive/Invasion/Spoils; Games/BitLeveling/MeasureEnd), on the
	live server:
	  1. the empty chair asks AT ONCE: whoever led gets te_end as soon as they are out of the Gate; a friend who could have
	     started it gets their own; one who couldn't is only thanked
	  2. each decides for their own life, and nobody is asked twice
	  3. an invasion afterwards: the Monarch speaks to whoever let it go as to a friend; everybody else's fight is the same
	  4. the mod menu's row
	Run: lune run tests/measure_end_after_check          (part=chair | street | menu)
]]
local process = require("@lune/process")
local Rig = require("./work_rig")
local only = nil
for _, a in process.args do
	only = string.match(a, "^part=(.+)$") or only
end
Rig.run("measure_end_after_check", { maxSeconds = 20000, hunters = { { "Kai", 751, 6, "fighter" }, { "Mira", 752, 6, "mage" }, { "Noa", 753, 6, "assassin" } } }, function(t)
	local check, S = t.check, t.S
	local V = t.Vector3
	local D = S.HunterLive.dungeons
	local Arc = t.h.require(t.h.sharedRoot.Games.BitLeveling.MeasureArc)
	local E = Arc.last
	local kai, mira, noa = t.who[1], t.who[2], t.who[3]
	local was = E.LIVE
	print(if was then "(the act is switched on)" else "(the act is still off: played here all the same)")
	E.LIVE = true
	S.Config.admin = S.Config.admin or {}
	S.Config.admin.users = S.Config.admin.users or {}
	table.insert(S.Config.admin.users, kai.p.UserId)
	local function clear(w: any)
		if D.of(w.p) then
			D.leave(w.p)
			t.wait(6)
		end
		local l = w.life
		l.battle, l.battleWith, l.battleDone, l.pending, l.run, l.queue = nil, nil, nil, nil, nil, {}
	end
	local function op(to: string): string?
		t.wait(1.5)
		local r = kai.call("admin", { op = "measure", act = 5, to = to })
		return if r and r.ok then nil else tostring(r and r.error)
	end
	local function ready(w: any, climbed: boolean)
		w.life.flags.licensed = true
		for n = 1, #Arc.climb.FLOORS do
			w.life.flags["tc_floor_" .. n] = climbed or nil
		end
	end
	-- (everybody well, and the boss brought down: how it is fought is measure_act5_check's)
	local function win(inst: any): boolean
		for _ = 1, 400 do
			for _, w in t.who do
				local h = w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
				if h then
					h.Health = h.MaxHealth
				end
			end
			if inst.boss and inst.boss.m and inst.boss.m.hum.Health > 0 then
				inst.boss.m.hum.Health = 0
			elseif not inst.boss then
				local room = inst.rooms[inst.at]
				t.put(kai.p, room.layout.center + V.new(0, 3, 14))
			end
			if inst.done then
				return inst.state == "won"
			end
			t.wait(0.25)
		end
		return false
	end
	if only == nil or only == "chair" then
		print("1. the empty chair")
		for _, w in t.who do
			ready(w, w ~= noa)
			clear(w)
			t.walk(w)
		end
		for _, w in { mira, noa } do
			kai.call("crewInvite", { userId = w.p.UserId })
			w.call("crewRespond", { userId = kai.p.UserId, accept = true })
		end
		local err = op("boss")
		local inst = D.of(kai.p)
		check(err == nil and inst and inst.story == "measure_5", "the last room, from the mod menu", err)
		if not inst then
			return
		end
		for _, w in { mira, noa } do
			local r = w.call("battleJoin", { host = kai.p.UserId, carried = true })
			check(r and r.ok and D.of(w.p) == inst, w.life.first .. " goes in after them", r and r.error)
		end
		check(E.pick(mira.life) == nil, "(Mira has climbed the stair and hasn't had her last morning yet)")
		check(win(inst), "it is down", inst.state)
		check(kai.life.pending ~= "te_end", "nothing is asked while they are still in there")
		for _, w in t.who do
			D.leave(w.p)
		end
		local t0 = t.h.now()
		for _ = 1, 60 do
			t.wait(0.5)
			if kai.life.pending == "te_end" and mira.life.pending == "te_end" then
				break
			end
		end
		check(kai.life.pending == "te_end", "THE CHAIR, for whoever led", kai.life.pending)
		check(mira.life.pending == "te_end", "and for the friend who could have started it", mira.life.pending)
		check(t.h.now() - t0 < 12, "at once", t.h.now() - t0)
		t.wait(4)
		check(noa.life.pending ~= "te_end" and not noa.life.flags.te_beaten, "not for the one who couldn't", tostring(noa.life.pending) .. " " .. tostring(noa.life.flags.te_beaten) .. " " .. tostring(E.pick(noa.life)))
		check((tonumber(noa.life.flags.te_wins) or 0) == 1 and noa.life.flags[E.PRIZE.title] == true, "who has the win and the title all the same", noa.life.flags.te_wins)
		print("2. each for their own life")
		local r = kai.call("choose", { index = 3 })
		check(r and r.ok ~= false and kai.life.flags.te_free == true and E.ended(kai.life) == "te_free", "Kai lets everybody go", r and r.error)
		check(E.ended(mira.life) == nil and mira.life.pending == "te_end", "Mira is still asked")
		mira.call("choose", { index = 1 })
		check(mira.life.flags.te_break == true and not mira.life.flags.te_free, "Mira breaks it")
		t.wait(8)
		check(kai.life.pending ~= "te_end" and mira.life.pending ~= "te_end", "and nobody is asked twice")
		for _, w in t.who do
			clear(w)
		end
	end
	if only == nil or only == "street" then
		print("3. an invasion afterwards")
		local I = S.HunterLive.monarch
		kai.life.flags.te_free = true
		mira.life.flags.te_free = nil
		for _, w in t.who do
			clear(w)
			t.walk(w)
			t.put(w.p, V.new(0, 5, 0))
		end
		t.wait(2)
		-- (one with a friend of hers in the street, and one without: the same fight)
		local function one(friend: boolean): any
			kai.life.flags.te_free = friend or nil
			for _, w in t.who do
				w.p:SetAttribute("KingGreets", nil)
			end
			local ev = I.start({ lord = "isaura", fast = true })
			local out: any = { rank = ev and ev.rank, crowd = ev and ev.crowd }
			if not ev then
				return out
			end
			-- (its Health goes by how many are there: the same three, in the same places, both times)
			for i, w in t.who do
				t.put(w.p, ev.home + V.new((i - 2) * 26, 4, 24))
			end
			t.wait(2)
			I.jump("arrival")
			t.wait(2)
			for _ = 1, 80 do
				if ev.hum or ev.dead then
					break
				end
				t.wait(0.5)
			end
			for i, w in t.who do
				t.put(w.p, ev.home + V.new((i - 2) * 26, 4, 24))
			end
			t.wait(3)
			out.hp = ev.hum and ev.hum.MaxHealth
			out.kai, out.mira = kai.p:GetAttribute("KingGreets"), mira.p:GetAttribute("KingGreets")
			for _, w in { kai, mira } do
				ev.tally:dealt(w.p, ev.tally:row(w.p).second * 40, true) -- (forty seconds of blows, each)
			end
			I.jump("ending")
			for _ = 1, 120 do
				if ev.paid and next(ev.paid) then
					break
				end
				t.wait(0.5)
			end
			out.paid = ev.paid
			I.stop("won")
			t.wait(6)
			return out
		end
		local a = one(false)
		t.wait(4)
		local b = one(true)
		check(a.hp ~= nil and a.hp == b.hp and a.rank == b.rank and a.crowd == b.crowd, "the same Monarch, as strong as before, for the same street", string.format("%s %s, %s %s", tostring(a.hp), tostring(b.hp), tostring(a.crowd), tostring(b.crowd)))
		check(a.kai == nil and b.kai == E.GREETS.isaura, "it speaks to whoever let it go as to a friend", b.kai)
		check(b.mira == nil and a.mira == nil, "and to everybody else as it always did", b.mira)
		local pa, pb = a.paid and a.paid[kai.p], b.paid and b.paid[kai.p]
		check(pa and pb and pb.money == pa.money and pb.xp == pa.xp and pb.shards == pa.shards, "they are paid the same", string.format("%s %s", tostring(pa and pa.money), tostring(pb and pb.money)))
		check(pb and string.find(pb.log, "boots", 1, true) ~= nil and pa and string.find(pa.log, "boots", 1, true) == nil, "for walking it home, and the story says so", pb and pb.log)
		local pm = b.paid and b.paid[mira.p]
		check(pm and string.find(pm.log, "You were there", 1, true) ~= nil, "for the others it is the invasion it was", pm and pm.log)
		for _, lord in I.lords.list or I.lords.LIST or {} do
			check(type(E.GREETS[lord.id]) == "string", lord.id .. " has something to say")
		end
	end
	if only == nil or only == "menu" then
		print("4. the mod menu")
		clear(kai)
		for _, q in { { "card", "te_morning" }, { "end", "te_end" }, { "break", "te_after_break" }, { "sit", "te_after_sit" }, { "free", "te_after_free" }, { "wall_break", "te_wall_break" } } do
			clear(kai)
			local err = op(q[1])
			check(err == nil and kai.life.pending == q[2], q[1] .. ": its card", err or kai.life.pending)
		end
		clear(kai)
		local err = op("raid")
		local inst = D.of(kai.p)
		check(err == nil and inst and inst.story == "measure_5r", "the raid", err or (inst and inst.story))
		clear(kai)
	end
	E.LIVE = was
end)
