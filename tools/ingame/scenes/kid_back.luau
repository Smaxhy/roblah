-- Somebody from your childhood, met in the city (Games/BitLeveling/ChildhoodLater, server/HunterLive/LifePeople).
-- M=street|siren|race, V=1..4 which of the four it was, N=1..3 how it ended, SAY=1|2 what you answer
local process = require("@lune/process")
local env = process.env
local moment, v, n, say = env.M or "street", tonumber(env.V) or 1, tonumber(env.N) or 1, tonumber(env.SAY) or 1
local AGE = { street = 12, siren = 13, race = 15 }
local BY = { street = "street", siren = "siren", race = "race" }
local one: any = nil
return {
	seconds = 26, seed = 12, warm = 1,
	hunter = { first = "Rowan", class = "fighter", preset = "start", age = AGE[moment] },
	place = { setup = function(K: any)
		local sim, life = K.S.sim, K.life
		local pack = sim.pack
		local kid, age = pack.childhood, life.age
		for _, role in { "pal", "rival" } do
			pack.lifeStory.ensure(sim, life, role)
		end
		-- (the moment, answered: as the card is, and as the walk is)
		life.age = kid.AGES[moment]
		life.pending = "ch_" .. BY[moment] .. "_" .. v
		assert(sim:choose(life, n), "that one can't be answered so")
		life.age, life.pending, life.queue = age, nil, {}
		-- (this one and no other today)
		for _, m in { "street", "siren", "race" } do
			if m ~= moment then
				life.kid.did[m] = nil
			end
		end
		K.HL.people.drop(K.me)
		for _ = 1, 40 do
			one = K.HL.people.start(K.me)
			if one then
				break
			end
			K.h.wait(0.3) -- (somebody else is in the street still, or there is no ground to stand on yet)
		end
		if not one then
			local w = pack.lifeStreet.next(sim, life, {})
			print("  next would be: " .. tostring(w and w.key) .. ", body " .. tostring(K.me.Character and K.me.Character:GetPivot().Position))
		end
		assert(one and string.sub(one.want.key, 1, 4) == "kid:", "nobody came")
		print("  " .. one.want.name .. ": " .. one.want.open)
	end },
	camera = { zoom = 13, pitch = -10 },
	timeline = {
		{ t = 0, look = { at = function() return one.at end, pitch = -10, pace = 3 } },
		{ t = 1, move = { to = function() return one.at end, stop = 7 } },
		{ t = 9, call = function(K: any)
			one.prompts[1].Triggered:Fire(K.me)
		end },
		{ t = 15, call = function(K: any)
			K.h.press("Answer" .. (1 + say))
		end },
		{ t = 20, call = function(K: any)
			K.h.press("Answer2")
			K.World.cam.zoom = 7
		end },
		{ t = 20.5, look = { yaw = 180, pitch = -6, pace = 3 } },
	},
}
