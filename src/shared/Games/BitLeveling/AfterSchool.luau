--[[
	SCHOOL TOMORROW, A GATE TONIGHT (BitLeveling, ORIGINAL GAME CONTENT): pack.afterSchool. A Hunter of twelve to seventeen
	has a school as well, and there somebody wants something out of a Gate: a trumpet, a picture of a boss in focus, a hall
	without a scratch, three blue mushrooms. Four small stories of three cards (Events/After_School), dealt by the life
	from the first Gate on, one card after a Gate and never two; a second story from fourteen on, and no more than that.

	What you answer is what happens in the NEXT GATE. Either there is something to do in it (an `ask`, played by
	server/HunterLive/AfterSchool), or something of your life goes in with you (a `pocket`: Carry), or you said no.
	How it went is how the next card begins ({asBack}). Nothing is lost by failing: it is only told another way.

		STORIES[id]   who     whose note is in your pocket
		              asks    [card][answer] = { k, ... } what there is to do, or nil
		                      find   things to pick up, one in each hall: { "trumpet", ... }; careful: a blow spoils it;
		                             boss: it stands in the boss's hall, and only while the boss does
		                      photo  stand still near the boss; near: how near it has to be (else it's a bit far off)
		                      clean  the first `halls` without being hit, or `boss`: at most so many blows from the boss
		                      quick  through the whole Gate in time
		              pocket  [card][answer] = a key of Carry.LIST
		              back    [card][answer] = how it went: { well, not quite, not at all }, or one line for all
		life.asch = { s = story, step = card waiting or answered, ans = { answer, ... }, res = { how it went, ... },
		              ask = { k, ..., q = 2 | 1 | 0, tries }?, open = true (a card is on its way), n = Gates since, done = { story, ... } }
		Plain data, and an old save has none. tests/after_school_check.luau.
]]

local A = {}
A.FROM, A.TO, A.SECOND = 12, 17, 14 -- (ages: the first story, the last year of it, and the second story)
A.TRIES = 2 -- (Gates in which it can be done, before the next card says that it wasn't)
A.REST = 3 -- (Gates between one story and the next)
A.TOKENS = { asBack = 1, asGift = 1 }

A.ORDER = { "band", "paper", "dare", "soup" }
A.STORIES = {
	band = {
		who = "Wim", gift = "wr_kid_mouthpiece", role = nil,
		asks = {
			{ { k = "find", things = { "trumpet" }, careful = true }, { k = "find", things = { "trumpet", "triangle" }, careful = true }, nil },
			{ { k = "quick" }, nil, nil },
		},
		pocket = { nil, { nil, "tune", "window" } } :: any,
		note = {
			{ "IT'S GOLD. IT GOES BAARP. THANK YOU. WIM.", "A TRUMPET (BIG) AND A TRIANGLE (SMALL). THANK YOU. WIM." },
			{ "SIX O'CLOCK. I'M THE SECOND SONG. WIM." },
		},
		back = {
			{
				{ "'Not ONE new dent,' says Wim. She has counted. It had eleven before.", "The trumpet has got new dents. Wim counts them, and gives every one a name. The biggest is called after you.", "You couldn't find it. Wim nods for a long time. She's made one herself, out of a hose and a funnel. It's nearly a trumpet." },
				{ "A trumpet AND a triangle, and not one new dent. Wim hits the triangle, once, and you both listen until it's quite gone.", "The trumpet has got new dents, and the triangle's more of a square. 'It's better,' says Wim. 'Now it's got a top.'", "You couldn't find them. Wim nods for a long time. She's made a trumpet herself, out of a hose and a funnel, and a triangle out of a coat hanger." },
				"Wim went to look for it by herself. The wardens found her at the yellow tape, with a torch and a sandwich. The trumpet was lying right there. It had come out to meet her, she says.",
			},
			{
				{ "You ran out of a Gate and into a concert, and sat down in row two with your weapon still on your back. You heard every note. Some of them were right.", "You were late. You only heard the last note, from the corridor. It was a very long one. Wim had held it until she saw you.", "You were late. You only heard the last note, from the corridor. It was a very long one. Wim had held it until she saw you." },
				"There's a picture of the concert up in the hall. Everybody in it is looking at Wim. You're the one with your mouth open.",
				"'I played till eight o'clock,' says Wim. 'Out of the window. Somebody threw a shoe. I've kept the shoe.'",
			},
		},
	},
	paper = {
		who = "{lsPal}", role = "pal", gift = "wr_kid_press_card",
		asks = {
			{ { k = "photo", near = 30 }, { k = "photo", near = 15 }, nil },
			{ { k = "clean", halls = 1 }, nil, { k = "photo", near = 15 } },
		},
		note = {
			{ "STAND STILL. HOLD YOUR BREATH. IN FOCUS!!", "TEETH. I WANT TO SEE ITS TEETH." },
			{ "SHE'S WATCHING. NOT ONE SCRATCH. NO PRESSURE.", nil :: any, "FOR HER WALL. MAKE IT SMILE." },
		},
		back = {
			{
				{ "It's as sharp as glass. You can count its teeth. The boss looks as if somebody had just called its name.", "It's a bit far away. You can see that it's a boss, and you can see that it isn't happy.", "It's a picture of your own boot. It's very sharp. {lsPal} puts it on page one all the same. HUNTER'S BOOT, it says." },
				{ "It's as sharp as glass. You can count its teeth. There are sixty-one. {lsPal} has printed them life-size.", "It's a bit far away for teeth. {lsPal} has drawn an arrow on it. TEETH, it says, HERE.", "It's a picture of your own boot. It's very sharp. {lsPal} puts it on page one all the same. HUNTER'S BOOT, it says." },
				"{lsPal}'s drawing is on page one. It's got nineteen legs and a hat. The paper sells out by the first bell.",
			},
			{
				{ "'One hall, and not one scratch,' wrote the warden. The principal has had it framed. The paper has its own room now. It used to be a cupboard.", "'Was hit,' wrote the warden, 'and got up, and went on.' The principal read that line three times. 'Wear a helmet,' she said. The paper goes on.", "'Was hit,' wrote the warden, 'and got up, and went on.' The principal read that line three times. 'Wear a helmet,' she said. The paper goes on." },
				"{lsPal} made the whole paper alone, in detention. It's the best one yet. You're in it. It's the back of your head.",
				{ "It hangs behind the principal's desk now, as big as a door. Nobody has been late since.", "It hangs behind the principal's desk now. 'What IS it?' people ask. 'Far away,' says the principal. 'That's how I like it.'", "You forgot her picture. She has hung up the frame anyway, with nothing in it. The small ones say it's the scariest of them all." },
			},
		},
	},
	dare = {
		who = "{lsRival}", role = "rival", gift = "wr_kid_bag_tag",
		asks = {
			{ { k = "clean", halls = 1 }, { k = "clean", halls = 2 }, nil },
			{ { k = "clean", boss = 5 }, { k = "quick" }, nil },
		},
		note = {
			{ "ONE HALL. I'LL KNOW. I ALWAYS KNOW.", "TWO HALLS. EVERYBODY KNOWS NOW. GOOD LUCK." },
			{ "FIVE. I'M COUNTING.", "I'M ALREADY IN MINE." },
		},
		back = {
			{
				{ "{lsRival} carries both bags for a week, very straight, like a soldier. On Thursday you find a brick in yours. You'd put it there yourself. {lsRival} never said a word.", "You carry both bags for a week. {lsRival}'s is very heavy. On Thursday you look inside. It's a brick. 'Training,' says {lsRival}.", "You carry both bags for a week. {lsRival}'s is very heavy. On Thursday you look inside. It's a brick. 'Training,' says {lsRival}." },
				{ "Two halls, and not one scratch. {lsRival} carries both bags for a week, and tells everybody on the stairs why, in a very loud voice, as if it had been {lsRival}'s idea.", "You carry both bags for a week, up all the stairs, past everybody that {lsRival} told. {lsRival} holds the doors open for you. All of them.", "You carry both bags for a week, up all the stairs, past everybody that {lsRival} told. {lsRival} holds the doors open for you. All of them." },
				"{lsRival} walks in front of you all week with a very big bag, and groans. It's empty. You can see that it's empty.",
			},
			{
				{ "'FIVE?' says {lsRival}. 'You really did it. I asked the warden. I asked him twice.' {lsRival} carries you, this time, bags and all, as far as the corner.", "'More than five,' says {lsRival}. 'I've got a list.' There's really a list. Right at the bottom it says: got up every time. {lsRival} has tried to rub that out.", "'More than five,' says {lsRival}. 'I've got a list.' There's really a list. Right at the bottom it says: got up every time. {lsRival} has tried to rub that out." },
				{ "You were out first. You sat on the curb and waited. When {lsRival} came out you had two ice creams. One of them had melted. That one was {lsRival}'s.", "{lsRival} was out first, and waited. 'Where WERE you?' says {lsRival}, much too loudly, and holds out an ice cream. It has melted. It must have been a long time.", "{lsRival} was out first, and waited. 'Where WERE you?' says {lsRival}, much too loudly, and holds out an ice cream. It has melted. It must have been a long time." },
				"You carry both bags for a week. {lsRival} carries your lunch. Nobody asked for that. {lsRival} carries it as if it were made of glass.",
			},
		},
	},
	soup = {
		who = "Mrs. Dot", gift = "wr_kid_ladle", role = nil,
		asks = {
			{ { k = "find", things = { "mushroom", "mushroom", "mushroom" } }, { k = "find", things = { "pepper" }, boss = true }, nil },
			{ { k = "find", things = { "mushroom", "mushroom", "mushroom" }, careful = true }, nil, nil },
		},
		pocket = { nil, { nil, "soup", nil } } :: any,
		note = {
			{ "THE BLUE ONES. NOT THE BROWN ONES. NEVER THE BROWN ONES.", "RED, AND ANGRY. PICK IT BEFORE THE BIG ONE FALLS." },
			{ "FRESH ONES! IF THEY POP, THEY'RE NOT FRESH." },
		},
		back = {
			{
				{ "Three blue mushrooms go in. The pot goes quiet. Then, very softly, it says 'mmm.'", "There weren't quite three. So the soup's only blue around the edges. Everybody eats the edges.", "You came back with an empty bag. Mrs. Dot looks into it for a long time. Then she puts the bag in. It isn't bad." },
				{ "One pepper goes in. The first boy in the line says nothing for a while. Then he says 'HA,' and all the lights flicker.", "One pepper goes in. The first boy in the line says nothing for a while. Then he says 'HA,' and all the lights flicker.", "The pepper had turned to ash in your hand. Mrs. Dot puts in the ash. 'Pepper's pepper,' she says. The whole line is crying. They all want more." },
				"It's still gray. But Mrs. Dot has told everybody that a real Hunter likes it gray. Now they all do.",
			},
			{
				{ "The inspector had three bowls, and left his form behind. On the line for PROBLEMS he had drawn a small mushroom with a smile.", "The mushrooms had burst in the bag. The inspector got blue soup, blue fingers and a blue tie. He hummed all the way to his car.", "There weren't any mushrooms, so the inspector got the gray one. 'Like at my school,' he said, and had to sit down. He ate all of it." },
				"The inspector looked at the soup. Then he looked at you. You looked at the soup. He ate the soup.",
				"The inspector comes every Thursday now. He hums. He brings his own spoon.",
			},
		},
	},
} :: { [string]: any }

-- met again, years later: what the first answer puts in your pocket for the next Gate
A.LATER = {
	as_later_band = { who = "Wim", pocket = "tune" },
	as_later_soup = { who = "Mrs. Dot", pocket = "soup" },
} :: { [string]: any }

function A.install(pack: any): any
	local api: any = { STORIES = A.STORIES, ORDER = A.ORDER, LATER = A.LATER }
	pack.afterSchool = api
	local story = pack.lifeStory

	local function state(life: any): any
		local st = type(life) == "table" and life.asch
		return if type(st) == "table" and A.STORIES[st.s] then st else nil
	end
	api.state = state
	-- which one next: one this life hasn't had, and the ones this player met in the last lives go last
	function api.deal(life: any): string?
		local had = {}
		for _, id in (type(life.asch) == "table" and life.asch.done) or {} do
			had[id] = true
		end
		local best, least = nil, math.huge
		for i, id in A.ORDER do
			if not had[id] then
				local ago = pack.variety and pack.variety.metIn and pack.variety.metIn(life, "as_" .. id .. "_1")
				local h = 7
				for c = 1, #tostring(life.id) do
					h = (h * 33 + string.byte(tostring(life.id), c) * i) % 2147483629
				end
				local w = (h * 48271 + i * 7919) % 1000 + (if ago then 1000 * (12 - math.min(ago, 10)) else 0)
				if w < least then
					best, least = id, w
				end
			end
		end
		return best
	end
	local function open(sim: any, life: any, st: any)
		local s = A.STORIES[st.s]
		if s.role and story and story.ensure then
			story.ensure(sim, life, s.role)
			local rel = story.cast(sim, life, s.role)
			if not rel or not rel.alive then
				st.over = true -- (nobody left to ask)
				return
			end
		end
		st.step = (st.step or 0) + 1
		st.open = true
		table.insert(life.queue, 1, "as_" .. st.s .. "_" .. st.step)
	end
	local function finish(life: any, st: any)
		life.asch = { done = st.done or {}, n = 0 }
		table.insert(life.asch.done, st.s)
	end

	-- ── A GATE IS OVER (Engine/HunterWorld, right before the Association counts it): is it time for the next card? ──
	function api.gate(sim: any, life: any, won: boolean)
		if not life.alive or life.age < A.FROM or not life.flags.licensed or life.flags.world_rewritten then
			return
		end
		local st = state(life)
		if life.age > A.TO then
			-- (school is over. What was asked is let go)
			if st then
				finish(life, st)
			end
			return
		end
		if not st then
			local old = type(life.asch) == "table" and life.asch or { done = {}, n = A.REST }
			old.n = (old.n or 0) + 1
			local many = #(old.done or {})
			if not won or many >= 2 or (many == 1 and (life.age < A.SECOND or old.n <= A.REST)) then
				if many > 0 then
					life.asch = old
				end
				return
			end
			local id = api.deal(life)
			if not id then
				return
			end
			life.asch = { s = id, step = 0, ans = {}, res = {}, done = old.done or {}, n = 0 }
			open(sim, life, life.asch)
			return
		end
		if st.open then
			return -- (the card is still lying there)
		end
		if st.over then
			finish(life, st)
			return
		end
		local ask = st.ask
		if ask and ask.q == nil then
			ask.tries = (ask.tries or 0) + 1
			if ask.tries < A.TRIES then
				return
			end
			ask.q = 0
		end
		if ask then
			st.res[st.step] = ask.q
			st.ask = nil
		end
		open(sim, life, st)
	end

	-- ── what there is to do in there (server/HunterLive/AfterSchool) ──
	-- -> { k, things?, careful?, boss?, near?, halls?, who, note, got }?   nil: nothing, or it's done
	function api.ask(sim: any, life: any): any?
		local st = state(life)
		if not st or not st.ask or st.ask.q ~= nil or st.open then
			return nil
		end
		local s = A.STORIES[st.s]
		local out = table.clone(st.ask)
		out.story, out.step = st.s, st.step
		out.who = api.name(sim, life, s.who)
		out.note = (s.note[st.step] or {})[st.ans[st.step]]
		return out
	end
	function api.name(sim: any, life: any, who: string): string
		if string.sub(who, 1, 1) ~= "{" then
			return who
		end
		local ctx: any = {}
		if story and story.fillTokens then
			story.fillTokens(sim, life, ctx)
		end
		return tostring(ctx[string.sub(who, 2, -2)] or "Somebody")
	end
	-- how it went: 2 well, 1 not quite, 0 not at all. Said again later it can only get worse (a dent in a trumpet);
	-- again = true: it was done over, and better (a second picture)
	function api.result(life: any, q: number, again: boolean?)
		local st = state(life)
		if st and st.ask then
			st.ask.q = if st.ask.q and not again then math.min(st.ask.q, q) else q
		end
	end
	-- what to do, for the life screen's goal: { text, why }
	local GOAL = {
		find = function(ask: any): string
			local t = ask.things[1]
			return if t == "trumpet" then "Find Wim's trumpet" elseif t == "pepper" then "Pick a pepper for Mrs. Dot" else "Find mushrooms for Mrs. Dot"
		end,
		photo = function(_ask: any): string
			return "Take a picture of a boss"
		end,
		clean = function(ask: any): string
			return if ask.boss then string.format("Take at most %d boss hits", ask.boss) elseif ask.halls == 2 then "Dodge all hits in 2 halls" else "Dodge all hits in 1 hall"
		end,
		quick = function(_ask: any): string
			return "Be quick in your next Gate"
		end,
	}
	function api.goal(life: any): any?
		local st = state(life)
		local ask = st and not st.open and st.ask
		if not ask or ask.q ~= nil or not GOAL[ask.k] then
			return nil
		end
		return { text = GOAL[ask.k](ask), why = "Somebody at school is waiting for it. It's in your next Gate. Tap here to go to one." }
	end

	-- ── an answer ──
	function api.after(sim: any, life: any, event: any, choice: any, report: any)
		local later = A.LATER[event.id]
		if later then
			if table.find(event.choices, choice) == 1 and pack.carry then
				pack.carry.state(life).pocket = { k = later.pocket, who = later.who }
			end
			return
		end
		local id, n = string.match(tostring(event.id), "^as_(%l+)_(%d)$")
		local st = state(life)
		if not id or not st or st.s ~= id then
			return
		end
		local step, i = tonumber(n) :: number, table.find(event.choices, choice) or 1
		local s = A.STORIES[id]
		st.step, st.open, st.ans[step] = step, nil, i
		if step >= 3 then
			if i == 1 and s.gift and sim.giveGear then
				sim:giveGear(life, s.gift, (report and report.entries) or {})
			end
			finish(life, st)
			return
		end
		local ask = (s.asks[step] or {})[i]
		st.ask = ask and table.clone(ask) or nil
		local pocket = s.pocket and s.pocket[step] and s.pocket[step][i]
		if pocket and pack.carry then
			pack.carry.state(life).pocket = { k = pocket, who = api.name(sim, life, s.who) }
		end
	end
	function api.fillTokens(_sim: any, life: any, ctx: any)
		local st = state(life)
		local s = st and A.STORIES[st.s]
		local at = st and (st.step or 1) - 1 or 0
		local rows = s and s.back[at]
		local row = rows and rows[st.ans[at] or 3]
		local line = if type(row) == "table" then row[3 - (st.res[at] or 0)] else row
		line = tostring(line or "")
		-- (their names are the life's own)
		ctx.asBack = (string.gsub(line, "{(ls%a+)}", function(k: string): string?
			return ctx[k]
		end))
		local item = s and pack.gear and pack.gear[s.gift]
		ctx.asGift = if item then item.name .. ": " .. (string.gsub(tostring(item.effect or "to wear"), "%.$", "")) else "Something to wear"
	end

	if story then
		local after, fill = story.afterChoice, story.fillTokens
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
		for t in A.TOKENS do
			merged[t] = 1
		end
		pack.variety.TOKENS = merged
		local tokens = pack.variety.tokens
		pack.variety.tokens = function(sim: any, life: any, ctx: any, text: string?)
			tokens(sim, life, ctx, text)
			if text == nil or string.find(text, "{as", 1, true) then
				if story then
					story.fillTokens(sim, life, ctx)
				end
			end
		end
	end
	return api
end

return A
