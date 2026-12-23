--[[
	A PRESS THAT ISN'T LOST (BitLeveling, client): an attack pressed while the last blow is still
	being made is kept for a moment and goes off the frame that blow is over, so a chain runs on
	from quick presses and never swallows one. The newest press is the one kept.

		AttackBuffer.press(o) -> boolean    o = { action, ready = function() -> seconds, fire = function() }
		                                    true: it went off now; false: it is kept
		AttackBuffer.step()                 every frame (client/HunterLive)
		AttackBuffer.clear()                a guard, a fall, a stun: the kept press is dropped
		AttackBuffer.HOLD                   how long a press is kept, seconds
]]
local AttackBuffer = {}

AttackBuffer.HOLD = 0.42
AttackBuffer._now = os.clock -- (tests move it)
local kept: any = nil

function AttackBuffer.press(o: any): boolean
	local ok, wait = pcall(o.ready)
	if not ok or (tonumber(wait) or 0) <= 0.001 then
		kept = nil
		o.fire()
		return true
	end
	kept = { o = o, at = AttackBuffer._now() }
	return false
end

function AttackBuffer.step(): boolean
	local k = kept
	if not k then
		return false
	end
	local ok, wait = pcall(k.o.ready)
	if not ok then
		kept = nil
		return false
	end
	if (tonumber(wait) or 0) <= 0.001 then
		kept = nil
		k.o.fire()
		return true
	end
	-- (kept no longer than HOLD, unless it is due in the next breath)
	if AttackBuffer._now() - k.at > AttackBuffer.HOLD and wait > 0.06 then
		kept = nil
	end
	return false
end

function AttackBuffer.kept(): string?
	return kept and kept.o.action
end
function AttackBuffer.clear()
	kept = nil
end

return AttackBuffer
