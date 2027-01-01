--[[
	NOBODY IS THROUGH WITH ONE OF THESE IN A MINUTE. The Measure's bosses were made for the best there was before THE
	SYSTEM's weapons (Hunter/Measure/Arms) and for a crown's form. Up to `from` a second for each Hunter there, a blow
	goes as deep as it is; past it less and less, so that stronger is always quicker, and never by much. THE SYSTEM's own
	fight does the same in its own way (Beneath/Fight.TUNE.even).

		Even.hold(m, people, under)      m: the boss; people() -> how many are at it; under: H.guardHit, if it has no guard
		Even.share(rate) -> 0..1         how much of a blow goes in, for whoever does `rate` a second
	tests/measure_act5_check part=pace holds the last of them to two minutes.
]]
local Even = {}

Even.TUNE = {
	from = 180000, -- (a second: a little over what the best-dressed Mage did in all of a fight without them)
	curve = 0.8, -- (ten times as hard is over one and a half times as quick)
	over = 45, -- (seconds it goes by: a form that has just come is still felt)
	sure = 4, -- (and not before it has seen them strike for so long)
}

function Even.share(rate: number): number
	local T = Even.TUNE
	return if rate <= T.from then 1 else (T.from / rate) ^ T.curve
end
function Even.hold(m: any, people: () -> number, under: any)
	local T = Even.TUNE
	local base = m.guard or under
	local sum, secs, last = 0, 0, os.clock()
	m.guard = function(x: any, amount: number, crit: boolean?, life: any): (number, boolean?)
		local now = os.clock()
		local dt = now - last
		last = now
		if dt < 3 then
			-- (only while they are at it)
			local k = math.exp(-dt / T.over)
			sum, secs = sum * k, secs * k + dt
		end
		sum += amount
		local k = 1
		if secs > T.sure then
			k = Even.share(sum / secs / math.max(1, people()))
			k = 1 + (k - 1) * math.min(1, (secs - T.sure) / 6)
		end
		return base(x, amount * k, crit, life)
	end
end

return Even
