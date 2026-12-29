--[[
	THE CITY'S PEOPLE AT THE AUCTION HOUSE (BitLeveling, ORIGINAL GAME CONTENT; pure data and words).
	Who puts things up beside the players: Hunters, a guild's gear keepers, a smith's apprentice, a
	retired Tanker, somebody three weeks behind on the rent. server/AuctionHouse/City makes the shelf
	out of them, and only it decides a price. None of them is a canon character.

		M.FOLK      { id, first, last, age, rank (0: never awakened), class?, job (under the name),
		              temper (how they talk money: TEMPERS), sells = { w, a, m } (weapons, wearables,
		              materials), ask (their price, over what it's worth: 1 is fair), max (the best
		              grade they'd have), only (a weapon class), look (a face by hand:
		              Hunter/Looks fields), lines = { w = {..}, a = {..}, m = {..}, any = {..} } }
		M.TEMPERS   { [temper] = { give (how far under the asking price they'll go), yes, meet, no,
		              low (an offer that isn't one), out (they stop raising), bid (they raise) } }
		M.GUILD     what a guild's gear keeper says, and the job line
		M.KNOWN     what somebody from your own life says when it's them selling, by how you stand
		M.WANTS     when they buy from you: why they want it, by kind of thing (and `known`: somebody
		            from your own life)
		M.THANKS    what the one who got it says
		M.TALES     the few who bring a story with the thing (MarketTales.luau)
		M.line(person, kind, n)   the sentence on their listing
		M.byId

	Every line is one short sentence: it is read on a card, at a glance.
]]

local M = {}

M.TEMPERS = {
	soft = {
		give = 0.15,
		yes = { "All right. You look like you need it.", "Go on, then. Be good to it.", "You asked nicely. It's yours." },
		meet = { "Could we meet in the middle?", "A bit more, and I won't lie awake about it.", "Half way? I'm bad at this." },
		no = { "Oh, I can't. I really can't.", "Sorry. I need all of it." },
		low = { "That's not even the bus home.", "Oh. No. I'd rather keep it." },
		out = { "You have it, dear.", "Too much for me. Enjoy it." },
		bid = { "I'll try a little more.", "Is it still my turn?" },
	},
	fair = {
		give = 0.12,
		yes = { "Deal. Quick, before I think about it.", "Fair enough. Take it.", "Done. That's a good price for us both." },
		meet = { "Not that. This.", "Split the difference?", "Come up a little and it's yours." },
		no = { "No. It's a fair price already.", "I checked what they go for. No." },
		low = { "We both know what it's worth.", "Try again with a real number. Oh, wait: you can't." },
		out = { "That's my limit.", "I said a number at home. That was it." },
		bid = { "One more.", "I can do that." },
	},
	gruff = {
		give = 0.08,
		yes = { "Fine. Take it and go.", "Hm. All right.", "You drive a hard one. Good." },
		meet = { "Middle. Last word.", "No. But I'll come down this much.", "I'm old, not foolish. This much." },
		no = { "No.", "Price is on the tag." },
		low = { "I've been insulted by better.", "Ha. No." },
		out = { "Bah. Keep it.", "Not worth that. Not to me." },
		bid = { "Mine.", "Don't get cosy." },
	},
	proud = {
		give = 0.05,
		yes = { "Very well. You have an eye.", "I would not say yes to everyone." },
		meet = { "I can bend. This far.", "For someone who knows what it is: this." },
		no = { "It deserves better, and so do I.", "I don't sell it. I let it go. For that." },
		low = { "Please look at it again. Then at your offer.", "I'll pretend I didn't hear that." },
		out = { "Beautiful. But no further.", "I know when a piece has chosen someone." },
		bid = { "It belongs in my case.", "I won't see it scratched." },
	},
	young = {
		give = 0.14,
		yes = { "Really? Yes! I mean: yes.", "Deal! Don't tell my boss." },
		meet = { "Um. This? Is this how it works?", "I practised this. Middle!" },
		no = { "I'd be in so much trouble.", "I can't. I already spent it in my head." },
		low = { "Is that a joke? I can't tell.", "Even I know that's low." },
		out = { "I'm out. That was my lunch money.", "Wow. No. You win." },
		bid = { "Me! I'm still here!", "I found another note in my coat!" },
	},
	keen = {
		give = 0.18,
		yes = { "Yes. Yes! Today, please.", "Take it. You just paid my rent." },
		meet = { "A little more. I'm counting coins here.", "Meet me in the middle and I'll carry it to you." },
		no = { "I can't go under that. I did the sum twice.", "I need this much. Exactly this much." },
		low = { "I'm broke, not asleep.", "That would pay for the envelope." },
		out = { "That's everything I have.", "I have to eat this month." },
		bid = { "I shouldn't. But I will.", "I'll skip dinner." },
	},
}

M.FOLK = {
	{ id = "mansu", first = "Mansu", last = "Gwon", age = 63, rank = 3, class = "tanker", job = "Retired Tanker", temper = "gruff", sells = { w = true, a = true }, ask = 1.0, max = 3,
		look = { hair = "k_buzz", hairDye = "silver", face = "stern", build = "heavy", beard = "boxed" },
		lines = { w = { "My knees are done. Take good care of it.", "It stood in front of me for thirty years.", "The doctor said no more Gates. He said it twice." }, a = { "It still fits. The stairs don't.", "I wore it to work. I don't work now." } } },
	{ id = "bokja", first = "Bokja", last = "Eom", age = 71, rank = 0, job = "Sells at the night market", temper = "soft", sells = { w = true, a = true, m = true }, ask = 0.95, max = 2,
		look = { hair = 451220849, hairDye = "white", face = "soft", build = "broad" },
		lines = { w = { "My grandson left it under his bed. He's a baker now.", "I don't know what it does. It's very clean." }, a = { "Somebody left it on my stool. In March.", "It's warm. That's all I know." }, m = { "They were in a coat I bought. Lucky me. Lucky you.", "They glow. I can't sleep with them in the room." } } },
	{ id = "duri", first = "Duri", last = "Paeng", age = 19, rank = 0, job = "A smith's apprentice", temper = "young", sells = { w = true }, ask = 0.95, max = 3,
		look = { hair = "k_cowlick", hairDye = "dark_brown", face = "grin", build = "slim", extra = "headband" },
		lines = { w = { "My master says the balance is off. I say she's wrong.", "First one I finished without burning myself.", "I made two. This is the good one." } } },
	{ id = "sangchul", first = "Sangchul", last = "Moon", age = 44, rank = 1, class = "fighter", job = "Hauls crystals for guilds", temper = "fair", sells = { m = true }, ask = 1.0, max = 4,
		look = { hair = "k_crew", hairDye = "jet", face = "tired", build = "broad" },
		lines = { m = { "Twelve hours underground for this lot.", "Found in my boots after a shift. The guild said keep it.", "Weighed twice. Once by me, once by my mother." } } },
	{ id = "hyojin", first = "Hyojin", last = "Ban", age = 20, rank = 1, class = "assassin", job = "Rookie. Behind on the rent", temper = "keen", sells = { w = true, a = true, m = true }, ask = 0.92, max = 2,
		look = { hair = "k_shaggy", hairDye = "chestnut", face = "shy", build = "slim" },
		lines = { w = { "The rent is due on Friday. Please.", "I was going to keep it. Then I opened my fridge." }, a = { "I can be cold. I can't be on the street.", "It's the last nice thing I own. It's really nice." }, m = { "I was saving these. Not any more.", "Friday. It has to be before Friday." } } },
	{ id = "taegon", first = "Taegon", last = "Woo", age = 31, rank = 4, class = "fighter", job = "B-rank. Just moved up", temper = "fair", sells = { w = true, a = true }, ask = 1.08, max = 4,
		look = { hair = "k_undercut", hairDye = "jet", face = "smirk", build = "athletic" },
		lines = { w = { "I moved up a grade. This one did the work.", "Cleaned, oiled, and it still smells a bit of orc." }, a = { "New team, new kit. This got me there." } } },
	{ id = "areum", first = "Areum", last = "Do", age = 26, rank = 2, class = "healer", job = "Healer. Night school", temper = "soft", sells = { w = true, a = true, m = true }, ask = 0.98, max = 2,
		look = { hair = "k_ponytail_low", hairDye = "dark_brown", face = "soft", extra = "round_glasses" },
		lines = { w = { "Books cost more than blades. Did you know that?", "It's for my exam fees. Wish me luck." }, a = { "I'm swapping it for a second-hand skeleton. For class." }, m = { "I save them up and pay for one lesson at a time." } } },
	{ id = "kyuho", first = "Kyuho", last = "Bae", age = 52, rank = 0, job = "Collector", temper = "proud", sells = { w = true, a = true }, ask = 1.22, max = 6, fine = true,
		look = { hair = "k_slick", hairDye = "silver", face = "calm", extra = "monocle" },
		lines = { w = { "I only ever looked at it. That's no life for a blade.", "I have eleven. My daughter says ten is plenty." }, a = { "It has been behind glass for nine years. It's bored.", "I never wore it. I didn't dare." } } },
	{ id = "nuri", first = "Nuri", last = "Chun", age = 22, rank = 0, job = "A tailor's apprentice", temper = "young", sells = { a = true }, ask = 0.96, max = 3,
		look = { hair = "k_french_bob", hairDye = "auburn", face = "curious" },
		lines = { a = { "I sewed it twice. The first time, to my own sleeve.", "The left side is perfect. The right side is also fine.", "The shop has forty. I made this one alone." } } },
	{ id = "ilsoo", first = "Ilsoo", last = "Maeng", age = 38, rank = 4, class = "ranger", job = "Has too many bows", temper = "gruff", sells = { w = true }, only = "ranger", ask = 1.0, max = 4,
		look = { hair = "k_ponytail_low", hairDye = "dark_brown", face = "stern", beard = "goatee" },
		lines = { w = { "I own nineteen bows. I have two arms.", "It shoots a finger to the left. So does everybody." } } },
	{ id = "sunok", first = "Sunok", last = "Pyo", age = 58, rank = 0, job = "Runs a repair stall", temper = "fair", sells = { w = true, a = true }, ask = 1.0, max = 3,
		look = { hair = 9244089488, hairDye = "ash_blonde", face = "calm", extra = "glasses" },
		lines = { w = { "Nobody picked it up. I waited a year.", "Fixed it for a man who bought a new one instead." }, a = { "New strap, new lining, old everything else.", "It came in broken. It goes out better." } } },
	{ id = "dongil", first = "Dongil", last = "Rhee", age = 29, rank = 3, class = "mage", job = "Mage. No eyebrows since May", temper = "young", sells = { w = true, m = true }, only = "mage", ask = 0.98, max = 3,
		look = { hair = "k_spiky", hairDye = "jet", face = "surprised", marks = "burn" },
		lines = { w = { "It's very good. We just don't suit each other.", "Point it away from curtains." }, m = { "I promised my mum: no more tests indoors." } } },
	{ id = "minah", first = "Minah", last = "Goh", age = 34, rank = 3, class = "fighter", job = "Starts school on Monday", temper = "soft", sells = { w = true, a = true }, ask = 0.97, max = 3,
		look = { hair = "k_lob", hairDye = "jet", face = "smile" },
		lines = { w = { "I teach seven-year-olds now. They said no swords.", "It kept me alive. Now I need it to buy chalk." }, a = { "It frightens the children. A bit. One of them liked it." } } },
	{ id = "cheolmin", first = "Cheolmin", last = "Bu", age = 47, rank = 2, class = "tanker", job = "Father of four", temper = "keen", sells = { w = true, a = true, m = true }, ask = 0.94, max = 2,
		look = { hair = "k_french_crop", hairDye = "dark_brown", face = "tired", build = "heavy" },
		lines = { w = { "Four children. All of them need shoes.", "The baby tried to eat it. It has to go." }, a = { "It was a birthday present. From me, to me." }, m = { "Eight feet, and every one of them grows." } } },
	{ id = "seolhee", first = "Seolhee", last = "Pi", age = 33, rank = 5, class = "assassin", job = "A-rank. In a hurry", temper = "gruff", sells = { w = true, a = true }, ask = 1.15, max = 5, fine = true,
		look = { hair = "k_asym_bob", hairDye = "navy", face = "bored", extra = "half_mask" },
		lines = { w = { "Someone gave me a better one. Someone always does.", "Used once. It was a short fight." }, a = { "It slows me down. By about a breath." } } },
	{ id = "kaito", first = "Kaito", last = "Miyabe", age = 27, rank = 3, class = "ranger", job = "Flying home to Osaka", temper = "fair", sells = { w = true, a = true, m = true }, ask = 0.95, max = 3,
		look = { hair = "k_curtain", hairDye = "ash_blonde", face = "smile" },
		lines = { w = { "They let me take twenty kilos. This is eleven.", "My flight is tonight. My bag won't close." }, a = { "It's summer at home. I'd melt." }, m = { "They won't let me fly with things that hum." } } },
	{ id = "ines", first = "Ines", last = "Barros", age = 41, rank = 4, class = "healer", job = "Ship's Healer. In port now", temper = "fair", sells = { w = true, a = true, m = true }, ask = 1.0, max = 4,
		look = { hair = "k_long_wavy", hairDye = "dark_brown", face = "calm", skin = "olive" },
		lines = { w = { "We sail at six. Make up your mind by five.", "Salt ruins it. Keep it on land." }, a = { "Bought in one port, sold in the next." }, m = { "Ballast, the captain calls them. Expensive ballast." } } },
	{ id = "rowan", first = "Rowan", last = "Pike", age = 50, rank = 3, class = "fighter", job = "Salvage diver", temper = "gruff", sells = { w = true, a = true, m = true }, ask = 1.0, max = 4,
		look = { hair = "k_shaggy", hairDye = "auburn", face = "calm", skin = "light", beard = "full" },
		lines = { w = { "It was on the seabed. I dried it. Mostly.", "A fish was living in the case. He's fine." }, a = { "Forty metres down, still buckled." }, m = { "They shine down there like a street." } } },
	{ id = "amara", first = "Amara", last = "Obi", age = 30, rank = 4, class = "mage", job = "Changed guilds on Tuesday", temper = "fair", sells = { w = true, a = true }, ask = 1.06, max = 4,
		look = { hair = "k_afro", hairDye = "jet", face = "smirk", skin = "umber" },
		lines = { w = { "New guild, new rules. They hand out their own.", "It won me the job. It can win you one." }, a = { "Wrong colours now. They checked." } } },
	{ id = "jiseop", first = "Jiseop", last = "Noh", age = 23, rank = 1, class = "ranger", job = "Broke an arm on Tuesday", temper = "young", sells = { w = true, a = true }, ask = 0.93, max = 2,
		look = { hair = "k_tousled", hairDye = "chestnut", face = "sad", extra = "bandage" },
		lines = { w = { "Six weeks in a cast. I can't even open the box.", "It was the stairs. Not a Gate. The stairs." }, a = { "It doesn't go over the cast. I tried. I got stuck." } } },
	{ id = "haesoo", first = "Haesoo", last = "Lim", age = 36, rank = 0, job = "Lost and Found clerk", temper = "proud", sells = { w = true, a = true, m = true }, ask = 1.0, max = 4,
		look = { hair = "k_side_swept", hairDye = "jet", face = "stern", extra = "lanyard" },
		lines = { w = { "Nobody claimed it in a year and a day. I checked twice.", "Left on Line Two. How do you leave that on a train?" }, a = { "Item 4,411. I'll miss it.", "Found on a statue. The statue did not claim it." }, m = { "Found in a lunchbox. No lunch." } } },
	{ id = "okbun", first = "Okbun", last = "Seong", age = 66, rank = 2, class = "healer", job = "Retired. Keeps bees", temper = "soft", sells = { w = true, a = true }, ask = 0.96, max = 2,
		look = { hair = 451220849, hairDye = "silver", face = "smile" },
		lines = { w = { "Bees don't care what rank I was.", "It healed two hundred people. It isn't tired." }, a = { "It smells of honey now. That's free." } } },
	{ id = "byeongho", first = "Byeongho", last = "Ye", age = 55, rank = 3, class = "fighter", job = "Drives a guild's van", temper = "gruff", sells = { w = true, a = true }, ask = 1.0, max = 3,
		look = { hair = "k_flat_top", hairDye = "silver", face = "calm", beard = "moustache" },
		lines = { w = { "It's been in the van since the old days. Somebody should use it.", "I used to go in. Now I keep the engine running." }, a = { "I drive. I don't need armor. I've seen how they park, though." } } },
	{ id = "yubin", first = "Yubin", last = "Ok", age = 18, rank = 1, class = "mage", job = "Had Rank Day last month", temper = "young", sells = { w = true }, ask = 0.94, max = 2, wrong = true,
		look = { hair = "k_twintails", hairDye = "pink", face = "shy" },
		lines = { w = { "I bought it before Rank Day. Then they said: Mage.", "I practised with it for two years. In the mirror." } } },
	{ id = "dohwa", first = "Dohwa", last = "Yi", age = 45, rank = 5, class = "tanker", job = "A-rank. Never smiles", temper = "proud", sells = { w = true, a = true }, ask = 1.12, max = 5, fine = true,
		look = { hair = "k_ponytail_high", hairDye = "jet", face = "stern", build = "broad", marks = "scar_cheek" },
		lines = { w = { "It never failed me. I want to know if it was me or it.", "I carried it for nine years. It's your turn." }, a = { "It held. I held. Now you." } } },
	{ id = "tariq", first = "Tariq", last = "Benali", age = 35, rank = 3, class = "assassin", job = "Courier between cities", temper = "fair", sells = { w = true, a = true, m = true }, ask = 0.99, max = 4,
		look = { hair = "k_quiff", hairDye = "jet", face = "smirk", skin = "tan", beard = "boxed" },
		lines = { w = { "Wrong address. They told me to keep it.", "It has seen nine cities. I've seen nine car parks." }, a = { "It kept the rain off from here to Busan." }, m = { "Payment, from a man with no cash and a lot of these." } } },
	{ id = "greta", first = "Greta", last = "Lindqvist", age = 39, rank = 4, class = "ranger", job = "Trading up before winter", temper = "fair", sells = { w = true, a = true }, ask = 1.03, max = 4,
		look = { hair = "k_pony_wrapped", hairDye = "blonde", face = "focused", skin = "fair" },
		lines = { w = { "Good for spring. I need one for snow.", "I name them all. This one is Lars. You may change it." }, a = { "Too thin where I'm going." } } },
	{ id = "kofi", first = "Kofi", last = "Asante", age = 28, rank = 2, class = "fighter", job = "Cooks for his raid team", temper = "soft", sells = { w = true, a = true, m = true }, ask = 0.97, max = 3,
		look = { hair = "k_buzz", hairDye = "jet", face = "joy", skin = "deep", build = "broad" },
		lines = { w = { "I'd honestly rather have a good pot.", "It cuts orcs. It's no use on onions." }, a = { "There's soup on it. It came out. Mostly." }, m = { "Six of these for a rice cooker. That's the dream." } } },
	{ id = "gyuri", first = "Gyuri", last = "Pan", age = 21, rank = 0, job = "Sweeps up after raids", temper = "keen", sells = { a = true, m = true }, ask = 0.93, max = 3,
		look = { hair = "k_half_up", hairDye = "auburn", face = "playful", extra = "cap" },
		lines = { a = { "They leave it, I sweep it, you buy it." }, m = { "One dustpan at a time. It adds up.", "The team said 'leave it'. So they left it. To me." } } },
	{ id = "wonjae", first = "Wonjae", last = "Seon", age = 60, rank = 0, job = "Pawnshop. Forty years", temper = "gruff", sells = { w = true, a = true, m = true }, ask = 1.15, max = 5, fine = true,
		look = { hair = "k_slick", hairDye = "white", face = "bored", extra = "shades" },
		lines = { w = { "He had three months to come back. I gave him four.", "Everyone says they'll come back for it." }, a = { "She cried when she sold it. Then she bought a boat." }, m = { "Counted by hand. Mine." } } },
	{ id = "sol", first = "Sol", last = "Mun", age = 25, rank = 2, class = "assassin", job = "One of the twins", temper = "young", sells = { w = true, a = true }, ask = 0.98, max = 2,
		look = { hair = "k_pixie", hairDye = "jet", face = "grin", build = "slim" },
		lines = { w = { "We both bought the same one. Again.", "My twin says it's hers. It isn't. Buy it quickly." }, a = { "People mix us up when I wear it." } } },
	{ id = "jihwan", first = "Jihwan", last = "Sa", age = 32, rank = 3, class = "healer", job = "Just back from a long raid", temper = "soft", sells = { w = true, a = true, m = true }, ask = 0.95, max = 3,
		look = { hair = "k_messy", hairDye = "dark_brown", face = "tired" },
		lines = { w = { "Four hours of sleep since Sunday. Just take it." }, a = { "I want a bath and a new coat. In that order." }, m = { "My share of the haul. I'm too tired to haggle well." } } },
	{ id = "noor", first = "Noor", last = "Rahal", age = 29, rank = 4, class = "mage", job = "Studies what Gates leave", temper = "fair", sells = { m = true, w = true }, only = "mage", ask = 1.0, max = 5,
		look = { hair = "k_two_curtains", hairDye = "dark_brown", face = "curious", skin = "olive", extra = "glasses" },
		lines = { m = { "I've measured it, weighed it and drawn it. It's yours.", "The lab has a drawer full. The drawer won't shut." }, w = { "I finished my paper on it. It's a good paper." } } },
	{ id = "ivo", first = "Ivo", last = "Dimov", age = 48, rank = 2, class = "tanker", job = "Stands at a rich man's door", temper = "proud", sells = { w = true, a = true }, ask = 1.05, max = 3,
		look = { hair = "k_buzz", hairDye = "dark_brown", face = "resolute", skin = "light", build = "heavy", extra = "earpiece" },
		lines = { w = { "In six years, nobody tried the door. It's like new.", "They want me in a suit now. No shield." }, a = { "Doesn't go with the suit." } } },
	{ id = "sera", first = "Sera", last = "Nam", age = 37, rank = 3, class = "ranger", job = "Raising money for a shelter", temper = "soft", sells = { w = true, a = true, m = true }, ask = 1.02, max = 4,
		look = { hair = "k_shoulder_layers", hairDye = "chestnut", face = "smile" },
		lines = { w = { "Every won goes on the shelter roof. It leaks on the beds.", "Somebody gave it. Somebody else sleeps dry." }, a = { "Given to us by a man who wouldn't say his name." }, m = { "The children sorted them by colour. It took all day." } } },
	{ id = "bongsik", first = "Bongsik", last = "Yu", age = 57, rank = 0, job = "Buys old lockers", temper = "fair", sells = { w = true, a = true, m = true }, ask = 1.0, max = 4,
		look = { hair = "k_ivy", hairDye = "silver", face = "curious", build = "heavy", beard = "moustache" },
		lines = { w = { "I bought a locker. This was in it. And a sandwich.", "I never look for the owner. I look for you." }, a = { "Locker 212. Neat person. Good taste." }, m = { "In a sock. In a shoe. In a box. In a locker." } } },
}

-- a guild's gear keeper: whichever of its people is on the desk today
M.GUILD = {
	job = "Gear keeper, %s",
	temper = "fair",
	lines = {
		w = { "We changed the whole team's weapons. This one has to go.", "The master ordered two crates. He meant two.", "Signed for, cleaned, not needed." },
		a = { "The shelf holds forty. I counted forty-one.", "Last year's uniform order. One left." },
		m = { "Stock-taking. We have more than the store can hold.", "The team brought back too much. A nice problem." },
	},
}

-- somebody from your own life has it up: what they say, by how you stand with them
M.KNOWN = {
	party = { "You've seen me use it. You know what it does.", "Party price. You've carried my bag enough." },
	guild = { "Guild price. Don't tell the gear keeper.", "Same coat, same price for us." },
	friend = { "For you? Less. Don't argue.", "I'd give it to you, but I owe the smith." },
	sibling = { "Family price. Mum can't know.", "You broke my last one. Buy this one." },
	mentor = { "You've outgrown what I taught you. Try this.", "I've been keeping it for someone who listens." },
	acquaintance = { "I know you! Then it's a bit less.", "We've met. That counts for something." },
	again = { "You again! Good. A bit less, then.", "My best customer. Don't tell the others." },
	cold = { "Oh. It's you. The price is the price.", "I'd sell it to anyone. Even you." },
}

-- they buy from you: why they want it
M.WANTS = {
	w = {
		"Mine broke in my hand this morning.",
		"I carry the bags. I'd like to carry this.",
		"My first Gate is tomorrow. I have a broom.",
		"My old one is mostly tape.",
		"I've looked for this all month.",
		"Rank Day is on Monday. I want to look ready.",
		"My sister says I'll never get it. Watch me.",
		"I dropped mine in the river. Don't ask.",
		"We need one for the new girl. She's good.",
	},
	a = {
		"I lost mine in a swamp. The swamp won.",
		"It's cold down there.",
		"It matches my boots. Don't laugh.",
		"The last one saved my neck. Then I gave it away.",
		"It'll fit. I'll make it fit.",
		"My daughter wants to look like a Hunter for a day.",
		"I fight better when I feel lucky.",
	},
	m = {
		"The forge is cold without them.",
		"My master wants these before lunch.",
		"I'm two short. I'm always two short.",
		"The clinic's lamps run on these.",
		"I'm building a heater. It mostly works.",
		"Good colour. I'll take the lot.",
	},
	known = {
		"I've had my eye on that since you first carried it.",
		"Don't go easy on me just because we're friends.",
		"Sell it to me and you can still borrow it.",
	},
}
M.THANKS = {
	"I'll look after it.",
	"It's in good hands now. Big ones.",
	"Worth every won.",
	"You just made my week.",
	"Wait until my team sees this.",
	"I'm not letting go of it. Not even to pay.",
	"Good doing business with you.",
	"I'll think of you when it saves me.",
}

M.TALES = require(script.Parent:WaitForChild("MarketTales"))

-- (their look is what stands in it, and nothing else: no beard, mask or hat that nobody chose)
local WOMEN = {
	bokja = true, duri = true, areum = true, nuri = true, sunok = true, minah = true, seolhee = true, ines = true, amara = true, okbun = true,
	yubin = true, dohwa = true, greta = true, gyuri = true, sol = true, noor = true, sera = true,
	okja = true, gilsun = true,
}
local function known(p: any)
	local look = p.look
	if type(look) ~= "table" then
		return -- (nobody chose one for them: they come as they come)
	end
	look.figure = look.figure or (if WOMEN[p.id] then "feminine" else "masculine")
	look.beard = look.beard or "none"
	look.headwear = look.headwear or "none"
	look.extra = look.extra or "none"
end
for _, p in M.TALES.PEOPLE do
	known(p)
	p.look.weapon, p.look.accessories = "none", {} -- (they came to talk)
end

M.byId = {}
for _, p in M.FOLK do
	known(p)
	M.byId[p.id] = p
end

-- the sentence on a listing: n picks one of the person's own for that kind of thing ("w", "a", "m")
function M.line(person: any, kind: string, n: number): string
	local lines = person and person.lines or {}
	local list = lines[kind] or lines.any or lines.w or lines.a or lines.m or {}
	if #list == 0 then
		return "It has to go."
	end
	return list[(math.max(1, math.floor(n)) - 1) % #list + 1]
end

return M
