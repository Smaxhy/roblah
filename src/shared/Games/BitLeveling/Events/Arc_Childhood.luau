--[[
	ARCS OF CHILDHOOD (ORIGINAL GAME CONTENT; act 1). Three stories that start small, before a
	life is ten, and come back decades later. None has a Gate in its words, so each reads true in
	every world. A life is dealt one of them (Story.luau).
		GRANNY OH'S STALL          a dumpling cart, a secret, a dented ladle      arc_stall_*
		THE ROOFTOP CLUB           four kids, a biscuit tin, thirty years         arc_club_*
		THE DOG UNDER THE STAIRS   Button, one ear up, and every Button after     arc_stray_*
	Built with Events/Arc_Kit.luau.
]]

local A = require(script.Parent:WaitForChild("Arc_Kit"))
local chk = A.check

local out = {}
local function add(list)
	for _, e in list do
		table.insert(out, e)
	end
end

-- ── GRANNY OH'S STALL ───────────────────────────────────────────────────────
add(A.arc({
	id = "stall", name = "Granny Oh's Stall", act = 1, era = "any", open = { 6, 9 },
	tokens = {
		stallHow = { { "@fold", "folding dumplings with cold fingers" }, { "@count", "counting her coins into a tin" }, "helping at her cart" },
	},
	endings = {
		cart = { "Granny Oh's cart still squeaks under the bridge every Sunday, with {first}'s hands on the ladle.", fate = "fate_stall" },
		passed = { "The secret of Granny Oh's dumplings is safe with a kid who learned it from {first}." },
		kept = { "{first} kept a dented ladle on the kitchen wall for the rest of their life." },
	},
	beats = {
		{ key = "1", title = "Granny Oh's Stall", art = "market",
			text = "Under the railway bridge, Granny Oh sells dumplings from a cart with one squeaky wheel. She catches you staring at the steam. 'Hands or head?' she says. 'I need folding, and I need counting.'",
			choices = {
				{ "Fold dumplings", { strength = 1, sanity = 2, setFlags = { "@fold" }, next = { "2", 2 }, log = "Your first forty looked like stepped-on hats. She sold them anyway, to a man with his eyes shut." } },
				{ "Count the coins", { intelligence = 1, sanity = 2, setFlags = { "@count" }, next = { "2", 2 }, log = "You were two coins out. She found them in your sleeve, and laughed until the cart shook." } },
			} },
		{ key = "2", title = "The Dropped Tray", art = "market",
			text = "Granny Oh turns her back for one second, and a whole tray of dumplings slides off the cart on to the pavement. A pigeon is already walking over, slowly, like a landlord.",
			choices = {
				{ "'I dropped the tray.'", { charisma = 1, setFlags = { "@honest" }, next = { "3", 3 }, log = "'First tray always belongs to the pavement,' she said. 'Second one belongs to me. Careful.'" } },
				{ "Hide the tray behind the cart", { luck = 1, setFlags = { "@hid" }, next = { "3", 3 }, log = "The pigeon gave you away. Granny Oh made you apologize to it. Then to her." } },
			} },
		{ key = "3", title = "The Man in the Good Coat", art = "market", when = { minAge = 11 },
			text = "Granny Oh's hands are getting slow. A man in a good coat wants to buy her name and her recipe for his restaurants. She looks at you. 'You've got the newest eyes here. Well?'",
			choices = {
				{ "'Keep the cart.'", { willpower = 1, setFlags = { "@kept" }, next = { "4", 5 }, log = "She sent the good coat away with six dumplings and no recipe. He came back every week, as a customer." } },
				{ "'Sell the name. Keep the secret.'", { intelligence = 1, setFlags = { "@sold" }, next = { "4", 5 }, log = "She sold him the name and a recipe. Not THE recipe. 'He never asked which,' she said." } },
			} },
		{ key = "4", title = "The Ladle", art = "market", when = { minAge = 16 },
			text = "Granny Oh is going to live with her daughter by the sea. She hands you her ladle, dented where it once met a thief. Then she whispers the secret. It is ginger, and waiting until people are hungry.",
			choices = {
				{ "Run the cart on Sundays", { charisma = 1, setFlags = { "@cart" }, next = { "5a", 8 }, log = "The wheel squeaked all the way to the bridge. You decided never to oil it." } },
				{ "Keep the ladle. Let the cart go.", { sanity = 2, setFlags = { "@ladle" }, next = { "5b", 8 }, log = "The Kwon boy got the pitch. You hung the ladle where you'd see it every morning." } },
			} },
		{ key = "5a", title = "The Sunday Queue", art = "market", when = { minAge = 24 },
			text = "Your Sunday queue goes round the corner. Now the city wants the bridge pitch for a car park. You started here {stallHow}. A man with a clipboard is measuring the squeaky wheel's parking space.",
			choices = {
				{ "Fight for the pitch", clash = chk("charisma", 2, 5, 3, "A man with a clipboard"),
					win = { charisma = 1, setFlags = { "@pitch" }, next = { "6", 10 }, log = "Three hundred customers signed. The clipboard man signed too, between dumplings." },
					lose = { setFlags = { "@moved" }, next = { "6", 10 }, log = "You lost the pitch and took the cart to the market. The queue followed the squeak." } },
				{ "Move to the market quietly", { money = 2, setFlags = { "@moved" }, next = { "6", 10 }, log = "The market had a roof and a tap. The bridge had been colder than you remembered." } },
			} },
		{ key = "5b", title = "The Smell of Ginger", art = "apartment", when = { minAge = 24 },
			text = "You started {stallHow}, years ago. Tonight a neighbor's kid watches you cook with the dented ladle and says it's the best thing they have ever eaten. Then: 'How?'",
			choices = {
				{ "Teach the kid the secret", { charisma = 1, setFlags = { "@taught" }, next = { "6", 10 }, log = "Ginger, you said. And waiting until they're hungry. The kid wrote it on their hand." } },
				{ "Cook for the whole street, yearly", { sanity = 3, setFlags = { "@feast" }, next = { "6", 10 }, log = "One Sunday a year, your stairwell smells of ginger from top to bottom. People plan around it." } },
			} },
		{ key = "6", title = "A Postcard from the Sea", art = "apartment", when = { minAge = 34 },
			text = "A postcard in shaky writing: 'Is the wheel still squeaking?' Granny Oh is past ninety. You take the long bus to the sea. She looks at your hands first, then your face. 'Well? What did you do with it?'",
			choices = {
				{ "Show her a photo of the queue", req = { flags = { "@cart" } }, { sanity = 5, ending = "cart", log = "She counted the people in the photo with one finger. 'Too many,' she said. 'Good.'" } },
				{ "Tell her who knows the secret now", req = { flags = { "@ladle" } }, { sanity = 5, ending = "passed", log = "'A kid,' she said. 'Good. Kids keep secrets. Grown-ups write them down.'" } },
				{ "Give her back the ladle to hold", { sanity = 4, ending = "kept", log = "She found the dent with her thumb without looking. 'He had it coming,' she said. You never did learn who." } },
			} },
	},
}))

-- ── THE ROOFTOP CLUB ────────────────────────────────────────────────────────
add(A.arc({
	id = "club", name = "The Rooftop Club", act = 1, era = "any", open = { 8, 10 },
	tokens = {
		clubTin = { { "@marble", "your best marble, the green one" }, { "@letter", "a letter to your grown-up self" }, { "@drawing", "your drawing of the four of you" }, "something of yours" },
		clubRule = { { "@secret", "No grown-ups" }, { "@all", "Nobody gets left out" }, "Stick together" },
	},
	endings = {
		again = { "The Rooftop Club meets on a new roof now, with new kids and the old biscuit tin.", fate = "fate_club" },
		all = { "Rule one of the Rooftop Club was 'nobody gets left out'. {first} drove four hours, fifty years late, to keep it." },
		tin = { "{first} kept a rusty biscuit tin with {clubTin} in it." },
	},
	beats = {
		{ key = "1", title = "The Rooftop Club", art = "rooftop",
			text = "The roof door was never locked. Up here: a broken sofa, and four of you. Bomi has the plan. Wook has the snacks. Little Jun is watching the pigeons as if they owe him money. A club needs a rule number one.",
			choices = {
				{ "'No grown-ups.'", { luck = 1, sanity = 2, setFlags = { "@secret" }, next = { "2", 1 }, log = "You all spat on it. Jun missed. It still counted." } },
				{ "'Nobody gets left out.'", { charisma = 1, sanity = 2, setFlags = { "@all" }, next = { "2", 1 }, log = "Bomi wrote it on the sofa in marker. Wook added: 'and snacks'." } },
			} },
		{ key = "2", title = "The Time Tin", art = "rooftop",
			text = "Bomi has a biscuit tin and a plan: bury it behind the water tank and open it in thirty years. Everyone puts in one thing. Wook has already put in a biscuit. It won't last the week.",
			choices = {
				{ "Your best marble", { luck = 1, setFlags = { "@marble" }, next = { "3", 2 }, log = "The green one, with the swirl. It hurt to let go. That's how you knew it was the right thing." } },
				{ "A letter to grown-up you", { intelligence = 1, setFlags = { "@letter" }, next = { "3", 2 }, log = "You wrote: 'Are you tall? Do you still hate peas? Write back.' Then you remembered how tins work." } },
				{ "A drawing of the four of you", { charisma = 1, setFlags = { "@drawing" }, next = { "3", 2 }, log = "You gave Jun a sword so he'd look braver. He asked for a second one." } },
			} },
		{ key = "3", title = "The Key", art = "rooftop", when = { minAge = 11 },
			text = "Bomi's family is moving away tomorrow. Wook says the club was stupid anyway. Bomi goes red, and throws the roof key off the edge. Jun starts to cry. Somewhere below, the key hits a bin.",
			choices = {
				{ "Go down and find the key", { agility = 1, setFlags = { "@key" }, next = { "4", 27 }, log = "It took an hour and one very cross cat. You kept the key in your sock drawer for thirty years." } },
				{ "Make Wook say sorry", clash = chk("charisma", 1, 3, 2, "Wook, with his arms folded"),
					win = { charisma = 1, setFlags = { "@peace" }, next = { "4", 27 }, log = "Wook said it to his shoes. Bomi hugged him so hard he dropped his crisps. Nobody mentioned the key." },
					lose = { setFlags = { "@split" }, next = { "4", 27 }, log = "Wook went home. Bomi left in the morning with nobody waving. Jun waved anyway, at the wrong car." } },
			} },
		{ key = "4", title = "Thirty Years", art = "apartment", when = { minAge = 36 },
			text = "A message from a number you don't know. 'It's Jun. From the roof. They're knocking the building down in March. THE TIN.' Then a second message: a pigeon emoji.",
			choices = {
				{ "Message the others tonight", { charisma = 1, setFlags = { "@called" }, next = { "5", 1 }, log = "Wook answered in four seconds: 'Is there a biscuit in it.' It was not a question." } },
				{ "Go and look at the roof first", { sanity = 2, setFlags = { "@alone" }, next = { "5", 1 }, log = "The sofa was gone. The marker on the wall was not: '{clubRule}'." } },
			} },
		{ key = "5", title = "Behind the Water Tank", art = "rooftop",
			text = "The roof. Jun is a vet now, and loves pigeons. Wook is a chef, of course. The tin is rusty, and inside is {clubTin}. Rule one is still on the wall: '{clubRule}.' There are three of you. Bomi isn't here.",
			choices = {
				{ "Read the old rule out loud", { sanity = 3, setFlags = { "@read" }, next = { "6", 1 }, log = "Jun cried again. He has not changed a bit. You have never been so glad of anything." } },
				{ "Ask who has Bomi's number", { charisma = 1, setFlags = { "@ask" }, next = { "6", 1 }, log = "Nobody did. Wook had an old address, four hours north, written on a recipe card." } },
			} },
		{ key = "6", title = "Rule Number One", art = "rooftop",
			text = "March. The building comes down next week. The three of you stand on the pavement with a rusty tin. What happens to a club with no roof?",
			choices = {
				{ "Start it again, with the kids", { sanity = 5, ending = "again", log = "Jun's niece wrote the new rule one. It says: 'Snacks first.' Wook has never been so proud." } },
				{ "Drive north and find Bomi", req = { flags = { "@all" } }, { sanity = 5, charisma = 1, ending = "all", log = "She opened the door, looked at the tin, and said, 'You're thirty years late.' Then she put the kettle on." } },
				{ "Keep the tin. Let the roof go.", { sanity = 3, ending = "tin", log = "It sits on your shelf, rusty and shut. Visitors ask. You say, 'It's a roof.'" } },
			} },
	},
}))

-- ── THE DOG UNDER THE STAIRS ────────────────────────────────────────────────
add(A.arc({
	id = "stray", name = "The Dog Under the Stairs", act = 1, era = "any", open = { 7, 10 },
	tokens = {
		strayHow = { { "@hid", "hid a wet dog in your bedroom" }, { "@told", "walked a wet dog straight up to your family" }, "took in a wet dog" },
	},
	endings = {
		taught = { "A kid on {first}'s street has a dog because {first} once had Button." },
		again = { "{first} always had a dog with one ear up. There were four Buttons in all.", fate = "fate_stray" },
	},
	beats = {
		{ key = "1", title = "The Dog Under the Stairs", art = "apartment",
			text = "Rain. Under the stairs sits a wet, shaking dog with one ear up and one ear down. No collar. The sign by the door says NO PETS in letters as big as your hand.",
			choices = {
				{ "Hide it in your room", { luck = 1, sanity = 2, setFlags = { "@hid" }, next = { "2", 1 }, log = "It lasted two days, until the dog sneezed at dinner. You named him Button. Nobody could say no to a Button." } },
				{ "Walk it straight up to your family", { charisma = 1, sanity = 2, setFlags = { "@told" }, next = { "2", 1 }, log = "There was a long talk, with three 'absolutely nots'. By bedtime he had a blanket and a name: Button." } },
			} },
		{ key = "2", title = "Button Eats a Shoe", art = "apartment",
			text = "Button has eaten the caretaker's left shoe. The caretaker is standing in the stairwell holding the right one. 'Whose,' he says, 'is this dog?' Button burps.",
			choices = {
				{ "'Mine. I'll pay for it.'", { money = -1, charisma = 1, setFlags = { "@owned" }, next = { "3", 1 }, log = "It took four months of pocket money. The caretaker kept the right shoe on his desk, as a warning to dogs." } },
				{ "Hold Button's mouth shut", { luck = 1, setFlags = { "@quiet" }, next = { "3", 1 }, log = "There was a shoelace hanging out of it. The caretaker looked at the lace, then at you, for a very long time." } },
			} },
		{ key = "3", title = "The Bike Money", art = "clinic",
			text = "Button won't eat and won't get up. The vet says she can fix it, and names a price. It is exactly the money in your jar: the bike money, two years of it.",
			choices = {
				{ "Spend the bike money", { money = -2, sanity = 3, setFlags = { "@paid" }, next = { "4", 4 }, log = "Button was up in a week, and ate the vet's pen. You walked everywhere that year, with company." } },
				{ "Knock on every door in the building", { charisma = 2, setFlags = { "@street" }, next = { "4", 4 }, log = "Eleven doors gave coins. The caretaker gave the most, and said nothing. Button became the whole building's dog." } },
			} },
		{ key = "4", title = "Four O'Clock", art = "street", when = { minAge = 12 },
			text = "Every day at four, Button sits at the bus stop and waits for you. Every day at four, your friends are going somewhere without you, and asking why you never come.",
			choices = {
				{ "Home by four, always", { willpower = 1, setFlags = { "@four" }, next = { "5", 8 }, log = "The bus driver started waving at Button. Then stopping for him. He never got on. He was waiting for you." } },
				{ "Bring Button along", { charisma = 1, setFlags = { "@along" }, next = { "5", 8 }, log = "Button became the fifth member of everything. He was terrible at football and wonderful at chips." } },
			} },
		{ key = "5", title = "Slow Walks", art = "river", when = { minAge = 19 },
			text = "Button is white round the muzzle now, and slow on the stairs. You once {strayHow}. You have one free day before life gets busy. Where do you walk?",
			choices = {
				{ "Back to the stairs where you met", { sanity = 4, setFlags = { "@stairs" }, next = { "6", 8 }, log = "He sniffed the spot for a long time, and then looked at you as if to say: yes, here. He slept by your door that winter, and was never alone." } },
				{ "Everywhere he ever liked", { sanity = 4, setFlags = { "@everywhere" }, next = { "6", 8 }, log = "The bus stop. The chip shop. The caretaker's door, for old times' sake. He slept by your door that winter, and was never alone." } },
			} },
		{ key = "6", title = "One Ear Up", art = "street", when = { minAge = 27 },
			text = "Rain. A kid on your street is hunched over something under their coat. A wet nose pokes out. One ear up, one ear down. The kid looks at you, terrified. You once {strayHow}.",
			choices = {
				{ "Show the kid how it's done", { charisma = 1, sanity = 4, ending = "taught", log = "You went with them to face the family. There were three 'absolutely nots'. By bedtime the dog had a blanket." } },
				{ "'I've got a blanket that size.'", { sanity = 5, ending = "again", log = "The kid visits every day at four. The dog is called Button. Of course he is." } },
			} },
	},
}))

-- The bell can also be found in the world by lives that skipped childhood.
do
	local function choice(label,stat,flag,log,nextId,gap,cost)
		local result:any={[stat]=1,setFlags={flag},log=log}
		if cost then result.sanity=cost end
		if nextId then result.schedule={event="tide_"..nextId,inYears=gap} end
		return {label=label,result=result}
	end
	local function card(key,title,text,choices)
		local opening=key=="tin"
		table.insert(out,{id="tide_"..key,title=title,text=text,choices=choices,
			weight=if opening then 1 else 0,once=true,takesSlot=true,always=opening,
			when=if opening then {minAge=3,maxAge=3,notFlags={"vx_notin"}} else {},tags={"tide"}})
	end
	card("tin","The ocean in a lunchbox",
		"Your lunchbox rings. Inside, a tiny boat sails across your soup. A girl on deck waves both arms. 'Captain Iseul here! Quick! I can only hear you while the soup is hot!'",
		{
			choice("Tap a tune on the lid  •  Learn a code","intelligence","tideCode","Two taps. A pause. One more. She tapped back so hard you felt it in your teeth.","radio",2),
			choice("Fold a paper rescue boat  •  Make a friend","charisma","tideCrew","You gave her a boat made from your drawing. She sent back a wet paper hat signed 'Captain Iseul'.","paper",2),
		})
	card("radio","A voice in the pipes",
		"Every tap in the house plays your old tune. It's Iseul, the girl from the tiny boat in your soup. 'My lighthouse went out,' she whispers. 'Can you keep tapping till I reach shore?' You have school in the morning.",
		{
			choice("Stay up to guide her  •  Lose some calm","willpower","tideWatch","You fell asleep at breakfast. In your cup lay a warm brass key.", "key",4,-2),
			choice("Build a tapping clock  •  Risk a wrong turn","intelligence","tideClock","The clock skipped a beat. Iseul landed on a reef and found a second lighthouse.","reef",4),
		})
	card("paper","The paper fleet",
		"Your paper boat comes back through a puddle. Six tiny passengers sit inside. Iseul, the captain from your soup, is still out at sea, they say. Your last sheet of paper is a prize drawing.",
		{
			choice("Fold the drawing  •  Lose some calm","willpower","tideFleet","Your prize dragon sailed away. It came back carrying Iseul and a brass key.","key",4,-2),
			choice("Ask the class for scraps  •  Share the secret","charisma","tideClass","Your whole class launched a fleet. One boat got stuck on a reef beside a second lighthouse.","reef",4),
		})
	card("key","The key with no teeth",
		"The brass key you've had since you were seven fits a hole in your old lunchbox. A light shines on the ceiling. It shows a tower in the sea and a bell with two ropes. Which rope will you pull?",
		{
			choice("Gold  •  Call the lost boats home","charisma","tideGold","A horn sounded, a very long way out. Then six more, one after another, like people answering a register."),
			choice("Green  •  Hear the missing captain","intelligence","tideGreen","'I'm still here,' said the bell. The voice was yours, only older. It sounded quite cheerful about it."),
		})
	card("reef","Two towers, one shadow",
		"Iseul, the captain from your soup, sends you a picture of her reef. One tower is real. One is a reflection. In the reflection you are the captain. Your ship is sinking.",
		{
			choice("Send your boats through the mirror","willpower","tideGreen","Your reflection caught a rope, and winked at you. You hadn't winked."),
			choice("Break the mirror to free the ship","strength","tideGold","A golden bell fell out of the glass, the size of a thimble. Somewhere far away, another one rang."),
		})
	card("home","One last crossing",
		"The morning after you rang the bell in the tower, your old lunchbox opens. Iseul, the captain from your soup, steps out, as tall as you. 'Your turn to be captain.' She offers you a paper hat.",
		{
			choice("Take the night shift  •  Lose some calm","willpower","tideCaptain","At midnight you heard a spoon on a lid. A little kid needed directions. You knew the tune.",nil,nil,-2),
			choice("Start a ferry school  •  Teach the tune","charisma","tideSchool","The first lesson was how to fold a boat. The second was how to listen when someone taps back."),
		})
end

return out
