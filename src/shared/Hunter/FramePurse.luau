--[[
	ONE PURSE FOR WHAT IS BUILT WHILE YOU PLAY (each client). The character's meshes, the city's, the weapons', the
	monsters', the effects' pictures and the dressing each kept to a few thousandths of a second a frame, and all at
	once (the first minutes, or a walk into a new street) that was some 19 of the 16.7 a frame has. They share now:
	alone each gets what it asks for, together at most TOTAL, by what each asks.

		FramePurse.share("world", 0.002) -> seconds this one may work in this frame
		FramePurse.rush = 3              -- (behind the loading screen: nothing else moves)
]]
local FramePurse = {}
FramePurse.TOTAL = 0.005 -- seconds a frame, for all of them together
FramePurse.LEAST = 0.0004 -- (nobody stands still)
FramePurse.rush = 1

local AGO = 0.25 -- (who hasn't asked for this long has nothing to build)
local wants: { [string]: number } = {}
local asked: { [string]: number } = {}
local sum, summed = 0, -1

function FramePurse.share(who: string, want: number, now: number?): number
	local t = now or os.clock()
	if asked[who] == nil or wants[who] ~= want or t - asked[who] > AGO then
		summed = -1
	end
	wants[who], asked[who] = want, t
	-- (asked in the middle of a build, many times a frame: added up again only now and then)
	if t - summed > 0.05 or t < summed then
		sum, summed = 0, t
		for k, at in asked do
			if t - at > AGO then
				asked[k], wants[k] = nil, nil
			else
				sum += wants[k]
			end
		end
	end
	local all = FramePurse.TOTAL * FramePurse.rush
	return if sum <= all then want else math.max(FramePurse.LEAST, want * all / sum)
end

return FramePurse
