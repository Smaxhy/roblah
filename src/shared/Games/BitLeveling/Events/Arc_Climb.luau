--[[
	ARCS OF THE CLIMB (ORIGINAL GAME CONTENT; act 3, ages 22 to 35). A life is dealt one that fits
	who it is by then (Story.luau):
		FIVE ON ONE LICENCE     the Kettle Five: its rise, and who sold it       a Hunter          arc_crew_*
		THE ONLY HUNTER IN TOWN Haetgol: 400 people, one bus, one spring Gate    a Hunter, E to C  arc_town_*
		WARD NINE               the night shift where the Hunters are mended     never awakened    arc_ward_*
		IRONMONGER'S ROW        old Ryu, Gate ore, and a sword like a banana     never awakened    arc_forge_*
		COUNTER SEVEN           a stamp, a cactus, and one file you won't sign   never awakened    arc_counter_*
		THE LOCAL PAGE          lost cats, cabbage prices, and the word 'true'   any world         arc_desk_*
		ROOM 3-B                thirty-one children, one hamster, and Geon       any world         arc_class_*
	The four in the middle are lives lived beside the Gates, shaping what Hunters do without a
	drop of mana. Everyone in these is an original, made for this game. Built with Arc_Kit.
]]

local A = require(script.Parent:WaitForChild("Arc_Kit"))
local chk = A.check

local out = {}
local function add(list)
	for _, e in list do
		table.insert(out, e)
	end
end

-- ── FIVE ON ONE LICENCE ─────────────────────────────────────────────────────
add(A.arc({
	id = "crew", name = "Five on One Licence", act = 3, era = "gates", who = "hunter", open = { 20, 33 },
	tokens = {
		crewPot = { { "@pot", "The team's pot paid for the gear you're wearing." }, { "@split", "You all split the first crystal five ways, and spent it." }, "You've only cleared three Gates together." },
		crewJisoo = { { "@forgave", "Sena is here, checking straps, first in as always" }, { "@out", "There are four of you now, and a gap where Sena stood" }, "The team is ready" },
	},
	endings = {
		crew = { "The Kettle Five ran for thirty years out of one office. The old kettle is still on the shelf. Nobody is allowed to use it.", fate = "fate_crew" },
		handed = { "{first} built the Kettle Five, and then handed it to Garam, which is the harder half." },
		paid = { "{first} left the Kettle Five for a top guild, and paid the Five's rent every year without signing the cheque." },
		alone = { "{first} has a brass nameplate on a top guild's locker, and never looks out of one particular window.", fate = "fate_crew_sold" },
	},
	beats = {
		{ key = "1", title = "Five on One Licence", art = "guild_office",
			text = "Five of you, one rented room, one guild licence between you, and a kettle that trips the fuse. Garam, your tank, wants a name for the five of you. Suk, your healer, wants a budget first.",
			choices = {
				{ "'We're the Kettle Five.'", { charisma = 1, sanity = 2, setFlags = { "@kettle" }, next = { "2", 1 }, log = "Garam painted it on the door. She spelled it 'Kettel'. Old Dae, your driver, said to leave it. It's still there." } },
				{ "'Budget first. Then a name.'", { intelligence = 1, money = 1, setFlags = { "@budget" }, next = { "2", 1 }, log = "Suk's budget had a line for 'new kettle'. It was crossed out by Friday. The name stuck anyway: the Kettle Five." } },
			} },
		{ key = "2", title = "First Clear", art = "gate",
			text = "The Kettle Five's first Gate. The boss drops a mana crystal worth more than a year's rent on the room. Split five ways, it's a very good month. Kept whole, it's real gear for all of you.",
			choices = {
				{ "Split it five ways", { money = 3, setFlags = { "@split" }, next = { "3", 1 }, log = "Sena, your striker, sent hers straight home. Garam bought a hat. Old Dae fixed the van. Suk saved it, and frowned at everyone." } },
				{ "Put it all in the pot", { willpower = 1, strength = 1, setFlags = { "@pot" }, next = { "3", 1 }, log = "Proper shields. A healer's kit with all its parts. Sena was quiet about it. You thought she was tired." } },
			} },
		{ key = "3", title = "The Scout's Card", art = "assoc_plaza",
			text = "A scout from a top-ten guild catches you alone by the lifts. A card, and a number with a lot of zeros. 'Just you. Not the other four.' {crewPot}",
			choices = {
				{ "Tear up the card", { willpower = 1, setFlags = { "@tore" }, next = { "4", 1 }, log = "You tore it in four and put it in his top pocket. Garam saw from across the plaza, and saluted with a sandwich." } },
				{ "Put the card in your wallet", { luck = 1, setFlags = { "@card" }, next = { "4", 1 }, log = "Just to keep it, you told yourself. It sat behind your licence, and you could feel it every time you paid for lunch." } },
			} },
		{ key = "4", title = "The Leak", art = "guild_office",
			text = "Someone sold the team's bid for the river Gate. A rival beat it by one won, and you lost the best contract of the year. Suk has the phone records. It was one of the five. Suk is looking at you.",
			choices = {
				{ "'Check mine first.'", { charisma = 1, setFlags = { "@open" }, next = { "5", 1 }, log = "Suk checked yours first, and then Suk's own, out loud, in front of everyone. That left three. Sena stood up." } },
				{ "'Find out quietly, Suk.'", { intelligence = 1, setFlags = { "@quietly" }, next = { "5", 1 }, log = "It took Suk a week. A week of five people in one room, each making their own tea. Then Sena stood up." } },
			} },
		{ key = "5", title = "It Was Sena", art = "guild_office",
			text = "Sena sold the bid. It paid three months of her mother's hospital bills. She puts her badge on the table and waits. Garam is shouting. Old Dae is making tea in the bad kettle. They look at you.",
			choices = {
				{ "'Sena stays. We pay the bills.'", { money = -3, charisma = 1, setFlags = { "@forgave" }, next = { "6a", 2 }, log = "Garam stopped shouting, and then started again, at the hospital, on the phone, about their prices. The fuse went. Nobody moved." } },
				{ "'Sena goes.'", { willpower = 1, setFlags = { "@out" }, next = { "6a", 2 }, log = "She went. Old Dae drove her home. He was gone a long time, and didn't say what they'd talked about." } },
				{ "Take out the scout's card", req = { flags = { "@card" } }, { money = 6, setFlags = { "@left" }, next = { "6b", 1 }, log = "'If we're selling,' you said. Nobody shouted. That was worse. You signed with the big guild on the Monday." } },
			} },
		{ key = "6a", title = "The Big One", art = "gate",
			text = "The Five have their own office now, with a new kettle. The old one is on a shelf. Today: a B-rank Gate, the biggest you've bid for. {crewJisoo}. Garam looks at you. 'Your call. Who leads?'",
			choices = {
				{ "Lead from the front", clash = A.monster(4, 0.9, "The B-rank boss"),
					win = { strength = 1, money = 6, sanity = 4, ending = "crew", log = "It took six hours. At the end the five of you sat on the boss and Suk worked out everybody's share, to the won." },
					lose = { vitality = A.hurt(4, 0.6), sanity = 2, ending = "crew", log = "It nearly had you. Garam's shield took the last of it. The others carried you out, arguing about whose turn it was to carry." } },
				{ "'Garam leads. I'll watch her back.'", { sanity = 4, charisma = 1, money = 4, ending = "handed", log = "Garam led as if she'd waited years to be asked. She had. Old Dae said you'd picked the right day to notice." } },
			} },
		{ key = "6b", title = "The Top Floor", art = "guild_office",
			text = "The big guild gives you a locker with your name on a brass plate, and heating that works. From the window you can see a rented room across the river, with its light still on.",
			choices = {
				{ "Send the Kettle Five your signing fee", { money = -4, sanity = 3, ending = "paid", log = "No note. Suk worked out who it was in a day, and sent back a receipt, and one word: 'Kettel.'" } },
				{ "Don't look out of that window", { sanity = -4, strength = 1, ending = "alone", log = "You asked for a locker on the other side. They gave you one. The plate is very shiny. It only has one name on it." } },
			} },
	},
	after = {
		title = "The Quiz Team", text = "A café whose kettle keeps tripping the fuse. Four strangers at a table are arguing about a name for their quiz team. There's a fifth chair. One of them pushes it out with a foot.",
		hello = "Sit down", helloLog = "'We need someone who knows sport,' said the loud one. You didn't. You came third, as the Kettle Five. You don't know who said the name first.",
		pass = "Fix the fuse for them", passLog = "You found the fuse box without asking where it was. All four of them cheered. You don't know how you knew.",
		line = "In a world without Gates, the Kettle Five is a quiz team, and comes third.",
	},
}))

-- ── THE ONLY HUNTER IN TOWN ─────────────────────────────────────────────────
add(A.arc({
	id = "town", name = "The Only Hunter in Town", act = 3, era = "gates", who = "hunter",
	open = { 20, 33, when = { form = { "hunter_e", "hunter_d", "hunter_c" } } },
	tokens = {
		townHow = { { "@open", "You trained on the harbour wall where they could all watch" }, { "@apart", "You kept to the lighthouse and let them wonder" }, "You've been here two springs" },
		townGate = { { "@militia", "the six with the boat hooks" }, { "@alone", "the night you went in alone" }, "the first spring Gate" },
	},
	endings = {
		town = { "Haetgol has had one Hunter for forty years. The coat the grandmothers knitted still has one arm too long.", fate = "fate_town" },
		taught = { "Haetgol's next Hunter was born there, and learned the job from {first} on the harbour wall." },
		left = { "{first} left Haetgol for the city, and sent money for the lighthouse lamp every spring after." },
	},
	beats = {
		{ key = "1", title = "The Posting", art = "bus",
			text = "The Association needs one Hunter for Haetgol: a fishing town with four hundred people, one bus, and a Gate that opens by the lighthouse every spring. Nobody wants it. The mayor is also the postman.",
			choices = {
				{ "Take the posting", { willpower = 1, setFlags = { "@took" }, next = { "2", 1 }, log = "The bus dropped you at the harbour and left quickly. A gull took your sandwich. Welcome to Haetgol." } },
				{ "Take it for one year only", { intelligence = 1, setFlags = { "@oneyear" }, next = { "2", 1 }, log = "'One year,' said the clerk, stamping it. 'That's what the last one said.' 'How long did they stay?' 'Nine.'" } },
			} },
		{ key = "2", title = "The Welcome", art = "market",
			text = "The whole town has come to look at you. A grandmother pokes your arm. 'Thin,' she says. A boy asks if you could blow up his school. The mayor wants the Gate gone before the squid come in.",
			choices = {
				{ "Train where they can all watch", { charisma = 1, strength = 1, setFlags = { "@open" }, next = { "3", 1 }, log = "By the second week you had an audience with folding chairs. The grandmothers gave marks out of ten. You got a lot of sixes." } },
				{ "Keep to the lighthouse", { agility = 1, intelligence = 1, setFlags = { "@apart" }, next = { "3", 1 }, log = "They left food on the lighthouse step and ran. You were being fed like a stray cat. The food was very good." } },
			} },
		{ key = "3", title = "The Spring Gate", art = "gate",
			text = "The Gate opens by the lighthouse, on time, like a bus. There's no team out here. There's you, and six fishermen with boat hooks, who have looked at the Gate and will not go home.",
			choices = {
				{ "Send them home. Go in alone.", clash = A.monster(2, 1, "What comes in with the spring tide"),
					win = { strength = 1, money = 2, setFlags = { "@alone" }, next = { "4", 1 }, log = "You came out at dawn. The six were still on the wall, with soup. They hadn't gone home at all. They never do." },
					lose = { vitality = A.hurt(2), setFlags = { "@alone" }, next = { "4", 1 }, log = "You got it shut, and came out on your hands and knees. Six boat hooks pulled you up the beach. Nobody said 'thin'." } },
				{ "Give them jobs at the Gate's mouth", { charisma = 1, money = 2, setFlags = { "@militia" }, next = { "4", 1 }, log = "Nets across the mouth, hooks ready, a whistle code. Nothing got past them. They have asked for badges." } },
			} },
		{ key = "4", title = "Two Offers", art = "market",
			text = "A city guild rings: a real team, real pay, a flat with heating. The same day, the grandmothers bring you a knitted coat. One arm is too long. {townHow}. The mayor holds out the lighthouse key.",
			choices = {
				{ "Stay. Wear the coat.", { sanity = 3, setFlags = { "@stay" }, next = { "5a", 2 }, log = "You wore it to the harbour with one cuff turned up. The grandmother who'd got it wrong pretended she'd meant it." } },
				{ "Go. Find them someone good.", { money = 4, setFlags = { "@replace" }, next = { "5b", 2 }, log = "You found a steady nineteen-year-old, and left a list on the lighthouse door. You took the coat. Nobody asked for it back." } },
			} },
		{ key = "5a", title = "The Red Spring", art = "gate",
			text = "This spring the Gate is red at the edges: a rank above anything you've shut. The Association can send a team in two days. It will break in one. You think of {townGate}.",
			choices = {
				{ "Hold the lighthouse road", clash = A.monster(3, 1, "The red spring Gate"),
					win = { strength = 1, willpower = 1, setFlags = { "@held" }, next = { "6", 1 }, log = "A day and a night on the lighthouse road. When the city team arrived there was nothing left for them to do but eat squid." },
					lose = { vitality = A.hurt(3), setFlags = { "@held" }, next = { "6", 1 }, log = "You held it until the city team's van came down the hill. You don't remember the van. The town does. It tells everyone." } },
				{ "Get the whole town on the boats", { intelligence = 1, charisma = 1, setFlags = { "@boats" }, next = { "6", 1 }, log = "Four hundred people, eleven boats, one very cross goat. From the water you all watched the city team arrive and shut it." } },
			} },
		{ key = "5b", title = "The Night Call", art = "apartment",
			text = "The nineteen-year-old you left in Haetgol rings you every night with a question. Tonight there's no question. 'It's red,' says the voice. 'The Gate's gone red at the edges.'",
			choices = {
				{ "Drive through the night", { agility = 1, money = -1, setFlags = { "@drove" }, next = { "6", 1 }, log = "Five hours. You shut it together at dawn, with six boat hooks behind you. The kid was good. You'd picked well." } },
				{ "Talk the kid through it", { intelligence = 1, setFlags = { "@phone" }, next = { "6", 1 }, log = "Nine hours on the phone. 'Nets across the mouth. Now breathe.' At dawn a grandmother took the phone, and said, 'Thin?'" } },
			} },
		{ key = "6", title = "Squid Season", art = "market",
			text = "The squid are in. The mayor, who is also the postman, hands you a letter with the town stamp on it. Haetgol has held a vote. Four hundred for. One goat against.",
			choices = {
				{ "Stay for good", req = { flags = { "@stay" } }, { sanity = 6, ending = "town", log = "They gave you a boat as well. You are a terrible sailor. The town finds this even better than the coat." } },
				{ "Train one of the town's own kids", { sanity = 4, charisma = 1, ending = "taught", log = "The boy who'd wanted his school blown up. He's patient now. He counts the squid boats out, and counts them back in." } },
				{ "Go back to the city, with the coat", { money = 3, sanity = 2, ending = "left", log = "You wear it on cold raids. City Hunters ask about the arm. You tell them it's the fashion in Haetgol." } },
			} },
	},
	after = {
		title = "A Postcard", text = "A rack of postcards outside a shop. One of them shows a fishing town you've never been to: a harbour wall, a lighthouse, and a goat. Your hand is already on it.",
		hello = "Buy it", helloLog = "You keep it on the fridge. Sometimes you turn one cuff up, for no reason, and feel dressed.",
		pass = "Put it back", passLog = "You put it back in the rack, facing out. Someone ought to go there.",
		line = "In a world without Gates, {first} keeps a postcard of a town called Haetgol on the fridge.",
	},
}))

-- ── WARD NINE ───────────────────────────────────────────────────────────────
add(A.arc({
	id = "ward", name = "Ward Nine", act = 3, era = "gates", who = "civ", open = { 22, 33 },
	tokens = {
		wardNight = { { "@triage", "You sorted forty hurt people the night of the break" }, { "@canteen", "You turned the canteen into a ward the night of the break" }, "You've worked every night for years" },
		wardBed = { { "@sat", "sat down by his bed with the tray" }, { "@bucket", "brought him a bucket for the trays" }, "looked after him" },
	},
	endings = {
		matron = { "Ward Nine was {first}'s for thirty years. Hunters who could afford anywhere asked for it by name.", fate = "fate_ward" },
		nights = { "{first} worked the night shift on Ward Nine. The Hunters called it the quiet shift, and asked for it." },
	},
	beats = {
		{ key = "1", title = "Ward Nine", art = "clinic",
			text = "Ward Nine takes the Hunters nobody else can mend: mana burn, frost that won't melt. The night job is yours if you want it. Sister Ahn holds out a mop and a chart. 'Pick one. You'll end up with both.'",
			choices = {
				{ "Take the chart", { intelligence = 1, setFlags = { "@chart" }, next = { "2", 1 }, log = "You learned forty words for 'burn' in a week. Sister Ahn tested you at three in the morning, with a biscuit for each." } },
				{ "Take the mop", { strength = 1, sanity = 1, setFlags = { "@mop" }, next = { "2", 1 }, log = "You learned which Hunter cried at night from which side of the mop. Sister Ahn said that was the chart that mattered." } },
			} },
		{ key = "2", title = "Bed Four", art = "clinic",
			text = "Bed Four is an A-rank with frostbitten hands, who throws every dinner tray at the wall. The staff draw straws for him. You have just drawn the short one.",
			choices = {
				{ "Bring the tray, and sit down", { charisma = 1, setFlags = { "@sat" }, next = { "3", 1 }, log = "He threw it. You fetched another, and sat down again. On the fourth tray he said, 'Aren't you bored?' 'Very,' you said." } },
				{ "Bring a bucket for the trays", { luck = 1, sanity = 2, setFlags = { "@bucket" }, next = { "3", 1 }, log = "You held the bucket up like a goalkeeper. He laughed so hard that he forgot himself and ate the soup." } },
			} },
		{ key = "3", title = "The Night of the Break", art = "clinic",
			text = "Sirens. A dungeon break, two streets away. Forty hurt are coming in, and Ward Nine has twelve beds. Sister Ahn is stuck across the river. The junior doctor is looking at you.",
			choices = {
				{ "Sort them yourself, worst first", clash = chk("intelligence", 2, 5, 3, "Forty people and twelve beds"),
					win = { intelligence = 1, willpower = 1, setFlags = { "@triage" }, next = { "4", 1 }, log = "Red tags, yellow tags, green. You got every one of them right. You found that out afterwards, and sat down on the floor." },
					lose = { sanity = -4, setFlags = { "@triage" }, next = { "4", 1 }, log = "You got two wrong, and caught both in time, just. Sister Ahn said two was the best first night she'd heard of." } },
				{ "Open the canteen as a ward", { charisma = 1, strength = 1, setFlags = { "@canteen" }, next = { "4", 1 }, log = "Tables for beds, the cook for a porter. Bed Four got up, frostbite and all, and carried people in on his back." } },
			} },
		{ key = "4", title = "The Thick Envelope", art = "clinic",
			text = "A big guild's manager wants his striker moved up the healer's list, ahead of a porter with worse burns. He puts a thick envelope on your desk. 'For the ward,' he says. 'New beds.'",
			choices = {
				{ "'The list is the list.'", { willpower = 2, setFlags = { "@list" }, next = { "5", 2 }, log = "He took the envelope back. The striker waited her turn, and said afterwards she'd have been ashamed to jump it." } },
				{ "Take it. Buy six beds.", { money = 1, sanity = -2, setFlags = { "@beds" }, next = { "5", 2 }, log = "Six new beds. The porter waited one more night, and was all right. You have counted that night against the beds ever since." } },
			} },
		{ key = "5", title = "Sister Ahn's Keys", art = "clinic",
			text = "Sister Ahn is retiring. She puts the ward keys on the desk between you and a doctor with three degrees. 'One of you knows medicine. One of you knows Ward Nine.' {wardNight}.",
			choices = {
				{ "Take the keys", { charisma = 1, willpower = 1, setFlags = { "@keys" }, next = { "6", 3 }, log = "The doctor shook your hand, and asked where the biscuits were kept. It was the right first question." } },
				{ "'The doctor gets keys. I keep nights.'", { sanity = 3, setFlags = { "@nights" }, next = { "6", 3 }, log = "Sister Ahn sniffed. 'Then the nights are yours, and so is the doctor. Train that one properly.'" } },
			} },
		{ key = "6", title = "Bed Four, Again", art = "clinic",
			text = "The A-rank from Bed Four walks in on his own two feet, with a rookie over one shoulder and a carton of soup. You once {wardBed}. 'This one throws things,' he says. 'I told them about you.'",
			choices = {
				{ "'Bed Four's free. Funny, that.'", req = { flags = { "@keys" } }, { sanity = 5, ending = "matron", log = "You put the rookie in Bed Four, and the A-rank on a chair with the bucket. He held it up like a goalkeeper." } },
				{ "Fetch the bucket", { sanity = 5, ending = "nights", log = "The rookie threw one tray. You caught it. The A-rank clapped with both hands, to show you that he could." } },
			} },
	},
	after = {
		title = "A Ward with a Nine on the Door", text = "You're visiting someone in hospital. The ward has a 9 on the door, and it's all sprained ankles and tonsils. A matron looks up as you pass, and nods as if you're late.",
		hello = "Ask if she needs a hand", helloLog = "She gave you a trolley without a word. You did the tea round with her. Nobody thought it was odd, least of all you.",
		pass = "Nod back", passLog = "You nodded back. In Bed Four a big man was eating his soup, and making no trouble at all.",
		line = "In a world without Gates, Ward Nine is tonsils and ankles, and its matron still nods to {first}.",
	},
}))

-- ── IRONMONGER'S ROW ────────────────────────────────────────────────────────
add(A.arc({
	id = "forge", name = "Ironmonger's Row", act = 3, era = "gates", who = "civ", open = { 22, 33 },
	tokens = {
		forgeOrder = { { "@fast", "You made forty fast blades." }, { "@good", "You made twelve good blades, and said so." }, "You made the blades." },
		forgeFirst = { { "@banana", "the bent sword you sold her cheap" }, { "@straight", "the straight sword you stayed up all night to make" }, "her first sword" },
	},
	endings = {
		smith = { "The sign on Ironmonger's Row says RYU & {first}. Under that: NO APPRENTICES. There are three.", fate = "fate_forge" },
		teach = { "{first} never forged for a famous Hunter. {first}'s apprentices did, and stamped the blades with a small banana." },
		rest = { "{first} closed the forge when old Ryu went, and kept one bent sword over the kitchen door." },
	},
	beats = {
		{ key = "1", title = "Ironmonger's Row", art = "workshop",
			text = "Old Ryu makes swords for Hunters out of Gate ore, in a forge that smells of hot pennies. His sign says NO APPRENTICES. He has watched you watch him for a week. 'Bellows or broom?'",
			choices = {
				{ "Bellows", { strength = 1, setFlags = { "@bellows" }, next = { "2", 1 }, log = "Your arms ached for a month. Ryu said that was the ore getting to know you. You think he made that up." } },
				{ "'Can I try the hammer?'", { willpower = 1, setFlags = { "@hammer" }, next = { "2", 1 }, log = "'In a year,' said Ryu. He gave you the broom and the bellows. You got the hammer in eleven months. He'd been counting too." } },
			} },
		{ key = "2", title = "The First Blade", art = "workshop",
			text = "Your first blade comes out bent like a banana. Ryu hangs it over the door. 'So you look up, and stay humble.' Then a rookie comes in: E-rank, no money, first Gate tomorrow. Any sword will do.",
			choices = {
				{ "Sell her the banana, cheap", { money = 1, luck = 1, setFlags = { "@banana" }, next = { "3", 1 }, log = "It pulled to the left. So she learned to aim right. She says it's why she's alive, which you find hard to argue with." } },
				{ "Stay up and forge a straight one", { willpower = 1, strength = 1, setFlags = { "@straight" }, next = { "3", 1 }, log = "Dawn. Blisters. One straight sword, plain as a ruler. Ryu looked down its edge and said nothing, which is his highest praise." } },
			} },
		{ key = "3", title = "The Rush Order", art = "workshop",
			text = "A guild wants forty blades in a week, for a raid on a high Gate. Ryu says a good blade takes three days. The guild's man shrugs. 'The raid goes in a week. With your blades, or with worse ones.'",
			choices = {
				{ "Forty fast blades", { money = 4, setFlags = { "@fast" }, next = { "4", 1 }, log = "Forty in six days. You didn't sleep. Ryu checked each one, and put three aside without a word. Thirty-seven went out." } },
				{ "Twelve good ones, and say so", { money = 1, willpower = 1, setFlags = { "@good" }, next = { "4", 1 }, log = "'Twelve,' you told the guild's man. 'Give them to whoever stands at the front.' He was angry. He took the twelve." } },
			} },
		{ key = "4", title = "What Came Back", art = "workshop",
			text = "The raid is over. {forgeOrder} A striker puts one of them on your bench. It's notched right to the spine, but it held. She's alive. She isn't angry. She wants to know how it was made.",
			choices = {
				{ "Tell her exactly how you made it", { charisma = 1, intelligence = 1, setFlags = { "@told" }, next = { "5", 1 }, log = "Every heat, every fold, and the one you'd hurried. She listened to that part twice. She orders from you by name now." } },
				{ "Make her a new one, free", { money = -1, strength = 1, setFlags = { "@free" }, next = { "5", 1 }, log = "Three days, the proper way. She paid anyway, by leaving the notched one for your wall. It hangs next to the banana." } },
			} },
		{ key = "5", title = "Ryu's Hands", art = "workshop",
			text = "Ryu's hands shake now, and he can't hold the tongs. He can still hear a bad weld from across the street. A factory wants to buy the name 'Ryu' for stamped blades. He looks at you.",
			choices = {
				{ "'Keep the name over one door.'", { willpower = 1, setFlags = { "@door" }, next = { "6", 3 }, log = "He sent the factory man away. Then he sat by the forge and shouted at your welds, happily, every day." } },
				{ "'Sell it. You've earned a rest.'", { money = 5, setFlags = { "@soldname" }, next = { "6", 3 }, log = "He sold the name, and kept the bench. 'They bought three letters,' he said. 'The hammer's not for sale.'" } },
			} },
		{ key = "6", title = "The Banana Sword", art = "workshop",
			text = "The rookie from your first week is B-rank now. She puts {forgeFirst} on your bench, worn thin with use. 'I want it hung up,' she says. 'Somewhere a beginner can see it.'",
			choices = {
				{ "Hang it over the door, and stay", { sanity = 5, strength = 1, ending = "smith", log = "It hangs under your own first blade. Rookies touch it for luck on their way in. Ryu charges them for it." } },
				{ "Take an apprentice of your own", { sanity = 4, charisma = 1, ending = "teach", log = "A kid who'd watched through the window for a week. 'Bellows or broom?' you heard yourself say." } },
				{ "Hang it at home. Close the forge.", { sanity = 3, money = 3, ending = "rest", log = "You banked the fire one last time. The Row was quieter after. The baker next door said she missed the noise." } },
			} },
	},
	after = {
		title = "The Craft Fair", text = "A blacksmith at a craft fair is making garden gates, and shouting cheerfully at his own welds. Over his stall hangs a toasting fork bent like a banana. He sees you looking.",
		hello = "Ask about the fork", helloLog = "'My apprentice's first,' he said. 'Never had an apprentice, mind.' He frowned at it. Then he sold you a very straight toasting fork.",
		pass = "Look up, and stay humble", passLog = "You looked up at it for a while. Your arms ached, the way they do after a day at the bellows. You have never used bellows.",
		line = "In a world without Gates, old Ryu makes garden gates, and keeps a bent toasting fork he can't explain.",
	},
}))

-- ── COUNTER SEVEN ───────────────────────────────────────────────────────────
add(A.arc({
	id = "counter", name = "Counter Seven", act = 3, era = "gates", who = "civ", open = { 22, 33 },
	tokens = {
		counterFile = { { "@refused", "He has heard that you wouldn't stamp the file" }, { "@copied", "He doesn't know you made a copy of the file" }, "He has heard about the file" },
		counterEnd = { { "@spoke", "You told the hearing everything" }, { "@leaked", "A reporter told the city everything" }, { "@silent", "You said you only stamp what you're given" }, "The hearing is over" },
	},
	endings = {
		seven = { "{first} stamped licences at Counter Seven for thirty-one years. A rule about measuring Gates exists because of one stamp {first} wouldn't give.", fate = "fate_counter" },
		back = { "{first} gave back the window desk and went home to Counter Seven. The cactus flowered that year." },
		window = { "{first} got Counter One: the window, the pay, and no queue. The cactus stayed at Seven." },
	},
	beats = {
		{ key = "1", title = "Counter Seven", art = "assoc_plaza",
			text = "The Association is hiring clerks. Counter Seven: renewals, lost cards, complaints. Your trainer, Mr Noh, has a stamp, a cactus and one rule. 'Everyone in this queue is having the worst day of their week.'",
			choices = {
				{ "Learn the forms first", { intelligence = 1, setFlags = { "@forms" }, next = { "2", 1 }, log = "There are 214 forms. Form 88 is for losing form 87. Mr Noh says only three people alive know them all. You're the fourth." } },
				{ "Learn the faces first", { charisma = 1, setFlags = { "@faces" }, next = { "2", 1 }, log = "The porter with the bad hip. The A-rank who's scared of forms. By spring half the queue asked for you by name." } },
			} },
		{ key = "2", title = "The Renewal", art = "assoc_plaza",
			text = "An old E-rank porter can't fill in his renewal. He never learned to read well, and he'd rather lose the licence than say so. The queue behind him is forty deep. The rule: applicants fill in their own forms.",
			choices = {
				{ "Fill it in for him, quietly", { charisma = 1, setFlags = { "@helped" }, next = { "3", 1 }, log = "You asked the questions as if you were chatting, and wrote. He signed with a cross, and stood up straight. Mr Noh looked at the ceiling." } },
				{ "Shut the counter. Teach him his name.", { willpower = 1, sanity = 2, setFlags = { "@taught" }, next = { "3", 1 }, log = "Twenty minutes. The queue hated you. He wrote his own name on the form, slowly. Then the queue clapped, the rotten lot." } },
			} },
		{ key = "3", title = "The Wrong Rank", art = "assoc_plaza",
			text = "A file lands on Counter Seven. A C-rank team is being sent into a Gate that measured B. Somebody upstairs rounded the number down to fill a list. It has three stamps. The fourth space is yours.",
			choices = {
				{ "Refuse to stamp it", { willpower = 2, setFlags = { "@refused" }, next = { "4", 1 }, log = "You wrote 'NOT AS MEASURED' in the space, and signed it. The raid was put back. Mr Noh moved his cactus nearer to you." } },
				{ "Stamp it, and copy the file", { intelligence = 1, sanity = -2, setFlags = { "@copied" }, next = { "4", 1 }, log = "The team went in. All five came out, one on crutches. The copy went home with you, inside a book of bus times." } },
			} },
		{ key = "4", title = "Upstairs", art = "office",
			text = "The Deputy Director's office has a carpet. He says 'team player' four times. {counterFile}. He offers you Counter One: a window, more pay, and no queue at all.",
			choices = {
				{ "Take Counter One", { money = 3, setFlags = { "@one" }, next = { "5", 1 }, log = "The window looks out on the car park. It is very quiet. You can see the queue at Seven from there, if you lean." } },
				{ "'I'd like to stay at Seven.'", { willpower = 1, setFlags = { "@seven" }, next = { "5", 1 }, log = "He said 'team player' a fifth time, more sadly. Mr Noh had tea waiting. 'Carpet?' he asked. 'Carpet,' you said." } },
			} },
		{ key = "5", title = "The Hearing", art = "hall",
			text = "A hearing into the mis-measured Gates. Mr Noh is called, and then you. The team from the file is in the front row: all five alive, one with a stick. The room goes quiet for you.",
			choices = {
				{ "Tell the hearing everything", { willpower = 2, charisma = 1, setFlags = { "@spoke" }, next = { "6", 2 }, log = "It took forty minutes. You named the list, the number, and the three stamps. The one with the stick nodded all the way through." } },
				{ "Give the copy to a reporter", req = { flags = { "@copied" } }, { intelligence = 1, luck = 1, setFlags = { "@leaked" }, next = { "6", 2 }, log = "It ran on a Monday, with the bus times still tucked inside. The hearing had a great deal more to ask after that." } },
				{ "'I only stamp what I'm given.'", { sanity = -3, money = 1, setFlags = { "@silent" }, next = { "6", 2 }, log = "It was true. The room looked at you as if it were not enough. The one with the stick looked longest." } },
			} },
		{ key = "6", title = "The Queue", art = "assoc_plaza",
			text = "Mr Noh retires, and leaves you the cactus. {counterEnd}. The measuring rule has a new line in it now. The queue at Seven is forty deep. A rookie holds up a crumpled form. 'Is this the right counter?'",
			choices = {
				{ "'It is. What do you need?'", req = { notFlags = { "@one" } }, { sanity = 5, ending = "seven", log = "Form 87, as it turned out. You had a spare. You always have a spare." } },
				{ "Leave One. Go back to Seven.", req = { flags = { "@one" } }, { sanity = 5, money = -2, ending = "back", log = "You carried your things down in one box, with the cactus on top. The queue moved up to make room." } },
				{ "Point them to Seven, from the window", req = { flags = { "@one" } }, { money = 2, ending = "window", log = "You pointed. The rookie went. From the window you watched somebody else find them form 87." } },
			} },
	},
	after = {
		title = "The Queue at the Post Office", text = "A long queue at the post office. The clerk at window seven has a cactus, and is helping an old man with a form as if there were all the time in the world.",
		hello = "Wait for window seven", helloLog = "You let three people go ahead so you'd get that window. 'Worst day of your week?' the clerk asked. It wasn't, after that.",
		pass = "Take any window", passLog = "You took window one. It was quicker. On the way out you looked back at the cactus. It was in flower.",
		line = "In a world without Gates, there is a post office clerk with a cactus who is never in a hurry.",
	},
}))

-- ── THE LOCAL PAGE ──────────────────────────────────────────────────────────
add(A.arc({
	id = "desk", name = "The Local Page", act = 3, era = "any", who = "civ", open = { 22, 33 },
	tokens = {
		deskFix = { { "@corrected", "The front-page correction is framed over the desk" }, { "@buried", "The small quiet correction is still in the files" }, "Your first big story is in the files" },
		deskHow = { { "@waited", "stood in the market for a week till someone talked" }, { "@counted", "counted the market's bins and brooms yourself" }, "got the cabbage story" },
	},
	endings = {
		page = { "{first} ran the local page for thirty years. It was wrong four times, and said so four times, on the front.", fate = "fate_desk" },
		big = { "{first}'s name was in big type in a big paper. {first} kept a list of cabbage prices in a drawer, for luck." },
		cub = { "{first} taught young reporters one word, which was 'true', and circled it in their copy for years." },
	},
	beats = {
		{ key = "1", title = "The Local Page", art = "office",
			text = "The Daily Record needs someone for the local page: lost cats, school fairs, the price of cabbage. Ms Tak, the editor, reads your sample and circles one word. 'True. It's the only one I pay for.'",
			choices = {
				{ "Start with the lost cats", { charisma = 1, sanity = 1, setFlags = { "@cats" }, next = { "2", 1 }, log = "You found three out of five. One had been living in a fishmonger's, under a new name, and did not want to be found." } },
				{ "Ask for something bigger", { intelligence = 1, setFlags = { "@bigger" }, next = { "2", 1 }, log = "She gave you cabbage prices. 'Bigger than cats,' said Ms Tak. 'By weight.'" } },
			} },
		{ key = "2", title = "The Price of Cabbage", art = "market",
			text = "Cabbage has doubled in price, but only at the river market. A stallholder whispers: the manager takes a cut from every stall, 'for cleaning'. Nobody will say it with their name attached.",
			choices = {
				{ "Stand there until someone talks", clash = chk("charisma", 2, 4, 3, "Two hundred stallholders saying nothing"),
					win = { charisma = 1, setFlags = { "@waited" }, next = { "3", 1 }, log = "A week of standing. On the sixth day the fish lady said, 'Oh, write it down, then,' and gave you her name and a mackerel." },
					lose = { setFlags = { "@waited" }, next = { "3", 1 }, log = "A week, and nobody would. Then a boy of nine sold you the whole story for an ice cream. He had receipts." } },
				{ "Count the bins and brooms yourself", { intelligence = 1, setFlags = { "@counted" }, next = { "3", 1 }, log = "Two hundred stalls. Four bins. Two brooms, one with no head. You photographed the broom. It became quite famous." } },
			} },
		{ key = "3", title = "Your Name on It", art = "office",
			text = "The market manager's cousin buys a third of the paper's adverts. Ms Tak tells you so, plainly. Then she slides the cabbage story back across the desk. 'Your name goes on it. So you choose.'",
			choices = {
				{ "Print it", { willpower = 2, setFlags = { "@printed" }, next = { "4", 1 }, log = "The adverts went. Ms Tak sold her car to cover the month, and came in by bus, and said the bus was full of stories." } },
				{ "Hold it until you have more", { intelligence = 1, setFlags = { "@held" }, next = { "4", 1 }, log = "Two more months, six more names. When it ran there was nothing left to argue with. The adverts went anyway." } },
			} },
		{ key = "4", title = "The Wrong Brother", art = "office",
			text = "The cabbage story is out, and everyone's read it. Then you find it: you named the wrong brother. An innocent man's stall has stood empty all week. Nobody else has noticed. Nobody.",
			choices = {
				{ "Print the correction on the front", { charisma = -1, willpower = 2, sanity = 2, setFlags = { "@corrected" }, next = { "5", 2 }, log = "'WE WERE WRONG', in the biggest type the Record owned. You took it to his stall yourself. He made you buy a cabbage." } },
				{ "Fix it quietly, in the next piece", { luck = 1, sanity = -3, setFlags = { "@buried" }, next = { "5", 2 }, log = "One line, page nine. His customers came back in a month or so. He never knew why they'd gone. You did." } },
			} },
		{ key = "5", title = "The Shoebox", art = "office",
			text = "A national paper offers you a desk: travel, a big by-line. The same week, the school caretaker brings in a shoebox of receipts about the new school roof. Ms Tak is seventy, and tired.",
			choices = {
				{ "Take the big desk", { money = 4, charisma = 1, setFlags = { "@big" }, next = { "6", 3 }, log = "Ms Tak circled one word on your leaving card. You know which. The shoebox went to the new cub, who was terrified of it." } },
				{ "Open the shoebox", { intelligence = 1, willpower = 1, setFlags = { "@shoebox" }, next = { "6", 3 }, log = "Four hundred receipts. The roof had been paid for three times. You once {deskHow}; this took longer." } },
			} },
		{ key = "6", title = "Ms Tak's Chair", art = "office",
			text = "Ms Tak is clearing her desk. {deskFix}. A new cub reporter is at the door with a sample, shaking slightly. Ms Tak hands you her red pen, and goes to catch her bus.",
			choices = {
				{ "Sit in Ms Tak's chair", req = { flags = { "@shoebox" } }, { sanity = 5, intelligence = 1, ending = "page", log = "It squeaks. You read the cub's sample and circled one word. The cub asked which one you paid for." } },
				{ "Take the pen to the big paper", req = { flags = { "@big" } }, { money = 3, sanity = 2, ending = "big", log = "It sits in your top pocket in every photograph. Editors have asked you to stop circling their words with it." } },
				{ "Read the cub's sample, slowly", { sanity = 4, charisma = 1, ending = "cub", log = "It was about a lost cat. It was all true, down to the fishmonger. You circled the word, and told the cub to sit down." } },
			} },
	},
}))

-- ── ROOM 3-B ────────────────────────────────────────────────────────────────
add(A.arc({
	id = "class", name = "Room 3-B", act = 3, era = "any", who = "civ", open = { 22, 33 },
	tokens = {
		classTest = { { "@all", "You entered all thirty-one for the city test" }, { "@five", "You left five names off the city test" }, "You taught them for two years" },
		classGeon = { { "@letter", "the letter you wrote for him" }, { "@choice", "the day you told him it was his choice" }, "Room 3-B" },
	},
	endings = {
		geon = { "Geon teaches in Room 3-B now. The hamster's great-great-grandchild lives in the ceiling.", fate = "fate_class" },
		all = { "Every child in 3-B sat the city test. The head never forgave {first}, and {first} was never sorry." },
		register = { "{first} kept one class register for life. It has thirty-one names, and a pawprint." },
	},
	beats = {
		{ key = "1", title = "Room 3-B", art = "school",
			text = "The school is short of a teacher, so you get Room 3-B, which has got through three this year. Thirty-one children. One hamster, missing. At the back, a boy called Geon is asleep with his shoes off.",
			choices = {
				{ "Start with the hamster hunt", { charisma = 1, sanity = 1, setFlags = { "@hamster" }, next = { "2", 1 }, log = "You didn't find the hamster. You found every child's name, six lost shoes and a sandwich from last term. A good first day." } },
				{ "Start with the register", { intelligence = 1, setFlags = { "@register" }, next = { "2", 1 }, log = "Thirty-one names. Thirty answered. 'Geon?' A snore. The class waited to see what you'd do. You wrote 'present'." } },
			} },
		{ key = "2", title = "Geon's Shoes", art = "school",
			text = "Geon sleeps in class because he works nights on his uncle's market stall. His homework is done on the backs of receipts. You check it. Then you check it again. Every answer is right.",
			choices = {
				{ "Let him sleep till ten, then teach", { sanity = 1, charisma = 1, setFlags = { "@sleep" }, next = { "3", 1 }, log = "The class learned to whisper till ten. At ten Geon woke up and did the morning's work in twenty minutes, yawning." } },
				{ "Go and see the uncle", clash = chk("charisma", 2, 4, 3, "Geon's uncle, weighing onions"),
					win = { charisma = 1, setFlags = { "@uncle" }, next = { "3", 1 }, log = "He heard you out, weighing onions. 'One night off a week,' he said. 'And you buy your onions here.' You do." },
					lose = { setFlags = { "@uncle" }, next = { "3", 1 }, log = "He said the stall fed the boy, and school did not. He was right about half of that. You bought onions anyway." } },
			} },
		{ key = "3", title = "The Inspector", art = "school",
			text = "An inspector has come to watch Room 3-B. The lesson plan says fractions. Geon is asleep. And the hamster picks this exact hour to come back, through the ceiling, on to her hat.",
			choices = {
				{ "Teach fractions with the hamster", { charisma = 1, luck = 1, setFlags = { "@fractions" }, next = { "4", 1 }, log = "'One hamster, thirty-one children: what fraction is screaming?' The inspector wrote 'unusual'. She underlined it twice." } },
				{ "Stick to the lesson plan", { willpower = 1, setFlags = { "@plan" }, next = { "4", 1 }, log = "You taught fractions, steadily, to a class watching a hat. The inspector wrote 'calm'. The hamster ate her pencil." } },
			} },
		{ key = "4", title = "The Big Test", art = "school",
			text = "The city test decides the school's money. The head hints that you could leave Geon and four others off the list, 'for their own good'. The scores would look better. Nobody would ask.",
			choices = {
				{ "Enter all thirty-one", { willpower = 2, setFlags = { "@all" }, next = { "5", 2 }, log = "Twenty-six passed. Geon came top in the district, on four hours' sleep. The head did not speak to you until spring." } },
				{ "Leave the five names off", { money = 1, sanity = -3, setFlags = { "@five" }, next = { "5", 2 }, log = "The scores looked lovely. Geon asked why he hadn't sat it. You said 'paperwork'. He looked at you for a while." } },
			} },
		{ key = "5", title = "The Form", art = "school",
			text = "Geon could win a place at a good school across the city. He needs a teacher's letter. His uncle needs him on the stall. {classTest}. Geon puts the form on your desk and waits.",
			choices = {
				{ "Write the letter, and face the uncle", { charisma = 1, willpower = 1, setFlags = { "@letter" }, next = { "6", 10 }, log = "Two pages. The uncle read it standing up, twice. Then he gave Geon the bus fare, in coins, counted out like change." } },
				{ "'This one is your choice, Geon.'", { intelligence = 1, setFlags = { "@choice" }, next = { "6", 10 }, log = "He took a week. Then he wrote his own letter, on the back of a receipt, and asked you only to check the spelling." } },
			} },
		{ key = "6", title = "Shoes Off", art = "school",
			text = "Ten years on. A grown man is standing at the door of Room 3-B with his shoes in his hand, for a joke. Geon. 'I still think about {classGeon},' he says. Something scuttles in the ceiling.",
			choices = {
				{ "'Shoes on. Come and teach with me.'", { sanity = 6, ending = "geon", log = "He took the back row first. He said that was where the ones worth watching sit. He lets them sleep till ten." } },
				{ "Show him the old register", req = { flags = { "@all" } }, { sanity = 5, ending = "all", log = "Thirty-one names, and the test scores pencilled in. He found his own, and then went through all the others, one by one." } },
				{ "Read the register out, once more", { sanity = 4, charisma = 1, ending = "register", log = "'Geon?' 'Present,' he said, wide awake. 'There's a pawprint here.' 'That's the thirty-second. Never did answer its name.'" } },
			} },
	},
}))

return out
