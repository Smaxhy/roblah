--[[
	WHAT YOU DID, AND WHO YOU ARE, IN A MAIN STORY (BitLeveling, ORIGINAL GAME CONTENT). The stories
	are told in MainData_*; this is laid over them (MainDeck), beat by beat:

		because   { { "f", line, help? }, ... } the first thing you did that fits is said first, on the
		          card and on the way into the Gate, with the age you did it at ({at}: "at nineteen").
		          help: that Gate goes a little better for it (a guard, or Mana, MainStories.edge)
		class     { healer = { label, log, effects, hint? }, ... } the way only your class has: every
		          story has one beat where each of the six has their own, and no fight in it
		lo, hi    the same beat for an E or D rank, and for an A or S rank: { text, choice, drop = the plain
		          answer it takes the place of }. Nobody
		          minds what they say in front of an E rank. Nobody tells an S rank anything
		why       { ending = "you ..." } what a door that end leaves says for itself, after "Because"
]]

return {
	lamps = {
		["2"] = {
			lo = {
				drop = 2,
				text = "Nobody lowers their voice for a rank like yours. 'He wants them worried by spring,' says a man in Mr Pyo's hall, to another man. 'All it takes is a coat.' Then Mr Pyo pours you tea, and slides you a thin envelope. 'You've got a coat,' he says. 'Walk down Lamp Street. Look worried.'",
				choice = { "Leave it, and repeat what you heard", "You told Oksun, word for word, with the voices. By Sunday the whole street knew it was a coat they were meant to be scared of. A boy came to look at yours, and was disappointed.", { way = "w1", charisma = 1, f = "refused" }, "They said it in front of you." },
			},
			hi = {
				drop = 2,
				text = "Everyone stands up when you come in. Mr Pyo has tea, a thick envelope, and a key. 'Number 30,' he says. 'A house. People would feel so safe.' He asks you to walk down Lamp Street and look worried, as if it were nothing. Behind him, nobody will meet your eye.",
				choice = { "Ask the girl with the tea what's wrong", "She looked behind her. 'Nobody'll tell you,' she whispered. 'They're scared of you. He's buying the street, and you're how.' You left the key in the sugar. You've asked the person with the tea ever since.", { way = "h1", intelligence = 1, f = "refused" }, "Nobody tells you things any more." },
			},
		},
		["3"] = { because = {
			{ "walked", "You walked here for Mr Pyo's money {at}. Two shops see you now, and close." },
			{ "fooled", "There's a new ladder. You bought it {at}, with Mr Pyo's own money.", true },
			{ "refused", "You sent Mr Pyo's envelope back {at}. The whole street's heard.", true },
		} },
		["5"] = { because = {
			{ "news", "You put his name on every screen {at}." },
			{ "right", "You sent Junho to all forty-one doors {at}. One of them was this one." },
			{ "told", "You told Oksun about the letters {at}. She told everyone else." },
		} },
		["6"] = {
			because = {
				{ "walked", "You walked here looking worried {at}, for money. Tonight it's dark, and nobody comes out." },
				{ "fooled", "You gave them his money for bulbs {at}. Every lamp's on, and forty shops are out with buckets.", true },
				{ "refused", "You wouldn't take his money {at}. Every lamp's on, and forty shops are out with buckets.", true },
			},
			class = {
				fighter = { "Kick the door off its hinges", "It was a very old door, and a very good kick. You came out with Mr Pyo under one arm and the door under the other. He asked if he could keep the door, too.", { strength = 1, f = "saved" } },
				tanker = { "Hold the front of the house up", "You put your back to the wall of number 12 and said, 'Go on, then.' He came down at his own pace, with the lamp. The house waited until he was out. So did you.", { strength = 1, f = "saved" } },
				mage = { "Float them down. Him and the lamp.", "The lamp came first, turning slowly, lit for the first time in years. Then Mr Pyo, holding his hat on. Forty shops clapped. He took a bow, by accident, upside down.", { intelligence = 1, f = "saved" } },
				assassin = { "Up the drainpipe, in the dark", "You were in at the window before he'd found his glasses. 'Which one's the lamp?' you said. He screamed. He tells that part himself now, and he does your voice.", { agility = 1, f = "saved" } },
				ranger = { "Put a rope through the window", "One arrow, one rope, straight through the frame. He slid down it past his own front door, in the good shoes, saying 'Oh. Oh. Oh.' The baker caught him. The baker's still talking about it.", { agility = 1, f = "saved" } },
				healer = { "Go in, and keep him breathing", "The stairs were all smoke. You found him by his cough, and got the two of you down four flights on one good breath. He wouldn't let go of your sleeve. He wouldn't let go of the lamp, either.", { intelligence = 1, f = "saved" } },
			},
		},
		["7"] = { because = {
			{ "walked", "You frightened these people for money {at}. They've left you a stool all the same, by the door." },
			{ "news", "You put Junho on every screen {at}. He's at the back, with his hood up." },
			{ "asked_in", "You asked Mr Pyo to come {at}. He's here, with his hat on his knees." },
			{ "lit", "You lit the first of them {at}." },
		} },
		why = { street = "you held Oksun's ladder", owner = "you bought the street", junho = "you let Junho put it right" },
	},

	names = {
		["2"] = {
			lo = {
				drop = 1,
				text = "Deputy Moon doesn't look round. He thinks you've come about the light. 'Eleven in, ten out,' he says, to the window. 'And every spring I sign it.' Then he sees your badge, and how low it is, and goes red. 'We don't know what became of the eleventh,' he says. 'That's all it is.'",
				choice = { "Mend the light. Slowly.", "You changed the bulb. You took a very long time about it. The file was open on his desk, and he didn't close it, and he didn't look at you, and he didn't look at it.", { way = "w1", intelligence = 1, f = "file" }, "Nobody minds you." },
			},
			hi = {
				drop = 1,
				text = "Everybody stands up. There's a speech. There's a post for you with a window and a car, and your name's on the door already. 'There were ten,' says Deputy Moon, before you've asked him anything. Nobody else in the room will look at you.",
				choice = { "Ask the boy who brings the tea", "He looked behind him, twice. 'People don't tell you things, do they?' he said. 'It's page nine. Somebody took out page nine.' He'd worked there two years. No one had ever asked him anything but milk.", { way = "h1", charisma = 1, f = "file" }, "They're all afraid to say." },
			},
		},
		["3"] = { because = {
			{ "post", "You shook Moon's hand and took his post {at}. She hasn't said a word about it." },
			{ "bucket", "You kept her brother's name up till ten past nine once, {at}.", true },
			{ "phone", "You asked to see his message {at}. She's still got it in the sandwich bag.", true },
		} },
		["5"] = { because = {
			{ "moon", "You told him about the nineteen days {at}. He hasn't slept since." },
			{ "truth", "You told Suyeon about the knock {at}. She hasn't told him she knows." },
			{ "kind", "You told Suyeon he didn't suffer {at}. Moon knows that you know better." },
		} },
		["6"] = {
			because = {
				{ "post", "He gave you that post {at}, to keep you quiet. Neither of you says so." },
				{ "bucket_gone", "You sat up all night with him {at}. He goes in front of you, so you won't have to.", true },
				{ "hard", "You said the thing about walking past her {at}. He's been walking here every night since." },
			},
			class = {
				fighter = { "Untie the rope, and finish it", "You undid his knot and opened the far door, and dealt with what he'd been keeping in. It took you an hour. It had taken him nineteen days, with a rope. 'He was holding it shut,' said Moon.", { strength = 1, f = "held" } },
				tanker = { "Hold the door, where he held it", "You put your back to the far door while Moon read the room. There were two dips in the stone, where his heels had been. Yours fitted. 'He wasn't getting out,' said Moon. 'He was holding it shut.'", { strength = 1, f = "held" } },
				mage = { "Light up the whole wall", "It wasn't only days on it. It was who he'd shut it for. SCHOOL, it said. SCHOOL. SCHOOL. All the way down to the floor. 'He knew,' said Moon. 'He was holding it shut, and he knew.'", { intelligence = 1, f = "held" } },
				assassin = { "Go ahead of them, quietly", "You went past all of it like a draught, and sat down where he'd sat. He'd had his back to the way out. You told Moon yourself. 'He wasn't trying to leave. He was holding it shut.'", { agility = 1, f = "held" } },
				ranger = { "Read the floor", "Eleven pairs of boots in. Ten stop. One goes on, to the far door, and turns round, and digs its heels in. 'He wasn't trying to get out,' you told Moon. 'Look at his feet. He was holding it shut.'", { agility = 1, f = "held" } },
				healer = { "Stay with Moon. It's him who's hurt.", "Moon stopped at the second door and couldn't go on. You sat him down, and you both counted, out loud, up to nineteen. Then he got up. He saw the rope first. 'He was holding it shut,' he said.", { charisma = 1, f = "held" } },
			},
		},
		["7"] = { because = {
			{ "post", "You took a post {at}, not to ask. She knows. She's asking you anyway." },
			{ "kind", "You told her he didn't suffer {at}. She never said she knew better." },
			{ "truth", "You told her all of it {at}, the knock too. She thanked you." },
			{ "moon", "You went to Moon first {at}. He came to her himself, the week after." },
		} },
		why = { truth = "you had all of it cut in the stone", rule = "you got them the Cha rule", ten = "you told her to let go" },
	},

	hours = {
		["3"] = {
			because = {
				{ "lied", "You told Inspector Nam you'd never been here {at}. You still have the other sock." },
				{ "spring", "You signed Nam's book {at}. If anyone in that chair dies, it's your name.", true },
				{ "bold", "You told Nam to arrest you {at}. She sent soup.", true },
			},
			class = {
				fighter = { "Go in with a spade, and no fuss", "You dug up the whole bed, roots and all, and carried it out on your shoulder. 'I said a plant,' said Dr Ko. All six were well by Thursday. There's a blue thing growing behind the dryers now.", { strength = 1, f = "cured" } },
				tanker = { "Let it chase you while she picks", "Dr Ko picked, in her apron, taking her time. You ran round and round the greenhouse with the Gardener behind you. 'One more row,' she kept saying. All six were well by Thursday.", { strength = 1, f = "cured" } },
				mage = { "Grow it here, in a sink", "One seed out of an old porter's boot, a sink, and your hands round it all night. By morning you couldn't shut the door for leaves. All six were well by Thursday. The sink's never been the same.", { intelligence = 1, f = "cured" } },
				assassin = { "In and out before it looks up", "It took you four minutes. The Gardener never knew. You'd even raked the bed over. All six were well by Thursday, and Dr Ko said it was the best-picked plant she'd ever had.", { agility = 1, f = "cured" } },
				ranger = { "Follow your nose", "Feet, she'd said, so you followed feet. It grew in a ditch nobody was guarding, right by the way in. You'd picked it by lunch. All six were well by Thursday.", { agility = 1, f = "cured" } },
				healer = { "Sit up with all six yourself", "You had no plant. You had your two hands, and six chairs in a ring. You went round it for three nights, and wouldn't let one of them slip. On Thursday they all asked for breakfast. Dr Ko put a coat over you.", { charisma = 1, f = "cured" } },
			},
		},
		["5"] = { because = {
			{ "spring", "You signed your name for this place {at}. Till spring, you said." },
			{ "lied", "You lied to her about this place {at}. She's brought your sock back." },
			{ "bold", "You told her to arrest you too {at}. She's remembered that." },
		} },
		["6"] = { because = {
			{ "gave", "You told Nam where the door was {at}. She's here because of you. So is her torch.", true },
			{ "blame", "You said it was all you {at}. Nam believed the part where you'd stay.", true },
			{ "exam", "You asked Nam for an exam {at}. Dr Ko's got the book in her apron.", true },
		} },
		["7"] = { because = {
			{ "study", "You gave her a big old book {at}. It's under her arm. It's lost its cover." },
			{ "gave", "You told Inspector Nam about the door {at}. Dr Ko knows. She's still asking you." },
			{ "stop", "You told her to stop {at}. She's never brought it up." },
			{ "kept", "You hung that certificate back up {at}. It's gone now. There's only the nail." },
		} },
		why = { nurse = "you handed her the book", blank = "you left it blank" },
	},

	door = {
		["3"] = { because = {
			{ "promised", "You said you'd find out who shut it, {at}. You haven't said anything since." },
			{ "hid", "You guessed who shut it, {at}. You haven't said so." },
		} },
		["5"] = { because = {
			{ "told", "{lsRival} has known who shut it since you were {years}. And came anyway.", true },
			{ "kept", "You've kept it from {lsRival} since you were {years}. {lsRival} came anyway." },
		} },
		["6"] = { because = {
			{ "both", "You went through that door for {lsRival} {at}." },
			{ "shut", "You shut that door {at}. It took nine turns." },
		} },
		["7"] = { because = {
			{ "shut", "You shut it on {lsRival} {at}, and {lsRival} walked home." },
			{ "kept", "You've known who shut it since you were {years}. You've never said." },
			{ "both", "You pulled that door shut together {at}." },
		} },
		why = { words = "you went through that door", names = "you put both names up", late = "you told it so late" },
	},
	-- ── MainData_2 ──
	shift = {
		["3"] = { because = {
			{ "box", "You took the shoe box home {at}. {lsRival}'s been to look at your kitchen table since." },
			{ "keepit", "You told {lsRival} to keep the box {at}." },
		} },
		["5"] = { because = {
			{ "leaf", "You gave {lsRival} the paper leaf {at}. It's in {lsRival}'s wallet tonight.", true },
			{ "soup", "You've been going for soup since you were {years}.", true },
			{ "accident", "You told {lsRival} it was an accident {at}. Neither of you's said the word since." },
		} },
		["6"] = { because = {
			{ "swapped", "You did somebody's Thursday {at}. The tree sends you a card every year." },
			{ "noswap", "You said no swaps {at}. A tree fell over on a stage, and nobody you know saw it." },
		} },
		["7"] = { because = {
			{ "noswap", "You said no swaps {at}. {lsRival} said, 'I'd have done the same.'" },
			{ "jar", "You put the envelope money in a jar {at}. It's never been empty." },
			{ "boat", "You bought a boat with it {at}. It's sunk again." },
		} },
		why = { bench = "you took somebody's Thursday", rule = "you said no swaps, and meant it" },
	},
	coat = {
		["3"] = { because = {
			{ "bought", "You bought that little coat {at}. You've got it in your bag." },
			{ "knows", "You guessed who was on the stamp {at}. {lsRival} let you." },
		} },
		["5"] = { because = {
			{ "told", "You told {lsRival} the truth about the stamp {at}. {lsRival} laughed for a week.", true },
			{ "bora", "You asked about the other door {at}. You know to look for a bolt.", true },
			{ "allsame", "You said it still counted, {at}. {lsRival} doesn't know the rest." },
		} },
		["6"] = { because = {
			{ "both", "You two carried a child each out of Paper Street {at}, and went home by the bins." },
		} },
		["7"] = { because = {
			{ "told", "You told {lsRival} about the anger {at}. It's been a joke between you since." },
			{ "shoe", "You rang the dentist {at}. She'd kept the other shoe." },
			{ "stamp", "You dropped {lsRival} twice {at}, for a stamp." },
		} },
		why = { ["else"] = "you told the truth about a stamp", two = "you had it say two" },
	},
	may = {
		["2"] = {
			lo = { drop = 1,
				text = "'They've sent me an E or a D, then,' says Captain Ryeo, without looking up. She's got a map with a school on it. She talks to you as people talk to the cat. 'It'll open one May and not shut. I'll have to close it on his sister. I haven't told anyone that. I don't know why I'm telling you.'",
				choice = { "'Because I won't pass it on'", "'No,' she says. 'You won't, will you.' She looks at you properly, for the first time. 'One May,' she says. 'Then I push the lever.'", { way = "h1", f = "one" }, "She'd never say it to an S rank." },
			},
			hi = { drop = 1,
				text = "Captain Ryeo stands up straight. She's got a map with a school on it, and a speech. 'My guild will collapse it next May. It's all in hand.' She says it to your collar. Everyone in the room says it's all in hand. You've noticed that people only say that to you.",
				choice = { "Send everyone else out. Ask again.", "It took her a minute. 'It's not in hand,' says Captain Ryeo. 'His sister's in there. I'd be shutting it on her.' She sits down. 'Give it one May,' you say. She nods, and keeps nodding.", { way = "w1", f = "one" }, "Nobody brings you bad news." },
			},
		},
		["3"] = { because = {
			{ "tea", "You drank his tea {at}. He's brought yours in a cup of its own.", true },
			{ "watch", "You put your hand in there {at}. Your watch has never been right." },
		} },
		["5"] = { because = {
			{ "sleeve", "You pulled at her {at}, and got a sleeve. The guild calls it evidence." },
			{ "toldher", "You told her everything {at}. She knows he's waited. She's waiting back." },
			{ "lethim", "You let him tell her {at}, and he didn't. She still thinks it's Tuesday." },
		} },
		["6"] = {
			because = {
				{ "toldher", "You told her how long he'd waited {at}. She's standing by the door.", true },
				{ "sleeve", "You tore her sleeve off {at}. She's keeping well back." },
				{ "askseo", "You asked him what he wanted {at}. That's why he's wearing a tie.", true },
			},
			class = {
				fighter = { "Hit the clock", "There was one clock that didn't tick with the others. You hit it as hard as you've ever hit anything, and all the rest began to go. A bus came round the corner. You ran.", { strength = 1, f = "broke" } },
				tanker = { "Stand in the doorway. Don't let it shut.", "It didn't shut. It wanted to, very much. It closed on you like a lift, over and over, while they ran down the wet street behind you. You've still got a straight line down each arm.", { strength = 1, f = "broke" } },
				mage = { "Give it back its nineteen years", "You put your hand on the nearest clock, and let them all through at once. Nineteen winters went past your ears. Then it was five past four, and the rain stopped, and somebody was running.", { intelligence = 1, f = "broke" } },
				assassin = { "Catch the bus before it's late", "You found it in a side street, asleep, with something curled round its wheels. You drove it to the stop yourself, one minute early. That was all that street had ever needed. The clocks all ticked.", { agility = 1, f = "broke" } },
				ranger = { "One shot, at the stopped clock", "It was a long way off, in the rain, and the size of a plate. You breathed out. All down the street the hands began to move, and you could hear two people running.", { agility = 1, f = "broke" } },
				healer = { "Find the pulse in it", "It had one, very slow: a beat every four minutes. You put your hand flat on the wet road and brought it up, gently, the way you'd bring up a child's. It woke. It let go of everybody.", { intelligence = 1, f = "broke" } },
			},
		},
		["7"] = { because = {
			{ "toldher", "You told her everything {at}, in four minutes, at a bus stop." },
			{ "lethim", "You let him tell her {at}. He said the bus was late." },
			{ "sleeve", "You tried to pull her out {at}, and it was a sleeve." },
		} },
		why = { out = "you told her he was waiting", she = "you told her how long he'd waited" },
	},
	class = {
		["2"] = {
			lo = { drop = 1,
				text = "Examiner Ha looks at your badge. 'I passed you,' she says. 'You were nearly a no.' She lines up her stamps. 'I failed those five because they'd die. I passed one, once. A nice boy. He'd tried so hard.' PASS has dust on it. 'You'd know what it's like, to be nearly a no.'",
				choice = { "'Then come and see what a nearly can do'", "She came, and stood at the back for an hour. You showed them the thing you do because you aren't strong. All five could do it by the end. 'Hm,' said Examiner Ha, and wrote it down, and underlined it.", { way = "w1", f = "watch" }, "They're like you were." },
			},
			hi = { drop = 1,
				text = "Examiner Ha has never had one of the strongest Hunters in the city in her office. She's hidden the other stamp. 'Of course, if you'd like them passed,' she says, and stops. She's gone white. 'I passed one because I was asked to, once. A nice boy.'",
				choice = { "'I'd like them tested. Come and watch.'", "She breathed out. She came, and stood at the back, and one twin hit the other with a door. 'Hm,' said Examiner Ha. She's told people since that you're the only one who ever asked her to be harder.", { way = "w1", f = "watch" }, "She'd pass them, if you said so." },
			},
		},
		["3"] = { because = {
			{ "yes", "You asked what time they started, {at}. They've started without you." },
			{ "why", "The baker told you {at} why he keeps trying. It was next door.", true },
		} },
		["5"] = { because = {
			{ "paper", "You took an exam paper off her desk {at}. It's still in your bag." },
			{ "name", "You asked her for the boy's name {at}. It's written on her cuff now." },
			{ "watch", "You had her come and watch {at}. She's been back eleven times. She thinks nobody's seen." },
		} },
		["6"] = {
			because = {
				{ "mop", "You did the mopping {at}, so that she could teach. They all stand the way she does.", true },
				{ "report", "You reported her {at}, because it's the rule. She's come back anyway, with the mop." },
				{ "team", "You asked her why, {at}. She said: because they do.", true },
			},
			class = {
				fighter = { "Show them. Once. Slowly.", "You hit it once, slowly, so they could see where your feet went. Then you stood back with your arms folded. Five people hit it in the same place, one after another, with their feet right.", { strength = 1, f = "passed" } },
				tanker = { "Stand behind them. Just stand.", "You didn't lift a finger. You stood where they could feel you, at their backs, like a wall in a warm room. None of them looked round. None of them needed to. All five did it.", { willpower = 1, f = "passed" } },
				mage = { "Keep the lights on, and your mouth shut", "You lit every corner, and bit your tongue till it bled. The baker saw the crack in it first. 'There!' he said. It's the best word anybody's ever said in Room Nine.", { intelligence = 1, f = "passed" } },
				assassin = { "Go in first, and move the furniture", "Nobody knows you were there. Somebody'd put a table just where the baker would want one, and a cushion just where the man who faints would. The old lady looked at the cushion, and winked at the dark.", { agility = 1, f = "passed" } },
				ranger = { "Call it from the roof", "'Left! Behind! Twins, DUCK!' You saw the whole of it from up there, small and clear. You never let go of the string. They came out in the right order, and you came down off the roof with your legs shaking.", { agility = 1, f = "passed" } },
				healer = { "Teach the one who faints to fix the rest", "He'd fainted four times by the second room. Each time he got up, he'd noticed something. By the end he was doing the bandages, pale green, perfectly. He's never failed anyone. He still faints.", { charisma = 1, f = "passed" } },
			},
		},
		["7"] = { because = {
			{ "paper", "You took an exam paper {at}. Nobody's ever said a word about it." },
			{ "ha", "You asked her to come in with you {at}. She's still got the boots on." },
			{ "sure", "You told her you'd all come back out, {at}. It's on her cuff." },
		} },
		why = { team = "you taught Room Nine", school = "you taught the class nobody wanted", home = "you taught the baker" },
	},

	-- ── MainData_3 ──
	bus = {
		["3"] = { because = {
			{ "walked", "You walked home with {lsRival} {at}, two hours, by the short cuts.", true },
			{ "cold", "You got on that bus without {lsRival} {at}. {lsRival} got smaller in the back window." },
		} },
		["5"] = { because = {
			{ "told", "You told {lsRival} whose voice it was {at}. {lsRival}'s been counting seats out loud all night.", true },
			{ "burned", "You burned the ticket {at}. {lsRival}'s still looking at you." },
			{ "driver", "You said anybody would have said it, {at}. The driver wouldn't." },
		} },
		["6"] = { because = {
			{ "room", "You said there was room {at}." },
			{ "full", "You said it was full {at}. You said it just like that." },
		} },
		["7"] = { because = {
			{ "burned", "You burned a bus ticket {at}. You've never said." },
			{ "full", "You said it was full {at}. They were all right. {lsRival} drove back up to be sure." },
			{ "doors", "You've done the doors on this bus since you were {years}." },
			{ "founddriver", "You found the driver who asked {at}. He got his ride." },
		} },
		why = { room = "you said there was room", four = "you told {lsRival} whose voice it was" },
	},
	fake = {
		["2"] = {
			lo = { drop = 2,
				text = "Miss Song sells them off a barrow, to people with holes in their shoes. She looks at yours. 'For you, half,' she says. 'A real one's three months' wages. Mine break one time in forty. A kitchen knife breaks the lot of them.' She gives you a sweet. 'You'd have bought one, once. You know you would.'",
				choice = { "'I did buy one, once'", "She stops smiling. 'Did it hold?' It did. 'I always want to know,' says Miss Song. 'Nobody ever comes back to say.' She looks at the barrow. 'I check them. I check every night. I can't find the one.'", { way = "w1", f = "forty" }, "She talks to you like one of hers." },
			},
			hi = { drop = 2,
				text = "Everyone at the barrow has gone quiet. It's you they've gone quiet at. Miss Song sells swords to people with holes in their shoes, and yours have never had one. 'You'll not have heard,' she says. 'What a sword costs. What they go in with, if they can't get one. Nobody'll have told you.'",
				choice = { "'Tell me'", "'One in forty of mine breaks,' says Miss Song. 'A kitchen knife breaks forty in forty.' It took her ten minutes, and nobody in that queue looked at you. You'd been a Hunter all those years, and it was the first you'd heard.", { way = "w1", f = "forty" }, "Nobody ever told you that." },
			},
		},
		["3"] = { because = {
			{ "share", "You took a share to keep quiet {at}. Two of the six swords are already in pieces." },
			{ "tipped", "You tipped her barrow over {at}. The other teams are in there with kitchen knives." },
			{ "forty", "You asked her which one in forty, {at}. She's marked the ones she isn't sure of.", true },
		} },
		["5"] = { because = {
			{ "police", "You said two people were in hospital, {at}. Yul went to the police in a clean shirt." },
			{ "gwak", "You got Yul a place at the forge {at}. Old Gwak's stopped shouting. Nearly." },
			{ "doctor", "You took the little one to a doctor {at}. It was only the damp." },
		} },
		["6"] = {
			because = {
				{ "share", "You were paid not to notice {at}. You're holding one of them now." },
				{ "gwak", "You got Yul a place at the forge {at}. It's Yul's best join you've got in your hand.", true },
				{ "doctor", "You carried a small somebody to the doctor {at}. They've drawn a star on the handle.", true },
			},
			class = {
				fighter = { "Hit it where it's joined", "It was only a thousand bad joins, standing up. You knew what a bad join looks like by now. One tap, and one tap, and one tap. It came down like cutlery. The mended one held.", { strength = 1, f = "held" } },
				tanker = { "Let it break itself on you", "It threw a thousand swords at you, one after another. They all broke. That's what they did, they broke. Yours was the only one that didn't, and you'd only been holding it up to keep the rain off.", { strength = 1, f = "held" } },
				mage = { "Heat it till it runs", "You heated the whole yard until the heap went soft, and then slow, and then flat. The sword in your hand never even got warm. 'That's a good join,' said Old Gwak, into the steam.", { intelligence = 1, f = "held" } },
				assassin = { "Pull out the bottom one", "There's always one everything's leaning on. You walked round it twice, in the dark, and slid it out. The heap said something surprised, and sat down. You used the mended sword to get the lid off your flask.", { agility = 1, f = "held" } },
				ranger = { "Shoot the magnet off the crane", "There was a crane, with a magnet as big as a car. You cut the cable with the first shot. It landed on the heap, and the heap loved it, and wouldn't let go. The mended sword you left stuck in the gate, humming.", { agility = 1, f = "held" } },
				healer = { "Find out what it wants", "It was picking swords up, and trying to fit them together, and dropping them. You sat down and showed it how Yul does it. It did one. It looked at it. Then it lay down, quite slowly, and was only scrap.", { charisma = 1, f = "held" } },
			},
		},
		["7"] = { because = {
			{ "share", "You took her money {at}, to keep quiet about these." },
			{ "lend", "You said lend them {at}. She's done the sum on every tablecloth in the city." },
			{ "mended", "You said it shouldn't be a lie, {at}. It says MENDED on the box." },
		} },
		why = { library = "you told her to lend them", yours = "you put your own name on the stamp", yul = "you gave Yul a chance", bird = "you put the gold bird back" },
	},
	map = {
		["2"] = {
			lo = { drop = 3,
				text = "Mr Do has brought two teas, and one's for you. It's a nice change. 'They didn't think I should bother with a small rank,' he says. 'But you've been in there. There's a seam at the end of that road, as thick as a bus. It'd light the city for a century. No more dead porters. She won't sell it to me. Is she wrong?'",
				choice = { "'Come and ask her. I'll take you.'", "He came, with a cake. You heard shouting, and then you didn't. He came out with pencil on his nose. 'I've been lent a tape measure,' said Mr Do. 'Nobody at work would've dreamed of it.'", { way = "h1", f = "cake" }, "He asked you. Not the big ones." },
			},
			hi = { drop = 3,
				text = "There are six men in suits, and Mr Do, and a very big cheque. 'With your name on it, nobody would argue,' says a suit. It's true. Nobody argues with you. 'A century of light. We only need her last sheet.' Mr Do is at the end of the table. He's drawn a very small doorstep on his pad.",
				choice = { "Take the pad. Ask Mr Do about it.", "'People lived there,' said Mr Do, very quietly, and then a bit louder. The suits looked at the ceiling. You took him to see Nari Eom, with a cake. He came out with pencil on his nose, and hasn't worn the suit since.", { way = "h1", f = "cake" }, "He's the only one who'll tell you." },
			},
		},
		["3"] = { because = {
			{ "hill", "She named a hill after you {at}. It's gone dark first.", true },
			{ "why", "You asked her who lived there {at}. Now somebody's rubbing them out." },
		} },
		["5"] = { because = {
			{ "stole", "You took the last sheet {at}. It's in Daesan's safe. She's never said." },
			{ "went", "You walked to that house with her {at}. You've seen how tall she was at three." },
			{ "toldhim", "You told Mr Do whose house it was {at}. He's folded his plans up small." },
		} },
		["6"] = {
			because = {
				{ "stole", "You took her last sheet {at}. She's drawn another. She holds it so you can see." },
				{ "porters", "You said the porters' names out loud {at}. They're all here, with ropes.", true },
				{ "doorsteps", "You made a whole board take its shoes off {at}. They've come. In socks.", true },
			},
			class = {
				fighter = { "Hold the gate. The garden one.", "You took the garden gate off its post and hit the end of the world with it. It's a good gate. When it was over you hung it back up. It squeaks now. It didn't squeak before.", { strength = 1, f = "edge" } },
				tanker = { "Sit down in the road, and don't move", "It rubs things out. It couldn't rub you out. You sat there with your back to the pear tree, getting rather faint round the edges, and thinking very hard about lunch. It gave up first.", { strength = 1, f = "edge" } },
				mage = { "Draw it back, faster than it goes", "Nari did the hills, and you did the sky. You'd no idea you could draw. It rubbed, and you drew, until it ran out of rubber. There's a cloud in there shaped like a duck. That was you.", { intelligence = 1, f = "edge" } },
				assassin = { "Take its rubber", "You came up behind it, and it was only somebody tidying, with a grey thing in one hand. You took the grey thing. It looked at its hand. You've got it on your desk. You use it for sums.", { agility = 1, f = "edge" } },
				ranger = { "Follow it back to where it started", "It had left a trail: nothing, in a line. You followed the nothing, for a day, to a blank place the size of a room, and shut the door on it. There was a door. You're nearly sure there was a door.", { agility = 1, f = "edge" } },
				healer = { "Hold Nari's hand. She's the map.", "She'd stopped drawing. She'd gone very small, about three. You held her hand and asked her what colour the door was. 'Green,' she said, and it was. 'And the cups?' And there they were.", { charisma = 1, f = "edge" } },
			},
		},
		["7"] = { because = {
			{ "stole", "You took her last sheet {at}. She's asking you all the same." },
			{ "went", "You stood at the gatepost with her {at}. The lamp was on." },
			{ "cake", "You had Mr Do bring cake {at}. He's hardly left." },
			{ "sheet", "You were paid half for that sheet {at}. It's still in the drawer, face down." },
		} },
		why = { light = "you didn't let them move one doorstep", open = "you let everyone in", drill = "you said yes, and they drilled it" },
	},
	carry = {
		["2"] = {
			lo = { drop = 1,
				text = "Mrs Hwang started as a porter. There's a dent in her shoulder. She looks at your badge, and then at your boots. 'You've carried,' she says. 'New rope for every Gate's four months' profit. If I go under they all go under.' She knows all their names. 'Go on. You tell me where I find it.'",
				choice = { "Do the sums with her", "She gave you the books, and a biscuit. It took all night. She's right about the four months. There's also a line that says YACHT. 'It's a small yacht,' said Mrs Hwang. She'd never shown that line to anybody.", { way = "w1", intelligence = 1, f = "books" }, "She thinks you'd understand." },
			},
			hi = { drop = 1,
				text = "Mrs Hwang has put flowers on the desk. 'It's all perfectly safe,' she says. Behind you the porters have stopped talking. When you walked by the rope just now, somebody had hung a flag over the furry part. 'You won't want to see the books,' says Mrs Hwang. 'They're very dull.'",
				choice = { "Move the flag. Then read the books.", "It took all night. New rope's four months' profit: she's right about that. There's also a line that says YACHT. 'Nobody ever asks,' said Mrs Hwang. 'You lot come for the photo.'", { way = "w1", intelligence = 1, f = "books" }, "They've tidied up for you." },
			},
		},
		["3"] = { because = {
			{ "hat", "You put up the posters {at}. The one about ropes is right beside the hole." },
			{ "climbed", "You carried a pack halfway up that rope {at}. You know exactly how it felt.", true },
			{ "sheclimbed", "You got Mrs Hwang up that rope {at}. She said it was a bit furry." },
		} },
		["5"] = { because = {
			{ "sat", "You sat down in the road {at}. You've still got the umbrella." },
			{ "hospital", "You kept the hospital's lights on {at}, with thirty of them." },
			{ "crossed", "You crossed the road {at}. They moved their feet for you." },
		} },
		["6"] = {
			because = {
				{ "crossed", "You crossed their road {at}. They'll carry it without you, if they have to." },
				{ "sat", "You sat in the rain with them {at}. A thousand people know your name.", true },
				{ "hospital", "You carried for the hospital with them {at}. They've left you your place in the line.", true },
			},
			class = {
				fighter = { "Take the biggest piece yourself", "It was the size of a tram. You picked it up. You don't know how. A thousand people had stopped to watch, and the grandmother said, 'Well, don't stand there,' and they all got hold of a corner.", { strength = 1, f = "lifted" } },
				tanker = { "Be the wall. Let them work.", "You stood between it and the line until dawn. It hit you all night. Behind you there was a man calling the step, and it never once missed. Someone had put a flask by your foot.", { strength = 1, f = "lifted" } },
				mage = { "Make it light. All of it. For a minute.", "For one minute, eleven days of crystal weighed as much as washing. A thousand people ran. When it came down again it was in the sea, and you were flat on your back in the road, and somebody'd put a coat under your head.", { intelligence = 1, f = "lifted" } },
				assassin = { "Find what's waking it", "Right at the bottom there was one piece, no bigger than an egg, that hummed. You got to it. You don't talk about how. You walked out with it in your sock, and the whole heap went quiet.", { agility = 1, f = "lifted" } },
				ranger = { "Get the ropes over it. All of them.", "Forty arrows, forty ropes, the good red ones. It was tied down like a tent before it had its other arm out. Then a thousand people carried it off in bits, still arguing with them.", { agility = 1, f = "lifted" } },
				healer = { "Walk the line. Keep them standing.", "You went up and down the line all night, a thousand pairs of hands, and you didn't let one of them drop. Water. Knees. Breathe. By dawn it was only a road. You couldn't close your fingers for a week.", { charisma = 1, f = "lifted" } },
			},
		},
		["7"] = { because = {
			{ "hat", "You took a job from her {at}, to keep them quiet. You've still got the hat." },
			{ "tothem", "You told her to sell it to them {at}. She's been doing the sums on her arm." },
			{ "shesat", "You asked her to come and sit down {at}. She's still got the blanket." },
		} },
		why = { everybody = "you stood in their line", law = "you signed the rope law", poster = "you kept the hat" },
	},
}
