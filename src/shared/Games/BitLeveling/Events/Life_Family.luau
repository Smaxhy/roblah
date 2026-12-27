--[[
	THE LIFE'S OWN STORY: FAMILY (BitLeveling, ORIGINAL GAME CONTENT; LifeStory.luau deals them).
	A life is dealt ONE family story at birth, by the family it was born into, about one person
	at home ({lsKin}, {lsKinWho}):
		shop     the family shop with nine tables
		nights   someone who works nights, and the notes on the fridge
		two      a brother or a sister, and a chalk line down the middle of the room
		band     silver trousers, a trumpet, and one Saturday
		gran     a grandmother who cheats at cards, and starts to forget
		money    a company that builds shelter walls, and a report in a drawer
	Three beats: 1 in childhood, 2 at the licence age, 3 when it costs something (chapter 6).
	The third remembers what was chosen at the second (its _a and _b cards).
]]

local K = require(script.Parent.Parent:WaitForChild("LifeStoryKit"))
local card = K.card

return {
	-- ── the shop ──
	card("lsk_shop_1", "market", "Table Nine", "{lsKinWhoC} runs a noodle shop with nine tables. Number nine wobbles. The same old man sits there every night, orders nothing, and leaves a coin. '{lsKinWhoC} says leave him be,' the cook tells you.", {
		{ "Take him a bowl anyway", { charisma = 1, setFlags = { "lsk_shop_fed" }, page = "You fed the old man at table nine.", log = "He ate all of it. The next night he turned up early and fixed the table. It wobbles the other way now." } },
		{ "Ask him why he comes", { intelligence = 1, setFlags = { "lsk_shop_asked" }, page = "You asked the old man at table nine why he came.", log = "'It was my daughter's table,' he said. You put a flower on it after that. He never mentioned it. He never missed a night." } },
		{ "Fold a napkin under the leg", { agility = 1, page = "You tried to fix table nine with a napkin.", log = "It still wobbled. He laughed, and the whole kitchen came out to look, because nobody had ever heard him do it." } },
	}),
	card("lsk_shop_2", "market", "The Rent Letter", "The landlord wants double. {lsKinB} does the sums three times on the back of a menu and gets the same answer. 'I can close,' they say. 'Or you can work evenings until spring. I won't ask twice.'", {
		{ "Work the evenings", { money = 4, vitality = -3, setFlags = { "lsk_shop_kept" }, person = { role = "kin", bond = 12 }, page = "You worked every evening till spring, and the shop stayed open.", log = "You learned to carry four bowls. You fell asleep in class a lot. The shop stayed open." }, "The shop stays. You get tired." },
		{ "Talk to the landlord", { charisma = 2, setFlags = { "lsk_shop_kept" }, person = { role = "kin", bond = 8 }, page = "You talked the landlord down.", log = "You brought him to table nine at seven o'clock on a Friday and made him wait for a seat. He put the letter back in his coat." }, nil, { min = { charisma = 56 } } },
		{ "Tell them it's all right to close", { sanity = -3, intelligence = 2, setFlags = { "lsk_shop_closed" }, person = { role = "kin", bond = 4 }, page = "The shop closed. {lsKin} kept the wobbly table.", log = "The sign came down on a Sunday. {lsKin} gave away eight tables and carried the ninth one home." }, "The shop goes. {lsKin} can rest." },
	}),
	card("lsk_shop_3a", "market", "Everybody Wants It", "{lsKinB}'s hands shake now, and the bowls are half a ladle short. A chain wants to buy the shop. The cook wants to buy it too, and hasn't got the money. 'You kept it open,' says {lsKin}. 'You pick.'", {
		{ "Sell to the chain", { money = 60, sanity = -4, page = "You sold the shop. The new sign is orange.", log = "The chain painted everything orange. They threw table nine away. You drove past twice before you believed it." }, "+60 million won" },
		{ "Lend the cook the money", { money = -15, charisma = 3, remember = { k = "kind", what = "the cook", where = "the shop" }, page = "You lent the cook the money for the shop.", log = "The cook paid back the last of it in four years, in coins, and has never let you pay for a meal since." }, "-15 million won", { min = { money = 15 } } },
		{ "Take the shop on yourself", { money = 6, vitality = -4, willpower = 3, setFlags = { "lsk_shop_yours" }, page = "The shop with nine tables is yours.", log = "You open at five, before the other life starts. {lsKin} sits at table nine and tells customers you put in too much salt." } },
	}, { flags = { "lsk_shop_kept" } }),
	card("lsk_shop_3b", "street", "Table Nine, Again", "{lsKinB} has put the old table out on the pavement. Three neighbours are sitting at it. There's a pot of soup, and somebody has brought chairs. 'It's not a shop,' says {lsKin}. 'I'm only feeding people.'", {
		{ "Get a bigger pot", { charisma = 2, money = -2, person = { role = "kin", bond = 10 }, page = "The shop came back as one table on the pavement.", log = "By winter there were forty chairs, none of them the same. The police came to complain and stayed for a bowl." } },
		{ "Sit down and be fed", { sanity = 5, person = { role = "kin", bond = 8 }, page = "You sat at table nine and let {lsKin} feed you.", log = "It still wobbles. You put your foot on the leg without thinking, the way you did when you were six." } },
		{ "Tell them they need a permit", { intelligence = 1, person = { role = "kin", bond = -6 }, page = "You told {lsKin} they needed a permit.", log = "You were right. {lsKin} filled in the form, and wrote 'soup' under 'purpose', and didn't look up while they did it." } },
	}, { flags = { "lsk_shop_closed" } }),

	-- ── the night shift ──
	card("lsk_nights_1", "home", "The Note on the Fridge", "{lsKinWhoC} cleans the big hospital at night. You're asleep when they get in and at school when they wake up, so you mostly meet on the fridge. Today's note says: 'Proud of you. Eat the green thing.'", {
		{ "Write back a joke", { charisma = 1, setFlags = { "lsk_nights_jokes" }, page = "You and {lsKin} wrote jokes to each other on the fridge.", log = "In the morning there was a worse one underneath. It went on for years. Neither of you ever said it was a competition." } },
		{ "Stay up to see them", { willpower = 1, page = "You stayed up to see {lsKin} come home.", log = "You lasted until four. They found you asleep on the doormat and carried you to bed with their coat still on." } },
		{ "Eat the green thing", { vitality = 1, page = "You ate the green thing.", log = "Most of it. You drew a face with the rest and left it in the fridge with a note: 'He says thank you.'" } },
	}),
	card("lsk_nights_2", "home", "Six in the Morning", "{lsKinB} is asleep at the kitchen table with one shoe on. Under their elbow is a letter from the doctor: no more nights. The date on it is two months old. They haven't told you.", {
		{ "Make them stop. You'll earn.", { money = -4, willpower = 2, setFlags = { "lsk_nights_stopped" }, person = { role = "kin", bond = 8 }, page = "You made {lsKin} stop working nights.", log = "You had the argument in whispers because of the neighbours. You won. They slept for eleven hours and woke up furious." }, "Money will be tight." },
		{ "Take every other night yourself", { vitality = -4, money = 3, setFlags = { "lsk_nights_stopped" }, person = { role = "kin", bond = 14 }, page = "You split the night shift with {lsKin}.", log = "You met each other in the corridor at three with two mops. It's one of the best memories you have." }, "Hard on you. Kind to them." },
		{ "Pretend you never saw it", { sanity = -4, setFlags = { "lsk_nights_quiet" }, page = "You found {lsKin}'s letter, and said nothing.", log = "You slid the letter back and put the other shoe by the door. The note on the fridge that day said: 'All good here!'" } },
	}),
	card("lsk_nights_3a", "home", "The Shoebox", "{lsKinB} has slept at night for years now. They've taken up swimming, gossip and the choir. Tonight they give you a shoebox. In it is every note you ever left on the fridge, in order.", {
		{ "Read them all, out loud", { sanity = 6, charisma = 1, person = { role = "kin", bond = 8 }, page = "{lsKin} had kept every note from the fridge.", log = "It took until midnight. The jokes were terrible. {lsKin} laughed at every one, and mouthed the endings." } },
		{ "Ask why they kept them", { willpower = 2, person = { role = "kin", bond = 8 }, page = "{lsKin} had kept every note from the fridge.", log = "'I missed the whole of you between seven and twelve,' they said. 'That box is where I was.'" } },
		{ "Leave a new one on the fridge", { luck = 2, sanity = 3, page = "You started the notes on the fridge again.", log = "'Proud of you. Eat the green thing.' You were home before they found it. The phone rang at six." } },
	}, { flags = { "lsk_nights_stopped" } }),
	card("lsk_nights_3b", "clinic", "The Phone at Four", "The hospital rings. {lsKinB} sat down halfway through a shift and couldn't get up again. They're awake, and annoyed, and in one of their own clean beds. 'I was going to tell you,' they say.", {
		{ "'I knew. I read the letter.'", { sanity = -3, willpower = 3, person = { role = "kin", bond = 6 }, page = "You told {lsKin} you'd known all along.", log = "Neither of you spoke for a bit. 'Well,' said {lsKin}. 'We're as bad as each other, then.' You held hands. It helped more than it should have." } },
		{ "Pay for the best care there is", { money = -20, person = { role = "kin", bond = 10 }, page = "You paid for {lsKin}'s care.", log = "They got a room with a window. They told the nurse the floor wasn't clean enough. The nurse said they were probably right." }, "-20 million won", { min = { money = 20 } } },
		{ "Move them in with you", { sanity = -2, vitality = -2, charisma = 2, person = { role = "kin", bond = 14 }, page = "{lsKin} moved in with you.", log = "They reorganised your kitchen in one afternoon. There's a note on your fridge. You haven't eaten the green thing." } },
	}, { flags = { "lsk_nights_quiet" } }),

	-- ── the silver trousers ──
	card("lsk_band_1", "hall", "Saturday Trousers", "{lsKinWhoC} counts other people's money, Monday to Friday. On Saturdays {lsKin} puts on silver trousers and plays the trumpet at weddings. Tonight there was nobody to leave you with. So you're at a wedding. You don't know anybody.", {
		{ "Eat cake under the table", { luck = 1, page = "You ate somebody's wedding cake, under somebody's table.", log = "A girl in a stiff dress was hiding there already. You had four slices each. When she got married herself, she asked you to come. The card said: 'Under the table. Bring a fork.'" } },
		{ "Dance with everybody", { charisma = 1, setFlags = { "lsk_band_danced" }, page = "You danced at a wedding with a hundred and ten strangers.", log = "A hundred and ten people, and a coat stand. You're in the wedding album of a family who've spent years asking each other who you are." } },
		{ "Hold the music up", { willpower = 1, person = { role = "kin", bond = 6 }, page = "You held {lsKin}'s music up for five hours.", log = "Five hours. Your arms went to sleep before you did. After every song {lsKin} bowed, and pointed at you." } },
	}),
	card("lsk_band_2", "home", "The Same Saturday", "{lsKinB}'s band has been asked to play on television. One song, one Saturday. It's the same Saturday as your big day at school. {lsKin} has put the silver trousers back in the cupboard, and is humming, very quietly.", {
		{ "'Go. I'll be fine.'", { willpower = 2, sanity = -1, setFlags = { "lsk_band_played" }, person = { role = "kin", bond = 12 }, page = "You sent {lsKin} off to play on television, and did your big day alone.", log = "There was an empty chair in the third row, with sunglasses on it. That night you all watched {lsKin} on television, a bit out of tune, and so happy that you had to look at the floor." } },
		{ "'I want you there.'", { sanity = 3, setFlags = { "lsk_band_stayed" }, person = { role = "kin", bond = 6 }, page = "{lsKin} came to your big day instead of playing on television.", log = "{lsKin} sat in the third row, and clapped for everybody's children. Somebody else played the trumpet. The song was a hit. You heard it in shops for years. {lsKin} always hummed along." } },
		{ "Get the school to change the day", { charisma = 2, setFlags = { "lsk_band_played" }, person = { role = "kin", bond = 16 }, page = "You got the whole school to move a Saturday, so that {lsKin} could play.", log = "It took four letters. Then the whole school came along to the studio. If you listen to the end of the record, that's all of you, shouting." }, nil, { min = { charisma = 40 } } },
	}),
	card("lsk_band_3a", "street", "It's Your Song", "The song comes on in the taxi. {lsKinB}'s song. The driver turns it up. 'My daughter took her first steps to this,' he says. {lsKin} is next to you, with the shopping on their knees, looking out of the window and saying nothing at all.", {
		{ "'That's the trumpet. Right there.'", { charisma = 2, sanity = 4, person = { role = "kin", bond = 10 }, page = "A taxi driver's daughter took her first steps to {lsKin}'s song. You told him who he'd got in the back.", log = "He stopped the taxi. He got out, and opened {lsKin}'s door, and shook hands in the middle of the road. Everyone was hooting. He wouldn't take any money." } },
		{ "Look out of your window too", { sanity = 5, person = { role = "kin", bond = 8 }, page = "{lsKin}'s song came on in a taxi. Neither of you said a thing.", log = "The shops went by. When it came to the trumpet, {lsKin} played it with one finger, on the back of your hand." } },
		{ "Sing", { luck = 2, sanity = 3, page = "You, {lsKin} and a taxi driver sang all the way home.", log = "You sang. The driver sang. {lsKin} said, 'It's in B flat,' and then gave in, and was the loudest. You went right past your street." } },
	}, { flags = { "lsk_band_played" } }),
	card("lsk_band_3b", "home", "At The Back Of The Cupboard", "{lsKinB} is moving to a smaller flat, and you're doing the cupboards. The silver trousers are at the very back. They wouldn't fit anybody now. 'I never minded, you know,' says {lsKin}, before you've said a word.", {
		{ "'I did. I'm sorry.'", { willpower = 2, sanity = 4, person = { role = "kin", bond = 14 }, page = "You said sorry to {lsKin} for one Saturday.", log = "'You forgot your words,' said {lsKin}. 'You looked up, and you found me, and you remembered them. I had the best seat in the city.' They folded the trousers up, very small." } },
		{ "Get the band back together", { money = -6, charisma = 2, person = { role = "kin", bond = 16 }, page = "You got {lsKin}'s band back together.", log = "Two of them had no hair, and one thought that he was somebody else. They played in the park, in the rain, for nobody. Then somebody stopped. Then nobody left. {lsKin} wore the trousers as a scarf." }, "-6 million won", { min = { money = 6 } } },
		{ "Ask if you can have them", { luck = 3, page = "{lsKin} gave you the silver trousers.", log = "You wore them once, for luck, to a very dull meeting. It's the only meeting that anyone in that building has ever talked about." } },
	}, { flags = { "lsk_band_stayed" } }),

	-- ── two of you ──
	card("lsk_two_1", "home", "The Chalk Line", "You share a room with {lsKinA}. Today they've drawn a chalk line down the middle of it. Fair's fair. But the door is on their side.", {
		{ "Pay the toll", { money = 0, charisma = 1, setFlags = { "lsk_two_toll" }, page = "You paid {lsKin} a toll to use the bedroom door.", log = "One sweet per trip. By Friday {lsKin} had stomach ache and a guilty conscience, and the toll was cancelled." } },
		{ "Rub the line out at night", { agility = 1, page = "You moved {lsKin}'s chalk line, one night at a time.", log = "You moved it a hand's width every night for a week. They didn't notice till they woke up on your side." } },
		{ "Draw a door on your side", { intelligence = 1, page = "You drew yourself a door.", log = "It had a handle and a letterbox. {lsKin} posted something through it: a drawing of the two of you, on the same side." } },
	}),
	card("lsk_two_2", "home", "Pass the Salt", "{lsKinB} says it to the rice, over dinner. 'I'm signing up for the Gate crews. Carrying, clearing. It's good money.' Nobody passes the salt. Then everybody looks at you.", {
		{ "'They'd be good at it.'", { charisma = 1, setFlags = { "lsk_two_went" }, person = { role = "kin", bond = 12 }, page = "You backed {lsKin} when they joined the Gate crews.", log = "{lsKin} looked at you as if you'd handed them the moon. They left on the Monday with your good boots." }, "They'll go." },
		{ "'Give it one year. Then go.'", { intelligence = 1, setFlags = { "lsk_two_stayed" }, page = "You asked {lsKin} to wait one year.", log = "'One,' said {lsKin}, and held up a finger. It's still a joke in your house. It stopped being about one year a long time ago." }, "They'll wait." },
		{ "'I'm scared for you.'", { willpower = 2, sanity = -1, setFlags = { "lsk_two_stayed" }, person = { role = "kin", bond = 8 }, page = "You told {lsKin} you were scared.", log = "It was so quiet you could hear the fridge. 'Me too,' said {lsKin}. They took the job at the depot desk instead." }, "It's true, anyway." },
	}, { gate = true }),
	card("lsk_two_3a", "home", "Crew Nine", "{lsKinB}'s crew was cut off inside a Gate for two days. They walked out yesterday. They've slept, and eaten, and said nothing to anyone. Now they're sitting on your stairs with their boots on.", {
		{ "Sit down. Say nothing.", { sanity = -2, willpower = 2, person = { role = "kin", bond = 14 }, page = "You sat on the stairs with {lsKin} after Crew Nine.", log = "An hour. The light on the stairs went off every two minutes, and you took turns waving at it. Then {lsKin} started to talk." } },
		{ "'You're done. Work with me.'", { money = -5, person = { role = "kin", bond = 4 }, page = "You got {lsKin} out of the crews.", log = "They said no, then yes, then no. On Thursday they turned up in a shirt. They're terrible at desks. They're alive." }, "It costs you. They'd be safe." },
		{ "'Did everybody get out?'", { intelligence = 1, sanity = -3, remember = { k = "kind", who = "kin", what = "the stairs", where = "Crew Nine" }, person = { role = "kin", bond = 6 }, page = "You asked {lsKin} who didn't come back.", log = "'No,' said {lsKin}. They told you two names. You wrote them down, and you both went to see the families." } },
	}, { flags = { "lsk_two_went" }, gate = true }),
	card("lsk_two_3b", "office", "Still Counting", "{lsKinB} never signed. They run the night desk at the crew depot now, and ring you whenever a crew comes in late. 'You asked for one year,' they say tonight. 'I'm still counting.'", {
		{ "'Do you wish you'd gone?'", { willpower = 2, person = { role = "kin", bond = 6 }, page = "You asked {lsKin} if they wished they'd gone.", log = "A long gap on the line. 'On Tuesdays,' said {lsKin}. Then a crew came in, all nine of them, and they had to go." } },
		{ "'Go, then. I mean it.'", { charisma = 1, sanity = -2, setFlags = { "lsk_two_late" }, person = { role = "kin", bond = 10 }, page = "You let {lsKin} go, years late.", log = "{lsKin} did one season with the crews. They hated it. They came back to the desk whistling." } },
		{ "'Thank you for staying.'", { sanity = 4, person = { role = "kin", bond = 12 }, page = "You thanked {lsKin} for staying.", log = "'Don't be soft,' said {lsKin}. They rang back ten minutes later to say it again, more kindly." } },
	}, { flags = { "lsk_two_stayed" }, gate = true }),

	-- ── the grandmother ──
	card("lsk_gran_1", "home", "The Queen in the Slipper", "{lsKinWhoC} cheats at cards, and she's very good at it. 'In this house,' says {lsKin}, dealing, 'you win by noticing.' You've noticed. There's a queen in her slipper.", {
		{ "Point at the slipper", { intelligence = 1, setFlags = { "lsk_gran_point" }, page = "You caught your grandmother with a queen in her slipper.", log = "She took it out, bowed, and gave it to you. 'Now you're dangerous,' she said." } },
		{ "Put a king in yours", { agility = 1, setFlags = { "lsk_gran_king" }, page = "You learned to cheat at cards from your grandmother.", log = "You both put them down at the same time. She laughed so hard that the neighbours knocked." } },
		{ "Let her win", { charisma = 1, setFlags = { "lsk_gran_let" }, page = "You let your grandmother win at cards.", log = "'You saw,' she said, at bedtime. 'I saw you see.' She gave you the biggest piece of cake for a month." } },
	}),
	card("lsk_gran_2", "home", "The Wrong Name", "{lsKinB} calls you by somebody else's name, twice. Then she looks at you as if you had moved the furniture. On the back of her hand, in pen, she's written what day it is.", {
		{ "Answer to the wrong name", { charisma = 2, sanity = -2, person = { role = "kin", bond = 8 }, setFlags = { "lsk_gran_home" }, page = "You answered to the wrong name, for {lsKin}.", log = "You were your own grandfather for an afternoon. You learned a lot about him. He owed her an umbrella." } },
		{ "Label everything in the flat", { intelligence = 2, person = { role = "kin", bond = 6 }, setFlags = { "lsk_gran_home" }, page = "You labelled the whole flat for {lsKin}.", log = "CUPS. TEA. NOT THE TEA. She found the pen and labelled you: MINE." } },
		{ "Find her a proper doctor", { money = -6, person = { role = "kin", bond = 4 }, setFlags = { "lsk_gran_care" }, page = "You found {lsKin} a good doctor.", log = "The doctor was honest, and slow, and drew it for you on paper. {lsKin} winked at him and stole his pen." }, "-6 million won", { min = { money = 6 } } },
	}),
	card("lsk_gran_3a", "home", "Her Deal", "{lsKinB} doesn't know what year it is, or whose flat this is. But tonight she picks up the cards and deals, very fast, and it's all there. And there is a queen in her slipper.", {
		{ "Point at the slipper", { sanity = 6, intelligence = 1, person = { role = "kin", bond = 6 }, page = "{lsKin} forgot the year, and remembered how to cheat.", log = "She took it out, bowed, and gave it to you. 'Now you're dangerous,' she said. She said your name. The right one." } },
		{ "Let her win", { sanity = 4, charisma = 2, person = { role = "kin", bond = 6 }, page = "You let {lsKin} win, one more time.", log = "She counted her winnings: four buttons and a biscuit. 'I saw you see,' she said, and went to bed happy." } },
		{ "Record her laughing", { luck = 3, sanity = 2, page = "You recorded {lsKin} laughing.", log = "Forty seconds. You've changed your phone six times since. It's always the first thing you move across." } },
	}),

	-- ── the company ──
	card("lsk_money_1", "hall", "The Long Table", "Your family eats at a table made for twenty. There are not twenty of you. {lsKinWhoC} sits at the far end and reads the company's numbers out loud, like a bedtime story. They build shelter walls.", {
		{ "Slide your plate all the way down", { charisma = 1, page = "You moved to {lsKin}'s end of the long table.", log = "It took a while and made a terrible noise. {lsKin} stopped reading. Then they moved their papers over to make room." } },
		{ "Ask what the numbers mean", { intelligence = 1, setFlags = { "lsk_money_numbers" }, page = "{lsKin} taught you to read the company's numbers.", log = "'This one is how thick the walls are,' said {lsKin}. 'This one is what thick costs.' You remembered that." } },
		{ "Eat in the kitchen with the cook", { vitality = 1, page = "You ate in the kitchen, with the cook.", log = "The cook's kitchen was warm and loud and had a radio. You ate there every Tuesday until you left home." } },
	}),
	card("lsk_money_2", "office", "Cheaper to Wait", "You're looking for a stapler. You find a report. The company's shelter walls have a crack in them. Someone has written 'cheaper to wait' in the margin. It's {lsKinA}'s handwriting.", {
		{ "Put it on the long table", { charisma = 2, sanity = -2, setFlags = { "lsk_money_told" }, person = { role = "kin", bond = -12 }, page = "You put the report about the walls on the dinner table.", log = "Nobody ate. {lsKin} read it as if they'd never seen it before. It was the most expensive dinner the family ever had." }, "{lsKin} won't thank you." },
		{ "Send it to a newspaper", { money = -8, willpower = 2, setFlags = { "lsk_money_told" }, person = { role = "kin", bond = -20 }, page = "You sent the report about the walls to a newspaper.", log = "Page one. The company paid for every wall. {lsKin} knew it was you: you were the only one who'd borrowed the stapler." }, "It will cost the family. You too." },
		{ "Put it back in the drawer", { money = 12, sanity = -6, setFlags = { "lsk_money_hid" }, person = { role = "kin", bond = 6 }, page = "You found out about the walls, and put the report back.", log = "Your allowance went up that month. Nobody said why. You didn't ask." }, "+12 million won" },
	}),
	card("lsk_money_3a", "street", "The Wall Held", "There was a break in {district} last night. The shelter wall held. It was one of the new ones, the ones you made them pay for. {lsKinB} rings you, and can't find a way to begin.", {
		{ "'I know. I saw the news.'", { sanity = 5, person = { role = "kin", bond = 18 }, page = "The new walls held. {lsKin} rang you.", log = "'Four hundred people,' said {lsKin}. 'I counted.' It was the first time they'd ever read you that kind of number." } },
		{ "'Come to dinner.'", { charisma = 2, person = { role = "kin", bond = 22 }, page = "The new walls held, and {lsKin} came to dinner.", log = "At your table, which seats four. {lsKin} kept looking at how close everybody was." } },
		{ "'How many old ones are left?'", { intelligence = 3, person = { role = "kin", bond = 6 }, page = "You made {lsKin} finish the rest of the walls.", log = "Nineteen. They were gone by spring. {lsKin} sent you the last receipt, framed." } },
	}, { flags = { "lsk_money_told" }, gate = true }),
	card("lsk_money_3b", "street", "The Wall", "There was a break in {district} last night, and the shelter wall came down. Eleven people are in hospital. {lsKinB} rings. Their voice is very even. 'That report,' they say. 'Did you keep a copy?'", {
		{ "Give the copy to the inquiry", { money = -40, sanity = 4, willpower = 3, person = { role = "kin", bond = -25 }, remember = { k = "deed", what = "the report", where = "the inquiry" }, page = "The wall fell. You told the inquiry everything, late.", log = "They asked how long you'd known. You told them that too. You've never been so ashamed or slept so well." }, "The truth, years late." },
		{ "Burn it", { sanity = -10, money = 20, setFlags = { "lsk_money_burned" }, remember = { k = "grudge", what = "a hospital bed", where = "the shelter wall" }, page = "The wall fell. You burned the report.", log = "It took one match. You visited the hospital, and stood in the car park, and went home." }, "+20 million won" },
		{ "Pay the eleven yourself", { money = -30, charisma = 1, sanity = -2, page = "The wall fell. You paid for the eleven who were hurt.", log = "Nobody asked where the money came from. One of them sent you a card. You couldn't put it on the shelf, or in the bin." }, "-30 million won", { min = { money = 30 } } },
	}, { flags = { "lsk_money_hid" }, gate = true }),

	-- the one it was about is gone before the end
	card("lsk_gone", "home", "The Coat on the Hook", "{lsKinB}'s coat is still on the hook. You've walked past it for months. Tonight your hand is in the pocket before you've decided anything. There's a bus ticket, and a sweet, and a list: 'milk, stamps, ring {first}'.", {
		{ "Keep the list", { willpower = 2, sanity = 2, page = "You found a list in {lsKin}'s coat: milk, stamps, ring you.", log = "You bought the milk. You bought the stamps. You couldn't do the last one, so you rang everybody else." } },
		{ "Eat the sweet", { sanity = 3, page = "You found a sweet in {lsKin}'s coat pocket, and ate it.", log = "It was old and stuck to the paper and it was their favourite. You stood in the hall and finished it." } },
		{ "Give the coat to someone cold", { charisma = 2, page = "You gave {lsKin}'s coat away.", log = "You saw it a week later, on a stranger, running for a bus. They caught it." } },
	}),
}
