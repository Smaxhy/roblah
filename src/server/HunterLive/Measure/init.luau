--[[
	THE MEASURE, WALKED (Games/BitLeveling/MeasureArc has the story and the numbers). HunterLive/ClassTrial runs
	its Gates as it runs the class trials'; what is different about them is here:

		Halls     what is asked in each hall: in order, over the scales, on the ruler
		Weigher   the boss of act 1, who runs himself
		ExamHall  how the place looks (DungeonBuilder's own "examhall")
		Ledger    act 2: what is asked in its halls, and the move of yours the Clerk holds in each
		Auditor   the boss of act 2                 LedgerHall   its place ("ledgerhall")
		Kings     act 3: its halls, and the Monarch that walks with you, against you or for itself
		Plumb     the boss of act 3                 KingsWorld   the four worlds ("kw_corrow" ...)
		Kit       what act 4's three share: Twins (Long and Short), Crown (the Empty Crown), Gatewright
		End       act 5: the Measure itself (End.after: whoever writes what comes after it)
		Rules     what a risen boss has on top      StairHall    act 4's place ("stairhall")
		Even      how deep a blow goes, for a Hunter far stronger than any of these were made for

		local M = Measure.install(H)     H: ClassTrial's helpers { say, hpOf, npcs, playersAt, send, H, L, Arc }
		M.begin(inst, life)              the Gate is built: whose it is, and what their morning's choice is worth
		M.arrive(inst, life, w, entry, first)   somebody walks in: the scene, the first time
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
		auditor = require(script:WaitForChild("Auditor")).install(X),
	}
	-- (act 4, The Climb: its three, made of the same Kit; and the Measure's rules on top of a risen one)
	local Kit = require(script:WaitForChild("Kit"))
	for id, file in { twins = "Twins", crown = "Crown", gatewright = "Gatewright", finish = "End" } do
		own[id] = require(script:WaitForChild(file)).install(X, Kit)
	end
	-- (one that is nobody's story: the Night Carnival's host, met in its last show)
	own.guest = require(script.Parent:WaitForChild("CarnivalGuest")).install(X)
	-- (THE SYSTEM, under everything: server/HunterLive/Beneath)
	local beneath = X.D() and X.D().beneath
	if beneath then
		own.system = beneath.fight.install(X, Kit, beneath)
	end
	local rules = require(script:WaitForChild("Rules")).install(X, Kit)
	local Even = require(script:WaitForChild("Even")) :: any
	M.own, M.rules = own, rules
	M.halls = require(script:WaitForChild("Halls")).install(X)
	M.halls.beneath = beneath and beneath.hall
	M.weigher, M.auditor = own.weigher, own.auditor
	-- (act 3: the Monarch and its world, Kings; its boss, Plumb)
	local kings = require(script:WaitForChild("Kings")).install(X)
	X.kings, M.kings = kings, kings
	own.plumb = require(script:WaitForChild("Plumb")).install(X)
	kings.plumb = own.plumb
	for _, id in { "carry", "hang", "cut", "king" } do
		local hall = kings[id]
		M.halls[id] = { fill = hall.fill, line = hall.line, step = function(inst: any, room: any, stage: any, T: any, now: number, dt: number, left: number): boolean
			kings.walk(inst, room, now)
			return hall.step(inst, room, stage, T, now, dt, left)
		end }
	end
	-- (act 2's halls: the moment one is done, what the Clerk held in it is given back)
	local ledger = require(script:WaitForChild("Ledger")).install(X)
	M.ledger = ledger
	for _, id in { "names", "interest", "lines" } do
		local hall = ledger[id]
		M.halls[id] = {
			fill = hall.fill, line = hall.line,
			step = function(inst: any, room: any, stage: any, T: any, now: number, dt: number, left: number): boolean
				local done = hall.step(inst, room, stage, T, now, dt, left)
				if done then
					ledger.back(inst)
				else
					ledger.watch(inst, room)
				end
				return done
			end,
		}
	end

	function M.begin(inst: any, life: any)
		inst.measureHelp = X.Arc.actOf(inst.storyDef).pick(life)
	end
	-- the first time in (this life): the hall is filmed (client/MeasureScenes centre), and nothing can touch you
	-- while it is. Returns what the client is sent, or nil: a Gate like any other
	function M.arrive(inst: any, life: any, w: any, entry: any, first: any): any?
		local def = inst.story and X.Arc.gates[inst.story]
		if not (def and first and life and life.flags) then
			return nil
		end
		if def.own == "auditor" then
			return M.clerk(inst, life, w, entry, first, def)
		end
		if def.own == "plumb" then
			return kings.arrive(inst, life, w, entry, first)
		end
		if def.own == "finish" and not def.raidOf and not life.flags.te_filmed then
			-- (the last step of the stair, and who is on it: client/LastStep)
			life.flags.te_filmed = true
			if w then
				w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + 12)
			end
			local c = first.center
			local host = inst.trialLife or life
			return {
				fx = "cine", kind = "measureStep", at = { entry.X, entry.Y, entry.Z }, hall = { c.X, first.floorY or c.Y, c.Z },
				wide = first.size.X, deep = first.size.Y, high = first.height or first.H, title = inst.title, sub = "The last step", rank = inst.rank,
				who = X.Arc.last.pick(host) or X.Arc.last.pick(life) or "te_all",
			}
		end
		if def.own ~= "weigher" or life.flags.tm_filmed then
			return nil
		end
		life.flags.tm_filmed = true
		if w then
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + 14)
		end
		local c = first.center
		return {
			fx = "cine", kind = "measureCentre", at = { entry.X, entry.Y, entry.Z }, hall = { c.X, first.floorY or c.Y, c.Z },
			wide = first.size.X, deep = first.size.Y, high = first.height or first.H, title = inst.title, sub = "It has been waiting to read you", rank = inst.rank,
		}
	end
	-- act 2's: the Clerk between the shelves, who reads your moves out and crosses one through (the one it holds
	-- in the first hall: said here, so that the film and the hall mean the same)
	function M.clerk(inst: any, life: any, w: any, entry: any, first: any, def: any): any?
		if life.flags.td_filmed then
			return nil
		end
		life.flags.td_filmed = true
		if w then
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + 12)
		end
		local c = first.center
		local names, taken = ledger.read(life, def.stages[1].takes)
		return {
			fx = "cine", kind = "measureClerk", at = { entry.X, entry.Y, entry.Z }, hall = { c.X, first.floorY or c.Y, c.Z },
			wide = first.size.X, deep = first.size.Y, high = first.height or first.H, title = inst.title, sub = "It has you in writing", rank = inst.rank,
			moves = names, taken = taken,
		}
	end
	-- a move was used (Dungeon D.noteCast): one of them writes that down
	function M.cast(inst: any, player: Player, ab: any)
		local boss = inst.boss
		if inst.storyDef and inst.storyDef.act == 3 then
			kings.cast(inst, player)
		end
		if M.owns(boss) and own[boss.own].cast then
			own[boss.own].cast(inst, boss, player, ab)
		end
	end
	function M.owns(boss: any): boolean
		return boss ~= nil and boss.own ~= nil and own[boss.own] ~= nil
	end
	function M.boss(inst: any, room: any, boss: any)
		own[boss.own].boss(inst, room, boss)
		rules.boss(inst, room, boss)
		if boss.own ~= "system" and boss.own ~= "guest" and boss.m then
			Even.hold(boss.m, function(): number
				return #X.H.standing(inst)
			end, X.H.guardHit)
		end
	end
	function M.step(inst: any, room: any, boss: any, now: number)
		own[boss.own].step(inst, room, boss, now)
		rules.step(inst, room, boss, now)
	end
	function M.line(inst: any): string?
		local boss = inst.boss
		return if M.owns(boss) then own[boss.own].line(inst, boss) else nil
	end
	-- (he is down, or everybody is out: nobody is left hanging in a pan)
	function M.free(inst: any)
		local boss = inst.boss
		if inst.measureHands then
			ledger.release(inst)
		end
		if inst.storyDef and inst.storyDef.act == 3 then
			kings.free(inst)
		end
		if M.owns(boss) then
			own[boss.own].free(inst, boss)
			rules.free(boss)
		end
	end
	return M
end

return Measure
