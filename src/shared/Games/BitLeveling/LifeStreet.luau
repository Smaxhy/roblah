--[[
	YOUR PEOPLE IN THE STREET (BitLeveling, ORIGINAL GAME CONTENT): pack.lifeStreet. When a Hunter
	walks the city, somebody out of their own life may be standing there: somebody a choice brought
	round (Ways: a door), your family, your friend, your rival, your mentor; and the next person in
	the life's main story (MainStories). server/HunterLive/LifePeople stands them up, one or two a
	player; only that player hears what they say.

		pack.lifeStreet.next(sim, life, skip?) -> want | nil
			want = { key, name, kind = "civilian" | "hunter" | "staff", seed, open, a, b?, place? }
			       open: the words over their head (anybody may read them: never a secret)
			       a, b: what the player may press; place: a mark of the map (nil: anywhere near)
		pack.lifeStreet.answer(sim, life, key, n, report?) -> text | nil, go?
			what they say to that, and what it does. The same key answers once. go: it was a Gate
			of a main story, and the server walks you in (MainStories)

	How they talk depends on who you've turned out to be (Ways.side) and on how things are between
	you (the bond). The first word in a year counts as time spent together.
]]

local L = {}

-- somebody a door brought: who they are, what's over their head, what they say first
local DOOR = {
	shop = {
		{ name = "Shopkeeper", kind = "civilian", open = "There you are! Come here a second.", say = "'Put your money away. Well, put some of it away.'" },
		{ name = "Shopkeeper", kind = "civilian", open = "Oh. It's you.", say = "'We're open,' they say. It isn't a welcome. It's just a fact." },
	},
	district = {
		{ name = "Neighbor", kind = "civilian", open = "Hey! You with the coat!", say = "'You don't queue here,' they say. 'Not you.'" },
		{ name = "Neighbor", kind = "civilian", open = "...", say = "They stop talking when you get near. Then one of them doesn't." },
	},
	job = {
		{ name = "Old hand", kind = "staff", open = "Are you looking for work?", say = "'You don't need to fill anything in,' they say. 'We asked about you already.'" },
		{ name = "Old hand", kind = "staff", open = "I know that face.", say = "'I'm not saying never,' they say. 'I'm saying bring a good reason.'" },
	},
	guild = {
		{ name = "Guild scout", kind = "hunter", open = "Somebody wants to meet you.", say = "'They've heard about you,' says the scout. 'The good version.'" },
		{ name = "Guild scout", kind = "hunter", open = "It's about your name.", say = "'They've heard about you,' says the scout. 'They'll want to see more of you first.'" },
	},
	exam = {
		{ name = "Examiner", kind = "staff", open = "Hold out your hands. Good.", say = "'Come and be read again,' says the examiner. 'Don't leave it ten years, like everybody does.'" },
		{ name = "Examiner", kind = "staff", open = "Hold out your hands. Hm.", say = "The examiner looks at your hands for a long time, and writes one word, and covers it up." },
	},
}

-- the cast: role -> list of { when, line }. when: heart, nerve, word = the side it needs; near /
-- far = the bond; gate = has been in one; ally, enemy = the rival. The first that fits and hasn't
-- been said lately is said; the last ones fit anybody. kid: what you did as a child (Childhood.fits). With nothing new to say, nobody stops you.
local SAY = {
	pal = {
		{ { kid = { "siren", 1, "pal" } }, "'You came back for me,' says {who}, out of nowhere. 'When the siren went. I think about it when I can't sleep. And then I can.'" },
		{ { kid = { "siren", 2 } }, "'You didn't come back for me, that time,' says {who}. 'I've thought about it a lot. I'd have gone for them too.' {who} means it. You can tell." },
		{ { kid = { "siren", 3 } }, "'You held the door,' says {who}. 'I was so angry with you. I was so small.' {who} looks at the shelter sign. 'Somebody had to hold the door.'" },
		{ { kid = { "street", 2, v = 2 } }, "'You've still got my ball,' says {who}. You laugh. {who} isn't laughing. 'Tomorrow, you said,' says {who}." },
		{ { kid = { "street", nil, v = 3 } }, "{who} is standing on a bench. 'Floor's lava,' says {who}, and waits. There are people looking. You get up there." },
		{ { kid = { "street" } }, "{who} hits you on the arm. 'You're it,' says {who}, and walks away, slowly, like somebody who has waited years to do that." },
		{ { far = true }, "'I nearly crossed the road,' says {who}. 'Then I thought, no. You cross it.' Neither of you does." },
		{ { heart = 1 }, "'Someone at work told me a story about somebody kind,' says {who}. 'It took me ten minutes to notice it was you.'" },
		{ { heart = -1 }, "'People ask me if you're really like that,' says {who}. 'I say: like what? And they go quiet.' {who} hands you half a bun. 'You're not, though. Are you?'" },
		{ { nerve = 1 }, "'My mom's stopped asking how you are,' says {who}. 'She just looks at the news, and then at me.'" },
		{ { nerve = -1 }, "'I've got a torch in every coat now,' says {who}. 'That's your fault.' They show you. It works." },
		{ { word = 1 }, "'Tell me the truth,' says {who}, turning round. 'Does this coat look stupid?' It does. You say so. {who} hugs you." },
		{ { word = -1 }, "'If anybody asks,' says {who}, 'I was with you on Tuesday.' You look at each other. 'Somebody did ask,' says {who}." },
		{ {}, "'Remember when we thought twenty was old?' says {who}. You both watch a twenty-year-old fall off a wall." },
		{ {}, "{who} is trying to eat a hot thing without waiting. You wait. You've been waiting for {who} to learn this since you were nine." },
		{ {}, "'I was going to ring you,' says {who}. 'I'm always just going to ring you.' You both ring each other, right there, to be even." },
		{ {}, "{who} has a list. 'Things to tell you,' says {who}. It's four pages long. The first thing on it is 'hello'." },
		{ {}, "'I got you something,' says {who}. It's a stone. 'It looked like you,' says {who}. It does, a bit. You keep it." },
	},
	rival = {
		{ { kid = { "siren", 1, "rival" } }, "'I had it under control,' says {who}. You say what. 'My foot,' says {who}. 'In the boards. When we were small.' It's the nearest {who} has ever come to thank you." },
		{ { kid = { "race", 1 } }, "'You were winning,' says {who}. 'That night. You were winning and you stopped.' {who} is still angry about it. 'Who DOES that?'" },
		{ { kid = { "race", 2 } }, "'I let you have that bell,' says {who}. You both know. There's a small bell on {who}'s bag. It wasn't there last year." },
		{ { kid = { "race", 3, v = 2 } }, "'Nobody rang it,' says {who}. 'We both say so.' {who} looks round, to see that nobody's listening. 'It's still up there. NOBODY has rung it.'" },
		{ { kid = { "race", 3 } }, "'Who rang the bell?' says {who}. You say it. {who} has you say it again, for a friend." },
		{ { enemy = true }, "'You're in my way,' says {who}. It's a very wide street. {who} walks round you all the same, slowly, so you can see it's on purpose." },
		{ { enemy = true }, "{who} looks at your weapon, then at your shoes, then at nothing. 'Still here, then,' says {who}. From {who} that's nearly a hello." },
		{ { ally = true }, "'I had your back in that last one,' says {who}. 'You didn't see. I'm telling you so you know.' {who} waits. 'You can say thank you.'" },
		{ { ally = true, nerve = 1 }, "'You go first, I go second,' says {who}. 'We're not discussing it. Second is harder. Everybody knows that.'" },
		{ { heart = 1 }, "'It's annoying,' says {who}, 'how everybody likes you. I've checked. Everybody.'" },
		{ { heart = -1 }, "'They say you're worse than me now,' says {who}. {who} sounds a little bit hurt." },
		{ { word = 1 }, "'Who won, that time on the bridge?' says {who}. You tell the truth. It was {who}. {who} doesn't know what to do with their face." },
		{ { word = -1 }, "'I know what you did,' says {who}. You don't say anything. 'I don't, really,' says {who}. 'But look at you!'" },
		{ {}, "'I'm not following you,' says {who}, before you've said anything. 'This is where I buy my socks.'" },
		{ {}, "'How many?' says {who}. You say how many. {who} nods, and goes a bit pale, and walks off fast in the direction of a Gate." },
		{ {}, "'I beat you up those stairs,' says {who}. You didn't know it was a race. 'It's always a race,' says {who}." },
	},
	mentor = {
		{ { heart = 1, nerve = 1 }, "'You go in like you've got nobody at home,' says {who}, 'and you come out carrying somebody else's. Pick one.'" },
		{ { nerve = 1 }, "{who} looks at your boots. 'New ones,' says {who}. 'What happened to the old ones?' You tell them. 'Hm,' says {who}. 'And what did we learn?'" },
		{ { nerve = -1 }, "'You counted the ways out just now,' says {who}. 'I saw you. Two and a window.' {who} pats your arm. It's the best mark you've ever had." },
		{ { heart = -1 }, "'I taught you to be quick,' says {who}. 'I don't remember teaching you that face.' {who} buys you a tea. You both drink it standing up." },
		{ { word = -1 }, "'How are you?' says {who}. 'Fine,' you say. 'Try again,' says {who}, 'with your eyes on me.'" },
		{ {}, "'Show me your stance,' says {who}, in the middle of the street, with people going past. You do. {who} moves your left foot one inch." },
		{ {}, "{who} has got old sideways, a bit at a time. 'Don't help me with that bag,' says {who}. You help. 'I said don't,' says {who}, letting go." },
		{ {}, "'I had a dream you were late,' says {who}. 'You weren't in trouble. You were just late.' {who} looks at you. 'Don't be late.'" },
		{ {}, "'What did you do wrong this week?' says {who}. You tell them. 'Good,' says {who}. 'That's a small one. You're getting better at wrong.'" },
	},
	kin = {
		{ { far = true }, "'Oh,' says {who}. 'I thought it was somebody who looked like you.' {who} does up your top button anyway." },
		{ { heart = 1 }, "'A woman stopped me at the market,' says {who}. 'She said, are you the family? And she gave me a fish.' {who} is holding the fish." },
		{ { heart = -1 }, "'They're a bit scared of you at the baker's,' says {who}. {who} sounds proud, and then doesn't." },
		{ { nerve = 1 }, "{who} looks you over for holes, front and back, in the street, with people watching. 'Good,' says {who}. 'Now eat something.'" },
		{ { nerve = -1 }, "'You always held the rail,' says {who}. 'Even when you were two. I used to think: that one's going to be all right.'" },
		{ { word = 1 }, "'You could've just said you liked it,' says {who}. It's the jumper. It's always going to be the jumper." },
		{ { word = -1 }, "'Is it true?' says {who}. You say what. 'I don't know,' says {who}. 'That's what frightens me. There's always something.'" },
		{ {}, "'I'm not here to check on you,' says {who}, with a lunch box in each hand. 'I was passing. It's soup. Don't tip it.'" },
		{ {}, "'You walk just like them,' says {who}. {who} doesn't say who. You both go on a bit further than you needed to." },
		{ {}, "'I kept your room the same,' says {who}. 'I didn't, really. It's full of jars. But I kept the door the same.'" },
		{ {}, "{who} asks what you've eaten today. You start to say. 'That's not food,' says {who}, and takes you by the sleeve." },
	},
}
L.SAY, L.DOOR = SAY, DOOR
L.AGAIN = 15 -- years before a line may be heard again
L.ROLES = { "kin", "pal", "rival", "mentor" }
local HELLO = { kin = "Is that you?", pal = "Oi!", rival = "Well, well.", mentor = "Stand up straight." }

function L.install(pack: any): any
	local api: any = { SAY = SAY, DOOR = DOOR, sources = {} }
	pack.lifeStreet = api
	local ways = pack.ways

	local function side(life: any, way: string): number
		return if ways then (ways.side(life, way)) else 0
	end
	local function fits(life: any, rel: any, q: any): boolean
		if q.kid and not (pack.childhood and pack.childhood.fits(life, q.kid)) then
			return false
		end
		for _, way in { "heart", "nerve", "word" } do
			if q[way] and side(life, way) ~= q[way] then
				return false
			end
		end
		if q.far and (rel.bond or 50) >= 38 then
			return false
		end
		if q.ally and not (life.flags.ls_rival_ally or life.flags.ls_rival_even) then
			return false
		end
		if q.enemy and not life.flags.ls_rival_enemy then
			return false
		end
		return true
	end
	-- the line somebody of the cast has for you now (its number, and the words)
	-- (nobody says the same thing twice while you still remember it: they've nothing new, they wave)
	function api.line(life: any, role: string, rel: any): (number?, string?)
		local said = life.street and life.street.said or {}
		local i = nil
		for n, row in SAY[role] do
			local at = said[role .. n]
			if fits(life, rel, row[1]) and (not at or life.age - at >= L.AGAIN) then
				i = n
				break
			end
		end
		return i, i and (string.gsub(SAY[role][i][2], "{who}", rel.first)) or nil
	end
	local function state(life: any): any
		if type(life.street) ~= "table" then
			life.street = { said = {} }
		end
		return life.street
	end

	-- a door that was opened or shut and the city hasn't mentioned yet
	local function doorWant(_sim: any, life: any): any?
		local doors = life.wy and life.wy.doors or {}
		for i = #doors, 1, -1 do
			local d = doors[i]
			if not d.city and d.k == "person" and not d.role then
				-- (somebody a main story left you, by name)
				return { key = "door:" .. d.n, name = d.name, kind = "civilian", seed = d.name, open = "There you are!", a = "Talk" }
			elseif not d.city and DOOR[d.k] then
				local f = DOOR[d.k][if d.open then 1 else 2]
				return { key = "door:" .. d.n, name = f.name, kind = f.kind, seed = d.name, open = f.open, a = "Talk" }
			end
		end
		return nil
	end
	-- one of the four: each once a year of the life, whoever has waited longest
	local function castWant(sim: any, life: any): any?
		if not pack.lifeStory or not life.ls or life.age < 13 then
			return nil
		end
		local st = state(life)
		local best, since = nil, -1
		for _, role in L.ROLES do
			local rel = pack.lifeStory.cast(sim, life, role)
			if rel and rel.alive and rel.userId == nil and (rel.age or 0) >= 12 and st[role] ~= life.age and api.line(life, role, rel) then
				local n = life.age - (st[role] or 0)
				if n > since then
					best, since = { role = role, rel = rel }, n
				end
			end
		end
		if not best then
			return nil
		end
		local rel = best.rel
		return { key = "cast:" .. best.role, name = rel.first, kind = if (rel.rank or 0) > 0 then "hunter" else "civilian", seed = "rel" .. tostring(rel.id), open = HELLO[best.role], a = "Talk", rel = rel.id, age = rel.age }
	end
	table.insert(api.sources, doorWant)
	table.insert(api.sources, castWant)

	function api.next(sim: any, life: any, skip: { [string]: boolean }?): any?
		if type(life) ~= "table" or not life.alive then
			return nil
		end
		-- (RoadOut: somebody who has waited too long for their turn goes before all of them)
		local first = api.first and api.first(sim, life, skip)
		if first and not (skip and skip[first.key]) then
			return first
		end
		for _, f in api.sources do
			local want = f(sim, life, skip)
			if want and not (skip and skip[want.key]) then
				return want
			end
		end
		return nil
	end
	api.answers = {
		door = function(sim: any, life: any, id: string): string?
			for _, d in (life.wy and life.wy.doors) or {} do
				if tostring(d.n) == id and not d.city then
					d.city = life.age
					d.felt = d.felt or life.age
					local f = if DOOR[d.k] then DOOR[d.k][if d.open then 1 else 2] else { say = "They look you over, and seem pleased." }
					return f.say .. " " .. d.line .. " " .. ways.because(d)
				end
			end
			return nil
		end,
		cast = function(sim: any, life: any, role: string): string?
			local st = state(life)
			local rel = pack.lifeStory and pack.lifeStory.cast(sim, life, role)
			if not rel or not rel.alive or st[role] == life.age then
				return nil
			end
			local i, text = api.line(life, role, rel)
			if not i then
				return nil
			end
			st[role] = life.age
			st.said[role .. i] = life.age
			rel.talked = rel.talked or {}
			rel.talked.street = life.age
			rel.bond = math.min(100, (rel.bond or 50) + (if life.flags.ls_rival_enemy and role == "rival" then 1 else 3))
			return text
		end,
	}
	function api.answer(sim: any, life: any, key: string, n: number?, report: any?): (string?, any?)
		local kind, id = string.match(tostring(key), "^(%a+):(.+)$")
		local f = kind and api.answers[kind]
		if f and type(life) == "table" and life.alive then
			return f(sim, life, id, n or 1, report)
		end
		return nil
	end
	return api
end

return L
