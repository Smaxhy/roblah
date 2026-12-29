--[[
	THE INVASION RUNS IN ORDER, AND NOBODY IS THROWN INTO IT (server/HunterLive/Arcs).
		lune run tests/arc_stages_check
	The call moves nobody; each front runs wave 1, 2, 3 and only then its general; nothing is put on
	top of a Hunter standing where a wave comes in. (The islands' own order: island_arcs_check.)
]]
local Rig = require("./work_rig")

Rig.run("arc_stages_check", { hunters = { { "Hana", 501, 4, "fighter" }, { "Jun", 502, 3, "healer" }, { "Ari", 503, 3, "mage" } }, maxSeconds = 9000 }, function(t)
	local check, W, S = t.check, t.W, t.S
	local hana, jun, ari = t.who[1], t.who[2], t.who[3]
	local A = S.HunterLive.arcs
	local E = S.HunterLive.events
	local Vector3 = t.Vector3
	for _, w in t.who do
		t.walk(w)
	end
	local function flat(a: any, b: any): number
		return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local where0 = {}
	print("the Old Crowns")
	local IV = W.INVASION
	for _, x in t.who do
		where0[x] = t.rootPos(x.p)
	end
	local m3 = t.mark()
	local iv = A.invasion.start({ rank = 3, warn = 6 })
	check(iv ~= nil and iv.phase == "warn", "a herald in the plaza")
	if not iv then
		return
	end
	t.wait(2)
	local c3 = t.fxTo(hana.p, "arcCall", m3)
	check(#c3 == 1 and c3[1].arcCall.join == nil and string.find(c3[1].arcCall.how, "DEFEND CITY", 1, true), "the call tells the plan and takes nobody anywhere")
	local moved3 = false
	for _, x in t.who do
		if flat(t.rootPos(x.p), where0[x]) > 2 then
			moved3 = true
		end
	end
	check(not moved3, "nobody is moved")
	-- Hana stands where a wave comes in, at the first front
	local f = iv.fronts[1]
	t.put(hana.p, f.pos + Vector3.new(34, 3, 0))
	local generalEarly, onHana = false, 0
	local seen3 = {}
	for _ = 1, 400 do
		if f.state ~= "waiting" and f.state ~= "waves" and f.state ~= "general" then
			break
		end
		for _, m in f.monsters do
			if not seen3[m] then
				seen3[m] = true
				local root = m.model.PrimaryPart
				if root and flat(root.CFrame.Position, t.rootPos(hana.p)) < A.SAFE.hunter - 1 then
					onHana += 1
				end
			end
			if m.boss and f.wave < IV.waves then
				generalEarly = true
			end
		end
		if f.state == "general" and f.general then
			f.general.hum.Health = 0
		else
			for _, m in f.monsters do
				if m.hum.Health > 0 and not m.boss then
					m.hum.Health = 0
				end
			end
		end
		t.wait(1)
	end
	check(table.concat(f.stageLog or {}, ",") == "wave1,wave2,wave3,general", "a front runs wave 1, 2, 3 and only then its general", table.concat(f.stageLog or {}, ","))
	check(not generalEarly, "no general before the third wave is broken")
	check(onHana == 0, "nothing came in on top of the Hunter standing there", onHana)
	check(f.state == "held", "the general falls: the front is held", f.state)
	E.finish(iv, "over")
	t.wait(3)
end)
