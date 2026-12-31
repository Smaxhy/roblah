--[[
	A PRESS THAT ISN'T LOST (BitLeveling, client): an attack pressed while the last blow is still
	being made is kept and goes off the frame that blow is over, so a string runs on from its
	presses and never swallows one. Two wait at the most, in order (three when the last is the heavy
	that ends it): a quick "left, left, right" is all three.

		AttackBuffer.press(o) -> boolean    o = { action, ready = function() -> seconds, fire = function(),
		                                    sure = true: pressed in its window (never dropped for being
		                                    early, however slow the weapon), mash = true: only the newest of
		                                    these waits, solo = true: clears the rest }
		                                    true: it went off now; false: it is kept
		AttackBuffer.step()                 every frame (client/HunterLive)
		AttackBuffer.clear()                a guard, a fall, a stun: the kept press is dropped
		AttackBuffer.HOLD                   how long a press outside its window is kept, seconds
]]
local AttackBuffer = {}

AttackBuffer.HOLD = 0.6
AttackBuffer.APART = 0.09 -- (closer than this is one click that bounced)
AttackBuffer.SURE = 1.8 -- (longer than any weapon's slowest recovery)
AttackBuffer._now = os.clock -- (tests move it)
local line: { any } = {} -- (what is waiting: two at the most, so a quick "left, right" is both)

-- (ONE a frame: what goes off may find that the blow before it still has a hair's breadth to go, and press
-- itself again. That is kept for the next frame. It used to go off at once, and find the same again, thousands
-- deep, until the engine gave up: the move was lost, and the rest of that frame with it)
local firing = false
local function go(o: any)
	firing = true
	local ok, err = pcall(o.fire)
	firing = false
	if not ok then
		error(err, 0)
	end
end

function AttackBuffer.press(o: any): boolean
	if o.solo then
		table.clear(line) -- (a dodge or a move: whatever blows were waiting are not wanted now)
	end
	local ok, wait = pcall(o.ready)
	if #line == 0 and not firing and (not ok or (tonumber(wait) or 0) <= 0.001) then
		go(o)
		return true
	end
	local last = line[#line]
	local new = { o = o, at = AttackBuffer._now() }
	-- (two quick clicks of the same button are two blows, not one said twice: "left, left, left" done fast
	-- used to lose its last. While you are mashing only the newest counts, so it stops when you stop. The
	-- heavy that ends a string may wait behind two)
	local twice = last ~= nil and last.o.action == o.action and (o.mash == true or new.at - last.at < AttackBuffer.APART)
	local full = #line >= (if o.action == "heavy" and last and last.o.action ~= "heavy" then 3 else 2)
	if last and (twice or full) then
		line[#line] = new
	else
		table.insert(line, new)
	end
	return false
end

function AttackBuffer.step(): boolean
	firing = false -- (whatever is still waiting inside its own fire doesn't hold up the next frame)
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
			line[1].o.sure = true -- (its turn is next: however slow this weapon is, it comes)
		end
		go(k.o)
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
