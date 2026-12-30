--[[
	A RUN OF KILLS (server/HunterLive/Dungeon, every walked raid Gate). Put them down one after another,
	each within GAP seconds of the last, and you run faster (STEPS). GAP is long enough to carry the run
	through the door into the next hall if you keep going, and that is what it is for: PAY in a row
	leaves a crystal, once in a Gate for each Hunter. Stopping costs nothing: the count starts again.

		local Run = KillRun.install(X)
			X = { rush(player, mult, secs), crystal(inst, player, m), say(player, line) }
		Run.kill(inst, player, m, now)   Run.step(inst, now)

	The count is on the character ("KillRun"), for whatever wants to draw it.
]]
local KillRun = {}
KillRun.TUNE = {
	GAP = 6,
	STEPS = { { 5, 1.1 }, { 10, 1.18 }, { 16, 1.25 } },
	PAY = 20,
}

function KillRun.install(X: any): any
	local T = KillRun.TUNE
	local H: any = {}
	local function count(player: Player, n: number?)
		pcall(function()
			(player.Character :: any):SetAttribute("KillRun", n)
		end)
	end
	function H.kill(inst: any, player: Player, m: any?, now: number)
		-- (what a boss calls up doesn't count: it could be kept calling)
		if not inst.raid or (m and (m.summoned or m.boss)) then
			return
		end
		inst.runs = inst.runs or {}
		local run = inst.runs[player] or { n = 0, at = -1e9, told = 0 }
		inst.runs[player] = run
		run.n = if now - run.at <= T.GAP then run.n + 1 else 1
		run.at = now
		local step = 0
		for i, s in T.STEPS do
			step = if run.n >= s[1] then i else step
		end
		if step > 0 then
			X.rush(player, T.STEPS[step][2], T.GAP)
			-- (in a life's first Gate the feet say it themselves: one new thing at a time, DungeonFirst.FROM)
			if run.told < 1 and inst.fresh ~= 1 then
				run.told = 1
				X.say(player, string.format("%d in a row! You run faster while it lasts.", run.n))
			end
		end
		count(player, run.n)
		if run.n >= T.PAY and not run.paid then
			run.paid = true
			X.crystal(inst, player, m)
			if inst.fresh ~= 1 then
				X.say(player, string.format("%d in a row! A crystal for it.", run.n))
			end
		end
	end
	function H.step(inst: any, now: number)
		for player, run in inst.runs or {} do
			if run.n > 0 and now - run.at > T.GAP then
				run.n = 0
				count(player, nil)
			end
		end
	end
	return H
end

return KillRun
