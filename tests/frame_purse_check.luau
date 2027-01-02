-- WHAT IS BUILT AT ONCE SHARES ONE FRAME (Hunter/FramePurse): lune run tests/frame_purse_check
local process = require("@lune/process")
local Purse = require("../src/shared/Hunter/FramePurse")
local failed = 0
local function check(ok: boolean, what: string)
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	failed += if ok then 0 else 1
end
-- what each of them asks for while the first minutes' models are made
local WANT = { kit = 0.004, world = 0.002, arms = 0.0025, monster = 0.003, pictures = 0.006, dresser = 0.0016 }
local function frame(t: number, who: { [string]: number }): (number, { [string]: number })
	local all, got = 0, {}
	for k, want in who do
		got[k] = Purse.share(k, want, t)
	end
	for k, want in who do -- (asked again in the middle of the work)
		got[k] = Purse.share(k, want, t + 0.001)
		all += got[k]
	end
	return all, got
end
local before = 0
for _, w in WANT do
	before += w
end
local all, got = frame(10, WANT)
check(all <= 0.0072, string.format("all six at once: %.1f ms of a frame asked for, %.1f given", before * 1000, all * 1000))
local least = math.huge
for _, g in got do
	least = math.min(least, g)
end
check(least >= Purse.LEAST, string.format("nobody stands still (the least: %.2f ms)", least * 1000))
check(got.arms + got.monster >= Purse.TOTAL * 0.9 and got.monster > got.kit * 3, string.format("your weapon and the monsters come first (%.1f ms of them)", (got.arms + got.monster) * 1000))
local one = frame(20, { arms = 0.0025 })
check(one == 0.0025, "one alone gets all it asks for")
Purse.rush = 4
check(math.abs(frame(30, WANT) - before) < 1e-6, "behind the loading screen nobody is held back")
Purse.rush = 1
Purse.hurry(8, 40)
check(frame(41, { monster = 0.003, monsters = 0.004, arms = 0.0025 }) > 0.0094, "into a Gate its monsters are made at full speed")
print(if failed == 0 then "all good" else failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
