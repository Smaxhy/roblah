--[[
	THE FIGHT WITH THE SYSTEM (own = "system": server/HunterLive/Measure runs it like the others that run themselves).
	docs/DUNGEON_BENEATH.md says what it is. This file is its frame.

		local W = Fight.install(X, B)       X: ClassTrial's helpers, as Measure's. B: server/HunterLive/Beneath
		W.boss(inst, room, boss)   W.step(inst, room, boss, now)   W.line(inst, boss)   W.free(inst, boss)
]]
local Fight = {}
local V3 = Vector3.new

function Fight.install(X: any, Kit: any, B: any): any
	local W: any = {}
	local K = Kit.new(X, "SysDoes", { most = { blow = 0.4 }, share = { blow = 2 }, keep = { 0, 0, 0 } })
	function W.boss(inst: any, room: any, boss: any)
		local g = K.stand(room, boss, "system")
		boss.system = g
		g.m.model:AddTag("TheSystem")
		g.m.model:SetAttribute("SysForm", "combat")
		g.m.model:SetAttribute("SysAct", "idle")
	end
	function W.step(_inst: any, _room: any, _boss: any, _now: number) end
	function W.line(_inst: any, _boss: any): string?
		return "Bring it down"
	end
	function W.free(inst: any, boss: any)
		K.sweep(boss.system)
		B.pull(inst, 0, 0)
	end
	return W
end

return Fight
