--[[
	THE TECHNIQUE KIT (BitLeveling, ORIGINAL GAME CONTENT tooling). This module holds NO cards:
	it returns an empty list (Base.build adds nothing from it) with helpers on its metatable,
	which the other Technique_*.luau files use to write the cards that teach techniques
	(Games/BitLeveling/Techniques.luau: seventy-three of them, never bought).

		T.cards(list)              specs -> cards (Events/Npc_Kit.luau's Kit.world: every card is
		                           built for the canon years and again, id "<id>_k", for the kept
		                           world line, marked "(non-canon)"; never the rewritten world)
		T.teach(slug | { slugs }, result)
		                           the result, teaching those techniques (addTrait)
		T.learn(slug, label, hint, result)
		                           a choice that teaches one: open only to a Hunter whose rank can
		                           use it (its move's tier) and who hasn't learned it
		T.below(tier)              the forms under a tier (for the choice a lower rank gets)
		T.from(tier)               the forms from a tier up
		T.next(id, years)          a schedule entry for a card and its kept-line twin
		T.chk / T.monster / T.hurt Npc_Kit's clashes
		T.taughtBy                 [slug] = { card ids }, filled as the cards are made (the tests
		                           and the docs read it: every technique must be in it)

	RULES every card here keeps:
	  - a technique is taught, never bought: no choice that teaches one costs money
	  - a choice that teaches a move a rank can't use is closed to that rank (it would be a trait
	    with nothing behind it), and the card always has another choice that rank can take
	  - nobody under 18 is in a card with a fight; the youth programme's cards have no harm in them
	  - every person and school named is this game's own (none canon), and none is the player's
	    friend from the manhwa: they are a retired instructor, a woman at a mending stall, a
	    school abroad
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local Tech = require(script.Parent.Parent:WaitForChild("Techniques"))

local T = {}
T.K = K
T.chk = K.check
T.monster = K.monster
T.hurt = K.hurt
T.HUNTERS = K.HUNTERS
T.Tech = Tech
T.taughtBy = {} :: { [string]: { string } }

local FORMS = K.HUNTERS

function T.from(tier: number): { string }
	local out = {}
	for i = math.clamp(tier, 1, 6), 6 do
		table.insert(out, FORMS[i])
	end
	return out
end
function T.below(tier: number): { string }
	local out = {}
	for i = 1, math.clamp(tier, 1, 7) - 1 do
		table.insert(out, FORMS[i])
	end
	return out
end

local function entry(slug: string): any
	local e = Tech.bySlug[slug]
	if not e then
		error("Technique_Kit: no technique '" .. tostring(slug) .. "' in Techniques.luau", 3)
	end
	return e
end
function T.id(slug: string): string
	return entry(slug).id
end
function T.name(slug: string): string
	return entry(slug).name
end
function T.tier(slug: string): number
	return entry(slug).tier
end

-- the result that teaches one technique, or several
function T.teach(slugs: any, result: any): any
	local r = result or {}
	local list = if type(slugs) == "table" then slugs else { slugs }
	local ids = {}
	for _, s in list do
		table.insert(ids, T.id(s))
	end
	r.addTrait = if #ids == 1 then ids[1] else ids
	return r
end

-- a choice that teaches one: for a Hunter whose rank can use it, who doesn't have it yet
function T.learn(slug: string, label: string, hint: string?, result: any): any
	local e = entry(slug)
	local req: any = { noTrait = e.id }
	if e.tier > 1 then
		req.form = T.from(e.tier)
	end
	return { label = label, hint = hint or ("Learn " .. e.name .. "."), requires = req, result = T.teach(slug, result) }
end
-- the same with a test in it: win and lose are results (pass T.teach(...) for the ones that teach)
function T.learnClash(slug: string, label: string, hint: string?, clash: any, win: any, lose: any): any
	local e = entry(slug)
	local req: any = { noTrait = e.id }
	if e.tier > 1 then
		req.form = T.from(e.tier)
	end
	return { label = label, hint = hint, requires = req, clash = clash, win = win, lose = lose }
end

-- a follow-up, in the canon years or on the kept line (at most one of the two can pass)
function T.next(id: string, years: number): { any }
	return { { event = id, inYears = years }, { event = id .. "_k", inYears = years } }
end
-- several follow-ups at once (only the ones whose `when` holds will come)
function T.nextAll(ids: { string }, years: number): { any }
	local out = {}
	for _, id in ids do
		table.insert(out, { event = id, inYears = years })
		table.insert(out, { event = id .. "_k", inYears = years })
	end
	return out
end

local function note(id: string, r: any)
	if type(r) ~= "table" or r.addTrait == nil then
		return
	end
	for _, tid in (if type(r.addTrait) == "table" then r.addTrait else { r.addTrait }) do
		local slug = string.match(tid, "^sk_tq_(.+)$")
		if slug then
			T.taughtBy[slug] = T.taughtBy[slug] or {}
			if not table.find(T.taughtBy[slug], id) then
				table.insert(T.taughtBy[slug], id)
			end
		end
	end
end

-- specs -> cards. Defaults: the Gate world (with a kept-line twin), tagged "people".
function T.cards(list: { any }): { any }
	local out = {}
	for _, spec in list do
		spec.era = spec.era or "gates"
		spec.tags = spec.tags or { "people" }
		local w = spec.when or {}
		spec.when = w
		w.minAge = w.minAge or 16
		w.form = w.form or FORMS
		note(spec.id, spec.result)
		for _, c in spec.choices or {} do
			note(spec.id, c.result)
			note(spec.id, c.win)
			note(spec.id, c.lose)
		end
		for _, card in K.world(spec) do
			table.insert(out, card)
		end
	end
	return out
end

return setmetatable({}, { __index = T })
