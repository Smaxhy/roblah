--[[
	A SLIP IN A GATE IS NOT THE END OF A LIFE (server/HunterLive/DungeonFall).
		lune run tests/slip_check
	Somebody steps off the floor: they stand where they last stood, a little Health gone. For a while the
	server told of it with "fell", the word for the end of a life, so everybody in the Gate got the black
	YOU DIED screen (client/UI/FellScreen) for one slip. Two Hunters in a Gate; one of them slips.
]]
local Rig = require("./work_rig")
local GateRig = require("./gate_rig")

Rig.run("slip_check", { maxSeconds = 1500, hunters = { { "Mina", 501, 3, "fighter" }, { "Kai", 502, 3, "healer" } } }, function(t)
	local D = t.S.HunterLive.dungeons
	local V3 = t.Vector3
	local R = GateRig(t)
	local mina, kai = t.who[1], t.who[2]
	D.forceLayout, D.forceGoal = "linear", "clear"
	local inst = R.start(mina, { kai })
	if not inst then
		return
	end
	local L = inst.rooms[1].layout
	t.put(mina.p, L.near + V3.new(0, 3, -6))
	t.wait(1)
	local hum = mina.p.Character:FindFirstChildOfClass("Humanoid")
	hum.Health = hum.MaxHealth
	local since = t.mark()
	t.put(mina.p, V3.new(L.center.X + L.size.X + 60, L.floorY - 40, L.center.Z))
	t.wait(1.2)
	local at = mina.p.Character.HumanoidRootPart.CFrame.Position
	t.check(at.Y > L.floorY and math.abs(at.X - L.center.X) < L.size.X, "she stands in the hall again", tostring(at))
	t.check(mina.life.alive and hum.Health >= hum.MaxHealth * 0.5, "alive, with most of her Health", string.format("%.0f%%", 100 * hum.Health / hum.MaxHealth))
	for _, w in { mina, kai } do
		local ends = 0
		for _, d in t.pushesTo(w.p, since) do
			if type(d) == "table" and d.fx == "fell" then
				ends += 1
			end
		end
		t.check(ends == 0, w.life.first .. " isn't shown the end of a life for it", ends)
	end
end)
