-- Cover the Team sheet, entering the Tower from a life and dropping back
-- out without leaving a live close button or shade over the next view.
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local device = process.args[1] or "pc"
local h = Rig.boot(device, { pack = "BitLeveling" })
local finished = false
Rig.run(h, function()
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then continue end
		pcall(h.dismissDaily)
		pcall(s.run, h)
		h.wait(s.settle or 0.6)
		if s.name == "hud" then break end
	end
	h.waitFor(function() return h.state.life and h.state.life.alive end, 30, "birth")
	h.wait(2)
	pcall(h.dismissDaily)
	h.admin({ op = "stat", stat = "age", value = 24 })
	h.admin({ op = "rank", rank = 1 })
	h.clearPending()
	h.closeSheets()
	local me = next(h.S.sessions)
	local life = h.S.sessions[me].profile.Data.life
	life.pending, life.queue = nil, {}
	local HL = h.require(h.clientRoot.HunterLive)
	h.vtask.spawn(function() HL.start() end)
	h.wait(1.5)
	h.actions.openCrew()
	h.wait(1)
	local button = assert(h.find("TowerSolo"), "no Tower button in the Team sheet")
	assert(h.visible(button) and button.AbsoluteSize.X > 0 and button.AbsoluteSize.Y >= 36, "solo button hidden or too small")
	assert(h.press("TowerSolo"), "could not tap TowerSolo")
	local D = h.S.HunterLive.dungeons
	h.waitFor(function() return HL.walking and D.of(me) ~= nil end, 20, "never entered the Tower")
	h.wait(1)
	assert(D.of(me).tower.floor == 1 and not h.has("TowerSolo"), "the sheet stayed up over the floor")
	D.leave(me)
	h.wait(2)
	assert(not HL.walking and not D.of(me) and not h.has("TowerSolo"), "could not leave")
	h.actions.openCrew()
	h.wait(1)
	assert(h.has("TowerSolo"), "could not reopen Team")
	h.closeSheets()
	h.wait(0.5)
	assert(not h.has("TowerSolo"), "sheet stayed up")
	h.actions.openCrew()
	h.wait(1)
	assert(h.press("WeeklyGate"), "missing Weekly Gate action")
	h.waitFor(function() return HL.walking and D.of(me) ~= nil end, 20, "never entered the weekly challenge")
	h.wait(1)
	assert(D.of(me).tower.weekly and not h.has("WeeklyGate"), "weekly action left a sheet")
	D.leave(me)
	h.wait(2)
	assert(not HL.walking and not D.of(me), "could not exit the weekly challenge")
	finished = true
end)
assert(finished, "tower_ui_check did not finish")
print("tower_ui_check: " .. device .. " ok")
