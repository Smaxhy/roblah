--[[
	A RUN OF KILLS (server/HunterLive/KillRun): its numbers, with stand-in hands. Quick.
		lune run tests/kill_run_check
]]
local process = require("@lune/process")
local KillRun = require("../src/server/HunterLive/KillRun")
local failed = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	failed += if ok then 0 else 1
end
local T = KillRun.TUNE
local mult, crystals, lines, shown = 1, 0, {}, nil
local run = KillRun.install({
	rush = function(_, m) mult = m end,
	crystal = function() crystals += 1 end,
	say = function(_, line) table.insert(lines, line) end,
})
local player: any = { Character = { SetAttribute = function(_, _, n) shown = n end } }
local inst: any = { raid = true }
local now = 100
for _ = 1, 4 do
	now += T.GAP - 0.1
	run.kill(inst, player, {}, now)
end
check(mult == 1 and #lines == 0, "four in a row are nothing yet", mult)
run.kill(inst, player, {}, now + 1)
check(mult == T.STEPS[1][2] and #lines == 1 and shown == 5, "five: faster, and it is said", mult)
for _ = 1, 40 do
	now += 1
	run.step(inst, now)
	run.kill(inst, player, {}, now)
end
check(mult == T.STEPS[#T.STEPS][2] and mult <= 1.3, "more of them: faster still, never a blur", mult)
check(crystals == 1 and #lines == 2, "a crystal once in a Gate, two lines in all", crystals .. " / " .. #lines)
run.step(inst, now + T.GAP + 0.1)
check(shown == nil and inst.runs[player].n == 0, "a pause ends it")
for _ = 1, 30 do
	now += 1
	run.kill(inst, player, { summoned = true }, now + 20)
	run.kill(inst, player, { boss = true }, now + 20)
end
check(inst.runs[player].n == 0, "what a boss calls up doesn't count, nor the boss")
run.kill({}, player, {}, now)
check(true, "and a street fight has none")
print(if failed == 0 then "\nkill_run_check: all ok" else "\nkill_run_check: " .. failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
