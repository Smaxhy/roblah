--[[
	THE LIFE'S OWN STORY: how its cards are written (Events/Life_*.luau). LifeStory.luau deals
	and queues them; none is ever drawn at random (weight 0), and none comes twice (once).

		K.card(id, art, title, text, choices, extra?)
			choices = { { label, result, hint?, requires? }, ... }
			extra   = { gate = true (a card that needs the Gates: it says (non-canon) after Gate
			            Year 12, and never comes in the rewritten world), minAge, maxAge, flags,
			            notFlags, once = false, choice = { [n] = { battle fields } } }
	            way = { heart = 4 } (only for who a life has turned out to be: Ways.luau)
	A result may carry remember, person and page (Memory.luau, LifeStory.luau), and way and door
	(Ways.luau, WaysData.luau).
]]

local K = {}

function K.card(id: string, art: string?, title: string, text: string, choices: { any }, extra: any?): any
	local x = extra or {}
	local when: any = { minAge = x.minAge, maxAge = x.maxAge, minYear = if x.gate then 0 else nil }
	when.flags = x.flags
	when.way = x.way
	local nots = table.clone(x.notFlags or {})
	if x.gate then
		table.insert(nots, "world_rewritten")
	end
	when.notFlags = if #nots > 0 then nots else nil
	local list = {}
	for i, c in choices do
		local out: any = { label = c[1], result = c[2] or nil, hint = c[3], requires = c[4] }
		local more = x.choice and x.choice[i]
		if more then
			for k, v in more do
				out[k] = v
			end
		end
		table.insert(list, out)
	end
	return {
		id = id, title = title, text = text .. (if x.gate then "{nc}" else ""), weight = 0, once = true, art = art,
		tags = x.tags or { "story" }, when = when, choices = list,
	}
end

return K
