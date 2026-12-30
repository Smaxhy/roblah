--[[
	WHAT EACH OF THE TWELVE DOES TO A LIFE (GotAway, GotAwayCards; BitLeveling, ORIGINAL GAME CONTENT): the card at C-rank,
	the chase after it, the card at its den's door, how it ends, and what it leaves. Words only.

		title, text      the card at C: it has somebody of yours
		give             what it would take instead: { label, hint }
		ahead            what is seen of them as you run: the first hall, the second
		free             {who}, when it lets go        lost   what is known of {who}, when you were too late
		den              the last card: { title, text, place }      heap    what lies in there
		ended, freed     the page, by how it ended (the third end's words are GotAwayWho.third)
		weapon           { id, name, family, element, desc }     trophy   { name, desc }: for home
	{who} the person, {you}, {thing} what it took from you, {it} its name.
]]
local T: { [string]: any } = {}

T.latchkey = {
	title = "The Chain on the Door",
	text = "{who} doesn't pick up. Their front door is standing open, and the chain is gone. Not cut. Taken. There are paw marks on the stairs, going down, and one pair of shoes going with them.\n\nLatchkey has been sitting outside this door for a week. You thought that sound was the pipes.",
	give = { "Leave it your own door key", "It lets {who} go at once. But it will have your key at its den." },
	ahead = { "A white eye at the far door. {who} is on its back, holding the chain with both hands.", "It waits in the next doorway until you see it. Then it goes on." },
	free = "I'm all right! It never bit me. It just wanted you to come.",
	lost = "The door at the end was shut when you got there. {who} was behind it, and then there was no door. Nobody ever found the other side of it.",
	den = { "The Red Door", "A red door is standing in the middle of the empty lot on your street. No wall. No house. It wasn't there last night.\n\nSomething behind it scratches, once, low down. It's asking.", place = "The Hall of Doors" },
	heap = "A hundred door chains, and under them {thing}.",
	ended = "Latchkey doesn't sit outside anybody's door any more. Some nights you listen for the chain.",
	freed = "You held the red door open. Latchkey walked out past you and didn't look back. That street has never had a break-in since.",
	weapon = { id = "ga_whiteeye", name = "The Night Latch", family = "daggers", element = "frost", desc = "Two of Latchkey's teeth on a door chain. They wait, and then they don't." },
	trophy = { name = "Latchkey's chain", desc = "It hangs by your own door now. It only rattles when somebody you like comes up the stairs." },
}
T.threecount = {
	title = "One. Two.",
	text = "Three white stripes on {who}'s door, still wet. Under them, in big careful letters: ONE WAS THE GATE. TWO WAS THE HALL.\n\nThe neighbor heard a bell go by in the night, and somebody counting. {who} isn't home. A bull that size doesn't use the stairs, but he did. He took them one at a time.",
	give = { "Send him your word: you'll come for three", "He lets {who} go. He'll have had time to train." },
	ahead = { "\"ONE!\" from the far door. {who} is over his shoulder, shouting the numbers back at him.", "\"TWO!\" The bell rings. He's walking. He isn't even running." },
	free = "He made me count with him. I got to a thousand. He said I was good at it!",
	lost = "The bell had stopped when you got there. He had counted to three, and gone, and {who} had gone with him. He never understood that people don't keep.",
	den = { "Three", "A bell rings at six in the morning. One. The whole street wakes up. Two.\n\nIt doesn't ring again. Everybody stands at their windows and looks at you, because the Gate is at the end of your road, and it has three white stripes on it.", place = "The Third Hall" },
	heap = "Three shelves. The first is full, the second is full, and on the third there is only {thing}.",
	ended = "He got to three. You were there. He'd have said that was fair.",
	freed = "\"Three can wait,\" you said. He thought about that for a long time. Now and then a bell rings twice, somewhere far off.",
	weapon = { id = "ga_count", name = "Threecount", family = "warhammer", element = "earth", desc = "The broken horn on a bell's iron. It hits hardest on three." },
	trophy = { name = "The bell that stops at two", desc = "Guests always wait for the third ring. It never comes." },
}
T.thankyou = {
	title = "A Thank-You Note",
	text = "There's an envelope under your door, very good paper. \"Dear Hunter. Thank you so much for {who}. What a thoughtful present. Yours, Mister Thankyou.\"\n\nYou call {who}. The phone rings inside the walls, a long way down, and somebody answers. \"Hello?\" says a soft voice. \"Thank you for calling.\"",
	give = { "Send him a better present", "Your best coat, with a bow on it. He gives {who} back. He'll wear it at his den." },
	ahead = { "A top hat goes through the far door. The sack is kicking. \"Thank you, thank you, coming through!\"", "He has stopped to hold the door for a rat. {who}'s arm is out of the sack, waving." },
	free = "It's so TIDY in that sack. He asked if I took sugar!",
	lost = "The sack was empty when you caught up. He turned it out to show you. \"I put {who} somewhere safe,\" he said. \"I'm so sorry. I don't remember where.\" He really didn't.",
	den = { "You Are Invited", "Gold letters. \"Mister Thankyou, at home. Dinner. Please bring something.\"\n\nThere's a map on the back with a Gate drawn on it, and a small picture of you, standing next to the door, holding out both hands.", place = "Mister Thankyou, at Home" },
	heap = "Shelves to the roof, everything dusted, everything labeled with who it was from. {thing} has the best place.",
	ended = "They opened the sack at the Association. It took nine clerks a month to send everything home. There was a thank-you note in every pocket.",
	freed = "You held the door for him. He took off the hat, and went, and for once he left empty-handed. The next morning there was a pie on your step.",
	weapon = { id = "ga_manners", name = "Good Manners", family = "axe", element = "none", desc = "A street sign with an edge on it. PLEASE is on one side. THANK YOU is on the other." },
	trophy = { name = "A very tall hat", desc = "Nobody has a head that size. It bows a little when you walk past. That's the draft." },
}
T.shears = {
	title = "A Fitting",
	text = "{who} was going to have a coat made. Everybody was talking about the new place on the corner: so cheap, such lovely work, and the old lady hums.\n\nThere's no shop on the corner. There's a chalk line on the pavement, the shape of {who}, arms out. Then the chalk goes down the steps of the underpass, and there's a Gate in it.",
	give = { "Send her your measurements", "She only wanted a model. She lets {who} go. She'll know your size at her den." },
	ahead = { "Thread, all down the hall, with {who} at the end of it, standing very still on a stool. Then the stool moves.", "\"Arms UP, dear.\" Snip. The door at the end is sewn shut behind them. You cut it." },
	free = "Don't laugh. Don't. It's a really good coat.",
	lost = "The coat was standing there on its own when you got in. Finished, buttoned up, every stitch right. She had forgotten somebody was meant to be in it.",
	den = { "Ready for Collection", "A ticket on your door, pinned with a very long pin. COAT. ONE. READY. And your name.\n\nFrom somewhere under the street comes humming. It has got to the part of the tune where it stops.", place = "The Back Room" },
	heap = "Rolls and rolls of guild flags, and on the last hook {thing}, sewn on for a button.",
	ended = "The humming stopped in the middle. You find yourself finishing the tune sometimes, doing up your buttons.",
	freed = "\"I never did your sleeves,\" she said, and went off to find somebody shorter. The scarecrows in the hills are very well dressed now.",
	weapon = { id = "ga_fitting", name = "The Last Fitting", family = "scythe", element = "none", desc = "One half of her shears on a curtain pole. It cuts clean, and never the wrong thing." },
	trophy = { name = "The coat in your size", desc = "All the flags in one. It stands by itself, and it fits." },
}
T.sayagain = {
	title = "{who} Is Calling",
	text = "\"It's me,\" says {who}, outside your window. \"Come out. It's me. Come out. It's me.\"\n\nYou live on the ninth floor. When you look, there's only a feather as long as your arm. The real {who} left home an hour ago. They told a neighbor that YOU were calling, from the old tower, and that you sounded scared.",
	give = { "Give it your voice for a year", "You'll whisper. It tells you where {who} is. It will know everything you'd say, at its den." },
	ahead = { "\"Over here!\" calls {who}. \"No, over HERE!\" calls {who}, from the other side. One of them is crying.", "\"Don't follow it!\" That one's real. The bird has never told anybody not to follow it." },
	free = "Say something only you would say. ...Okay. Okay. It's you.",
	lost = "You ran after the voice to the very end, and it was only the bird. You had been running away from {who} all that time. It still knows how they laughed.",
	den = { "A Voice You Know", "The phone rings. \"Hello?\" says somebody. It's you. Not a trick you've heard before: it's you, but old, and tired, and kind.\n\n\"It's nearly over,\" says your voice. \"I'm at the top of the tower. Bring a coat.\"", place = "The Whispering Nest" },
	heap = "A nest of phones and radios and one small music box, and in the middle of it {thing}.",
	ended = "It's quiet round the tower. For a while people come and stand there anyway. They say the name of somebody and wait.",
	freed = "It flew off with \"Good luck\" in your voice. Hunters far away say something in the dark tells them to be careful, and that it sounds like it means it.",
	weapon = { id = "ga_echo", name = "The Second Voice", family = "recurve", element = "wind", desc = "Its longest feather, strung. Every shot is followed by a smaller one that says the same thing." },
	trophy = { name = "A feather that answers", desc = "Say good night to it. It says good night." },
}
T.doorstep = {
	title = "{who} Has Moved",
	text = "{who}'s house is gone. Not burned, not broken. Gone, with the garden, in one neat square. There are four round holes in the street, each as big as a table, and a trail of them going north.\n\nOn the grass is one slipper, and a note in old-fashioned writing: \"It was empty so long up here. I do hope they like soup.\"",
	give = { "Write to the old lady, and offer her yours", "She sends {who} home by the ladder. Your house will be on its back too, at its den." },
	ahead = { "Two houses go past the end of the hall, side by side. {who} is at a window, trying to get it open.", "The floor shakes. A flowerpot comes down. {who} is throwing them to show you the way. Good." },
	free = "She's NICE! That's the worst of it! I've had four kinds of soup!",
	lost = "It had walked into the sea by the time you got there, slowly, with both lights on. {who} could have jumped. They'd gone back for the old lady.",
	den = { "A Light on the Hill", "There's a hill behind the city that isn't on any map. It has a little house on top. The light has been on for three nights, and it's the old way of saying it: somebody is waiting up.\n\nA path goes to it. It's been swept.", place = "The Garden on Its Back" },
	heap = "In the shed there's a shelf for lost property. {thing} has been cleaned, and has a label.",
	ended = "The hill doesn't move now. Somebody has planted beans on it. The light still goes on at six, and nobody asks.",
	freed = "You stepped off the path to let it by. It takes eleven days to walk to the coast. People come out and wave, and the window waves back.",
	weapon = { id = "ga_doorknock", name = "The Knocker", family = "gauntlets", element = "earth", desc = "The brass off the little front door, one for each hand. Knock first." },
	trophy = { name = "A very small lit window", desc = "It goes on when it gets dark. You have never found the switch." },
}
T.sevenlights = {
	title = "The Eighth Candle",
	text = "Last night {who} stood at the window and said, \"Oh, look, it's bowing.\" Then they put on their coat.\n\nEvery street light from their door to the river is out. In the dark, down on the ice, there are seven small flames in a row, going away slowly, so that somebody on foot can keep up. There's an eighth one now. It's carried in a hand.",
	give = { "Light a candle for yourself, and stand it in the window", "It turns, and lets {who} come home. It will have your light at its den." },
	ahead = { "Seven flames and one, going through the far door. {who} doesn't look round.", "The eighth one has stopped. It shakes. {who} is trying to blow it out, and can't." },
	free = "It was so quiet. I'd forgotten what my own name sounded like. Say it again?",
	lost = "Seven candles went out of the last door, and then the eighth. {who} looked back, and bowed. They looked as if they had been told something, and it was true.",
	den = { "It Bows to You", "It's standing in the middle of your street at midnight, and the traffic has stopped for it. It doesn't come nearer. It lowers its head until the candles nearly touch the snow.\n\nThen it turns, and one candle leans toward you, as if there were a wind. You're to follow.", place = "The Hall of a Hundred Candles" },
	heap = "At the foot of the biggest candle lies {thing}, and it has been kept warm.",
	ended = "The hundred candles are still burning. You go in every winter and light the ones that have gone out. Somebody has to.",
	freed = "You bowed. It waited until you had finished. Hunters who are lost in the dark say they've followed a light, and that it had good manners.",
	weapon = { id = "ga_lastlight", name = "The Last Candle", family = "staff", element = "fire", desc = "One black antler with its flame still on it. The wind can't do a thing about it." },
	trophy = { name = "Seven candles", desc = "Light one when somebody's late. They always turn up." },
}
T.raincoat = {
	title = "Rain, on One Street",
	text = "It's a lovely day, except at {who}'s. It has been raining there since Tuesday, only there, and today it's raining upstairs.\n\nYou wade in. There's a puddle on the kitchen floor, and {who}'s umbrella standing in it, open, going slowly round. When you put your hand in the puddle, there isn't a bottom.",
	give = { "Throw your lunch in the puddle. All of it", "Heh. It burps, and there's {who}. It'll be bigger at its den." },
	ahead = { "A yellow coat goes bouncing out of the far door. Something under it says \"LET ME OUT\" and something else says \"Heh.\"", "It's stopped to jump in a puddle. Twice. {who} has got one boot out of the pocket." },
	free = "Don't. Don't ask. It's warm in there and I don't want to talk about it.",
	lost = "The rain stopped as you came in. There was one puddle left, drying up from the edges, with {who}'s umbrella on it, and you got to it too late, and it was only a puddle.",
	den = { "The Forecast", "\"Sunny everywhere,\" says the radio, \"except for one Gate at the old swimming pool, where it's been raining for, let me see. That can't be right.\"\n\nHeh, says the radio.", place = "The Pool" },
	heap = "Under the diving board are nine hundred umbrellas, and {thing}, bone dry.",
	ended = "The sun shines in the old swimming pool now. The children say it's no fun any more. You haven't told them.",
	freed = "\"Go on, then,\" you said, and it did, in one jump, through the roof. When it rains and somebody laughs outside, you leave a coat out.",
	weapon = { id = "ga_downpour", name = "Downpour", family = "spear", element = "frost", desc = "Its best umbrella, shut. Shake it once before you use it." },
	trophy = { name = "A yellow raincoat, size nine", desc = "Size nine houses. It takes up one wall. It's never quite dry." },
}
T.nobody = {
	title = "A Challenge, in Good Handwriting",
	text = "\"Hunter. You fight as if nobody were depending on you. I have borrowed {who}, who is well, and has been given a chair. The clock is running. I do not wish to win this. Come faster than you think you can. Sir Nobody.\"\n\nHe has put {who}'s glasses on top of the letter, folded, so they wouldn't get scratched.",
	give = { "Write back: \"I yield\"", "He keeps his word and lets {who} go. He'll be harder on you at his den." },
	ahead = { "\"Too slow,\" says the armor in the doorway, and picks up the chair with {who} in it, and goes.", "\"Better.\" He's holding a watch he can't have any hands for." },
	free = "He told me your whole last fight, move by move. He's so PROUD of you.",
	lost = "The chair was empty, and the hourglass, and the armor was on its knees. \"I turned my back,\" he said. \"There were others in here. I was listening for you.\" He never forgave himself. Neither did you.",
	den = { "The Last Lesson", "He's waiting outside your door at sunrise. He salutes. He has polished himself, and there's a flower stuck in the crack in his chest.\n\n\"My house,\" he says. \"No clock. Nobody in a chair. I would like to find out.\"", place = "The House of Nobody" },
	heap = "On a cushion, under glass, is {thing}. The card says: \"First lesson.\"",
	ended = "You stood his sword up on the hill, and the armor beside it. On clear mornings it looks as if somebody's about to say something.",
	freed = "You put your sword away. \"That,\" he said, \"was the last lesson,\" and walked down the road with a lighter step than you'd think armor could have.",
	weapon = { id = "ga_again", name = "Again", family = "greatsword", element = "none", desc = "His sword. It never touched anything it didn't mean to. Say the word before you swing it." },
	trophy = { name = "An empty suit of armor", desc = "It stands a bit straighter after you've trained." },
}
T.tumbledown = {
	title = "Dancing Partner",
	text = "{who} rings you from a phone box, out of breath. \"I can't stop,\" they say. \"My feet. I can't stop, there's this string on my wrist, and it goes up, and there's nobody...\"\n\nSomebody sings on the other end. \"One for sorrow, two for fun, Tom needs partners! Tom's got one!\"",
	give = { "Tie the string to your own wrist", "It lets go of {who}. One string on you, at his den." },
	ahead = { "They go past the end of the hall, spinning. {who} is a good dancer. They look terrified.", "\"Left foot! Right foot! Other left!\" {who} has kicked him in the shin. He sings louder." },
	free = "Cut it cut it cut it. Oh. Oh, I can sit down. I love sitting down.",
	lost = "The music stopped when you came in. There were two puppets on the floor, with their strings cut. One of them was wearing {who}'s shoes. The other one was crying.",
	den = { "Tonight Only", "Posters, all over your street, all drawn by the same bad hand. TUMBLEDOWN TOM AND FRIENDS! TONIGHT ONLY! AGAIN!\n\nEvery poster has a different drawing of you on it. In all of them somebody has drawn strings.", place = "The Puppet Shelf" },
	heap = "On the shelf there's a small wooden you, not finished. It's holding {thing}.",
	ended = "He's on the shelf now, with his friends. When there's a wind they all move a little. It's never on the beat.",
	freed = "\"Off you go, then,\" you said. He went dancing over the bridge in the rain, all wrong, and by the end of it six people were dancing behind him, because they wanted to.",
	weapon = { id = "ga_offbeat", name = "Off the Beat", family = "flail", element = "none", desc = "His cut strings, with a wooden hand on the end. It never lands when they think it will." },
	trophy = { name = "Tom's paper crown", desc = "It falls off if you stand still. You've noticed people don't, near it." },
}
T.nib = {
	title = "KING NIB HAS A HOSTAGE",
	text = "It's painted on the side of a bus. KING NIB HAS A HOSTAGE. IT IS {who}. COME AND BE SCARED. NIB. And then, smaller: PLEASE.\n\n{who} is really gone. So is the bus stop. The policeman says he saw a goblin, about so high, no, taller than that, he says. No. Taller.",
	give = { "Send a letter that calls him Your Majesty", "He's so pleased he forgets about {who}. He'll be even bigger at his den." },
	ahead = { "\"They're COMING! They're coming to fight ME!\" He's carrying {who} like a trophy, over his head, and he's bumping them on every door.", "\"Is he big?\" you hear him ask. \"He's quite big,\" says {who}. \"Say it LOUDER!\"" },
	free = "He gave me a medal. It's a jar lid. I'm keeping it.",
	lost = "He had built a throne out of the bus stop, too high, and he'd put {who} next to it, and it fell. \"I wanted you to SEE,\" he said. He was very small, right then.",
	den = { "By Order of the King", "All the pots are gone. Yours, the neighbors', the school kitchen's. In every kitchen there's a note: TAXES.\n\nThe Gate at the end of the market has a carpet running out of it. It's made of doormats. WELCOME, they say, forty times.", place = "The Kingdom of Nib" },
	heap = "The Royal Treasure: pots, lids, one shoe, and on a velvet cushion {thing}.",
	ended = "The goblins still have a king's day, once a year. They all stand on something high. They asked you to come.",
	freed = "\"You're letting me GO?\" He stood there. \"Because I'm scary?\" \"Yes,\" you said. He's been good for a whole year now. He's told everyone he let YOU go.",
	weapon = { id = "ga_ladle", name = "The Royal Ladle", family = "mace", element = "none", desc = "It has been a scepter for longer than it was a spoon. You try telling him." },
	trophy = { name = "The crown of King Nib", desc = "It used to be a chandelier. Some of the lights still work." },
}
T.sunday = {
	title = "It's in {who}'s Bed",
	text = "\"There's a bear in my bed,\" says {who}, on the phone, whispering. \"It's too big for the bed. It's too big for the ROOM. It's got my pillow. It's got my arm. It thinks I'm a...\"\n\nA very long yawn. Then nothing but snoring, and the snoring gets further away.",
	give = { "Bring it your own bed. All of it", "It rolls over, and {who} rolls out. It'll be well rested at its den." },
	ahead = { "It's walking in its sleep, right through the wall, with {who} under one arm like a toy.", "{who} is singing to it. The wrong song: it's a marching song. It's walking faster." },
	free = "My arm's gone to sleep. Everything's gone to sleep. Can we go somewhere loud?",
	lost = "It had curled up with {who} in the middle of it, and shut the Gate behind it like a door, and the Gate closed. Somewhere it's still warm in there. They'll wake up in a hundred years. You won't be there.",
	den = { "Do Not Disturb", "There's a hill in the park this morning, in a striped nightcap, with a clock on its back that's going to go off at noon.\n\nIt's eleven. The mayor has asked everybody to walk on their toes. Everybody is looking at you.", place = "The Bedroom" },
	heap = "Forty pillows. {thing} is under the last one, and it's been drooled on.",
	ended = "The park has a new hill with grass on it. Children roll down it on Sundays. You still walk past it on your toes.",
	freed = "You picked up the clock and carried it a very long way off before it rang. Every Sunday since then, the whole city sleeps in.",
	weapon = { id = "ga_wakeup", name = "The Wake-Up Call", family = "hammer", element = "none", desc = "The clock off its back, on a bedpost. It goes off when it lands." },
	trophy = { name = "A quilt for a very big bed", desc = "You've never slept so well, or so late." },
}
return T
