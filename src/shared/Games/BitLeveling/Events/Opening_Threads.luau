--[[
	THE OPENING CARD AND THE THREADS (BitLeveling, ORIGINAL GAME CONTENT): the cards of
	Opening.luau, built from the words in OpeningData.luau.

	ot_<thread>_0   the opening card, right after the birth: the day the Gates opened ({opDay}),
	                the family's tie to it ({opTie}), and the thread's first beat ({opFrom} names
	                who had it before, when it was handed down)
	ot_<thread>_1   Rank Day (12, or the year the Association opens for an older life)
	ot_<thread>_2   the licence (16)
	ot_<thread>_3   the twenties
	ot_<thread>_4   the payoff (the thirties): three endings, each a reward and a keepsake

	Never drawn at random (weight 0): Opening.luau queues them when they're due, and each re-checks
	its `when` when it comes up. Nobody under 13 is in any danger here.
]]

local D = require(script.Parent.Parent:WaitForChild("OpeningData"))

local STAGE_FLAG = { [0] = "ot_open", [1] = "ot_b1", [2] = "ot_b2", [3] = "ot_b3", [4] = "ot_done" }

local cards = {}
for _, tid in D.THREAD_ORDER do
	local t = D.THREADS[tid]
	for n = 0, 4 do
		local b = t.beats[n]
		local need = { "ot_t_" .. tid }
		if n >= 1 then
			table.insert(need, STAGE_FLAG[n - 1])
		end
		local choices = {}
		for _, c in b.choices do
			local result = table.clone(c.result)
			local flags = { STAGE_FLAG[n] }
			if c.ending then
				table.insert(flags, "ot_end_" .. tid .. "_" .. c.ending)
			end
			result.setFlags = flags
			table.insert(choices, { label = c.label, hint = c.hint, result = result })
		end
		table.insert(cards, {
			id = "ot_" .. tid .. "_" .. n,
			title = b.title,
			text = if n == 0 then "{opDay} {opTie} " .. b.text .. "{opFrom}" else b.text,
			weight = 0,
			once = true,
			tags = { "opening", "mystery" },
			when = { flags = need, notFlags = { STAGE_FLAG[n] } },
			choices = choices,
		})
	end
end

return cards
