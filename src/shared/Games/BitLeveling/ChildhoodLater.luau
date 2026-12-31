--[[
	WHO COMES BACK (BitLeveling, ORIGINAL GAME CONTENT): pack.childhoodLater. What you did at five, eight and eleven
	(Childhood: life.kid.did) is met again in the walked city, once each, as somebody who was there: the friend from your
	street, on the first day you walk out with a license; at thirteen or later whoever remembers the siren (the Hunter who
	came, or whoever you went back for, or the warden whose door you held); from fifteen on the rival, about the bell.
	They say what you did, in their own words, and they've brought you something to wear (Hunter/WearablesKid).

	One of LifeStreet's sources: server/HunterLive/LifePeople stands them up and takes the answer, like anybody else out
	of your own life. A childhood that was read as cards has them too: what happened is the same.

		LATER[moment]   from   the youngest you can be
		                n      by how it ended: { open, say, no?, give, who }  (say and give may be one for each version)
		                who    { role } one of your own people; { hunter = true } whoever came that day; or a name and a look
		                no     what they say to the second answer (`b`), and then you don't get the thing. They keep it
		life.kid.back = { [moment] = the age they came }     plain data; an old save has none and needs none
]]

local Later = {}

local BO = { name = "Bo", title = "Noodle shop", age = 41, look = { preset = "chef", figure = "masculine", build = "broad", hair = "k_buzz", hairDye = "dark_brown", beard = "none", extra = "none", marks = "none" } }
local PIP = { name = "Pip", title = "Waiting for a bus", age = 10, look = { preset = "student", figure = "masculine", hair = "k_messy", hairDye = "chestnut", beard = "none", extra = "none", headwear = "none", marks = "none" } }
local RYU = { name = "Mrs. Ryu", title = "Standing up", age = 78, look = { figure = "feminine", hair = "k_bun_low", hairDye = "silver", skin = "fair", eyes = "dark", eyeShape = "gentle", build = "slim", top = "cardigan", topColor = "plum", bottom = "long_skirt", shoes = "loafers", extra = "round_glasses", headwear = "none", beard = "none", marks = "none" } }
local WARDEN = { name = "Mr. Nam", title = "Shelter warden", age = 58, look = { figure = "masculine", hair = "k_slick", hairDye = "ash_blonde", skin = "tan", eyes = "dark", build = "broad", top = "jacket", topColor = "orange", bottom = "slacks", extra = "cap", beard = "moustache", headwear = "none", marks = "none" } }

Later.LATER = {
	street = {
		from = 12,
		a = "Put it on", b = "'You keep it.'",
		give = { "kid_tag_band", "kid_half_ball", "kid_lava_laces", "kid_monster_tooth" },
		open = { "You're IT!", "I've got half of something!", "The floor! THE FLOOR!", "RAAAR!" },
		n = {
			{ who = { role = "pal" }, say = {
				"'Whoever's it has to wear it,' says {who}. It's a red wristband. {who} has carried it round since you were five. You put it on. {who} is already running. You're it.",
				"'It's half yours,' says {who}. 'I said so. I've thought about which half.' It's half a ball, on a string. {who} is wearing the other one. They click when you stand close.",
				"{who} is on top of a wall, and won't come down till you're on it too. 'You came back for me. In LAVA.' {who} ties two red laces round your wrist. 'They're fireproof. I checked. With a kettle.'",
				"'RAAAR,' says {who}. It means hello. You say it back, and a man crosses the road. {who} hangs a cardboard tooth round your neck. 'There were only ever two monsters. So I only made two.'",
			} },
			{ who = { role = "pal" }, say = {
				"'You went in for your DINNER,' says {who}. 'You were it! You've been it for seven years!' {who} ties a red band round your wrist, very tight, so you can't say you forgot.",
				"'You only gave it back MOSTLY,' says {who}. 'So I cut it in two.' It's half a ball, on a string. {who} is wearing the other one. They click when you stand close.",
				"'I've been soup since I was five,' says {who}, from on top of a wall. 'I'm still haunting you.' {who} ties two red laces round your wrist. 'They're fireproof. Now you can't win like that twice.'",
				"'Good night, Hunter. Remember?' says {who}. 'I said it FIRST. Before the orb. Before anybody.' {who} hangs a cardboard tooth round your neck. 'It's off the monster you caught. It's me. I'm the monster.'",
			} },
		},
		no = {
			"You tap {who} on the arm. {who} looks at the arm. 'That's allowed,' says {who}, slowly. {who} puts the band on again, and walks off like a king.",
			"'Both halves?' says {who}, and holds them together. They make a ball, with a gap in it. 'I'll fill the gap,' says {who}. That evening you get a photo. It's full of sweets.",
			"'Then I'll wear them,' says {who}, 'and you can stand on my feet.' You go all the way to the corner like that. It takes ten minutes. Nobody burns.",
			"'Two teeth,' says {who}, and puts them both on. It's a much worse monster now. It follows you to the corner, roaring, and waves.",
		},
	},
	siren = {
		from = 13,
		a = "Take it", b = "'I was only scared.'",
		n = {
			{ who = { hunter = true }, open = "I know that run.", give = "kid_siren_whistle",
				say = "'Everybody was running to the shelter,' says {who}. 'And one very small person was running back.' {who} takes a whistle off a very old coat and hangs it on you. 'It was with me that day. If it's bad, blow it. Somebody'll run back for you.'",
				no = "'Good,' says {who}. 'So was I. I've been scared every time. You ran anyway, and you were eight.' {who} writes a number on the back of your hand. It washes off by Friday. By then you know it by heart." },
			{ who = { BO, PIP, { role = "kin" }, RYU }, open = { "You! Sit! EAT!", "Is this the 12?", "There you are.", "You took your time." },
				give = { "kid_bo_token", "kid_pip_ticket", "kid_long_gloves", "kid_ryu_shawl" },
				say = {
					"Bo still limps when it rains. 'THIS,' he tells the whole street, 'is who carried me!' You didn't, really. He leaned. He puts a brass token in your hand. GOOD FOR ONE BOWL, it says. 'Forever,' says Bo.",
					"'Is this the 12?' says a boy with big ears. You say it is. He holds on to your ear. He has to jump to do it now. 'I kept the ticket,' says Pip. He's written on the back, in crayon: FOR THE BUS THAT RAN.",
					"'You took my hand, and you PULLED,' says {who}. 'You were eight. I've told the postman. I've told him twice.' They're mittens. They were knitted very small, and then let out, and then let out again. 'I started them that night. You kept growing.'",
					"Mrs. Ryu is standing up. 'I don't sit any more,' she says. 'I got out of the way of it, the day that somebody said please.' She winds her shawl round you. 'It's run from five now. It's lucky. Give it to somebody slow.'",
				},
				no = {
					"'SCARED?' says Bo. 'I cried! I'm forty-one!' People are looking. He keeps the token and brings the bowl out to you instead, in the street, with an egg in it. Two eggs.",
					"'So was the bus,' says Pip, kindly. He keeps the ticket. The real 12 comes round the corner just then, and he looks at it, and at you, as if he can't decide.",
					"'So was I,' says {who}. 'I couldn't have moved. You didn't know that, did you? I was standing there, and I couldn't move, and then there was this hand.' {who} holds on to yours all the way to the corner.",
					"'Of course you were,' says Mrs. Ryu. 'I was scared on all five. That's what the shawl's for.' She pulls it straight, and she walks you home. She walks very fast.",
				} },
			{ who = WARDEN, open = "That's the one! The DOOR one!", give = "kid_door_band",
				say = "'You stood in my door,' says the warden, 'and you wouldn't let me shut it! Eight years old!' He pulls off his orange armband and pushes it up your arm. 'Whoever wears it says when. Don't let anybody say it too soon.'",
				no = "'They always tell me who ran,' says the warden. 'Nobody ever asks who held the door. I do. I write it down.' He shows you. It's a very small book. You're on the first page." },
		},
	},
	race = {
		from = 15,
		a = "Put it on", b = "'Race you to the corner.'",
		n = {
			{ who = { role = "rival" }, open = "You. Stop there.", give = "kid_first_ribbon",
				say = {
					"It's a ribbon, and it says FIRST. {who} has got one on as well. 'It was a draw,' says {who}. 'So I made two. Don't say anything. Don't say ANYTHING.' It goes on crooked. You leave it crooked.",
					"'I wasn't scared, up there,' says {who}. 'I was thinking.' It's a ribbon, and it says FIRST. {who} has got one on as well. 'You never told anybody. So it was a draw. So I made two.' It goes on crooked. You leave it crooked.",
					"It's a ribbon, and it says FIRST. {who} has got one on as well. 'It was a draw,' says {who}. 'So I made two. Don't say anything. Don't say ANYTHING.' It goes on crooked. You leave it crooked.",
				} },
			{ who = { role = "rival" }, open = "Congratulations.", give = "kid_lid_medal",
				say = "'You won,' says {who}. 'I said so, out loud. I never said that I'd be nice about it.' It's a medal, made out of a lid. THE BELL, it says, and your name, spelled wrong, on purpose. It must have taken hours." },
			{ who = { role = "rival" }, open = "I made you one too.", give = { "kid_second_ribbon", "kid_first_ribbon", "kid_second_ribbon" },
				say = {
					"{who} is wearing a ribbon that says FIRST. Yours says SECOND. 'Second's good,' says {who}. 'There were only two of us.' And then, when it's on: 'I know that you slowed down. I've always known.'",
					"'Nobody rang it,' says {who}. 'We both say so. So nobody lost.' It's a ribbon, and it says FIRST. {who} has got one on as well. 'It's still up there, you know. I look at it from the bus.'",
					"{who} is wearing a ribbon that says FIRST. Yours says SECOND. 'Second's good,' says {who}. 'There were only two of us.' And then, when it's on: 'I know that you slowed down. I've always known.'",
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
		return { open = of(e.open or L.open, v), say = of(e.say, v), no = of(e.no or L.no, v), give = of(e.give or L.give, v), who = of(e.who, v), a = L.a, b = L.b, did = d }
	end
	-- who that is now: somebody of your own who's still there, the Hunter of that day, or whoever it was
	local function whoOf(sim: any, life: any, row: any): any?
		local who = row.who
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
			return { name = H.name, who = { name = H.name, age = 44, look = look }, kind = "hunter" }
		end
		return { name = who.name, who = who, kind = "civilian" }
	end
	local function next(sim: any, life: any): (string?, any, any)
		local k = life.kid
		if type(k) ~= "table" or type(k.did) ~= "table" or life.age < 12 then
			return nil
		end
		local back = type(k.back) == "table" and k.back or {}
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
	function api.want(sim: any, life: any): any?
		local moment, row, who = next(sim, life)
		if not moment then
			return nil
		end
		return { key = "kid:" .. moment, name = who.name, who = who.who, kind = who.kind, seed = if who.rel then "rel" .. tostring(who.rel.id) else who.name, open = row.open, a = row.a, b = row.b,
			rel = who.rel and who.rel.id, age = who.rel and who.rel.age }
	end
	function api.answer(sim: any, life: any, moment: string, n: number?, report: any?): string?
		local now, row, who = next(sim, life)
		if now ~= moment then
			return nil
		end
		life.kid.back = if type(life.kid.back) == "table" then life.kid.back else {}
		life.kid.back[moment] = life.age
		local rel = who.rel
		if rel then
			rel.talked = rel.talked or {}
			rel.talked.street = life.age
			rel.bond = math.min(100, (rel.bond or 50) + (if n == 2 then 6 else 4))
		end
		local text = string.gsub(if n == 2 then row.no else row.say, "{who}", who.name)
		if n ~= 2 then
			sim:giveGear(life, row.give, (report and report.entries) or {})
		end
		return text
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
