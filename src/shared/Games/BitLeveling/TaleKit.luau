--[[
	THE TALES: how their cards are written (Events/Tale_*.luau). A tale is a short story of three to
	six cards that you play as much as read (Engine/Scenes: a talk, a clock, a look round, your own
	hands, who you get to first). Its people come back, it can end in more than one way, and it
	leaves something behind: a flag, and often a thing you keep (KEEPS below).

	Which tale a life is dealt, and when: Tales.luau. docs/CONTENT_GUIDE.md, "A card you play".

		T.card({ id, art, title, text, choices, play?, when?, special?, gate? })
			weight 0 and once are filled in: a tale's cards come one from another, or are dealt
			gate = true: it needs the Gates (never in the rewritten world, "{nc}" after Year 12)
]]

local T = {}

function T.card(e: any): any
	e.weight, e.once = 0, true
	e.tags = e.tags or { "story" }
	if e.gate then
		e.when = e.when or {}
		e.when.minYear = e.when.minYear or 0
		local nots = if type(e.when.notFlags) == "table" then e.when.notFlags elseif e.when.notFlags then { e.when.notFlags } else {}
		table.insert(nots, "world_rewritten")
		e.when.notFlags = nots
		e.text ..= "{nc}"
		e.gate = nil
	end
	return e
end

-- what a tale can leave in your pocket, or on your shelf: the flag, what it is, and what it
-- says when you find it again, old (Events/Tale_Shelf)
T.KEEPS = {} :: { any }

return T
