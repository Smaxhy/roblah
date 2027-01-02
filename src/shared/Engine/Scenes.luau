--[[
	STORY YOU PLAY INSTEAD OF READ (docs/CONTENT_GUIDE.md "A card you play"). A card with
	`play = { kind = ... }` isn't one press: you talk with somebody, choose against a clock, look
	round the picture, do it with your hands, or decide who you get to first. What you do picks
	which of the card's own `choices` happens; those are written like any card's, and Sim:choose
	carries them out like any card's. So nothing after the choice has to know about any of this.

	THE KINDS
		talk    { who = WHO, start = "a", nodes = { a = { say, mood, replies = { REPLY, ... } } } }
		        start may depend on what happened before: { { "flag", "b" }, "a" }
		        REPLY = { "what you say", to = "b" | ends = 2, warm = 1, note = "flag", requires = {} }
		        (to and ends may depend on how it has gone: { { 2, "b" }, { -9, "c" } } is "b" when
		        what you said adds up to 2 or more, else "c")
		clock   { seconds = 12, late = 4, line = "The door is closing." }
		        late: the choice that happens when the time is up. The screen counts, and it can be
		        switched off (Settings): then it's a button like the others
		look    { most = 3, line = "...", dark?, spots = { { id, name, say, at = { x, z, y? }, prop, note } } }
		        (the picture is what you see: x from -4.5 to 4.5, z about 0.5. dark: the lights are out.
		        A spot can have `requires`: something only some lives have. Four at most are there: those
		        first, then the others; without `at` they stand in a row)
		        a choice with found = "id" (or a list: all of them) comes up once that was looked at
		hands   { how = "hold" | "beat" | "trace", stat, level, seconds, shape, skin, line, button,
		          ends = { good = 1, fair = 2, poor = 3 } }      the rules: Engine/Hands
		first   { most = 2, line = "...", at = { { who = WHO, line = "..." }, ... } }   one per choice
		        (mark = an emblem's name instead of who: a thing or a place, not a person)
		        a choice's result is what happens when you go there first, `second` when you go there
		        after somebody else, `missed` when you never get there

	WHO     { role = "pal" | "rival" | "mentor" | "kin" } (this life's own people), { rel = "mother" },
	        { fam = true } on a family card (Family.luau: whoever it's about),
	        { name = "Mrs. Oh", age = 71, look = {} }, { cast = "id" }, or { name = "The voice", eyes =
	        { r, g, b } } (nobody you can see). {who} in the words is their name.

	WHAT THE SCREEN SENDS is only ever "I pressed that one", as the choice's number:
		1..n    the card's own choices          98   enough: go with what I have (first)
		99      let it play out (hands)         100+i   the i-th thing to say        200+i   the i-th spot
	and for hands the presses themselves (Scenes.hands), which the server plays over again. Where it
	leads, how it went and what it was worth is all worked out here; nothing about what lies ahead is sent.

	RARE ENOUGH TO MATTER. life.playedAt is the age the last one was played at. play.soft = true: the card
	reads well like any other, too, and is only played when none was for Scenes.REST years and no other
	is waiting this year (Scenes.plays); else it's an ordinary card, without the choices that say
	played = true. (Games/BitLeveling/Tales keeps the ones that are always played apart.)

	HOW FAR IT HAS COME is on the life (life.play), plain data, and goes when the card does.
	sim.playStrict: the live server's. Without it a tool or a test may answer a talk with the
	number of its ending, as it answers every other card.
]]

local Rng = require(script.Parent.Rng)
local Conditions = require(script.Parent.Conditions)
local Hands = require(script.Parent.Hands)

local Scenes = {}

Scenes.KINDS = { talk = 1, clock = 1, look = 1, hands = 1, first = 1 }
Scenes.ENOUGH, Scenes.OUT, Scenes.SAY, Scenes.SPOT = 98, 99, 100, 200
Scenes.MOST_WORDS = 8 -- (a talk ends, whatever happens, after this many things said)
Scenes.REST = 3 -- (years without a played card before one that can also be read is played)

local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483629
	end
	return h
end

-- where a talk begins: the same for everyone, or by what this life has done
local function begins(life: any, play: any): any
	if type(play.start) ~= "table" then
		return play.start
	end
	for _, row in play.start do
		if type(row) ~= "table" then
			return row
		elseif life.flags[row[1]] then
			return row[2]
		end
	end
	return nil
end

-- is this card played, this time? (decided once, when it's first shown: see RARE ENOUGH above)
function Scenes.plays(sim: any, life: any, event: any): boolean
	local play = event.play
	if type(play) ~= "table" then
		return false
	elseif not play.soft then
		return true
	end
	local st = life.play
	if type(st) == "table" and st.id == event.id and st.age == life.age then
		return not st.read
	end
	local on = life.age - (life.playedAt or -99) >= Scenes.REST
	for _, id in life.queue or {} do
		local e = sim.eventsById[id]
		on = on and not (e and e.play and not e.play.soft)
	end
	if not on then
		life.play = { id = event.id, age = life.age, read = true }
	end
	return on
end

-- how far this card has come; a new one when it's another card, or the same one another year
function Scenes.state(life: any, event: any): any
	local st = life.play
	if type(st) ~= "table" or st.id ~= event.id or st.age ~= life.age then
		st = { id = event.id, age = life.age, warm = 0, n = 0, seen = {}, picks = {}, node = begins(life, event.play) }
		life.play = st
	end
	return st
end
local function nodeOf(life: any, play: any, st: any): any
	return play.nodes[st.node] or play.nodes[begins(life, play)]
end

-- how somebody made up for one story is drawn (client/UI/RigView, Hunter/Looks.forPerson): what
-- `look` sets by hand (its fields are Looks.FIELDS, and `preset` an outfit), the rest out of their
-- name; with no look, everyday clothes. The same name and look is the same person every time.
function Scenes.dressed(name: string, look: any, age: number?): any
	if type(look) ~= "table" then
		return { person = "scene:" .. name, civilian = true, mixed = true, age = age }
	end
	local over, keys = table.clone(look), {}
	over.preset = nil
	for k, v in over do
		table.insert(keys, k .. "=" .. tostring(v))
	end
	table.sort(keys)
	return { person = "scene:" .. name .. ":" .. table.concat(keys, ","), civilian = true, preset = look.preset, overrides = over, age = age }
end

-- ── who it is with ──
-- { name, title?, appearance = { look, age, form, person }? , creature?, rel? }
function Scenes.who(sim: any, life: any, who: any): any
	if type(who) ~= "table" then
		return { name = "Somebody" }
	end
	local rel = nil
	if who.role then
		local story = sim.pack.lifeStory
		rel = if story and story.cast and life.ls then story.cast(sim, life, who.role) else nil
		if not rel then
			for _, kind in (({ pal = { "friend" }, rival = { "rival" }, mentor = { "mentor" }, kin = { "mother", "father", "grandparent", "sibling" } }) :: any)[who.role] or {} do
				rel = rel or sim:firstRelation(life, kind)
			end
		end
	elseif who.rel then
		rel = sim:firstRelation(life, who.rel)
	elseif who.fam and sim.pack.family then
		rel = sim.pack.family.about(life) -- (whoever this family card is about, by what you call them)
	end
	if rel then
		-- (sceneView knows how somebody you know is drawn)
		local seen = sim:sceneView(life, { id = "play", title = "", scene = { other = { relId = rel.id } } })
		local other = seen and seen.other or {}
		return { name = if who.fam then sim.pack.family.call(life, rel) else rel.first, title = if who.title then sim:render(life, who.title) else nil, appearance = other.appearance, rel = rel }
	elseif who.cast then
		local sp = sim:speaker(life, who.cast)
		return { name = sp.name, title = sp.title, appearance = if sp.look then { look = sp.look, age = who.age or 34, form = "human" } else nil, creature = sp.creature }
	end
	local name = sim:render(life, who.name or "Somebody")
	if who.eyes then
		return { name = name, title = if who.title then sim:render(life, who.title) else nil, creature = { eye = who.eyes } }
	end
	local appearance = sim:npcAppearance(name, nil, who.age)
	appearance.person = Scenes.dressed(name, who.look, who.age)
	return { name = name, title = if who.title then sim:render(life, who.title) else nil, appearance = appearance }
end

local function say(sim: any, life: any, text: any, name: string?): string
	return sim:render(life, text, if name then { who = name } else nil)
end

-- a target that may depend on how the talk has gone
local function lead(t: any, warm: number): any
	if type(t) ~= "table" then
		return t
	end
	for _, row in t do
		if warm >= row[1] then
			return row[2]
		end
	end
	return t[#t] and t[#t][2]
end

local function open(sim: any, life: any, requires: any): (boolean, string?)
	return Conditions.check(requires, life, sim.pack, { noChance = true })
end

-- the longest way through a talk from here, in things said
local depths: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any
function Scenes.depth(play: any, id: any, seen: number?): number
	local node = play.nodes[id]
	if not node or (seen or 0) >= Scenes.MOST_WORDS then
		return 0
	end
	if depths[node] then
		return depths[node]
	end
	local best = 1
	for _, r in node.replies do
		for _, to in if type(r.to) == "table" then r.to else { { 0, r.to } } do
			if to[2] ~= nil then
				best = math.max(best, 1 + Scenes.depth(play, to[2], (seen or 0) + 1))
			end
		end
	end
	depths[node] = best
	return best
end

local function isFound(st: any, found: any): boolean
	for _, id in if type(found) == "table" then found else { found } do
		if not st.seen[id] then
			return false
		end
	end
	return true
end
local function looked(st: any): number
	local n = 0
	for _ in st.seen do
		n += 1
	end
	return n
end
-- the spots there are for this life, by their numbers: what's its own first, then the others
local ROWS = { { 0 }, { -2.4, 2.4 }, { -3.4, 0, 3.4 }, { -4.1, -1.4, 1.4, 4.1 } }
local function spotsOf(sim: any, life: any, play: any): { number }
	local own, rest = {}, {}
	for i, s in play.spots do
		if s.requires == nil then
			table.insert(rest, i)
		elseif open(sim, life, s.requires) then
			table.insert(own, i)
		end
	end
	for _, i in rest do
		table.insert(own, i)
	end
	while #own > 4 do
		table.remove(own)
	end
	table.sort(own)
	return own
end
local function mostLooks(play: any, there: { number }): number
	return math.min(play.most or #there, #there)
end

local function skillOf(life: any, play: any): number
	return Hands.skill(if play.stat then life.stats[play.stat] else 40)
end
local function seedOf(life: any, event: any): number
	return hash(tostring(life.id) .. ":" .. event.id .. ":" .. tostring(life.age))
end

-- ── what the screen is told ──
-- `v` is the card as View.pending made it: this adds v.play and puts in v.choices what can be
-- pressed now. A choice with step = true leaves the card up: more comes.
function Scenes.dress(sim: any, life: any, event: any, v: any)
	local play = event.play
	local st = Scenes.state(life, event)
	local out: any = { kind = play.kind, n = st.n + 1, line = if play.line then say(sim, life, play.line) else nil }
	v.play = out
	if play.kind == "talk" then
		local who = Scenes.who(sim, life, play.who)
		local node = nodeOf(life, play, st)
		out.who = { name = who.name, title = who.title, appearance = who.appearance, creature = who.creature }
		out.say, out.mood = say(sim, life, node.say, who.name), node.mood
		out.of = st.n + math.max(1, Scenes.depth(play, st.node))
		out.you, out.felt = st.you, st.felt
		out.node = st.node
		v.choices = {}
		for i, r in node.replies do
			local ok, why = open(sim, life, r.requires)
			-- (something only some lives can say: the others never see it)
			if ok then
				table.insert(v.choices, { index = Scenes.SAY + i, label = say(sim, life, r[1], who.name), enabled = true, reason = why, step = if r.to ~= nil then true else nil })
			end
		end
	elseif play.kind == "clock" then
		out.seconds, out.late = math.clamp(play.seconds or 12, 6, 40), play.late
	elseif play.kind == "look" then
		local there = spotsOf(sim, life, play)
		local most, n = mostLooks(play, there), looked(st)
		out.most, out.left, out.last, out.dark = most, most - n, st.last, play.dark
		out.spots = {}
		local list = {}
		for k, i in there do
			local s = play.spots[i]
			local seen = st.seen[s.id] == true
			table.insert(out.spots, {
				id = s.id, name = say(sim, life, s.name), at = s.at or { ROWS[#there][k], 0.5 }, prop = s.prop, index = Scenes.SPOT + i, seen = seen or nil,
				-- (what it tells you is only sent once you've looked)
				say = if seen then say(sim, life, s.say) else nil,
			})
			if not seen and n < most then
				table.insert(list, { index = Scenes.SPOT + i, label = say(sim, life, s.name), enabled = true, step = true, spot = s.id })
			end
		end
		for _, c in v.choices do
			local found = event.choices[c.index].found
			if found == nil then
				table.insert(list, c)
			elseif isFound(st, found) then
				c.found = true
				c.fresh = if st.last and (found == st.last or type(found) == "table") then true else nil
				table.insert(list, c)
			end
		end
		v.choices = list
	elseif play.kind == "hands" then
		out.how, out.level, out.seconds, out.shape = play.how, play.level or 1, play.seconds, play.shape
		out.skin, out.button = play.skin, play.button
		out.seed, out.skill = seedOf(life, event), skillOf(life, play)
		out.stat = play.stat
		v.choices = { { index = Scenes.OUT, label = "Let it play out", enabled = true, hint = "You leave it to how strong this life is at it.", auto = true } }
	elseif play.kind == "first" then
		local most = math.min(play.most or 2, #event.choices - 1)
		out.most, out.left, out.picks = most, most - #st.picks, table.clone(st.picks)
		out.places = {}
		local list = {}
		for i, c in event.choices do
			local place = play.at and play.at[i]
			local who = if place and place.who then Scenes.who(sim, life, place.who) else nil
			table.insert(out.places, {
				index = i, label = say(sim, life, c.label, who and who.name), line = if place and place.line then say(sim, life, place.line, who and who.name) else nil,
				who = if who then { name = who.name, appearance = who.appearance, creature = who.creature } else nil,
				mood = place and place.mood, mark = place and place.mark, pick = table.find(st.picks, i),
			})
			if not table.find(st.picks, i) then
				table.insert(list, { index = i, label = say(sim, life, c.label, who and who.name), enabled = true, step = if #st.picks + 1 < most then true else nil, place = true })
			end
		end
		if #st.picks > 0 then
			table.insert(list, { index = Scenes.ENOUGH, label = "Only them", enabled = true, hint = "You stay where you are, and see it through." })
		end
		v.choices = list
	end
end

-- can anything on it be pressed at all? (Sim:hasOpenChoice asks; the card's own choices were
-- looked at already)
function Scenes.step(life: any, event: any, index: number): boolean
	-- does this press leave the card up?
	local play = event.play
	local st = Scenes.state(life, event)
	if play.kind == "talk" then
		local node = nodeOf(life, play, st)
		local r = node.replies[index - Scenes.SAY]
		return r ~= nil and r.to ~= nil and st.n + 1 < Scenes.MOST_WORDS
	elseif play.kind == "look" then
		return index > Scenes.SPOT
	elseif play.kind == "first" then
		return index < Scenes.ENOUGH and #st.picks + 1 < math.min(play.most or 2, #event.choices - 1)
	end
	return false
end

-- ── a press ──
-- nil, why             it can't be done
-- { step = true }      it goes on: ask for the card again
-- { index, choice, rest }   it's over: this choice happens (and `rest` with it: Scenes.after)
function Scenes.answer(sim: any, life: any, event: any, index: number): (any, string?)
	local play = event.play
	local st = Scenes.state(life, event)
	local choices = event.choices
	local function ends(n: number, rest: any?): any
		return { index = n, choice = choices[n], rest = rest }
	end
	local function plain(): (any, string?)
		-- one of the card's own, by its number
		local c = choices[index]
		if not c then
			return nil, "That isn't an option."
		end
		if c.found ~= nil and not isFound(st, c.found) and sim.playStrict then
			return nil, "You haven't seen that yet."
		end
		local ok, why = open(sim, life, c.requires)
		if not ok then
			return nil, why
		end
		return ends(index)
	end
	if play.kind == "talk" then
		if index <= #choices then
			-- (a tool, a test: straight to an ending)
			if sim.playStrict then
				return nil, "That isn't an option."
			end
			return ends(index)
		end
		local node = nodeOf(life, play, st)
		local r = node.replies[index - Scenes.SAY]
		if not r then
			return nil, "That isn't an option."
		end
		local ok, why = open(sim, life, r.requires)
		if not ok then
			return nil, why
		end
		local who = Scenes.who(sim, life, play.who)
		st.warm += r.warm or 0
		st.n += 1
		st.you = say(sim, life, r[1], who.name)
		st.felt = nil
		if r.note then
			life.flags[r.note] = true
			st.felt = who.name .. " will remember that."
		end
		local to = lead(r.to, st.warm)
		if to ~= nil and play.nodes[to] and st.n < Scenes.MOST_WORDS then
			st.node = to
			return { step = true }
		end
		local n = lead(r.ends, st.warm) or 1
		return ends(n, { felt = st.felt })
	elseif play.kind == "look" and index > Scenes.SPOT then
		local s = play.spots[index - Scenes.SPOT]
		local there = spotsOf(sim, life, play)
		if not s or not table.find(there, index - Scenes.SPOT) then
			return nil, "That isn't an option."
		end
		if st.seen[s.id] then
			return nil, "You've looked at that."
		end
		if looked(st) >= mostLooks(play, there) then
			return nil, "There's no time for more."
		end
		st.seen[s.id] = true
		st.last = s.id
		st.n += 1
		if s.note then
			life.flags[s.note] = true
		end
		return { step = true }
	elseif play.kind == "hands" then
		local grade = nil
		if index == Scenes.OUT then
			-- (nothing pressed, or left to the life: what it's good at decides)
			local s, roll = skillOf(life, play), Rng.next(life)
			grade = if roll < 0.22 + 0.5 * s then "good" elseif roll < 0.68 + 0.27 * s then "fair" else "poor"
		elseif index <= #choices and not sim.playStrict then
			return ends(index)
		else
			return nil, "That isn't an option."
		end
		return ends(play.ends[grade] or play.ends.poor or 1)
	elseif play.kind == "first" then
		local most = math.min(play.most or 2, #choices - 1)
		if index == Scenes.ENOUGH then
			if #st.picks == 0 then
				return nil, "Somebody has to be first."
			end
		else
			if not choices[index] then
				return nil, "That isn't an option."
			end
			if table.find(st.picks, index) then
				return nil, "You've been there."
			end
			table.insert(st.picks, index)
			st.n += 1
			if #st.picks < most then
				return { step = true }
			end
		end
		return ends(st.picks[1], { picks = st.picks })
	end
	return plain()
end

-- the presses of a hands card, played over: the grade, and the choice it leads to
function Scenes.hands(sim: any, life: any, event: any, raw: any): (any, string?)
	local play = event.play
	if not play or play.kind ~= "hands" then
		return nil, "That isn't an option."
	end
	if Hands.asleep(raw) then
		return Scenes.answer(sim, life, event, Scenes.OUT)
	end
	local plan = Hands.plan(play, seedOf(life, event), skillOf(life, play))
	local score = Hands.judge(plan, raw)
	if not score then
		return nil, "That didn't come through. Try again."
	end
	local n = play.ends[Hands.grade(score)] or play.ends.poor or 1
	return { index = n, choice = event.choices[n], score = score }, nil
end

-- the log's words for what was done, when the choice's own label isn't all of it
function Scenes.label(sim: any, life: any, event: any, move: any): string?
	local picks = move.rest and move.rest.picks
	if not picks then
		return nil
	end
	local names = {}
	for _, i in picks do
		local place = event.play.at and event.play.at[i]
		local who = if place and place.who then Scenes.who(sim, life, place.who) else nil
		table.insert(names, say(sim, life, event.choices[i].label, who and who.name))
	end
	return "First: " .. table.concat(names, ". Then: ")
end

-- what comes with the choice, once its own result has landed: the ones you got to second, and
-- the ones you never got to
function Scenes.after(sim: any, life: any, event: any, move: any, report: any, apply: (any) -> ())
	life.play = nil
	local rest = move.rest
	if not rest then
		return
	end
	if rest.felt and life.alive then
		sim:push(life, report, { kind = "system", text = rest.felt })
	end
	if not rest.picks then
		return
	end
	local pack = sim.pack
	local function more(result: any)
		if type(result) ~= "table" or not life.alive then
			return
		end
		apply(result)
		-- (what a life remembers of it, as Games/BitLeveling/Memory does for any choice)
		if pack.memory and pack.memory.applyResult and life.ls then
			if type(result.page) == "string" and pack.lifeStory then
				pack.lifeStory.page(sim, life, result.page)
			end
			pack.memory.applyResult(sim, life, event, result, if report.entries then report else nil)
		end
	end
	for order, i in rest.picks do
		if order > 1 then
			more(event.choices[i].second or event.choices[i].result)
		end
	end
	for i, c in event.choices do
		if not table.find(rest.picks, i) then
			more(c.missed)
		end
	end
end

-- ── is it written right? (Engine/Validate) ──
-- it = { err(where, msg), warn, cond(where, c), tokens(where, text, when), result(where, r, when), pack }
local MOODS = { calm = 1, smile = 1, joy = 1, grin = 1, soft = 1, shy = 1, curious = 1, surprised = 1, playful = 1, smirk = 1, daring = 1, focused = 1, resolute = 1, stern = 1, fierce = 1, tired = 1, sad = 1, bored = 1, afraid = 1, shout = 1 }
Scenes.MOODS = MOODS
local KEYS = {
	talk = { kind = 1, soft = 1, who = 1, start = 1, nodes = 1, line = 1 },
	clock = { kind = 1, soft = 1, seconds = 1, late = 1, line = 1 },
	look = { kind = 1, soft = 1, most = 1, line = 1, spots = 1, dark = 1 },
	hands = { kind = 1, soft = 1, how = 1, stat = 1, level = 1, seconds = 1, shape = 1, skin = 1, line = 1, button = 1, ends = 1 },
	first = { kind = 1, soft = 1, most = 1, line = 1, at = 1 },
}
local REPLY_KEYS = { to = 1, ends = 1, warm = 1, note = 1, requires = 1 }
Scenes.SKINS = { door = 1, rope = 1, child = 1, pipe = 1, letter = 1, carry = 1, seam = 1, water = 1, badge = 1, drum = 1, warm = 1, light = 1 }
function Scenes.check(where: string, e: any, it: any)
	local play = e.play
	local at = where .. ".play"
	if type(play) ~= "table" or not Scenes.KINDS[play.kind] then
		it.err(at, "needs kind = talk, clock, look, hands or first")
		return
	end
	for k in play do
		if not KEYS[play.kind][k] then
			it.err(at, "unknown key '" .. tostring(k) .. "' for " .. play.kind)
		end
	end
	if type(e.choices) ~= "table" then
		it.err(at, "a card that's played needs choices: where it can lead")
		return
	end
	local n = #e.choices
	-- (what's there when it's read like any other card)
	local plainly = 0
	for i, c in e.choices do
		if c.played ~= nil and not play.soft then
			it.err(where .. ".choices[" .. i .. "]", "played = true is for a card that can also be read (play.soft)")
		end
		plainly += if c.played then 0 else 1
	end
	if play.soft and plainly < 2 then
		it.err(at, "read like any other card it needs two choices without `played`")
	end
	local function words(w: string, text: any, most: number)
		if type(text) ~= "string" and type(text) ~= "table" then
			it.err(w, "missing words")
			return
		end
		it.tokens(w, text, e.when)
		for _, t in if type(text) == "table" then text else { text } do
			if type(t) == "string" and #t > most then
				it.err(w, "is " .. #t .. " letters long; " .. most .. " at most")
			end
		end
	end
	local function person(w: string, who: any)
		if type(who) ~= "table" then
			it.err(w, "needs who = { role | rel | name | cast }")
		elseif who.role and not ({ pal = 1, rival = 1, mentor = 1, kin = 1 })[who.role] then
			it.err(w, "who.role is pal, rival, mentor or kin")
		elseif who.rel and not it.pack.relationKinds[who.rel] then
			it.err(w, "who.rel '" .. tostring(who.rel) .. "' isn't a relation kind")
		elseif not (who.role or who.rel or who.name or who.cast or who.fam) then
			it.err(w, "who has no name")
		end
	end
	local used = {}
	local function target(w: string, i: any)
		if type(i) ~= "number" or not e.choices[i] then
			it.err(w, "leads to choice " .. tostring(i) .. ", which the card doesn't have")
		else
			used[i] = true
		end
	end
	if play.line ~= nil then
		words(at .. ".line", play.line, 90)
	end
	if play.kind == "talk" then
		person(at .. ".who", play.who)
		if type(play.nodes) ~= "table" then
			it.err(at, "a talk needs nodes")
			return
		end
		local starts = {}
		for i, row in if type(play.start) == "table" then play.start else { play.start } do
			table.insert(starts, if type(row) == "table" then row[2] else row)
			if type(play.start) == "table" and i == #play.start and type(row) == "table" then
				it.err(at .. ".start", "ends with a node for everybody else")
			end
		end
		if #starts == 0 then
			it.err(at, "start names no node")
		end
		local reached = {}
		local function visit(id: any, path: { [any]: boolean }, depth: number)
			local node = play.nodes[id]
			local w = at .. ".nodes." .. tostring(id)
			if not node then
				it.err(w, "isn't there")
				return
			end
			if path[id] then
				it.err(w, "leads back to itself: a talk goes forward")
				return
			end
			if depth > 5 then
				it.err(w, "is the " .. depth .. "th thing said; five at most")
				return
			end
			local first = not reached[id]
			reached[id] = true
			path[id] = true
			if first then
				words(w .. ".say", node.say, 190)
				if node.mood and not MOODS[node.mood] then
					it.err(w, "mood '" .. tostring(node.mood) .. "' isn't one")
				end
			end
			if type(node.replies) ~= "table" or #node.replies < 2 or #node.replies > 4 then
				it.err(w, "needs two to four things to say")
				return
			end
			local free = 0
			for i, r in node.replies do
				local rw = w .. "." .. i
				if first then
					words(rw, r[1], 64)
					for k in r do
						if k ~= 1 and not REPLY_KEYS[k] then
							it.err(rw, "unknown key '" .. tostring(k) .. "'")
						end
					end
					it.cond(rw .. ".requires", r.requires)
				end
				free += if r.requires then 0 else 1
				if (r.to == nil) == (r.ends == nil) then
					it.err(rw, "needs either `to` or `ends`")
				end
				for _, row in if type(r.to) == "table" then r.to elseif r.to then { { 0, r.to } } else {} do
					visit(row[2], path, depth + 1)
				end
				for _, row in if type(r.ends) == "table" then r.ends elseif r.ends then { { 0, r.ends } } else {} do
					target(rw, row[2])
				end
			end
			if free < 1 then
				it.err(w, "everybody needs something they can say")
			end
			path[id] = nil
		end
		for _, id in starts do
			visit(id, {}, 1)
		end
		for id in play.nodes do
			if not reached[id] then
				it.err(at .. ".nodes." .. tostring(id), "nobody gets there")
			end
		end
		for i, c in e.choices do
			if not used[i] then
				-- (read like any other card, a choice may ask for something; the talk then has one of its own)
				if not (play.soft and c.requires) then
					it.err(where .. ".choices[" .. i .. "]", "no talk ends there")
				end
			elseif c.requires then
				it.err(where .. ".choices[" .. i .. "]", "where a talk ends can't have `requires`")
			end
		end
	elseif play.kind == "clock" then
		target(at .. ".late", play.late)
		if e.choices[play.late or 0] and e.choices[play.late].requires then
			it.err(at, "doing nothing is always possible: no `requires` on the late choice")
		end
		if type(play.seconds) ~= "number" or play.seconds < 6 or play.seconds > 40 then
			it.err(at, "seconds is a number from 6 to 40")
		end
	elseif play.kind == "look" then
		if type(play.spots) ~= "table" or #play.spots < 2 then
			it.err(at, "needs two to four spots")
			return
		end
		local ids, always = {}, 0
		for i, s in play.spots do
			local w = at .. ".spots[" .. i .. "]"
			if type(s.id) ~= "string" or ids[s.id] then
				it.err(w, "needs an id of its own")
			else
				ids[s.id] = true
			end
			words(w .. ".name", s.name, 30)
			words(w .. ".say", s.say, 200)
			if s.at ~= nil and (type(s.at) ~= "table" or type(s.at[1]) ~= "number" or type(s.at[2]) ~= "number") then
				it.err(w, "at is { x, z }")
			end
			it.cond(w .. ".requires", s.requires)
			always += if s.requires then 0 else 1
		end
		if always < 2 or always > 4 then
			it.err(at, "two to four spots have to be there for everybody")
		end
		local plain = 0
		for i, c in e.choices do
			if c.found == nil then
				plain += 1
			else
				for _, id in if type(c.found) == "table" then c.found else { c.found } do
					if not ids[id] then
						it.err(where .. ".choices[" .. i .. "]", "found '" .. tostring(id) .. "' isn't a spot")
					end
				end
				if type(c.found) == "table" and #c.found > (play.most or #play.spots) then
					it.err(where .. ".choices[" .. i .. "]", "needs more looks than there are")
				end
			end
		end
		if plain < 1 then
			it.err(at, "one choice has to be there without looking")
		end
		if plain == n then
			it.err(at, "nothing you find opens anything: give a choice `found`")
		end
	elseif play.kind == "hands" then
		if not Hands.HOW[play.how] then
			it.err(at, "how is hold, beat or trace")
		end
		if play.shape and not Hands.SHAPES[play.shape] then
			it.err(at, "shape '" .. tostring(play.shape) .. "' isn't one")
		end
		if play.skin and not Scenes.SKINS[play.skin] then
			it.err(at, "skin '" .. tostring(play.skin) .. "' isn't one")
		end
		if play.stat and not it.pack.stats[play.stat] then
			it.err(at, "stat '" .. tostring(play.stat) .. "' isn't one")
		end
		words(at .. ".line", play.line, 90)
		if play.how ~= "trace" or play.button then
			words(at .. ".button", play.button, 16)
		end
		if type(play.ends) ~= "table" or not play.ends.good or not play.ends.poor then
			it.err(at, "needs ends = { good, fair?, poor }")
		else
			for g, i in play.ends do
				target(at .. ".ends." .. tostring(g), i)
				if e.choices[i] and e.choices[i].requires then
					it.err(at, "where hands lead can't have `requires`")
				end
			end
		end
	else
		if n < 3 or n > 4 then
			it.err(at, "needs three or four places")
		end
		if (play.most or 2) >= n then
			it.err(at, "there's time for everybody: then it isn't a choice")
		end
		for i, c in e.choices do
			local w = where .. ".choices[" .. i .. "]"
			if c.requires or c.clash or c.battle then
				it.err(w, "a place to be is only that: no requires, no fight")
			end
			if c.missed == nil then
				it.err(w, "needs `missed`: what happens when you never get there")
			end
			it.result(w .. ".second", c.second, e.when)
			it.result(w .. ".missed", c.missed, e.when)
			local place = play.at and play.at[i]
			if place then
				if place.who then
					person(at .. ".at[" .. i .. "].who", place.who)
				end
				words(at .. ".at[" .. i .. "].line", place.line, 110)
				if place.mood and not MOODS[place.mood] then
					it.err(at .. ".at[" .. i .. "]", "mood '" .. tostring(place.mood) .. "' isn't one")
				end
			end
		end
	end
	if play.kind ~= "look" then
		for i, c in e.choices do
			if c.found ~= nil then
				it.err(where .. ".choices[" .. i .. "]", "found only means something on a card where you look round")
			end
			if (c.second ~= nil or c.missed ~= nil) and play.kind ~= "first" then
				it.err(where .. ".choices[" .. i .. "]", "second and missed belong to who-first cards")
			end
		end
	end
end

return Scenes
