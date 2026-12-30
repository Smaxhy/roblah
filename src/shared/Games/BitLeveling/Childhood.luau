--[[
	A CHILDHOOD YOU PLAY (BitLeveling, ORIGINAL GAME CONTENT; docs/EARLY_MID.md part 1): pack.childhood. Three moments
	before twelve are walked, not read: a game in your street at five, the siren at eight, a race at eleven.

	A MOMENT IS A CARD (Events/Childhood_Cards) with a place behind it (ChildhoodPlays). The card waits like any
	other (life.pending) and its choices are the endings. Played, the server watches where the child has been and
	answers the card for you with the ending you earned (server/HunterLive/Childhood). Read, skipped, or when the
	place can't be had, it is an ordinary card. So nothing can hang on it: tests and tools answer it like any card.

	WHAT A LIFE KEEPS: life.kid (plain data; an old save has none, and needs none)
		again     this player has lived before: READ IT INSTEAD is offered
		seen      the card a walk was begun for: once is enough, after that it comes as a card
		did       [moment] = { n = ending, v = version, age, who, how, hunter }
		mark      the big shape far off, at eleven, was seen
	and memories, people and pages, as every card's result writes them.

	WHO ASKS: api.did(life, "siren"); api.gotAway(sim, life) (what the One That Got Away looks like);
	the words on Rank Day (Sim.cardNote), what the friend and the rival say in the city (LifeStreet), who stands in
	a Gate with you one day (MemoryGates, by the memories left here), and two cards of its own, years later.
	tests/childhood_check.luau.
]]

local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Scenes = require(Engine:WaitForChild("Scenes"))
local Conditions = require(Engine:WaitForChild("Conditions"))
local Plays = require(script.Parent:WaitForChild("ChildhoodPlays")) :: any

local C = {}
C.AGES = { street = 5, siren = 8, race = 11 }
C.ORDER = { "street", "siren", "race" }
C.TOKENS = { chWho = 1, chHunter = 1, chDid = 1, chRace = 1 }

local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483629
	end
	return h
end

function C.install(pack: any): any
	local api: any = { AGES = C.AGES, plays = Plays }
	pack.childhood = api
	local byId: { [string]: any } = {}
	for _, e in pack.events or {} do
		byId[e.id] = e
	end
	local story, memory = pack.lifeStory, pack.memory

	local function state(life: any): any
		local k = life.kid
		if type(k) ~= "table" then
			k = {}
			life.kid = k
		end
		if type(k.did) ~= "table" then
			k.did = {}
		end
		return k
	end
	api.state = state
	-- (somebody who has lived before: server/init, at a birth)
	function api.again(life: any)
		state(life).again = true
	end
	function api.did(life: any, moment: string): any
		local k = type(life) == "table" and life.kid
		local d = type(k) == "table" and type(k.did) == "table" and k.did[moment]
		return if type(d) == "table" then d else nil
	end
	function api.play(id: any): any
		return Plays.byId[id]
	end

	-- ── which one, and when ──
	local function fits(life: any, id: string): boolean
		local e = byId[id]
		return e ~= nil and not (life.history and life.history[id]) and (e.when == nil or Conditions.check(e.when, life, pack, { noChance = true }) == true)
	end
	-- this life's version of a moment (the ones this player met in the last lives go last)
	function api.deal(life: any, moment: string): string?
		local best, least = nil, math.huge
		for v, play in Plays[moment] or {} do
			if fits(life, play.id) then
				local w = hash(tostring(life.id) .. ":" .. moment .. ":" .. v) % 1000 + (if life.stale and life.stale[play.id] then 1000 else 0)
				if w < least then
					best, least = play.id, w
				end
			end
		end
		return best
	end
	-- the year has been decided (LifeStory.direct): a year with a moment is that moment's
	function api.year(sim: any, life: any)
		for moment, age in C.AGES do
			if life.age == age and life.alive and not api.did(life, moment) then
				local id = api.deal(life, moment)
				if id then
					for _, who in Plays.byId[id].people do
						if story and story.ensure and (who.role == "pal" or who.role == "rival") then
							story.ensure(sim, life, who.role)
						end
					end
					table.insert(life.queue, 1, id)
				end
			end
		end
	end

	-- ── the card in front of you (Engine/View): is it one to walk? ──
	local function person(sim: any, life: any, spec: any): any
		local who
		if spec.role then
			who = Scenes.who(sim, life, { role = spec.role })
			if not who.rel and spec.name then
				who = Scenes.who(sim, life, { name = spec.name, look = spec.look, age = 40 })
			end
		else
			who = Scenes.who(sim, life, { name = spec.name, look = spec.look, age = if spec.child then 7 else 34 })
		end
		local age = if who.rel then who.rel.age else nil
		return { name = who.name, appearance = who.appearance, age = age, role = spec.role, kind = who.rel and who.rel.kind }
	end
	function api.view(sim: any, life: any, event: any): any?
		local play = Plays.byId[event.id]
		if not play then
			return nil
		end
		local k = state(life)
		if k.seen == event.id then
			return nil -- (it was begun once: now it's a card)
		end
		local people = {}
		for key, spec in play.people do
			people[key] = person(sim, life, spec)
		end
		return { moment = play.moment, v = play.v, age = life.age, again = k.again == true or nil, people = people, hunter = play.hunter,
			away = if play.far then api.gotAway(sim, life) else nil }
	end

	-- ── what came of it ──
	local function castName(sim: any, life: any, spec: any): string
		return Scenes.who(sim, life, if spec.role then { role = spec.role } else { name = spec.name }).name or spec.name or "somebody"
	end
	function api.after(sim: any, life: any, event: any, choice: any, report: any)
		local play = Plays.byId[event.id]
		if not play then
			return
		end
		local n = table.find(event.choices, choice) or 1
		local k = state(life)
		local key = play.ends and play.ends[n] and play.ends[n][1]
		local who = key and play.people[key]
		local d = { n = n, v = play.v, age = life.age, who = if who then castName(sim, life, who) else nil, role = if who then who.role else nil, how = k.how, hunter = play.hunter }
		k.did[play.moment] = d
		k.how, k.seen = nil, nil
		if play.moment == "siren" then
			-- (whoever came at the last moment carried you out of it: they're in one of your Gates, one day)
			local H = Plays.HUNTERS[play.hunter]
			local x = memory.add(sim, life, { k = "debt", who = H.name, what = "the night of the siren", where = "the street, on the day of the siren", by = event.id })
			x.cls, x.says = H.class, "You were eight. You ran like the wind. Let's see it again."
			life.flags["ch_siren_" .. n] = true
		end
		if play.far then
			-- (the big shape with the mark on it: it has seen you too. GotAway asks for this: api.marked(life))
			k.mark = life.age
		end
	end

	-- ── what the rest of the game says about it ──
	local DID = {
		siren = {
			"the kid who ran back for {who}", "the kid who ran back for {who}", "the kid who got everybody to hold the door",
		},
	}
	local function filled(d: any, text: string): string
		return (string.gsub(text, "{who}", d.who or "somebody"))
	end
	-- a line under a Rank Day card (the orb's own, not the second readings')
	function api.note(life: any, card: any): string?
		if type(card.id) ~= "string" or string.sub(card.id, 1, 11) ~= "aw_rankday_" then
			return nil
		end
		local d = api.did(life, "siren")
		if d and Plays.HUNTERS[d.hunter] then
			local H = Plays.HUNTERS[d.hunter]
			return string.format(" At the back of the hall stands %s, from the day of the siren. '%s,' %s tells the tester, 'is %s.'", H.name, "That one", H.short, filled(d, DID.siren[d.n]))
		end
		return nil
	end
	function api.fillTokens(_sim: any, life: any, ctx: any)
		local d = api.did(life, "siren")
		local H = d and Plays.HUNTERS[d.hunter]
		ctx.chHunter = if H then H.name else "the Hunter"
		ctx.chWho = if d and d.who then d.who else "nobody"
		ctx.chDid = if d then filled(d, DID.siren[d.n]) else "the kid from the shelter"
	end

	-- WHAT THE ONE THAT GOT AWAY LOOKS LIKE (docs/EARLY_MID.md part 2). Its own module says, when it is there:
	-- pack.gotAway.look(sim, life) -> { kind, scale?, color?, mark?, name? }. Until then: something of our own.
	-- The big shape you see far off at eleven is this one, so it is the same one that finds you later
	local SHAPES = { "orc_warchief", "troll_elder", "ice_bear_alpha", "lycan_packmaster", "hill_giant" }
	function api.gotAway(sim: any, life: any): any
		local own = pack.gotAway
		if type(own) == "table" and type(own.look) == "function" then
			local ok, look = pcall(own.look, sim, life)
			if ok and type(look) == "table" and type(look.kind) == "string" then
				return { kind = look.kind, id = look.id, scale = look.scale, color = look.color, name = look.name } -- (only what can be sent)
			end
		end
		return { kind = SHAPES[hash(tostring(life.id) .. ":away") % #SHAPES + 1], color = Color3.fromRGB(120, 210, 255), mark = "eye" }
	end

	-- did they see it, that night at eleven? The age, or nil (an old life, or one that began later)
	function api.marked(life: any): number?
		local k = type(life) == "table" and life.kid
		return if type(k) == "table" and type(k.mark) == "number" then k.mark else nil
	end

	-- ── tied in ──
	if story then
		local direct, after, fill = story.direct, story.afterChoice, story.fillTokens
		story.direct = function(sim: any, life: any)
			direct(sim, life)
			local ok, why = pcall(api.year, sim, life)
			if not ok then
				warn("[Childhood] " .. tostring(why))
			end
		end
		story.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any, ...)
			local out = after(sim, life, event, choice, report, ...)
			if event and choice and life.alive then
				api.after(sim, life, event, choice, report)
			end
			return out
		end
		story.fillTokens = function(sim: any, life: any, ctx: any, ...)
			fill(sim, life, ctx, ...)
			api.fillTokens(sim, life, ctx)
		end
	end
	if pack.variety then
		local merged = table.clone(pack.variety.TOKENS or {})
		for t in C.TOKENS do
			merged[t] = 1
		end
		pack.variety.TOKENS = merged
	end
	return api
end

return C
