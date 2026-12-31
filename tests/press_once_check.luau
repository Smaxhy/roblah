--[[
	A PRESS THAT PRESSES ITSELF AGAIN (client/AttackBuffer):
		lune run tests/press_once_check
	A move pressed while a blow lands waits for that blow. The buffer calls a thousandth of a second "now", the body's own
	clock (client/PlayerAnim.phase) doesn't: a move let go inside that thousandth found the blow still landing and
	pressed itself again, at once, thousands deep (a stack overflow: the move was lost and the frame with it). Here:
	  1. whatever is left of the blow, the move goes off once, a frame or two later, and never deeper than the press itself and one fire
	  2. a fire that fails leaves the buffer working
	  3. presses that don't press themselves again go off as before, two in their order
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local Buffer = require("../src/client/AttackBuffer") :: any
local fails = 0
local function check(ok: any, what: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	fails += if ok then 0 else 1
end
local now = 100
Buffer._now = function()
	return now
end

-- 1. (as client/HunterLive's useAbility does it: `ends` is when the blow is over by the body's clock)
local deepest, late, lost, twice, n = 0, 0, 0, 0, 0
for _, fps in { 20, 30, 60, 144 } do
	for step = 0, 200 do
		Buffer.clear()
		local ends, done, deep = now + step * 0.0005, 0, 0
		local doneAt = nil :: number?
		local function use()
			deep += 1
			deepest = math.max(deepest, deep)
			if deep > 50 then
				deep -= 1
				return -- (it would never end)
			end
			local left = ends - now
			if left > 0 then
				local due = now + left
				Buffer.press({ action = "skill", sure = true, solo = true, ready = function()
					return due - now
				end, fire = use })
			else
				done += 1
				doneAt = doneAt or now
			end
			deep -= 1
		end
		use()
		for _ = 1, 40 do
			now += 1 / fps
			Buffer.step()
		end
		n += 1
		lost += if done == 0 then 1 else 0
		twice += if done > 1 then 1 else 0
		if doneAt then
			late = math.max(late, (doneAt - ends) * fps)
		end
	end
end
check(deepest <= 2, "a move goes off again inside itself no more than once", deepest .. " deep")
check(lost == 0 and twice == 0, string.format("%d moves pressed while a blow lands go off once each", n), lost .. " lost, " .. twice .. " twice")
check(late < 2.01, "and at most two frames after it", string.format("%.2f", late))

-- 2.
Buffer.clear()
local ok = pcall(Buffer.press, { action = "skill", ready = function()
	return 0
end, fire = function()
	error("no")
end })
local went = 0
Buffer.press({ action = "light", ready = function()
	return 0
end, fire = function()
	went += 1
end })
check(not ok and went == 1, "one that fails says so, and the next goes off at once", went)

-- 3.
Buffer.clear()
local ready, said = now + 0.2, ""
for _, a in { "light", "heavy" } do
	Buffer.press({ action = a, sure = true, ready = function()
		return ready - now
	end, fire = function()
		said ..= string.sub(a, 1, 1)
		ready = now + 0.3
	end })
end
for _ = 1, 60 do
	now += 1 / 60
	Buffer.step()
end
check(said == "lh", "two blows that wait come in their order", said)
print(if fails == 0 then "\npress_once_check: all ok" else string.format("\npress_once_check: %d FAILED", fails))
process.exit(if fails == 0 then 0 else 1)
