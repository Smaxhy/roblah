--[[
	ONE PURSE FOR WHAT IS BUILT WHILE YOU PLAY (each client). The character's meshes, the city's, the weapons', the
	monsters', the effects' pictures and the dressing each kept to a few thousandths of a second a frame, and all at
	once (the first minutes, or a walk into a new street) that was some 19 of the 16.7 a frame has. They share now:
	alone each gets what it asks for, together at most TOTAL, by what each asks. A weapon and a monster you look
	at come first: the city and the effects' pictures make do with REST while one of those is being made.

		FramePurse.share("world", 0.002) -> seconds this one may work in this frame
		FramePurse.hurry(8)              -- for so many seconds (a Gate's loading: its monsters are waited for)
		FramePurse.rush = 3              -- (behind the loading screen: nothing else moves)
]]
local FramePurse = {}
FramePurse.TOTAL = 0.005 -- seconds a frame, for all of them together
FramePurse.REST = 0.0015 -- what the others share while FIRST has work
FramePurse.FIRST = { arms = true, monster = true, monsters = true }
FramePurse.LEAST = 0.0004 -- (nobody stands still)
FramePurse.rush = 1

local AGO = 0.25 -- (who hasn't asked for this long has nothing to build)
local wants: { [string]: number } = {}
local asked: { [string]: number } = {}
local sum, first, summed = 0, 0, -1
local hurryTill = -1
function FramePurse.hurry(seconds: number, now: number?)
	hurryTill = math.max(hurryTill, (now or os.clock()) + seconds)
end

function FramePurse.share(who: string, want: number, now: number?): number
	local t = now or os.clock()
	if asked[who] == nil or wants[who] ~= want or t - asked[who] > AGO then
		summed = -1
	end
	wants[who], asked[who] = want, t
	-- (asked in the middle of a build, many times a frame: added up again only now and then)
	if t - summed > 0.05 or t < summed then
		sum, first, summed = 0, 0, t
		for k, at in asked do
			if t - at > AGO then
				asked[k], wants[k] = nil, nil
			elseif FramePurse.FIRST[k] then
				first += wants[k]
			else
				sum += wants[k]
			end
		end
	end
	local times = math.max(FramePurse.rush, if t < hurryTill then 2.5 else 1)
	local all, of = FramePurse.TOTAL * times, first
	if not FramePurse.FIRST[who] then
		of = sum
		all = if first > 0 then math.max(FramePurse.REST * times, all - first) else all
	end
	return if of <= all then want else math.max(FramePurse.LEAST, want * all / of)
end

return FramePurse
