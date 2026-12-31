--[[
	WHO COMES BACK (BitLeveling, ORIGINAL GAME CONTENT): pack.childhoodLater. What you did at five, eight and eleven
	(Childhood: life.kid.did) is met again in the walked city, once each, as somebody who was there: the friend from your
	street, on the first day you walk out with a license; at thirteen or later whoever remembers the siren (the Hunter who
	came, or whoever you went back for, or the warden whose door you held); from fifteen on the rival, about the bell.
	They say what you did, in their own words, and they've brought you something to wear (Hunter/WearablesKid).

	One of LifeStreet's sources: server/HunterLive/LifePeople stands them up and takes the answer, like anybody else out
	of your own life. A childhood that was read as cards has them too: what happened is the same.

		LATER[moment]   from   the youngest you can be
		                n      by how it ended: { open, say, yes, no?, give, who }  (each may be one for every version)
		                who    { role } one of your own people; { hunter = true } whoever came that day; or a name and a look
		                open   over their head; say: once you talk to them (client/UI/TalkBox, with their face)
		                yes    what comes of the first answer (`a`): you have it
		                no     and of the second (`b`): they keep it
		life.kid.back = { [moment] = the age they came }     plain data; an old save has none and needs none
]]

local Later = {}

-- (their age: as they were on the day of the siren)
local BO = { name = "Bo", age = 36, look = { preset = "chef", figure = "masculine", build = "broad", hair = "k_buzz", hairDye = "dark_brown", beard = "none", extra = "none", marks = "none" } }
local PIP = { name = "Pip", age = 5, look = { figure = "masculine", hair = "k_messy", hairDye = "chestnut", skin = "warm", eyes = "dark", eyeShape = "round", face = "curious", build = "slim", top = "puffer", topColor = "gold", bottom = "jeans", bottomColor = "denim", beard = "none", extra = "none", headwear = "none", back = "none", marks = "none" } }
local RYU = { name = "Mrs. Ryu", age = 73, look = { figure = "feminine", hair = "k_bun_low", hairDye = "silver", skin = "fair", eyes = "dark", eyeShape = "gentle", build = "slim", top = "cardigan", topColor = "plum", bottom = "long_skirt", shoes = "loafers", extra = "round_glasses", headwear = "none", beard = "none", marks = "none" } }
local WARDEN = { name = "Mr. Nam", age = 53, look = { figure = "masculine", hair = "k_slick", hairDye = "ash_blonde", skin = "tan", eyes = "dark", build = "broad", top = "jacket", topColor = "orange", bottom = "slacks", extra = "cap", beard = "moustache", headwear = "none", marks = "none" } }

Later.LATER = {
	street = {
		from = 12,
		a = "Put it on", b = "'You keep it.'",
		give = { "wr_kid_tag_band", "wr_kid_half_ball", "wr_kid_lava_laces", "wr_kid_monster_tooth" },
		open = { "You're IT!", "I've got half of something!", "The floor! THE FLOOR!", "RAAAR!" },
		n = {
			{ who = { role = "pal" }, say = {
				"{who} hits you on the arm. 'You're it.' Then {who} takes a red wristband out of a pocket. 'Whoever's it has to wear it. I've had it since we were FIVE. You have no idea how long I've been it.'",
				"'It's half yours,' says {who}. 'I said so when we were five. I've thought about which half.' {who} holds out half a ball, on a string. The other half is on {who}'s own belt.",
				"{who} is on top of a wall, and won't come down till you're on it too. 'You came back for me. In LAVA.' {who} holds out two red shoelaces. 'They're fireproof. I tested them. With a kettle.'",
				"'RAAAR,' says {who}. It means hello. You say it back, and a man crosses the road. {who} holds out a tooth, made of cardboard, on a cord. 'There were only ever two monsters. So I only made two.'",
			}, yes = {
				"You hold out your arm, and {who} ties it on. When you look up, {who} is already at the corner. You're it.",
				"You put it on. {who} stands next to you, and the two halves click. {who} does it again. {who} does it eleven more times.",
				"{who} ties them round your wrist, with a knot that never comes undone. You both walk home along the top of the wall.",
				"{who} ties it round your neck and stands back to look. 'Now you're scary,' says {who}. 'You weren't, before. I didn't like to say.'",
			} },
			{ who = { role = "pal" }, say = {
				"'You went in for your DINNER,' says {who}. 'You were it! You've been it for {years} years!' {who} is holding a red wristband. 'So you have to wear this. So that people know.'",
				"'You gave me my ball back MOSTLY,' says {who}. 'I've thought about it for {years} years. So I cut it in two.' {who} holds out half a ball, on a string. The other half is on {who}'s own belt.",
				"'I've been soup since I was five,' says {who}, from on top of a wall. 'I'm still haunting you.' {who} holds out two red shoelaces. 'They're fireproof. Now I can win as well.'",
				"'Good night, Hunter. Remember? I said it FIRST,' says {who}. 'Before the orb. Before anybody.' {who} holds out a cardboard tooth on a cord. 'It's off the monster that you caught. It was me. I'm the monster.'",
			}, yes = {
				"{who} ties it on very tight, so that you can't say you forgot. Then {who} walks away backwards, smiling, out of reach. You're it.",
				"You put it on. {who} stands next to you, and the two halves click. 'Mostly,' says {who}, very pleased.",
				"{who} ties them round your wrist. You race along the top of the wall, all the way home. {who} wins, and tells everybody that you were soup.",
				"You put it on. '{who} the monster,' says {who}, 'and the Hunter who caught it.' You roar at each other until somebody opens a window.",
			} },
		},
		no = {
			"You tap {who} on the arm. {who} looks at the arm. 'That's allowed,' says {who}, slowly. {who} puts the band on again and walks off like a king.",
			"'Both halves?' says {who}, and holds them together. They make a ball, with a gap in it. 'I'll fill the gap,' says {who}. That evening you get a photo. It's full of sweets.",
			"'Then I'll wear them,' says {who}, 'and you can stand on my feet.' You go all the way to the corner like that. It takes ten minutes. Nobody burns.",
			"'Two teeth,' says {who}, and puts them both on. It's a much worse monster now. It follows you to the corner, roaring, and then it waves.",
		},
	},
	siren = {
		from = 13,
		a = "Take it", b = "'I was only scared.'",
		n = {
			{ who = { hunter = true }, open = "I know that run.", give = "wr_kid_siren_whistle",
				say = "'Everybody was running to the shelter,' says {who}. 'And one very small person was running the other way.' {who} takes a whistle off a very old coat. 'This was with me that day. If it's ever bad, blow it. Somebody will run back for you.'",
				yes = "You hang it round your neck. It's heavier than it looks. 'Don't try it here,' says {who}. You try it at home. Three Hunters come.",
				no = "'Good,' says {who}. 'So was I. I've been scared every time. But you ran anyway, and you were eight.' {who} writes a number on the back of your hand. It washes off by Friday. By then you know it by heart." },
			{ who = { BO, PIP, { role = "kin" }, RYU }, open = { "You! Sit! EAT!", "Is this the 12?", "There you are.", "You took your time." },
				give = { "wr_kid_bo_token", "wr_kid_pip_ticket", "wr_kid_long_gloves", "wr_kid_ryu_shawl" },
				say = {
					"'THIS,' Bo tells the whole street, 'is who CARRIED me!' You didn't, really. He leaned. He still limps when it rains. He holds out a brass token from his shop. GOOD FOR ONE BOWL, it says.",
					"'Is this the 12?' says somebody in a yellow coat that's still too big. You say it is. He holds on to your sleeve, like that day. 'I kept the ticket,' says Pip. He has written on the back, in crayon: FOR THE BUS THAT RAN.",
					"'You took my hand, and you PULLED,' says {who}. 'You were eight. I've told the postman. I've told him twice.' {who} holds out a pair of mittens. They were knitted very small, and then let out, and then let out again.",
					"Mrs. Ryu is standing up. 'I don't sit any more,' she says. 'Not since somebody held out a hand and said please.' She takes off her shawl. 'It's run from five of them now. It's lucky. Take it.'",
				},
				yes = {
					"'Forever,' says Bo. You pay with it that same night. He looks at it for a long time, and puts it back in your hand.",
					"You put it in your belt. The real 12 comes round the corner just then. Pip looks at it, and at you. He gets on, but you can see that he's not sure.",
					"They fit. '{who} the great knitter,' says {who}. 'I started them that night. You wouldn't stop growing.'",
					"She winds it round you twice. 'One day you'll meet somebody slow,' she says. 'Then you give it away. That's how it works.' She's gone before you can say thank you. She's very fast.",
				},
				no = {
					"'SCARED?' says Bo. 'I CRIED! Out LOUD!' People are looking. He keeps the token, and brings the bowl out to you in the street, with an egg in it. Two eggs.",
					"'So was the bus,' says Pip, kindly. He keeps the ticket. He gives you the crayon.",
					"'So was I,' says {who}. 'I couldn't move. You didn't know that, did you? I was just standing there. And then there was this hand.' {who} holds on to yours all the way to the corner.",
					"'Of course you were,' says Mrs. Ryu. 'I was scared on all five. That's what the shawl's for.' She winds it back round herself, and walks you home. You have to run.",
				} },
			{ who = WARDEN, open = "That's the one! The DOOR one!", give = "wr_kid_door_band",
				say = "'You stood in my door,' says the warden, 'and you wouldn't let me shut it! Eight years old!' He pulls off his orange armband and holds it out. 'Whoever wears this says when. Don't let anybody say it too soon.'",
				yes = "He pushes it up your arm himself. A man goes by with a door, a real one, on his shoulder. 'Not yet,' you tell him. The warden laughs until he has to hold on to a lamp.",
				no = "'They always tell me who ran,' says the warden. 'Nobody ever asks who held the door. I do. I write it down.' He shows you. It's a very small book. You're on the first page." },
		},
	},
	race = {
		from = 15,
		a = "Put it on", b = "'Race you to the corner.'",
		n = {
			{ who = { role = "rival" }, open = "You. Stop there.", give = "wr_kid_first_ribbon",
				say = {
					"{who} holds out a ribbon. It says FIRST. {who} has got one on as well. 'It was a draw,' says {who}. 'So I made two. Don't say anything. Don't say ANYTHING.'",
					"'I wasn't scared, up there,' says {who}. 'I was thinking.' {who} holds out a ribbon. It says FIRST. {who} has got one on as well. 'You never told anybody. So it was a draw. So I made two.'",
					"{who} holds out a ribbon. It says FIRST. {who} has got one on as well. 'It was your light and my candle,' says {who}. 'So it was a draw. So I made two. Don't say ANYTHING.'",
					"{who} holds out a ribbon. It says FIRST. {who} has got one on as well. 'We had one shoe each,' says {who}. 'So it was a draw. So I made two. Don't say ANYTHING.'",
				},
				yes = "It goes on crooked. You leave it crooked. You both stand there, in first place, and nobody says anything." },
			{ who = { role = "rival" }, open = "Congratulations.", give = "wr_kid_lid_medal",
				say = "'You won,' says {who}. 'I said so, out loud. I never said I'd be NICE about it.' It's a medal, made out of a lid. THE BELL, it says, and then your name, spelled wrong, on purpose. It must have taken hours.",
				yes = "You put it on. It hangs there and shines like a real one. {who} looks at it. 'It's straight,' says {who}, annoyed. 'I measured it. I don't know why I measured it.'" },
			{ who = { role = "rival" }, open = "I made you one too.", give = { "wr_kid_second_ribbon", "wr_kid_first_ribbon", "wr_kid_second_ribbon" },
				say = {
					"{who} is wearing a ribbon. It says FIRST. The one in {who}'s hand says SECOND. 'It's for you,' says {who}. 'Second's good. There were only two of us.'",
					"'Nobody rang it,' says {who}. 'We both say so. So nobody lost.' {who} holds out a ribbon. It says FIRST. {who} has got one on as well. 'It's still up there, you know. I look at it from the bus.'",
					"{who} is wearing a ribbon. It says FIRST. The one in {who}'s hand says SECOND. 'It's for you,' says {who}. 'Funny, how that lantern went out. There wasn't any wind.'",
				},
				yes = {
					"{who} pins it on for you. 'I know that you slowed down,' says {who}, with the pin in their mouth. 'I've always known.'",
					"It goes on crooked. You leave it crooked. You both look up at the tower, and nobody says anything.",
					"{who} pins it on for you, and doesn't let go of it at once. 'I know,' says {who}. That's all. 'I know.'",
				} },
		},
		no = "You're both off before the word 'corner'. You'll never agree on who got there first. A dog did, really. {who} is already explaining why that doesn't count, and is laughing, and hasn't noticed.",
	},
} :: { [string]: any }
Later.ORDER = { "street", "siren", "race" }
Later.APART = 1 -- years from one of these to the next, at the least

-- something that is one for everybody, or one for each version
local function of(x: any, v: number): any
	return if type(x) == "table" and x[1] ~= nil then (x[v] or x[#x]) else x
end

function Later.install(pack: any): any
	local kid = pack.childhood
	local api: any = { LATER = Later.LATER, ORDER = Later.ORDER }
	pack.childhoodLater = api

	-- how it ended for this life, and what comes of it: { open, say, no, give, who, a, b }
	function api.row(life: any, moment: string): any?
		local L, d = Later.LATER[moment], kid.did(life, moment)
		local e = L and d and L.n[d.n]
		if not e then
			return nil
		end
		local v = d.v or 1
		return { open = of(e.open or L.open, v), say = of(e.say, v), yes = of(e.yes, v), no = of(e.no or L.no, v), give = of(e.give or L.give, v), who = of(e.who, v), a = L.a, b = L.b, did = d }
	end
	-- who that is now: somebody of your own who's still there, the Hunter of that day, or whoever it was
	local function whoOf(sim: any, life: any, row: any): any?
		local who = row.who
		local since = life.age - (row.did.age or 8)
		if who.role then
			local story = pack.lifeStory
			local rel = story and life.ls and story.cast(sim, life, who.role)
			if not rel or not rel.alive or rel.userId ~= nil then
				return nil
			end
			return { name = rel.first, rel = rel, kind = if (rel.rank or 0) > 0 then "hunter" else "civilian" }
		elseif who.hunter then
			local H = kid.plays.HUNTERS[row.did.hunter]
			if not H then
				return nil
			end
			local look = table.clone(H.look)
			look.preset = H.preset
			return { name = H.name, who = { name = H.name, age = 38 + since, look = look }, kind = "hunter" }
		end
		-- (as old as they are by now)
		return { name = who.name, who = { name = who.name, age = math.min(88, who.age + since), look = who.look }, kind = "civilian" }
	end
	local function next(sim: any, life: any): (string?, any, any)
		local k = life.kid
		if type(k) ~= "table" or type(k.did) ~= "table" or life.age < 12 then
			return nil
		end
		local back = type(k.back) == "table" and k.back or {}
		-- (asked for by name in the mod menu: them, now)
		if k.first and back[k.first] == nil and Later.LATER[k.first] then
			local row = api.row(life, k.first)
			local who = row and whoOf(sim, life, row)
			if row and who then
				return k.first, row, who
			end
		end
		local last = -99
		for _, age in back do
			last = math.max(last, tonumber(age) or -99)
		end
		if life.age - last < Later.APART then
			return nil
		end
		for _, moment in Later.ORDER do
			if back[moment] == nil and life.age >= Later.LATER[moment].from then
				local row = api.row(life, moment)
				local who = row and whoOf(sim, life, row)
				if row and who then
					return moment, row, who
				end
			end
		end
		return nil
	end
	local WORDS = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve" }
	local function said(text: string, who: any, years: number): string
		return (string.gsub(string.gsub(text, "{who}", who.name), "{years}", WORDS[years] or tostring(years)))
	end
	function api.want(sim: any, life: any): any?
		local moment, row, who = next(sim, life)
		if not moment then
			return nil
		end
		local item = pack.gear and pack.gear[row.give]
		return { key = "kid:" .. moment, name = who.name, who = who.who, kind = who.kind, seed = if who.rel then "rel" .. tostring(who.rel.id) else who.name, open = row.open, a = "Talk",
			rel = who.rel and who.rel.id, age = who.rel and who.rel.age, text = said(row.say, who, life.age - row.did.age),
			choices = { { i = 1, label = row.a, hint = item and (item.name .. ": " .. (string.gsub(tostring(item.effect or "to wear"), "%.$", ""))) or nil, go = true }, { i = 2, label = row.b } } }
	end
	function api.answer(sim: any, life: any, moment: string, n: number?, report: any?): string?
		local now, row, who = next(sim, life)
		if now ~= moment then
			return nil
		end
		life.kid.back = if type(life.kid.back) == "table" then life.kid.back else {}
		life.kid.back[moment], life.kid.first = life.age, nil
		local rel = who.rel
		if rel then
			rel.talked = rel.talked or {}
			rel.talked.street = life.age
			rel.bond = math.min(100, (rel.bond or 50) + (if n == 2 then 6 else 4))
		end
		if n ~= 2 then
			sim:giveGear(life, row.give, (report and report.entries) or {})
		end
		return said(if n == 2 then row.no else row.yes, who, life.age - row.did.age)
	end

	local street = pack.lifeStreet
	if street then
		-- (before everybody else: it's one word each, once in a life, and the friend is there on the first day)
		table.insert(street.sources, 1, api.want)
		street.answers.kid = api.answer
	end
	return api
end

return Later
