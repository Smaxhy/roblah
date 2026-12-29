--[[
	SELLERS WITH A STORY (BitLeveling, ORIGINAL GAME CONTENT; pure data and words). Now and then a thing
	at the Auction House isn't only for sale: whoever brings it says where it comes from, asks you one
	question, and remembers what you said. server/AuctionHouse/Tales decides who comes and when, holds
	the prices, and brings them back.

		M.PEOPLE    the ones who aren't out of your own life (as MarketFolk.FOLK)
		M.LIST      { id,
		  from      a PEOPLE id, or somebody out of your own life:
		              "lost"   somebody close to you died: their family has what they left
		              "saved"  you got them out of a Gate once
		              "left"   a Gate you said no to, and somebody died there
		              "kin"    your mother or your father
		  kind      "w" a weapon of your class, "a" something to wear (kinds: which)
		  up        how far over your rank it is; stars
		  special   how the screen dresses it (UI/SpecialCard.KINDS)
		  title, hook (the line on the card), text (what they tell you), ask (what they ask)
		  choices   { id, text, say (their answer), at = where their price ends up: 0 the least they'd
		            take, 1 what they ask, keep = a promise never to sell it, gift = you pay and take
		            nothing home, wait = not today: they come again, bond = what it does between you
		            (somebody of yours), page = the line in your story once it's yours }
		  told      the line in your story once you've talked, bought or not
		  back      a year later they come again: { [choice] = what they say, any = for the rest,
		            broke = you sold what you promised to keep } }
	Filled in: {first} {last} the one it's about, {who} the seller, {what} {where} {ago} {gate}.

	Short: a talk is read once, standing up. Nobody here is a canon character. Death is told plainly
	and kindly. tests/city_market_check.luau (part 9).
]]

local M = {}

M.PEOPLE = {
	{ id = "okja", first = "Okja", last = "Han", age = 62, rank = 0, job = "Sora's mother", temper = "soft", sells = {}, lines = {},
		look = { hair = "k_bob", hairDye = "silver", face = "calm", top = "cardigan", topColor = "plum", trim = "cream", bottom = "long_skirt", bottomColor = "charcoal", shoes = "loafers", headwear = "none", extra = "round_glasses", armor = "none", back = "none", gloves = "none" } },
	{ id = "dalho", first = "Dalho", last = "Cha", age = 48, rank = 1, class = "fighter", job = "Drives the night bus", temper = "fair", sells = {}, lines = {},
		look = { hair = "k_french_crop", hairDye = "dark_brown", face = "tired", build = "broad", beard = "moustache", top = "office_shirt", topColor = "sky", trim = "navy", bottom = "slacks", bottomColor = "navy", shoes = "dress", headwear = "none", extra = "lanyard", armor = "none", back = "none", gloves = "none" } },
	{ id = "gilsun", first = "Gilsun", last = "Ok", age = 57, rank = 0, job = "Clears out empty flats", temper = "gruff", sells = {}, lines = {},
		look = { hair = "k_ponytail_low", hairDye = "ash_blonde", face = "stern", build = "broad", top = "windbreaker", topColor = "olive", trim = "sand", bottom = "cargo", bottomColor = "charcoal", shoes = "boots", headwear = "none", extra = "cap", armor = "none", back = "none", gloves = "work" } },
	{ id = "haneul", first = "Haneul", last = "Jo", age = 18, rank = 0, job = "Here for his dad", temper = "young", sells = {}, lines = {},
		look = { hair = "k_cowlick", hairDye = "jet", face = "shy", build = "slim", top = "varsity", topColor = "royal", trim = "white", bottom = "jeans", bottomColor = "denim", shoes = "sneakers", headwear = "none", extra = "none", armor = "none", back = "none", gloves = "none" } },
	{ id = "sungho", first = "Sungho", last = "Ra", age = 35, rank = 2, class = "tanker", job = "Left the Hunters", temper = "soft", sells = {}, lines = {},
		look = { hair = "k_shaggy", hairDye = "dark_brown", face = "sad", beard = "goatee", top = "jacket", topColor = "brown", trim = "cream", bottom = "jeans", bottomColor = "charcoal", shoes = "boots", headwear = "none", extra = "scarf", armor = "none", back = "none", gloves = "none" } },
}

M.LIST = {
	{
		id = "okja", from = "okja", kind = "w", up = 1, stars = 2, special = "story",
		title = "What Sora Left",
		hook = "It was my daughter's.",
		text = "My daughter Sora was a Hunter. One night she went into a Gate, and she didn't come out. They brought me this. It has been on my kitchen table for two years. I lay the table around it.",
		ask = "What will you do with it?",
		choices = {
			{ id = "fight", text = "Take it back into the Gates.", say = "“Good. She hated staying at home.”", at = 0.2, page = "You bought what Sora Han fought with. Her mother sent you back into the Gates with it." },
			{ id = "keep", text = "Keep it safe. I'll never sell it.", say = "“Then I'll always know where it is. That's all I wanted.”", at = 0, keep = true, page = "You promised Okja Han never to sell what her daughter left." },
			{ id = "maybe", text = "I don't know. I may sell it one day.", say = "“Well. You said it to my face. Then it costs what it costs.”", at = 1, page = "Okja Han asked what you'd do with her daughter's weapon. You told her the truth." },
		},
		back = {
			fight = "I saw you on the news. I told the television: that's Sora's! This was in her other coat.",
			keep = "You still have it. I asked around. I'm her mother, I ask around. This was hers too. Same promise?",
			maybe = "You told me the truth. Most people don't. This was Sora's too.",
			broke = "Okja Han saw Sora's weapon for sale. You had promised. She bought it back herself.",
		},
	},
	{
		id = "dalho", from = "dalho", kind = "w", up = 0, stars = 3, special = "story",
		title = "Two Names",
		hook = "There are two names on it. One is mine.",
		text = "Look at the handle. Two names: mine and my brother's. We were nineteen, and we had money for one. So we took turns. Now he's A-rank, and I drive the night bus. He told me: sell it, I have better ones.",
		ask = "What happens to the names?",
		choices = {
			{ id = "third", text = "I'll scratch mine under yours.", say = "“Ha! Three. Press hard. It's tougher than it looks.”", at = 0.2, page = "There are three names on your weapon. Yours is the last one." },
			{ id = "clean", text = "They stay. I'll keep them clean.", say = "“That's good of you. He'd never say so. I'm saying so.”", at = 0.1, page = "There are two names on your weapon. You keep them clean." },
			{ id = "call", text = "Call your brother first.", say = "“He picked up. He never picks up! He says it's yours. We talked about Mom.”", at = 0, page = "You made Dalho Cha call his brother before you bought their weapon. They talked." },
		},
		back = {
			third = "My brother wants to see the third name. He says your writing is awful. This was his.",
			clean = "My brother asked if the names are still there. I said yes. He went quiet. This was his.",
			call = "He rode my bus to the last stop, just to bring me this. It's for you. We're going fishing on Sunday.",
		},
	},
	{
		id = "gilsun", from = "gilsun", kind = "a", kinds = { "cape", "hands", "feet", "chest" }, up = 1, special = "story",
		title = "The Letter",
		hook = "There's a letter sewn into it.",
		text = "I clear out flats when nobody comes for the things. This hung by a door. There's a letter sewn into the lining. I can feel it with my thumb. It isn't for me, so I didn't look.",
		ask = "What about the letter?",
		choices = {
			{ id = "find", text = "I'll find out who it's for.", say = "“I hoped you'd say that. My knees don't do stairs any more.”", at = 0, page = "You found a letter in the lining, and went to look for who it was for." },
			{ id = "read", text = "Open it. Right now.", say = "“Go on, then.” It says: DON'T FORGET THE MILK. Gilsun laughs so hard she has to sit down.", at = 0.5, page = "The letter in the lining said: don't forget the milk." },
			{ id = "stay", text = "It stays where it is.", say = "“Then it keeps you warm. That's what letters are for.”", at = 0.3, page = "There's a letter in the lining. You never opened it." },
		},
		back = {
			find = "It was for her sister. It hung there for eleven years. She read it standing on the stairs. She wants you to have this.",
			read = "I've told everybody about the milk. Everybody. This was in the next flat. No letter in it. I checked twice.",
			stay = "Is it still in there? Good. Don't tell me. This is from the flat next door.",
		},
	},
	{
		id = "haneul", from = "haneul", kind = "w", up = 0, stars = 2, special = "story",
		title = "His Dad's",
		hook = "It's my dad's. He doesn't know I'm here.",
		text = "It's my dad's. He's not dead! Everybody makes that face. He hurt his back, so he can't go into Gates any more. He just sits and looks at it. Mom said: sell it while he's at the doctor's.",
		ask = "What do I tell him?",
		choices = {
			{ id = "work", text = "That it's back at work.", say = "“He'll ask if you're any good.” He looks you up and down. “I'll say yes.”", at = 0.2, page = "You bought Haneul's dad's weapon, and put it back to work." },
			{ id = "visit", text = "That he can come and see it.", say = "“Really? He'll say he was just passing. He'll pass a lot.”", at = 0, page = "You bought Haneul's dad's weapon. He can come and see it whenever he likes." },
			{ id = "truth", text = "The truth. He can take it.", say = "“You don't know my dad.” He thinks about it. “No. You're right. He can.”", at = 0.3, page = "You told Haneul to tell his dad the truth." },
		},
		back = {
			work = "Dad saw you on the news, and he stood up! He's not allowed to stand up. This was his too.",
			visit = "Dad was just passing your street. Twice. He says you hold it right. This was his too.",
			truth = "He was quiet for two days. Then he made pancakes. He says this goes with it.",
		},
	},
	{
		id = "sungho", from = "sungho", kind = "w", up = 1, stars = 1, special = "story",
		title = "The One Who Ran",
		hook = "I only used it once.",
		text = "There were four of us, and one door. I ran. The other three got out too, without me. They were fine. That's the part that keeps me awake. I never picked it up again.",
		ask = "Would you have run?",
		choices = {
			{ id = "maybe", text = "Maybe. I don't know.", say = "“Thank you. Nobody ever says that.”", at = 0, page = "Sungho Ra asked if you would have run. You said: maybe." },
			{ id = "stay", text = "No. I stay.", say = "“I used to say that too. I hope you're right.”", at = 0.6, page = "Sungho Ra asked if you would have run. You said no." },
			{ id = "here", text = "You're still here. That counts.", say = "“My mother says that. You say it better.”", at = 0.1, page = "You told Sungho Ra that still being here counts." },
		},
		back = {
			maybe = "I went back. Not into a Gate. To the other three. They'd kept my chair. I don't need this now.",
			stay = "I saw you on the news, holding a door. So some people really do stay. Here. It was mine.",
			here = "I teach people where the doors are now. First lesson: find the door. I don't need this any more.",
		},
	},

	-- ── out of your own life ──
	{
		id = "lost", from = "lost", kind = "w", up = 1, stars = 2, special = "loss",
		title = "What {first} Left",
		hook = "It was {first}'s. I looked for you.",
		text = "You're the one {first} always talked about. We cleared the room last week. This was by the door, ready to go. I could sell it to anybody. I wanted to ask you first.",
		ask = "Will you take it?",
		choices = {
			{ id = "carry", text = "I'll carry it for {first}.", say = "“Then it isn't over. Not all of it.”", at = 0, page = "You carry what {first} left." },
			{ id = "keep", text = "I'll keep it safe. I'll never sell it.", say = "“{first} would laugh at us both. Take it.”", at = 0, keep = true, page = "You keep what {first} left. You promised never to sell it." },
			{ id = "wait", text = "I can't. Not yet.", say = "“Then it waits at my place. There's no hurry.”", wait = true },
		},
		back = {
			carry = "I put your photo next to {first}'s. I hope that's all right. This was in the drawer.",
			keep = "You still have it. {first} would be so embarrassed. This was in the drawer.",
			broke = "{first}'s family saw what {first} left you, up for sale. You had promised.",
		},
	},
	{
		id = "saved", from = "saved", kind = "a", up = 1, special = "story",
		title = "You Don't Know My Name",
		hook = "You got me out once. I've been looking for you.",
		text = "You don't know my name. It's {who}. I know yours. It was {where}, {ago}. I was {what}. You got me out, and then you were gone. I've been looking for something good enough ever since.",
		ask = "Were you scared, that day?",
		told = "{who}, who you got out of {where}, found you at the Auction House.",
		choices = {
			{ id = "yes", text = "Yes. The whole time.", say = "“Good. I thought it was only me.”", at = 0 },
			{ id = "busy", text = "There was no time for it.", say = "“I had time. I was scared enough for both of us.”", at = 0 },
			{ id = "forgot", text = "I'm sorry. I don't remember.", say = "“That's all right. I do. That's enough for two.”", at = 0 },
		},
		back = {
			any = "Me again. I've got a job now, and a plant. I wanted you to know. And I found you this.",
		},
	},
	{
		id = "left", from = "left", kind = "a", up = 1, special = "turn",
		title = "You Said No",
		hook = "They asked you to come. Do you remember?",
		text = "They asked you to go into {gate}. You said no. I'm not here to shout. {first} {what}. This was under the bed, in wrapping paper. A present for a Hunter. {first} never said which one.",
		ask = "Why didn't you go?",
		told = "{first}'s family asked why you hadn't gone into {gate}.",
		choices = {
			{ id = "afraid", text = "I was afraid.", say = "“So was {first}. You could have been afraid together.”", at = 0.5 },
			{ id = "other", text = "I thought somebody else would.", say = "“Everybody thought that. That's how it happens.”", at = 0.8 },
			{ id = "sorry", text = "I'm sorry.", say = "“I know. I wanted to hear it.”", at = 0.2 },
		},
		back = {
			afraid = "I'm still angry. A bit less on Tuesdays. This was {first}'s as well.",
			other = "Somebody has to be somebody else. So I put my name down to help, next time. This was {first}'s as well.",
			sorry = "I told people you said sorry. Some of them didn't believe me. I did. This was {first}'s as well.",
		},
	},
	{
		id = "kin", from = "kin", kind = "a", kinds = { "ring", "neck", "ear" }, up = 1, special = "family",
		title = "Don't Make That Face",
		hook = "Oh. I didn't want you to see this.",
		text = "Oh. It's you. I didn't want you to see this. It was your grandmother's. The roof leaks, and a roof costs money. Don't make that face. You look just like her when you do that.",
		ask = "So. What now?",
		choices = {
			{ id = "roof", text = "Keep it. I'll pay for the roof.", say = "“I can't take that.” A long look. “Well. Then you come and eat on Sunday. Under the roof.”", gift = true, bond = 12, page = "You paid for the roof. Your grandmother's things stayed where they were." },
			{ id = "buy", text = "I'll buy it. It stays in the family.", say = "“Then it only moves down the road. That's all right, then.”", at = 0, bond = 6, keep = true, page = "You bought what was your grandmother's, so it stays in the family." },
			{ id = "why", text = "Why didn't you just ask me?", say = "“Because you'd have said yes.”", at = 0.3, bond = 3, page = "You bought what was your grandmother's. You'd have said yes, if they'd asked." },
		},
	},
}

M.byId = {}
for _, t in M.LIST do
	M.byId[t.id] = t
end

return M
