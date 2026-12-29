--[[
	FALLING IN A SAFE GATE (the practice Gates and the class trials' sealed ones: `safe = true`).
		lune run tests/safe_fall_check
	The card says "fall and the wardens pull you out". A Hunter who fell in one alone lost the life
	for good. Every safe Gate there is, alone and in a party of two: whoever falls comes out alive,
	back outside, with a body, and the Gate is lost. A Gate that isn't safe still ends the life.
]]
local Rig = require("./work_rig")

Rig.run("safe_fall_check", { hunters = { { "Mira", 601, 6, "mage" }, { "Bo", 602, 6, "tanker" } } }, function(t)
	local check, S, sim = t.check, t.S, t.sim
	local D = S.HunterLive.dungeons
	local mira, bo = t.who[1], t.who[2]
	-- the card (and its choice) that opens a story Gate
	local function cardOf(id: string): (string?, number?)
		for key, e in sim.eventsById do
			for i, c in e.choices or {} do
				if c.story == id then
					return key, i
				end
			end
		end
		return nil, nil
	end
	local function clear(w: any)
		D.leave(w.p)
		t.wait(8)
		w.life.battle, w.life.battleWith, w.life.battleDone, w.life.pending, w.life.run = nil, nil, nil, nil, nil
		w.life.queue = {}
		for k = 1, 3 do
			w.life.flags["up_ready_" .. k] = true
			w.life.flags["up_tried_" .. k] = nil
		end
	end
	local function open(id: string, both: boolean): any
		clear(mira)
		clear(bo)
		t.walk(mira)
		t.walk(bo)
		local card, choice = cardOf(id)
		if not card then
			return nil
		end
		local report, err = sim:forceEvent(mira.life, card)
		if not report then
			check(false, id .. ": its card comes up", err)
			return nil
		end
		local r = mira.call("choose", { index = choice })
		t.wait(1)
		local inst = D.of(mira.p)
		if not inst or inst.story ~= id then
			check(false, id .. ": the Gate opens", r and (r.error or r.toast))
			return nil
		end
		if both then
			bo.life.battleWith = tostring(mira.life.id)
			D.enter(bo.p, bo.session)
			t.wait(0.5)
			if D.of(bo.p) ~= inst then
				check(false, id .. ": the second Hunter comes in too")
				return nil
			end
		end
		return inst
	end
	-- the body dies, as it would under a blow
	local function fall(w: any)
		D.onDown(w.p)
	end

	local ids = {}
	for id, def in D.storyDefs do
		if def.safe then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	check(#ids >= 4, string.format("there are %d safe Gates", #ids))
	for _, id in ids do
		local inst = open(id, false)
		if inst then
			fall(mira)
			t.wait(8)
			local out = D.of(mira.p) == nil
			check(mira.life.alive and inst.state == "lost" and out and mira.p.Character ~= nil, id .. ", alone: falls, comes out alive", string.format("alive %s, Gate %s, out %s", tostring(mira.life.alive), tostring(inst.state), tostring(out)))
			mira.life.alive = true
		end
		inst = open(id, true)
		if inst then
			local mark = t.mark()
			fall(bo)
			t.wait(0.5)
			check(bo.life.alive and not inst.done, id .. ", in a party: one down, and the other fights on")
			check(not t.said(bo.p, mark, "life ends") and not t.said(mira.p, mark, "life ends"), id .. ": nobody is told a life will end")
			fall(mira)
			t.wait(8)
			check(mira.life.alive and bo.life.alive and inst.state == "lost" and D.of(mira.p) == nil and D.of(bo.p) == nil, id .. ", in a party: both fall, both come out alive", string.format("alive %s %s, Gate %s", tostring(mira.life.alive), tostring(bo.life.alive), tostring(inst.state)))
			mira.life.alive, bo.life.alive = true, true
		end
	end
	-- (nobody comes: the fallen one is pulled out while the other fights on)
	do
		local inst = open(ids[1], true)
		if inst then
			fall(bo)
			-- (she only has to stand there: the pack in there would have her down too in all that time)
			for _ = 1, 150 do
				local h = mira.p.Character and mira.p.Character:FindFirstChildOfClass("Humanoid")
				if h then
					h.Health = h.MaxHealth
				end
				t.wait(0.5)
			end
			check(bo.life.alive and D.of(bo.p) == nil, "nobody helps them up in time: pulled out, alive", tostring(inst.players[bo.p]))
			check(not inst.done and mira.life.alive, "and the other is still in there")
		end
	end
	-- and a Gate that isn't safe
	local tried = nil
	for id, def in D.storyDefs do
		if not def.safe and cardOf(id) and (tried == nil or id < tried) then
			tried = id
		end
	end
	local inst = tried and open(tried, false)
	if inst then
		fall(mira)
		t.wait(2)
		check(not mira.life.alive and inst.state == "lost", tried .. " is not safe: the life ends there")
	else
		check(false, "a Gate that isn't safe opens", tried)
	end
end)
