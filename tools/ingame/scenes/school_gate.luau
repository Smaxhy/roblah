-- Something for somebody at school, in an E-rank's Gate (Games/BitLeveling/AfterSchool, server/HunterLive/AfterSchool), as a
-- player has it: asked for before they walk in. STORY=band|soup|paper|dare, N=1|2 which of the two first answers.
-- The first hall that has one is walked through: what is seen from the way, then up to it. A picture or a pepper: the boss's hall.
local process = require("@lune/process")
local env = process.env
local story, n = env.STORY or "band", tonumber(env.N) or 1
local boss = story == "paper" or (story == "soup" and n == 2)
local one: any, inst: any = nil, nil
local function to(): any
	return one and one.at
end
return {
	seconds = 24, seed = 21,
	hunter = { first = "Remy", class = "fighter", preset = "start", age = 13 },
	place = { gate = { rank = 1, layout = "linear" }, setup = function(K: any)
		local sim, life = K.S.sim, K.life
		local X, D = sim.pack.afterSchool, K.HL.dungeons
		inst = D.of(K.me)
		life.asch = { s = story, step = 1, ans = { n }, res = {}, done = {}, ask = table.clone(X.STORIES[story].asks[1][n]) }
		D.school.enters(inst, K.me)
		for i = 1, #inst.rooms do
			if i > 1 then
				if boss then
					K.h.admin({ op = "gateBoss" })
				else
					K.h.admin({ op = "gateNext" })
				end
				K.h.wait(1)
			elseif inst.rooms[1].state ~= "wait" then
				D.school.wake(inst, inst.rooms[1])
			end
			local w = inst.school[K.me]
			one = w.things[1]
			if one or (boss and i > 1) then
				break
			end
		end
		print("  hall " .. inst.at .. " of " .. #inst.rooms .. ", " .. (if one then one.what .. " at " .. tostring(one.at) else "nothing here"))
		if story == "paper" then
			inst.boss.m.hum.MaxHealth *= 30
			inst.boss.m.hum.Health = inst.boss.m.hum.MaxHealth
		end
	end },
	camera = { zoom = 14, pitch = -12 },
	timeline = if story == "paper" then {
		{ t = 0, look = { at = "boss", pitch = -11, pace = 3 } },
		{ t = 1, move = { to = "boss", stop = 24 } },
		{ t = 10, move = { to = "boss", stop = 9 } },
	} else {
		{ t = 0.5, move = { ahead = 1 }, long = 2.5 },
		{ t = 5, look = { at = to, pitch = -12, pace = 3 } },
		{ t = 6, move = { to = to, stop = 3 } },
		{ t = 12, look = { at = "foes", pitch = -11, pace = 3 } },
		{ t = 12.5, move = { to = "foe", stop = 5 } },
		{ t = 14, blows = 3, every = 0.36 },
		{ t = 16, blows = 3, every = 0.36 },
		{ t = 18, blows = 3, every = 0.36 },
	},
}
