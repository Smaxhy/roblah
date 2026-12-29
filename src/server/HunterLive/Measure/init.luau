--[[
	THE MEASURE, WALKED (Games/BitLeveling/MeasureArc has the story and the numbers). HunterLive/ClassTrial runs
	its Gates as it runs the class trials'; what is different about them is here:

		Halls     what is asked in each hall: in order, over the scales, on the ruler
		Weigher   the boss of act 1, who runs himself
		ExamHall  how the place looks (DungeonBuilder's own "examhall")

		local M = Measure.install(H)     H: ClassTrial's helpers { say, hpOf, npcs, playersAt, send, H, L, Arc }
		M.begin(inst, life)              the Gate is built: whose it is, and what their morning's choice is worth
		M.halls[goal]                    { fill, step, line }, as server/HunterLive/TrialHalls'
		M.boss(inst, room, boss)         he has come out        M.step(inst, room, boss, now)   every step after
		M.owns(boss) -> bool             does this one run itself?     M.line(inst) -> string   the line at the top
	A boss of these fought by itself (the mod menu's rows) works the same: nothing here needs the story.
]]
local Measure = {}

function Measure.install(X: any): any
	local M: any = {}
	local own: { [string]: any } = {
		weigher = require(script:WaitForChild("Weigher")).install(X),
	}
	M.halls = require(script:WaitForChild("Halls")).install(X)
	M.weigher = own.weigher

	function M.begin(inst: any, life: any)
		inst.measureHelp = X.Arc.pick(life)
	end
	function M.owns(boss: any): boolean
		return boss ~= nil and boss.own ~= nil and own[boss.own] ~= nil
	end
	function M.boss(inst: any, room: any, boss: any)
		own[boss.own].boss(inst, room, boss)
	end
	function M.step(inst: any, room: any, boss: any, now: number)
		own[boss.own].step(inst, room, boss, now)
	end
	function M.line(inst: any): string?
		local boss = inst.boss
		return if M.owns(boss) then own[boss.own].line(inst, boss) else nil
	end
	-- (he is down, or everybody is out: nobody is left hanging in a pan)
	function M.free(inst: any)
		local boss = inst.boss
		if M.owns(boss) then
			own[boss.own].free(inst, boss)
		end
	end
	return M
end

return Measure
