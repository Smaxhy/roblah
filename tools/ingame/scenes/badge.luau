-- Rank Day as it comes: WAY=skip after SKIP TO 12 (pressed, asked, answered), WAY=played after a childhood whose three
-- moments were played. The hall, the card, the license, and what comes next
local process = require("@lune/process")
local way = process.env.WAY or "skip"
return {
	seconds = 34, seed = 12,
	hunter = { first = "Rowan", seed = tonumber(process.env.SEED) or 77 },
	home = function(K: any, begin: () -> ())
		local h, sim, life = K.h, K.S.sim, K.life
		local kid = sim.pack.childhood
		life.age, life.year, life.form, life.flags = 3, 8, K.bornAs, {}
		life.pending, life.queue, life.scheduled, life.kid = nil, {}, {}, nil
		if way == "played" then
			while life.age < 12 do
				life.queue, life.pending = {}, nil
				life.stats.vitality = 80
				if life.age == 11 then
					break
				end
				sim:ageUp(life)
				kid.passed(sim, life)
			end
			life.queue, life.pending = {}, nil
			if life.kid then
				life.kid.told = nil
			end
		end
		h.pushLife()
		h.wait(1)
		begin()
		h.wait(1)
		if way == "played" then
			h.actions.ageUp()
		else
			h.actions.skipToTwelve()
			h.wait(1.6)
			h.pressText("Skip to 12")
		end
		-- (the film of the hall goes by itself; then somebody reads the card for a few seconds, and answers)
		h.vtask.delay(21, function()
			print("  the card: " .. tostring(life.pending))
			h.pickChoice()
		end)
		h.vtask.delay(27, function()
			print("  then: " .. tostring(life.pending))
			if h.has("SkipDialogue") then
				h.press("SkipDialogue")
			end
		end)
	end,
}
