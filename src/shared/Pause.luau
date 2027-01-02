--[[
	THE SERVER'S START GIVES WAY. Roblox kills a script that works about ten seconds without a pause, and
	nothing says so to the players: the server never answers, and the title has no menu. The start (the
	cards, the rules, the city) is eight seconds of work on a quick computer, in one go. It is done in
	bites now: whoever has a long list calls Pause.give() between two things.

		Pause.on      only while the server starts (Install.server turns it on, server/init off again):
		              anywhere else, on a player's computer or in a check, give() does nothing
		Pause.BITE    seconds of work between two pauses
		Pause.force   (tests/start_safe_check) a pause every so many calls, whatever the clock says
]]

local Pause = {}

Pause.on = false
Pause.BITE = 0.1
Pause.force = nil :: number?
Pause.taken = 0

local from = os.clock()
local calls = 0

function Pause.start()
	Pause.on, from, calls = true, os.clock(), 0
end

function Pause.give()
	if not Pause.on then
		return
	end
	calls += 1
	local due = if Pause.force then calls % Pause.force == 0 else os.clock() - from >= Pause.BITE
	if due and coroutine.isyieldable() then
		Pause.taken += 1
		task.wait()
		from = os.clock()
	end
end

return Pause
