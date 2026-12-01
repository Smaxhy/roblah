--[[
	THE HOUSES' OWN STORIES (BitLeveling, ORIGINAL GAME CONTENT): every house in Houses.luau has a
	story that only a life carrying its name ever sees. This file turns each house's `card` (a
	childhood story) and `later` (the upper tiers: the name, tested) into cards.

	A house's card comes once, in the year the life reaches its age (`always`: nothing random
	about it), and only to a life with the house's flag (house_<slug>, set by the house's trait).
	A choice is { "label", { result } } or { "label", { stat, coins, base, power, "against" },
	{ win }, { lose } }, with optional req = { conditions } and hint = "...".
	A card marked era = "gates" needs the Gates' world, and is built twice like every Gate-world
	card (Events/Npc_Kit.luau): the canon years, and a "(non-canon)" twin for a life that kept
	the Gates. The two share a flag, so a life sees the story once. The first card opens the
	house's page in the Archive.
]]

local Houses = require(script.Parent.Parent:WaitForChild("Houses"))
local K = require(script.Parent:WaitForChild("Npc_Kit"))

local out = {}
for _, c in Houses.cards do
	local h, spec = c.house, c.spec
	local id = string.format("hs_%s_%d", h.slug, c.n)
	local done = id .. "_done"
	local choices = {}
	for _, ch in spec.choices do
		local function mark(r: any): any
			local res = table.clone(r)
			local flags = table.clone(res.setFlags or {})
			table.insert(flags, done)
			res.setFlags = flags
			if c.n == 1 then
				res.codex = "house_" .. h.slug
			end
			return res
		end
		-- (a choice can say who may take it, `req`, and carry a `hint`)
		local choice: any
		if type(ch[2]) == "table" and type(ch[2][1]) == "string" then
			local k = ch[2]
			choice = { label = ch[1], clash = K.check(k[1], k[2], k[3], k[4], k[5]), win = mark(ch[3]), lose = mark(ch[4]) }
		else
			choice = { label = ch[1], result = mark(ch[2]) }
		end
		choice.requires = ch.req
		choice.hint = ch.hint
		table.insert(choices, choice)
	end
	local age = spec.age or (if c.n == 1 then 11 else 22)
	local function card(suffix: string, when: any, tail: string?): any
		when.flags = when.flags or {}
		table.insert(when.flags, "house_" .. h.slug)
		when.notFlags = when.notFlags or {}
		table.insert(when.notFlags, done)
		when.minAge = age
		when.maxAge = age + (if c.n == 1 then 8 else 14)
		return {
			id = id .. suffix,
			title = spec.title,
			weight = 10,
			once = true,
			always = true,
			tags = { "family" },
			when = when,
			text = spec.text .. (tail or ""),
			choices = choices,
		}
	end
	if spec.era == "gates" then
		-- the Gates' world: the canon years, and a twin for a life that kept the Gates
		table.insert(out, card("", { minYear = 1, maxYear = K.LAST_CANON_YEAR, notFlags = { "world_rewritten" } }))
		table.insert(out, card("_k", { minYear = K.LAST_CANON_YEAR + 1, flags = { "world_line_kept" } }, K.NON_CANON))
	else
		table.insert(out, card("", {}))
	end
end

return out
