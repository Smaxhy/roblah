--[[
	A PRESS THAT ISN'T LOST (BitLeveling, client): an attack pressed while the last blow is still
	being made is kept and goes off the frame that blow is over, so a string runs on from its
	presses and never swallows one. Two wait at the most, in order: a quick "left, right" is both.

		AttackBuffer.press(o) -> boolean    o = { action, ready = function() -> seconds, fire = function(),
		                                    sure = true: pressed in its window (never dropped for being
		                                    early, however slow the weapon), solo = true: clears the rest }
		                                    true: it went off now; false: it is kept
		AttackBuffer.step()                 every frame (client/HunterLive)
		AttackBuffer.clear()                a guard, a fall, a stun: the kept press is dropped
		AttackBuffer.HOLD                   how long a press outside its window is kept, seconds
]]
local AttackBuffer = {}

AttackBuffer.HOLD = 0.6
AttackBuffer.SURE = 1.8 -- (longer than any weapon's slowest recovery)
AttackBuffer._now = os.clock -- (tests move it)
local line: { any } = {} -- (what is waiting: two at the most, so a quick "left, right" is both)

function AttackBuffer.press(o: any): boolean
	if o.solo then
		table.clear(line) -- (a dodge or a move: whatever blows were waiting are not wanted now)
	end
	local ok, wait = pcall(o.ready)
	if #line == 0 and (not ok or (tonumber(wait) or 0) <= 0.001) then
		o.fire()
		return true
	end
	local last = line[#line]
	local new = { o = o, at = AttackBuffer._now() }
	if last and (last.o.action == o.action or #line >= 2) then
		line[#line] = new
	else
		table.insert(line, new)
	end
	return false
end

function AttackBuffer.step(): boolean
	local k = line[1]
	if not k then
		return false
	end
	local ok, wait = pcall(k.o.ready)
	if not ok then
		table.remove(line, 1)
		return false
	end
	if (tonumber(wait) or 0) <= 0.001 then
		table.remove(line, 1)
		if line[1] then
			line[1].at = AttackBuffer._now()
		end
		k.o.fire()
		return true
	end
	-- (kept no longer than HOLD, unless it is due in the next breath)
	if AttackBuffer._now() - k.at > (if k.o.sure then AttackBuffer.SURE else AttackBuffer.HOLD) and wait > 0.06 then
		table.remove(line, 1)
	end
	return false
end

function AttackBuffer.kept(): string?
	return line[1] and line[1].o.action
end
function AttackBuffer.clear()
	table.clear(line)
end

return AttackBuffer
