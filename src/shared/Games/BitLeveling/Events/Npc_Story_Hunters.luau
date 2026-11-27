--[[
	THEIR STORIES: HUNTERS (ORIGINAL GAME CONTENT). Seven of the roster's Hunters, each with a
	story of their own that starts once you've met them (met_<npc id>) and runs over years, a
	beat at a time (Events/Npc_Kit.luau builds the cards: each beat once, each a year or two
	after the last; a kept-line twin of each for Gate Year 13 on, marked non-canon).

		Dasol Yeo      an E-rank chasing the record for clears, and what the record costs
		Jaehyuk Nam    Ironvale's ace: a rival who becomes a friend, or an enemy
		Yuri Bang      a streamer's staged raids, and the day one is real
		Sanghoon Gil   the raid he won't talk about, and the families he writes to
		Taemin Jang    the Gates nobody else will take, and the last room
		Dahye Kwon     the A-rank who is never photographed, and the people she used to work for
		Yeonwoo Han    a Tanker raising her brothers, and the day one of them awakens

	Closeness is each story's own (close_/cold_<npc id>, see the kit). Canon characters never
	appear in these; violence is implied, nobody is hurt on the page in any detail, and the
	children in Yeonwoo's story are never in danger.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local mon, hurt, chk = K.monster, K.hurt, K.check
local HUNTERS, D_UP, CD_UP = K.HUNTERS, K.D_UP, K.CD_UP

local out = {}
local function add(list)
	for _, e in list do
		table.insert(out, e)
	end
end

-- ── Dasol Yeo: four hundred ───────────────────────────────────────────────────
add(K.story("npc_dasol_yeo", {
	{
		key = "1", title = "Three Hundred and Twenty",
		text = "<N> waves you over to the fishcake cart with her notebook held up like a trophy. Three hundred and twenty clears. Then she lowers her voice: she's put her name down for a C-rank public raid. 'If an E-rank stands in a C-rank boss room and walks out, they'll have to stop saying only.'",
		choices = {
			{ label = "Talk her out of it", hint = "She's stubborn. You're honest.", clash = chk("charisma", 2, 6, 3, "<N>'s stubbornness"),
				win = { close = true, charisma = 1, next = "2s", log = "You told her the truth: E-ranks die in C-rank boss rooms, record or no record. She went quiet, then crossed the raid out in her notebook." },
				lose = { next = "2a", log = "She heard you out, thanked you, and kept her name on the list." } },
			{ label = "Sign up beside her", hint = "Licensed Hunters only. A C-rank boss room is deadly below C.", requires = { form = HUNTERS }, result = { close = true, next = "2t", log = "You put your name under hers. She punched your arm hard enough to bruise, which was her way of saying thank you." } },
			{ label = "Buy her a fishcake for luck", result = { next = "2a", log = "She ate it slowly, like a ritual, and promised to call you from the other side." } },
		},
	},
	{
		key = "2t", title = "The Boss Room", tags = { "people", "story", "danger" },
		text = "The C-rank raid reaches its last chamber. The strike team goes in. <N> looks at you, grins, and goes in after them. Something in there is twice her size and has noticed her.",
		choices = {
			{ label = "Stand in front of her", hint = "A C-rank boss.", clash = mon(3, 0.8, "The C-rank boss"),
				win = { strength = 2, willpower = 2, close = true, setFlags = { "@stood" }, next = { "3", 2 }, log = "You took the hit meant for her. She took the opening you made. The strike team finished it, and the Association wrote 'E-rank Hunter assisted' on the report, underlined." },
				lose = { vitality = hurt(3, 0.6), condition = "broken_ribs", next = { "3", 2 }, cause = "Killed in a C-rank boss room", log = "You both went down. The strike team pulled you out. <N> visited you in hospital every day with a different fishcake." } },
			{ label = "Pull her out before it sees her", result = { sanity = -1, next = { "3", 2 }, log = "You dragged her back through the door by her collar. She didn't speak to you for a week. Then she did, and said thank you." } },
		},
	},
	{
		key = "2a", title = "A Call from the Hospital",
		text = "<N> calls you from a hospital bed. The C-rank boss room went the way everyone said it would: she lasted four seconds and the strike team carried her out. 'Three hundred and twenty-one,' she says. 'It counts. I was there.'",
		choices = {
			{ label = "Visit her with fishcakes", result = { close = true, sanity = 1, money = -1, next = { "3", 2 }, log = "You brought a bag of them. The nurses pretended not to smell anything." } },
			{ label = "Tell her it was stupid", clash = chk("charisma", 2, 5, 3, "<N>'s pride"),
				win = { close = true, next = { "3", 2 }, log = "She cried, then laughed, then agreed. 'It was stupid. It was really stupid.'" },
				lose = { cold = true, next = { "3", 2 }, log = "She hung up on you. She was right to. You were right too." } },
		},
	},
	{
		key = "2s", title = "The Small Ones",
		text = "<N> has spent the year on the Gates nobody else wants: E-ranks in laundromats and school car parks, three or four a week. She's faster than she's ever been. 'You were right,' she says. 'Four hundred small ones is still four hundred.'",
		choices = {
			{ label = "Help her clear a few", requires = { form = HUNTERS }, result = { strength = 1, agility = 1, close = true, money = { 1, 3 }, next = { "3", 1 }, log = "You did six with her in a month. She wrote your name in the margin of every one." } },
			{ label = "Keep her company at the cart", result = { sanity = 2, next = { "3", 1 }, log = "You heard about every single one of them, in order, with what she ate after." } },
		},
	},
	{
		key = "3", title = "Three Hundred and Ninety-Nine",
		text = "One to go. The four hundredth is an E-rank in the basement of a primary school, closed for exams. The papers have heard; a reporter wants to be at the tape. <N> is so nervous she's eaten nothing since yesterday.",
		dialogue = { { who = "<N>", line = "What if it's a nothing Gate and nobody cares? What if it's a bad one and I freeze?" } },
		choices = {
			{ label = "Go in with her", requires = { form = HUNTERS }, clash = mon(1, 1, "The four hundredth Gate"),
				win = { close = true, charisma = 2, next = "4", log = "It was three goblins and a very confused rat. She cleared it in nine minutes, came out, and burst into tears in front of the camera." },
				lose = { vitality = hurt(1, 0.8), next = "4", log = "A goblin got you in the knee. <N> finished the room alone, then carried you out. The photo of that went everywhere." } },
			{ label = "Hold the tape and keep the reporter back", result = { charisma = 1, next = "4", log = "You stood at the tape and told the reporter to wait. <N> came out nine minutes later with her arms in the air." } },
			{ label = "Make her eat first", result = { close = true, sanity = 2, next = "4", log = "You marched her to the cart. Two fishcakes and a soup later she walked into the four hundredth Gate like it owed her money." } },
		},
	},
	{
		key = "4", title = "Four Hundred",
		text = "The record is hers: four hundred and one clears, the most by any E-rank on the Association's books. Two offers arrive in the same week. The Association academy wants her to teach a class on E-rank craft. A sponsor wants her on a poster, raiding, as long as she keeps raiding.",
		choices = {
			{ label = "Tell her to teach", clash = chk("charisma", 2, 5, 3, "<N>'s restlessness"),
				win = { close = true, setFlags = { "@teacher" }, next = { "5t", 2 }, log = "'Teaching,' she said, like it was a foreign word. Then: 'Somebody has to tell them it's allowed to be scared.' She took the class." },
				lose = { setFlags = { "@raider" }, next = { "5r", 2 }, log = "She said she'd think about it. She took the poster." } },
			{ label = "Tell her to do whatever makes her happy", result = { setFlags = { "@raider" }, next = { "5r", 2 }, log = "She took the poster. Her face was on the side of a bus for a year." } },
		},
	},
	{
		key = "5t", title = "The First Notebook",
		text = "<N> has taught four terms at the academy. Her students call her Captain Four Hundred, which she pretends to hate. She gives you a parcel wrapped in newspaper: the first notebook, number one to sixty, the year she measured E.",
		result = { sanity = 6, willpower = 2, close = true, log = "Inside the cover she'd written: 'For the one who made me eat first.' You keep it on the shelf where you'll see it.", codex = "lx_hunter_e_rank" },
	},
	{
		key = "5r", title = "One More",
		text = "<N> is still raiding, on posters and off them, four hundred and sixty now. She calls you late one night. There's a D-rank in the hills nobody's bid on, it's been open five days, and she's going alone in the morning.",
		choices = {
			{ label = "Go with her", requires = { form = HUNTERS }, clash = mon(2, 0.9, "A D-rank nobody bid on"),
				win = { close = true, strength = 2, sanity = 2, log = "It was worse than a D-rank should be. You came out together at dawn. She wrote 'never alone again' in the notebook and showed you." },
				lose = { vitality = hurt(2, 0.8), sanity = -4, log = "You both came out, just. She stopped raiding alone after that. She never said it was because of you." } },
			{ label = "Tell her to wait for a party", requires = { flags = { "@close" } }, result = { close = true, sanity = 2, log = "She listened, because it was you. A guild bought the rights the next day and found something nasty in the last room. She sent you a fishcake by courier." } },
			{ label = "Tell her to be careful", result = { gone = true, condition = "grief", sanity = -8, log = "She went in alone. The Association found the Gate closed and her notebook at the entrance, the last line written in pencil: 'four hundred and sixty-one?'" } },
		},
	},
}, { after = {
	text = "There's a woman at a fishcake cart near Guro Station, talking to the owner about running: a marathon, her fourth, she's keeping count in a little notebook. She has no rank. Nobody does. You stop as though someone called your name.",
	hello = "Ask her what number she's on",
	helloLog = "'Four,' she said, delighted anyone asked. 'Going for four hundred.' You laughed, and didn't know why, and neither did she.",
} }))

-- ── Jaehyuk Nam: the rival ─────────────────────────────────────────────────────
add(K.story("npc_jaehyuk_nam", {
	{
		key = "1", title = "The Boss He Took",
		text = "The raid's boss room. You'd planned the approach for an hour. <N> walked past your team, burned the boss in one cast, and signed his name on the clear before the Gate stopped shaking. 'Amateurs plan,' he says on the way out. 'Professionals finish.'",
		choices = {
			{ label = "Tell him what he cost your team", clash = chk("willpower", 2, 7, 3, "<N>'s contempt"),
				win = { setFlags = { "@respect" }, willpower = 2, next = "2", log = "He stopped. He listened. He said, 'Noted,' which you later learned was the closest he comes to an apology." },
				lose = { setFlags = { "@enemy" }, sanity = -2, next = "2", log = "He let you finish, then walked away mid-sentence. Your team watched you go red." } },
			{ label = "Out-plan him next time", hint = "Read every report he's ever filed.", clash = chk("intelligence", 2, 7, 3, "Ironvale's raid files"),
				win = { setFlags = { "@respect" }, intelligence = 2, next = "2", log = "You found the pattern in his clears and beat him to the next boss by a minute. He looked at you properly for the first time." },
				lose = { next = "2", log = "His reports were flawless. That was the most annoying part." } },
			{ label = "Let it go", result = { setFlags = { "@enemy" }, next = "2", log = "You let it go. He took that as proof of everything he thought about you." } },
		},
	},
	{
		key = "2", title = "The Sparring Hall",
		text = "The Association's sparring hall holds an exhibition every spring. <N> is the headline, and he's chosen his partner in front of a hundred Hunters and two cameras: you. 'Show them what planning looks like,' he says.",
		choices = {
			{ label = "Accept the bout", hint = "He's A-rank. You don't have to win. You have to stand.", clash = chk("willpower", 3, 9, 3, "<N> in the ring"),
				win = { setFlags = { "@respect" }, charisma = 2, willpower = 2, next = { { "3", 1 }, { "3e", 1 } }, log = "You lasted ninety seconds and landed one clean hit. The hall went silent. He bowed first." },
				lose = { vitality = { -14, -6 }, sanity = -3, next = { { "3", 1 }, { "3e", 1 } }, log = "He put you down in twenty seconds. He didn't need to make it look that easy. He did anyway." } },
			{ label = "Ask him to teach you instead, in front of everyone", clash = chk("charisma", 2, 7, 3, "A hundred watching Hunters"),
				win = { setFlags = { "@respect" }, close = true, intelligence = 2, next = { { "3", 1 }, { "3e", 1 } }, log = "The hall laughed, then stopped laughing when he said yes. He spent forty minutes correcting your footwork." },
				lose = { setFlags = { "@enemy" }, sanity = -2, next = { { "3", 1 }, { "3e", 1 } }, log = "'I don't teach,' he said, and chose someone else. The cameras caught your face." } },
			{ label = "Decline", result = { setFlags = { "@enemy" }, next = { { "3", 1 }, { "3e", 1 } }, log = "You declined. He shrugged. That clip went round the guilds for a month." } },
		},
	},
	{
		key = "3", title = "Short a Mage",
		when = { flags = { "@respect" } },
		text = "A message from <N>, at two in the morning: Ironvale's strike team is two short for an emergency Gate and he asked for you by name. 'You plan,' he writes. 'I need someone who plans.'",
		choices = {
			{ label = "Go", hint = "A B-rank emergency Gate.", requires = { form = HUNTERS }, clash = mon(4, 0.75, "An emergency B-rank Gate"),
				win = { close = true, money = { 8, 20 }, strength = 2, next = { "4", 1 }, log = "You held the left flank while he burned the right. Afterwards he bought the whole team breakfast and paid for yours twice." },
				lose = { vitality = hurt(4, 0.5), next = { "4", 1 }, log = "You went down in the second chamber. He carried you out himself. Nobody at Ironvale had seen him carry anyone." } },
			{ label = "Plan it for him from the van", result = { close = true, intelligence = 2, next = { "4", 1 }, log = "You talked him through every room on the radio. He did exactly what you said. He's never done that for anyone." } },
		},
	},
	{
		key = "3e", title = "The Complaint",
		when = { notFlags = { "@respect" } },
		text = "The Association has received a complaint about you: 'unsafe conduct on a shared raid'. It's signed by an Ironvale strike captain, on behalf of <N>. It's not true. It doesn't have to be, to cost you work.",
		choices = {
			{ label = "Fight it at the hearing", clash = chk("intelligence", 2, 8, 3, "Ironvale's lawyers"),
				win = { intelligence = 2, setFlags = { "@enemy" }, next = { "4e", 1 }, log = "You brought the raid log. The complaint was withdrawn 'without prejudice', which means they'll try again." },
				lose = { money = { -10, -4 }, sanity = -3, setFlags = { "@enemy" }, next = { "4e", 1 }, log = "It went on your record as 'noted'. Three guilds stopped calling." } },
			{ label = "Go and see him", clash = chk("charisma", 2, 8, 3, "<N>'s pride"),
				win = { setFlags = { "@respect" }, clearFlags = { "@enemy" }, next = { "4", 1 }, log = "He hadn't known. It was his captain's idea. He withdrew it that afternoon and didn't say sorry, but he looked it." },
				lose = { setFlags = { "@enemy" }, next = { "4e", 1 }, log = "His secretary said he was in a meeting. He was in a meeting for a year." } },
		},
	},
	{
		key = "4", title = "The Report",
		text = "<N> puts a file on the table between you: a raid report from his second year, a strike team of six, a Gate he called routine. Two names are circled. 'I read it every year,' he says. 'Nobody else has ever seen me read it.'",
		choices = {
			{ label = "Read it with him", result = { close = true, willpower = 2, sanity = -1, next = { "5", 2 }, log = "You read it twice. He didn't say anything the whole time. When you finished, he said, 'Thank you,' and meant all of it." } },
			{ label = "Tell him it wasn't his fault", clash = chk("charisma", 2, 7, 3, "Six years of guilt"),
				win = { close = true, next = { "5", 2 }, log = "'It was,' he said. 'But thank you for saying it isn't.' He put the file away for the first time in six years." },
				lose = { next = { "5", 2 }, log = "'It was,' he said, and that was the end of it. But he'd shown you." } },
		},
	},
	{
		key = "4e", title = "The Auction",
		text = "Tuesday's auction. The Gate you've wanted all year comes up, and <N> bids on it for no reason except that you want it. The price climbs past anything it's worth. The room is watching the two of you.",
		choices = {
			{ label = "Outbid him", requires = { min = { money = 20 } }, result = { money = -20, setFlags = { "@won_bid" }, next = { "5e", 2 }, log = "You won it at three times its value. He clapped, slowly, from the front row." } },
			{ label = "Drop out and let him overpay", clash = chk("intelligence", 2, 6, 3, "The room"),
				win = { intelligence = 1, charisma = 1, next = { "5e", 2 }, log = "You dropped out at the exact moment it hurt him most. Ironvale's accountant had words with him afterwards." },
				lose = { next = { "5e", 2 }, log = "He got it for less than you'd hoped he'd pay. Somehow that was worse." } },
		},
	},
	{
		key = "5", title = "Ironvale's Chair",
		text = "Ironvale's guild master is stepping down. <N> is standing for the chair against a man who sends porter crews into Gates he knows are wrong. The vote is in a week. He asks you, not quite looking at you, to speak for him at the members' meeting.",
		choices = {
			{ label = "Speak for him", clash = chk("charisma", 3, 8, 3, "Two hundred Ironvale members"),
				win = { close = true, charisma = 3, sanity = 4, setFlags = { "ns_jaehyuk_master" }, log = "You told them about the report he reads every year. He won by thirty votes. His first order as master: the strike captain walks out of every Gate last." },
				lose = { sanity = -2, log = "He lost by four votes. He shook your hand afterwards and said, 'You planned it well. I didn't.' He left Ironvale within the year, and he still calls." } },
			{ label = "Tell him he should speak for himself", result = { close = true, willpower = 1, log = "He did. Badly, then well. He won by eleven. He sent you the first report he signed as master, with a note: 'Planned.'" } },
		},
	},
	{
		key = "5e", title = "The Gate You Both Wanted",
		text = "An A-rank Gate, an Ironvale raid. You're on the cordon when the radio says <N>'s team is trapped in the third chamber and the rescue team is twenty minutes out. The man who has made your life difficult for years is the one who needs it.",
		tags = { "people", "story", "danger" },
		choices = {
			{ label = "Go in", hint = "An A-rank Gate. Deadly below B.", requires = { form = HUNTERS }, clash = mon(5, 0.6, "An A-rank chamber"),
				win = { setFlags = { "@respect" }, close = true, strength = 3, sanity = 2, log = "You reached the third chamber. He looked at you like you were a ghost. You got four of them out. Afterwards he said, 'Why?' You said, 'Because I'd plan it.' He laughed for the first time in your hearing." },
				lose = { vitality = hurt(5, 0.45), sanity = -6, log = "You didn't make it to the third chamber. The rescue team did. He came to see you in hospital and stood at the foot of the bed for a long time without saying anything." } },
			{ label = "Guide the rescue team in from the tape", clash = chk("intelligence", 2, 7, 3, "A radio and a map"),
				win = { setFlags = { "@respect" }, intelligence = 2, log = "You talked the rescue team straight to the third chamber. Everyone came out. He found out who'd been on the radio. The complaints stopped." },
				lose = { sanity = -3, log = "The rescue team took the long way. They got there anyway. He never knew you'd tried." } },
			{ label = "Hold the cordon. It's not your Gate.", result = { cold = true, sanity = -4, gone = true, log = "You held the cordon. Ironvale lost two that day, and <N> was one of them. You weren't to blame. You think about it anyway." } },
		},
	},
}, { after = {
	text = "A man in an expensive coat is arguing with a chess clock in a cafe in Gangnam, losing to a schoolboy. He looks at you as you pass, the look of someone who's sure he knows your face from somewhere. Neither of you could say where.",
	hello = "Offer to play the winner",
	helloLog = "You played him. He planned everything. You won anyway. 'Noted,' he said, and you both laughed without knowing why.",
} }))

-- ── Yuri Bang: the stream ─────────────────────────────────────────────────────
add(K.story("npc_yuri_bang", {
	{
		key = "1", title = "Behind the Camera",
		text = "<N> wants you on her stream: one raid, a cameo, a guest share of the sponsorship money. 'Two million people,' she says. 'You'd be famous by dinner.' Behind her, the Gold Thread effects team is unloading a van of lights.",
		choices = {
			{ label = "Do it", result = { charisma = 2, money = { 3, 8 }, setFlags = { "@onstream" }, next = "2", log = "You were on screen for six minutes. Forty thousand people commented on your boots." } },
			{ label = "Ask her what the effects team is for", clash = chk("charisma", 2, 6, 3, "<N>'s smile"),
				win = { close = true, next = "2", log = "She stopped smiling for a second. 'Ask me again when we know each other better,' she said, and meant it." },
				lose = { next = "2", log = "'Lighting!' she said, far too brightly." } },
			{ label = "Say no", result = { next = "2", log = "She shrugged. 'Your loss. Your boots are nice though.'" } },
		},
	},
	{
		key = "2", title = "The Effects Team",
		text = "You see it by accident: a Gold Thread 'raid' in a Gate that was cleared two days ago, the effects team setting off flashes in the dark while <N> fights nothing very convincingly. <N:npc_eunjae_shin>, the Mage on her team, catches your eye and looks at the floor.",
		choices = {
			{ label = "Say nothing", result = { money = { 1, 3 }, sanity = -2, next = { "3", 1 }, log = "You said nothing. A week later, a fan sent you a clip of the 'raid' with eleven million views." } },
			{ label = "Talk to her privately", clash = chk("charisma", 2, 7, 3, "A guild contract"),
				win = { close = true, next = { "3", 1 }, log = "She told you everything: the guild's targets, the staged boss rooms, the clause that fines her if she refuses. 'I wanted to be a Hunter,' she said. 'They wanted a show.'" },
				lose = { cold = true, next = { "3", 1 }, log = "'You don't understand the business,' she said, and didn't answer your messages for a month." } },
			{ label = "Tell a reporter", requires = { flags = { "met_npc_jisoo_chae" } }, hint = "<N:npc_jisoo_chae> would want this.", result = { cold = true, setFlags = { "@exposed" }, intelligence = 1, next = { "3", 1 }, log = "<N:npc_jisoo_chae> listened, wrote, and said she'd need more than one witness. The story waited. <N> found out you'd talked." } },
		},
	},
	{
		key = "3", title = "Live", tags = { "people", "story", "danger" },
		text = "A real raid this time, live, the first in months. The comment section is going fast. Then the feed shakes, the effects team's lights die, and <N> is on her own in a boss room nobody cleared, saying 'this isn't the script' to two million people.",
		choices = {
			{ label = "Go in after her", hint = "A B-rank boss. Licensed Hunters only.", requires = { form = HUNTERS }, clash = mon(4, 0.7, "A real B-rank boss"),
				win = { close = true, strength = 2, charisma = 3, setFlags = { "@saved" }, next = { "4", 1 }, log = "You reached her in the dark. The camera on her shoulder got all of it: no effects, no edits, two people walking out alive. Nine million views by morning." },
				lose = { vitality = hurt(4, 0.5), setFlags = { "@saved" }, next = { "4", 1 }, log = "You got her out, and the boss got you. Two million people watched you carried to the ambulance. They sent flowers to the wrong hospital." } },
			{ label = "Call the Association's rapid response", clash = chk("intelligence", 2, 6, 3, "A switchboard"),
				win = { setFlags = { "@saved" }, next = { "4", 1 }, log = "You got through to the right desk. A squad was inside in eleven minutes. She was alive when they reached her." },
				lose = { sanity = -3, next = { "4", 1 }, log = "You got through on the third try. She'd got herself out by then, barely, on camera." } },
			{ label = "Talk the viewers into calling it in", result = { charisma = 2, next = { "4", 1 }, log = "You posted in the chat, again and again: call the Association, give them this address. Thousands did. Help came fast." } },
		},
	},
	{
		key = "4", title = "The Apology",
		text = "<N> is drafting an apology video. The guild wants her to say the feed failed. She wants to say more: the staged raids, all of them. If she does, Gold Thread fines her and drops her. If she doesn't, she keeps everything except the thing she wanted in the first place.",
		choices = {
			{ label = "Tell her to tell the truth", clash = chk("charisma", 2, 7, 3, "A guild contract and two million followers"),
				win = { close = true, setFlags = { "@honest" }, next = { "5h", 2 }, log = "She told them all of it, on camera, without make-up. Gold Thread fined her. Four other streamers confessed within the month." },
				lose = { setFlags = { "@kept" }, next = { "5k", 2 }, log = "She recorded the true version and deleted it. 'Not yet,' she said. 'Not like this.'" } },
			{ label = "Tell her it's her choice", result = { setFlags = { "@kept" }, next = { "5k", 2 }, log = "She said the feed failed. Everyone believed her. That was the worst part, she told you later." } },
		},
	},
	{
		key = "5h", title = "Forty Minutes of Walking in the Dark",
		text = "<N>'s new channel is called Forty Minutes of Walking in the Dark. It's exactly that: real low-rank raids, unedited, the boring parts and the frightening parts. It has a tenth of her old audience. She's never been happier, and she sends you every episode.",
		result = { sanity = 6, charisma = 1, close = true, log = "You watched every one. The comment section on the dull bits is the kindest place on the internet." },
	},
	{
		key = "5k", title = "Bigger Than Ever",
		text = "<N>'s face is on a billboard in Gangnam, forty metres high. Gold Thread renewed her for three years. She doesn't answer your messages any more, or she answers them with stickers. Sometimes, late, she sends one line: 'Do you still have the true version?'",
		choices = {
			{ label = "Tell her you'd watch it", result = { close = true, sanity = 2, log = "She sent a file, then deleted it from her end. You still have it. So does she." } },
			{ label = "Let it go", result = { cold = true, log = "You stopped answering the stickers. She stopped sending them." } },
		},
	},
}, { after = {
	text = "A dance studio in Gangnam is holding an open class, and the teacher is a young woman who keeps stopping to film her students' best moments on a battered phone. She says the same thing every time: 'No edits. It's better real.'",
	hello = "Join the class for an hour",
	helloLog = "You were terrible. She filmed it anyway. 'No edits,' she said, and something about the way she said it made your chest ache.",
} }))

-- ── Sanghoon Gil: Hwaseong ────────────────────────────────────────────────────
add(K.story("npc_sanghoon_gil", {
	{
		key = "1", title = "The Date",
		text = "<N> isn't at the river today, or the next day. You find him sitting in his car outside a memorial park near Hwaseong, engine off, hands on the wheel. It's the date. He says so without turning his head.",
		choices = {
			{ label = "Sit with him", result = { close = true, sanity = -1, next = "2", log = "You sat in the passenger seat for two hours. Neither of you said anything. When you left, he said, 'Same time next year?' and it wasn't a joke." } },
			{ label = "Ask what happened in there", clash = chk("charisma", 2, 7, 3, "Four years of silence"),
				win = { close = true, next = "2", log = "He told you a little: eleven in, four out, a chamber that wasn't on any map. Then he stopped, and you didn't push." },
				lose = { cold = true, next = "2", log = "'Not today,' he said, and started the car." } },
			{ label = "Leave him be", result = { next = "2", log = "You left him to it. He nodded at you at the river the next week, like nothing had happened." } },
		},
	},
	{
		key = "2", title = "The Letters",
		text = "<N> writes to seven families every year. Two write back. This year he asks you to come with him to deliver one by hand: a mother in Suwon who has never answered. He's holding the envelope like it might go off.",
		choices = {
			{ label = "Knock on the door for him", clash = chk("willpower", 2, 6, 3, "A closed door"),
				win = { close = true, willpower = 2, next = { "3", 1 }, log = "She opened it. She looked at him for a long time and then she said, 'You're the one who writes.' She made you both tea. She didn't forgive him. She let him in." },
				lose = { sanity = -3, next = { "3", 1 }, log = "She took the letter and closed the door without a word. In the car he said, 'That's more than last year.'" } },
			{ label = "Tell him he doesn't owe them this", clash = chk("charisma", 2, 7, 3, "<N>'s guilt"),
				win = { next = { "3", 1 }, log = "'I know,' he said. 'I do it anyway.' He went alone. He was gone an hour." },
				lose = { cold = true, next = { "3", 1 }, log = "He looked at you like you'd said something unforgivable, and maybe you had." } },
		},
	},
	{
		key = "3", title = "The Same Gate", tags = { "people", "story", "danger" },
		text = "A Gate has opened near Hwaseong, and the measurement team's report reads like the one from four years ago, room for room. <N> has signed up for the raid. On the morning, he's standing at the entrance and he isn't moving.",
		choices = {
			{ label = "Walk in beside him", hint = "A B-rank Gate. Licensed Hunters only.", requires = { form = HUNTERS }, clash = mon(4, 0.7, "A chamber that isn't on the map"),
				win = { close = true, willpower = 3, setFlags = { "@through" }, next = { { "4", 1 }, { "4c", 1 } }, log = "You walked in on his left. He counted the team at every door, out loud. Eleven went in. Eleven came out. He sat on the grass afterwards and laughed until it turned into something else." },
				lose = { vitality = hurt(4, 0.5), setFlags = { "@through" }, next = { { "4", 1 }, { "4c", 1 } }, log = "You went down in the second chamber and he carried you out without being asked. 'Not this time,' he kept saying. 'Not this time.'" } },
			{ label = "Talk him through it on the radio", clash = chk("charisma", 2, 7, 3, "The door"),
				win = { close = true, setFlags = { "@through" }, next = { { "4", 1 }, { "4c", 1 } }, log = "You kept talking. He kept walking. At the fourth door he said, 'Still here,' and you said, 'Still here,' and that's how you both got through it." },
				lose = { setFlags = { "@froze" }, next = { { "4", 1 }, { "4c", 1 } }, log = "He couldn't. He sat down at the entrance and the raid went in without him. Everyone came out. He didn't speak for a week." } },
			{ label = "Take him home", result = { setFlags = { "@froze" }, sanity = -1, next = { { "4", 1 }, { "4c", 1 } }, log = "You took his arm and walked him to the car. 'Next one,' he said. You both knew there might not be a next one." } },
		},
	},
	{
		key = "4", title = "Quiet Mornings",
		when = { flags = { "@close" } },
		text = "Dawn on the Han, two rods, a flask of tea. <N> tells you the whole of it at last: the chamber, the decision he made at the fourth door, the names. Not the worst parts. Enough of them. Then he asks you to help him start something: a group for people who came out when others didn't.",
		choices = {
			{ label = "Help him start it", result = { close = true, charisma = 2, willpower = 2, sanity = 4, setFlags = { "@group" }, log = "The first meeting was three people in a church hall. By winter it was forty. He makes the tea. He's very bad at it. Nobody minds.", codex = "lx_hunter_after" } },
			{ label = "Just fish", result = { close = true, sanity = 6, log = "You caught nothing all morning. It was one of the best mornings of your life, and you think, of his." } },
		},
	},
	{
		key = "4c", title = "The Big Ones",
		when = { notFlags = { "@close" } },
		text = "<N> has stopped taking small Gates. He's signing up for B-ranks and A-ranks, back to back, the kind that need a strike team, and he's going in with whoever'll have him. The Healers at the branch have started saying his name the way they say 'weather'.",
		choices = {
			{ label = "Go after him before the next one", clash = chk("charisma", 2, 8, 3, "A man who's stopped listening"),
				win = { close = true, next = { "5", 1 }, log = "You caught him at the branch with a raid form in his hand. You took it and tore it in half. He let you. That was the first good sign in months." },
				lose = { next = { "5", 1 }, log = "He signed the form while you were still talking." } },
			{ label = "Let him make his own choices", result = { next = { "5", 1 }, log = "You let him. You told yourself it was respect." } },
		},
	},
	{
		key = "5", title = "The Fifth Name", tags = { "people", "story", "danger" },
		text = "Your phone at four in the morning. A raid leader you don't know: <N> is still inside an A-rank Gate after the rest of the team came out, and he's not answering the radio. He gave them your number as his emergency contact. Nobody else's.",
		choices = {
			{ label = "Go in for him", hint = "An A-rank Gate. Licensed Hunters only.", requires = { form = HUNTERS }, clash = mon(5, 0.55, "The last chamber of an A-rank Gate"),
				win = { close = true, willpower = 3, sanity = 2, log = "You found him sitting in the last chamber with the boss dead at his feet, waiting to see if anyone would come. Someone did. He came out. He went to the group the next week." },
				lose = { vitality = hurt(5, 0.4), sanity = -6, gone = true, log = "You got to the third chamber before it got you. The rescue team brought you out. They brought him out too, later, under a sheet." } },
			{ label = "Call every Hunter you know", clash = chk("charisma", 2, 7, 3, "Four in the morning"),
				win = { close = true, charisma = 2, log = "Nine Hunters went in for a man most of them had never met. They brought him out. He looked at all of them, then at you, and said, 'All right. All right.'" },
				lose = { gone = true, condition = "grief", sanity = -8, log = "By the time anyone went in, it was too late. He'd written a letter for you in his car. It said thank you, and that it wasn't your fault, and you believe the first part." } },
		},
	},
}, { after = {
	text = "An old man repairs the lift in a building where you're visiting someone. He works without speaking, hums when he's finished, and checks every floor twice before he lets anyone ride. Something about the way he counts the floors makes you stand very still.",
	hello = "Thank him for checking twice",
	helloLog = "'Somebody has to,' he said, and smiled, a quiet, ordinary smile. You rode the lift up. It held.",
} }))

-- ── Taemin Jang: the last room ────────────────────────────────────────────────
add(K.story("npc_taemin_jang", {
	{
		key = "1", title = "Nobody Bid",
		text = "<N> has the raid rights to a B-rank nobody else would touch: open four days, readings that wobble, a report that says 'unusual'. He's got a party of three and wants a fourth. 'Bigger share,' he says. 'Better story.'",
		choices = {
			{ label = "Join him", hint = "A B-rank Gate with bad readings.", requires = { form = HUNTERS }, clash = mon(4, 0.85, "An 'unusual' B-rank"),
				win = { money = { 10, 25 }, strength = 2, setFlags = { "@ran_with" }, next = "2", log = "It was unusual, all right. You came out with a share bigger than a month's work and a story you'll never tell your mother." },
				lose = { vitality = hurt(4, 0.55), condition = "scarred", next = "2", log = "The boss was wrong in ways the report didn't cover. He carried you out laughing. You didn't laugh." } },
			{ label = "Talk him into a safer Gate", clash = chk("charisma", 2, 7, 3, "<N>'s appetite for trouble"),
				win = { close = true, next = "2", log = "He took a C-rank instead, sulking. The B-rank broke two days later, and a strike team of eight barely held it. He sent you a single word: 'Fine.'" },
				lose = { next = "2", log = "He took the B-rank with someone else. They came out. Just." } },
			{ label = "Pass", result = { next = "2", log = "'Boring,' he said, and went anyway." } },
		},
	},
	{
		key = "2", title = "One Bad Hit",
		text = "<N:npc_sejin_hong> patches up <N> after every raid, and today she catches you in the corridor. 'He's got one bad hit left in him,' she says. 'Maybe one. I've told him. He laughed. Someone he listens to has to tell him.'",
		choices = {
			{ label = "Tell him", clash = chk("charisma", 2, 8, 3, "A man who laughs at Healers"),
				win = { close = true, setFlags = { "@warned" }, next = { "3", 1 }, log = "He didn't laugh at you. He sat on the bench in the gym and looked at his hands for a long time, and said, 'One?'" },
				lose = { setFlags = { "@warned" }, next = { "3", 1 }, log = "He laughed. Then, on the way out, he stopped laughing." } },
			{ label = "Keep his secret", result = { next = { "3", 1 }, log = "You didn't say anything. Neither did he. You both knew." } },
		},
	},
	{
		key = "3", title = "The Last Room", tags = { "people", "story", "danger" },
		text = "Years ago, <N> walked away from exactly one Gate. It's opened again, they say: the same place, the same reading, an A-rank. He's already got the rights. 'I need to know what was in the last room,' he says. 'You coming?'",
		choices = {
			{ label = "Go with him", hint = "An A-rank Gate.", requires = { form = HUNTERS }, clash = mon(5, 0.6, "The last room"),
				win = { close = true, strength = 3, sanity = 2, setFlags = { "@lived" }, next = { "4", 1 }, log = "The last room was a hall of old stone, and something in it that you'll see when you close your eyes. You came out together. He didn't laugh at all on the way home." },
				lose = { vitality = hurt(5, 0.45), setFlags = { "@lived" }, next = { "4", 1 }, log = "You got him to the last room and it got you. He carried you all the way out, which is the only reason he didn't stay." } },
			{ label = "Stand in the doorway and refuse to move", hint = "If he's been warned, he might listen.", requires = { flags = { "@warned" } }, clash = chk("willpower", 2, 8, 3, "<N>"),
				win = { close = true, setFlags = { "@lived" }, next = { "4", 1 }, log = "You didn't move. He could have moved you. He didn't. He sold the rights to a strike team and bought you dinner, very angrily." },
				lose = { gone = true, sanity = -7, condition = "grief", log = "He went round you. He was very fast, right to the end. The Gate closed that night, on time, with him inside it." } },
			{ label = "Let him go", result = { gone = true, sanity = -6, condition = "grief", log = "He went. The Gate closed an hour after the boss died, with him on the wrong side. His Healer sent you the last thing he'd said to her: 'Tell them it was a good story.'" } },
		},
	},
	{
		key = "4", title = "Stunt Work",
		text = "<N> has hung up the greatsword, or says he has. He teaches safety at a film studio now: how to fall off a building, how to take a hit for the camera. He calls it 'the most dangerous job I've ever had', which means he loves it.",
		result = { sanity = 5, close = true, log = "He sent you a clip of himself falling off a three-storey set onto a crash mat, perfectly. Under it he'd written: 'Still standing. Thanks.'" },
	},
}, { after = {
	text = "A film crew is shooting in the street, and the stuntman falls off a second-floor balcony onto a mat as if it's nothing, three times, perfectly. Between takes he eats something very spicy and complains about the safety briefing.",
	hello = "Tell him it looked good",
	helloLog = "'Felt better,' he said, grinning, and then, for no reason at all, 'I'm being careful these days.' You told him you were glad. You meant it more than you could explain.",
} }))

-- ── Dahye Kwon: never photographed ───────────────────────────────────────────────
add(K.story("npc_dahye_kwon", {
	{
		key = "1", title = "The Photograph",
		text = "<N> finds you in an empty train carriage, which is where she finds people. There's a photograph of her, the only one in the world: <N:npc_minhyuk_jung> took it outside a Gate last week and he's selling it to a magazine on Friday. 'I'd like it not to exist,' she says.",
		choices = {
			{ label = "Buy it from him", requires = { min = { money = 6 } }, result = { money = -6, close = true, next = "2", log = "He took the money and handed over the card. 'She's not just shy, is she?' he said. You didn't answer." } },
			{ label = "Talk him out of selling it", clash = chk("charisma", 2, 7, 3, "A photographer's best shot"),
				win = { close = true, next = "2", log = "You told him some photos cost more than they pay. He deleted it in front of you, slowly, like it hurt." },
				lose = { setFlags = { "@printed" }, next = "2", log = "He sold it. It ran on page nine. <N> read it in the carriage without any expression at all." } },
			{ label = "Tell her it's only a photo", result = { setFlags = { "@printed" }, cold = true, next = "2", log = "She looked at you as though you'd told her it was only a door left open. It ran on page nine." } },
		},
	},
	{
		key = "2", title = "Old Employers",
		text = "A message is waiting for <N> at Ironvale's front desk, unsigned, on cheap paper: a time, a car park, and a name she hasn't used in six years. She shows it to you, and only you. 'They want one more job,' she says. 'An unregistered A-rank. Or they'll tell Kanghyun what I was.'",
		choices = {
			{ label = "Tell her to tell Kanghyun first", clash = chk("charisma", 2, 8, 3, "Six years of hiding"),
				win = { close = true, setFlags = { "@told" }, next = { "3", 1 }, log = "She told him that night. He listened to all of it and then said, 'I know. I've always known. I hired you anyway.' She cried in front of someone for the first time in years." },
				lose = { next = { "3", 1 }, log = "She couldn't. 'Not him,' she said. 'Anyone but him.'" } },
			{ label = "Go to the car park with her", result = { close = true, next = { "3", 1 }, log = "You stood beside her while three people she used to work for explained the job. You memorised their faces. So did she, again." } },
		},
	},
	{
		key = "3", title = "One More Job", tags = { "people", "story", "danger" },
		text = "The night of the job. The crew is waiting by an unreported Gate in the hills, and <N> is meant to walk in first, the way she used to. Instead she's standing with you, deciding.",
		choices = {
			{ label = "Call the Surveillance Team", requires = { flags = { "met_npc_arin_yeon" } }, hint = "<N:npc_arin_yeon> has wanted this crew for years.", result = { close = true, setFlags = { "@free" }, next = { "4", 1 }, log = "<N:npc_arin_yeon> came herself, with eight agents. The crew was in cuffs before the Gate finished humming. <N> gave a statement that ran to forty pages." } },
			{ label = "Face the crew with her", hint = "Three Hunters, C to B.", requires = { form = HUNTERS }, clash = mon(4, 0.65, "Her old crew", "strength"),
				win = { close = true, strength = 2, setFlags = { "@free" }, next = { "4", 1 }, log = "It was short. <N> was terrifying. The crew left the hills and, you heard later, the country." },
				lose = { vitality = hurt(4, 0.4), setFlags = { "@free" }, next = { "4", 1 }, log = "They put you down hard. <N> put them down harder. She sat with you at the hospital till morning, in the light, where anyone could see her." } },
			{ label = "Let her do the job and be done with it", result = { cold = true, gone = true, sanity = -4, log = "She did the job. The next week Ironvale announced she'd 'left to pursue other opportunities'. Nobody has a photograph of her, anywhere. You looked." } },
		},
	},
	{
		key = "4", title = "In the Light",
		text = "<N> let Ironvale's press office take one photograph, finally, for the strike-team page: her, Kanghyun and the rookies, squinting into the sun. She sends you a copy. On the back she's written: 'Exists.'",
		result = { sanity = 5, close = true, log = "You put it on your wall. It's not a good photograph. Everyone in it is alive and blinking." },
	},
}, { after = {
	text = "A jazz trio is playing in a station concourse, and the woman on the double bass plays with her eyes closed and her back to the crowd. When someone raises a phone to film, she turns, just slightly, out of the shot. Then she smiles, as if at a joke only she heard.",
	hello = "Drop something in the case",
	helloLog = "She nodded at you between songs. 'Thank you,' she said, 'for not filming.' You hadn't even thought of it. Somehow you'd known not to.",
} }))

-- ── Yeonwoo Han: the brothers ─────────────────────────────────────────────────
add(K.story("npc_yeonwoo_han", {
	{
		key = "1", title = "Pickup",
		text = "<N> calls you in a panic: the raid's running two hours long, the school closes at five, and her brothers will be standing at the gate. 'You're the only one I trust,' she says, which surprises you both.",
		choices = {
			{ label = "Go and get them", result = { close = true, charisma = 1, setFlags = { "@trusted" }, next = "2", log = "Minkyu wanted to know if you were a Hunter. Seojun drew you a dragon on a napkin. <N> got home at seven and hugged all three of you at once." } },
			{ label = "You can't, but you find someone who can", clash = chk("charisma", 2, 5, 3, "A Tuesday afternoon"),
				win = { next = "2", log = "You called a neighbour, who called the school, who kept them in the library with biscuits. <N> was grateful. She didn't ask you again." },
				lose = { cold = true, next = "2", log = "They waited at the gate for an hour with a teacher. <N> didn't say anything. She didn't have to." } },
		},
	},
	{
		key = "2", title = "Minkyu's Measurement",
		text = "The school's measurement day. Minkyu, fourteen, put his hand on the Association's device and it read D-rank, Fighter. He's thrilled. <N> is white as a sheet. 'Our parents,' she says. 'A break, the first year. I'm not losing anyone else to a Gate.'",
		choices = {
			{ label = "Help her let him register", clash = chk("charisma", 2, 7, 3, "<N>'s fear"),
				win = { close = true, setFlags = { "@registered" }, next = { "3", 1 }, log = "'Porter work only, till he's eighteen,' she said. 'And you'll check on him.' You said you would." },
				lose = { setFlags = { "@waiting" }, next = { "3", 1 }, log = "She said no, and Minkyu slammed his door so hard the frame cracked. D-rank strong." } },
			{ label = "Help her ask him to wait", result = { setFlags = { "@waiting" }, next = { "3", 1 }, log = "He agreed to wait until he finished school. He didn't like it. He did it." } },
			{ label = "Teach him a little yourself", requires = { form = HUNTERS }, result = { close = true, strength = 1, setFlags = { "@registered" }, next = { "3", 1 }, log = "Saturday mornings in the park: how to stand, how to fall, how to run. Mostly how to run. <N> watched from a bench with her arms folded and her face soft." } },
		},
	},
	{
		key = "3", title = "The Guild at the Door",
		text = "A guild recruiter has been to <N>'s flat twice with a youth contract for Minkyu: training, a stipend, and a signing payment big enough to clear the family's debts at once. <N> hasn't slept. The debts are real. So is the contract's small print.",
		choices = {
			{ label = "Read the contract with her", clash = chk("intelligence", 2, 7, 3, "Forty pages of small print"),
				win = { close = true, intelligence = 2, next = { "4", 1 }, log = "You found the clause: strike-team duty from sixteen, 'at the guild's discretion'. She tore the contract up in front of the recruiter. It was magnificent." },
				lose = { next = { "4", 1 }, log = "It was too dense for either of you. She said no anyway, on instinct." } },
			{ label = "Tell the recruiter to leave", clash = chk("charisma", 2, 6, 3, "A recruiter's foot in the door"),
				win = { charisma = 2, next = { "4", 1 }, log = "He left. He didn't come back. Minkyu was furious for a day and then asked you to teach him to do that." },
				lose = { next = { "4", 1 }, log = "He left his card on the mat. It stayed there for weeks." } },
		},
	},
	{
		key = "4", title = "The Debts",
		text = "Men from a loan company are waiting outside <N>'s building. The loans were her parents', taken out the year before the break. They want it all, and they've started saying the boys' names. <N> is a C-rank Tanker and could put them through a wall, which is exactly what they want her to do.",
		choices = {
			{ label = "Pay some of it yourself", requires = { min = { money = 15 } }, result = { money = -15, close = true, next = { "5", 2 }, log = "You paid enough to change their tone. <N> tried to give it back for a year. You kept refusing." } },
			{ label = "Bring in <N:npc_hyeonu_eun>", requires = { flags = { "met_npc_hyeonu_eun" } }, hint = "A lawyer who fights for people the big companies don't.", result = { close = true, intelligence = 1, next = { "5", 2 }, log = "<N:npc_hyeonu_eun> found that half the debt was interest the law doesn't allow. The company settled in a week. <N> made him dinner. He ate three helpings." } },
			{ label = "Stand with her at the door", clash = chk("willpower", 2, 7, 3, "Two men with a ledger"),
				win = { close = true, willpower = 2, next = { "5", 2 }, log = "You stood there with her, calm, until they understood nobody was going to give them the scene they wanted. They set up a payment plan. It's slow. It's survivable." },
				lose = { money = { -6, -2 }, sanity = -3, next = { "5", 2 }, log = "They got what they came for: a promise of money she doesn't have. She takes bigger raids now." } },
		},
	},
	{
		key = "5", title = "Home by Six",
		text = "Minkyu has finished school. His first job is porter work on a D-rank collection crew, and he came home on time, filthy and proud, with his first pay in an envelope for his sister. <N> sends you a photo of him asleep on the sofa in his boots, with Seojun drawing a dragon on his arm.",
		choices = {
			{ label = "Tell her she did it", result = { close = true, sanity = 6, log = "She wrote back: 'We did.' And then: 'Will you be the boys' emergency contact? Officially?' You said yes before you'd finished reading." } },
			{ label = "Ask when you're invited for dinner", result = { close = true, sanity = 5, charisma = 1, log = "Sunday. Seojun cooked. It was a disaster. It was the best meal you've had all year." } },
		},
	},
}, { after = {
	text = "A young woman is waiting at a primary school gate with two boys, one tall and sulking, one small and drawing on his own hand. She checks her watch, then the street, then the boys, then the street again. Nobody has a rank. There's no reason to be afraid. She checks anyway.",
	hello = "Ask the little one what he's drawing",
	helloLog = "'A dragon,' he said. 'It protects people.' His sister laughed and ruffled his hair. You walked on feeling, absurdly, that something had turned out all right.",
} }))

return out
