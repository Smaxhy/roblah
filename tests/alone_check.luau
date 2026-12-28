--[[
	ALONE IN A GATE (server/HunterLive/Dungeon, `finish`).
		lune run tests/alone_check
	Through it with nobody beside you: it is kept, and your way of life grows by it (BitLeveling/Ways, "alone").
	Beaten in it with nobody to help you up: YOU DIED first, then the life's own end. For a while neither
	happened: the first counted a table by its length, the second waited for a list nobody filled.
]]
local Rig = require("./work_rig")
local GateRig = require("./gate_rig")
Rig.run("alone_check", { maxSeconds = 1500, hunters = { { "Mina", 501, 3, "fighter" }, { "Kai", 502, 3, "healer" } } }, function(t)
	local D = t.S.HunterLive.dungeons
	local R = GateRig(t)
	local mina = t.who[1]
	D.forceLayout, D.forceGoal = "linear", "clear"
	local deeds = {}
	local ways = t.sim.pack.ways
	local was = ways.deed
	ways.deed = function(life, key)
		table.insert(deeds, key)
		return was(life, key)
	end
	-- alone, and through it
	local inst = R.start(mina, {})
	t.check(R.toEnd(inst, { mina }) and inst.state == "won", "alone, and through the Gate", inst.state)
	t.wait(2)
	t.check(table.find(deeds, "alone") ~= nil, "it is kept that she did it alone", table.concat(deeds, ","))
	R.home(inst, { mina })
	local function fall(w: any)
		D.onDown(w.p)
	end
	-- alone, and beaten in it
	local two = R.start(mina, {})
	local since = t.mark()
	t.wait(3)
	fall(mina)
	for _ = 1, 80 do
		if not mina.life.alive then break end
		t.wait(0.5)
	end
	t.wait(3)
	local seen = {}
	for _, d in t.pushesTo(mina.p, since) do
		if type(d) == "table" then
			if d.fx == "fell" then table.insert(seen, "fell:" .. tostring(d.kind or "end")) end
			if d.dungeonDone then table.insert(seen, "done") end
			if d.ended or d.death or d.dead then table.insert(seen, "end") end
		end
	end
	t.check(not mina.life.alive, "alone, she falls, and the life ends", two.state)
	t.check(table.find(seen, "fell:end") ~= nil, "she sees YOU DIED", table.concat(seen, ","))
end)
