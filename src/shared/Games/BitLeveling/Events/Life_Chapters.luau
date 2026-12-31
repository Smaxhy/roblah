--[[
	THE LIFE'S OWN STORY: THE CHAPTERS (BitLeveling, ORIGINAL GAME CONTENT; LifeStory.luau).
	The scenes every life has, in its own words: a promise in childhood (1), the walk home from
	Rank Day (2), the first day of a grown life (3), the bag by the door (4), the cost (6: one of
	five, picked by what this life has), the long night (7: who comes is who this life helped), and what is left behind (8).
	_h: a licensed Hunter. _c: everyone else. _q: a world that never had Gates.

	What pays off:
		the promise      ls_p_together / ls_p_out / ls_p_street -> {lsPromise} in 6, 7 and 8
		the last pocket  ls_pk_photo / ls_pk_whistle / ls_pk_empty -> a choice in 7, the box in 8
		the rival        Life_Rival -> a choice in 6 and 7
		the family       Life_Family -> the box in 8
		who you helped   Memory -> {lsCrew}: the people who come in 7
]]

local K = require(script.Parent.Parent:WaitForChild("LifeStoryKit"))
local C = require(script.Parent:WaitForChild("Chapter_Kit")) :: any
local card = K.card

local out = {}
local function add(e: any)
	table.insert(out, e)
end

-- ══ 1. SMALL THINGS: the promise (six places it can happen; one a life) ══
local function promise(id: string, art: string, title: string, text: string, logs: { string })
	add(card(id, art, title, text, {
		{ "'We stick together.'", { charisma = 1, setFlags = { "ls_p_together", "ls_promised" }, person = { role = "pal", bond = 15 }, page = "You and {lsPal} promised to stick together.", log = logs[1] } },
		{ "'We get out of here.'", { agility = 1, setFlags = { "ls_p_out", "ls_promised" }, person = { role = "pal", bond = 10 }, page = "You and {lsPal} promised to go a long way from here.", log = logs[2] } },
		{ "'We look after this street.'", { willpower = 1, setFlags = { "ls_p_street", "ls_promised" }, person = { role = "pal", bond = 10 }, page = "You and {lsPal} promised to look after your street.", log = logs[3] } },
	}))
end
promise("ls_promise_1", "rooftop", "The Roof", "The roof is out of bounds, so that's where you and {lsPal} go. You can see all of {district} from up here. 'Let's promise something,' says {lsPal}. 'A real one. Not a birthday one.'", {
	"You shook on it, with spit, and then both wiped your hands on your trousers. It still counts.",
	"{lsPal} pointed at where the road stops. 'That way,' they said. You marked it on the wall with a stone.",
	"You counted the windows with lights on. A hundred and six. 'That's a lot,' said {lsPal}. 'We'd better start.'",
})
promise("ls_promise_2", "bus", "The Bus That Didn't Come", "It's raining sideways and the bus isn't coming. You and {lsPal} share one hood. 'If we're still here when we're old,' says {lsPal}, 'we should promise something first.'", {
	"The hood was too small for two heads. You stayed under it anyway. The bus came. You let it go.",
	"{lsPal} read out every place on the bus map, and you picked the one with the best name.",
	"An old woman had been standing in the rain the whole time. You gave her the hood. That was the first one.",
})
promise("ls_promise_3", "home", "Between Floors", "The lift stops between four and five, with you and {lsPal} in it. Twenty minutes. You've eaten the crisps. 'We should promise something,' says {lsPal}. 'In case we're in here for ever.'", {
	"When the doors opened, half the building was there. You were holding hands. You both said you weren't.",
	"'Somewhere with no lifts,' said {lsPal}. You wrote it on the wall, very small, under the buttons.",
	"You pressed the alarm and asked if anybody else was stuck. Somebody was. You talked to her till the engineer came.",
})
promise("ls_promise_4", "park", "The Highest Swing", "You and {lsPal} are on the swings, going as high as the chains let you. At the top you can see over the wall. 'Whatever you say at the top is a promise,' says {lsPal}. 'That's the rule. I just made it up.'", {
	"You had to say it four times. You were never at the top at the same moment. The fifth time you were.",
	"{lsPal} let go at the top, to show you how far. It was nine feet, and then the nurse. 'Further than that,' they said.",
	"From up there you could see which street light was broken. You told the town office. They said four weeks. You went in every day to ask. It took two.",
})
promise("ls_promise_5", "school", "A Hundred Times", "You're both kept in after school, for laughing. The board says I WILL NOT LAUGH, and you have to write it a hundred times. {lsPal} is at forty. 'Let's promise something better,' they whisper, and turn the paper over.", {
	"You wrote it a hundred times, on the back. The teacher read it, coughed, and said you could both go home early.",
	"{lsPal} drew a map instead. The school was very small on it. So was the town. There was a lot of sea.",
	"You started with the classroom. Every chair up, the board clean. The teacher looked for ten minutes for what was wrong with it.",
})
promise("ls_promise_6", "clinic", "The Same Tree", "You and {lsPal} fell out of the same tree, so you've each got a cast, on the same arm. {lsPal} has a pen. 'It stays on for six weeks,' they say. 'So write something that lasts longer.'", {
	"It went across both casts, half on each. You have to stand side by side to read it. When they came off, you kept both halves.",
	"You drew a road. It goes round your arm and on along {lsPal}'s, and off at the elbow. 'And then?' said the doctor. 'That's the point,' said {lsPal}.",
	"You wrote on everybody's cast in the waiting room, so nobody had an empty one. Eleven people, and a cat.",
})

-- ══ 2. THE ORB: the walk home. {gRank} is yours ══
add(card("ls_walk_high", "street", "The Long Way Home", "The orb gave you {lsRank}. It gave {lsPal} an E. You take the long way home and neither of you says it. At the corner {lsPal} stops. 'So,' they say. 'Who carries whose bag now?'", {
	{ "Carry both bags", { strength = 1, person = { role = "pal", bond = 14 }, page = "The orb gave you more than {lsPal}. You carried both bags home.", log = "'That's not what I meant,' said {lsPal}. But they let you, as far as the bakery. Then they carried both." } },
	{ "'It's only a number.'", { charisma = 1, person = { role = "pal", bond = -4 }, page = "You told {lsPal} the orb was only a number.", log = "'Easy to say with yours,' said {lsPal}. They weren't angry. That was worse. They bought you a bun, to be nice about it." } },
	{ "'I'm scared.'", { willpower = 1, sanity = 2, person = { role = "pal", bond = 18 }, page = "You told {lsPal} the truth about the orb: you were scared.", log = "'Good,' said {lsPal}. 'I thought it was only me.' You sat on the wall until the street lights came on." } },
}, { gate = true }))
add(card("ls_walk_low", "gate_street", "The Car at the Curb", "The orb gave you {lsRank}. It gave {lsPal} a C, and now there's a black car with a guild badge on it. {lsPal} winds down the window. 'Get in,' they say. 'I told them you're with me.'", {
	{ "Get in", { charisma = 1, person = { role = "pal", bond = 12 }, page = "{lsPal} got the better rank, and took you along in the guild's car.", log = "There were tiny bottles of water. You took six. The man in front never said a word to you, and {lsPal} never stopped talking to you." } },
	{ "'Go. Ring me tonight.'", { willpower = 2, person = { role = "pal", bond = 6 }, page = "{lsPal} got the better rank. You waved off the car.", log = "They rang at eight. And at ten. And at ten past ten, to say they'd be asleep soon, probably." } },
	{ "Walk. See if they follow.", { agility = 1, luck = 1, person = { role = "pal", bond = 16 }, page = "{lsPal} got the better rank, and walked home with you anyway.", log = "{lsPal} got out. The two of you walked home, and the big black car came along behind at two miles an hour, like a cow." } },
}, { gate = true }))
add(card("ls_walk_same", "street", "Two Cards the Same", "The orb gave you {lsRank}. It gave {lsPal} exactly the same. You put the two cards side by side on the wall outside. {lsPal} turns theirs over, in case there's something better on the back.", {
	{ "Swap cards", { luck = 1, person = { role = "pal", bond = 14 }, page = "You and {lsPal} got the same rank, and swapped cards.", log = "You've got theirs. They've got yours. It took the Association eleven years to notice." } },
	{ "'First one to go up buys lunch.'", { willpower = 1, person = { role = "pal", bond = 10 }, page = "You and {lsPal} got the same rank, and made it a race.", log = "You wrote it down and both signed it. {lsPal} has kept the paper. They bring it up more than you'd like." } },
	{ "Go and get noodles", { sanity = 3, person = { role = "pal", bond = 12 }, page = "You and {lsPal} got the same rank, and went for noodles.", log = "The cook asked how it went. You held up the cards. She gave you an egg each. 'Same as me,' she said." } },
}, { gate = true }))

-- (each of those three has another way of happening: a life gets one)
add(card("ls_walk_high_2", "park", "Under the Slide", "The orb gave you {lsRank}. It gave {lsPal} an E, and now {lsPal} has vanished. You know where. They're under the slide in the park, where you both used to fit. There isn't really room any more.", {
	{ "Squeeze in", { agility = 1, person = { role = "pal", bond = 16 }, page = "The orb gave you more than {lsPal}. You squeezed in under the slide with them.", log = "Your knees were in their hair. 'You're squashing my career,' said {lsPal}. You laughed so much that the slide rang." } },
	{ "Sit on top, and wait", { willpower = 1, person = { role = "pal", bond = 10 }, page = "The orb gave you more than {lsPal}. You waited on top of the slide until they came out.", log = "It took an hour. It got cold. A hand came up over the edge, holding half a biscuit." } },
	{ "'Do you want mine?'", { charisma = 1, person = { role = "pal", bond = -2 }, page = "You tried to give {lsPal} your rank.", log = "'Don't be stupid,' said {lsPal}. A minute later: 'Can I hold it?' You passed the card down. They kept it until the lights came on." } },
}, { gate = true }))
add(card("ls_walk_low_2", "home", "On the News", "The orb gave you {lsRank}. It gave {lsPal} a C, and there's a TV van outside their building. A reporter asks {lsPal} how it feels. {lsPal} looks past the camera, straight at you, and pulls a face.", {
	{ "Pull a worse one", { charisma = 1, sanity = 1, person = { role = "pal", bond = 14 }, page = "{lsPal} got the better rank, and pulled a face at you on live TV.", log = "They laughed on live TV and couldn't stop. It's still online. It's called 'C-RANK CHILD BREAKS'." } },
	{ "Hold up a sign", { intelligence = 1, person = { role = "pal", bond = 12 }, page = "{lsPal} got the better rank. You held up a sign.", log = "It said YOUR SHOES ARE ON THE WRONG FEET. They weren't. {lsPal} checked anyway, in front of four million people." } },
	{ "Go home by yourself", { willpower = 1, sanity = -2, person = { role = "pal", bond = 2 }, page = "{lsPal} got the better rank. You went home by yourself.", log = "There was a knock at bedtime. {lsPal}, in a jacket with a guild's name on it, three sizes too big. 'You left,' they said." } },
}, { gate = true }))
add(card("ls_walk_same_2", "underpass", "Four for a Coin", "You got {lsRank}, and {lsPal} got exactly the same. {lsPal} drags you into the photo booth at the station. 'For when we're famous,' they say. You've got one coin. That's four pictures.", {
	{ "Look serious in all four", { willpower = 1, person = { role = "pal", bond = 12 }, page = "You and {lsPal} got the same rank, and took four very serious photos.", log = "You look like two people who've lost a cat. {lsPal} has carried theirs in every wallet they've ever owned." } },
	{ "Swap hats every time", { agility = 1, person = { role = "pal", bond = 14 }, page = "You and {lsPal} got the same rank, and swapped hats for the camera.", log = "In the third one, neither of you is in it at all. It's a picture of two hats. It's the best one." } },
	{ "Keep two for later", { luck = 1, person = { role = "pal", bond = 12 }, page = "You and {lsPal} saved two photos for later.", log = "The machine didn't do 'later'. It took a picture of you both arguing about it, and one of the curtain." } },
}, { gate = true }))

-- ══ 3. A DOOR OF YOUR OWN ══
add(card("ls_door_h", "gate_street", "The Yellow Tape", "Your first day with a real crew. The one who runs it is called {lsMentor}, and you aren't going in. {lsMentor} hands you a roll of yellow tape. 'Keep people out of the worst place they've ever wanted to see,' they say. A boy ducks under it. 'My dog's in there,' he says.", {
	{ "'Tell me about the dog.'", { charisma = 1, intelligence = 1, setFlags = { "ls_tape_talk" }, remember = { k = "kind", what = "the boy with the dog", where = "the yellow tape", kid = true }, page = "On your first day you talked a boy out of running into a Gate.", log = "Brown. One ear. Scared of balloons. By the time he'd finished, the dog had come home by itself and was sitting on your foot." } },
	{ "Hold him back, whatever he says", { strength = 1, sanity = -2, setFlags = { "ls_tape_held" }, page = "On your first day you kept a boy away from a Gate. He didn't thank you.", log = "He hit you, not hard, with both hands. {lsMentor} said nothing until he'd gone. 'That's the job,' they said. 'That's all of it.'" } },
	{ "Look for the dog with {lsMentor}", { agility = 1, vitality = -2, setFlags = { "ls_tape_went" }, person = { role = "mentor", bond = 10 }, remember = { k = "kind", what = "the boy with the dog", where = "the yellow tape", kid = true }, page = "On your first day you went into a Gate for a dog.", log = "Four minutes. It was under a bench by the door, being brave. {lsMentor} made you write a report. Under 'casualties' you put 'one sock'." } },
}, { gate = true }))
add(card("ls_door_c", "office", "The First Key", "First week in a real job. {lsMentor} gives you a key. 'If the siren goes, ours is the only door on this street that opens inwards,' they say. 'So everybody comes here. So you can't leave till they're in.'", {
	{ "Practice it in the dark", { agility = 2, setFlags = { "ls_key_dark" }, page = "You learned to open the shelter door in the dark.", log = "Ten seconds, eyes shut. {lsMentor} timed it with an egg timer. 'Eight would be nice,' they said." } },
	{ "Ask about the last time", { intelligence = 2, sanity = -2, setFlags = { "ls_key_asked" }, person = { role = "mentor", bond = 8 }, page = "You asked {lsMentor} about the last time the siren went.", log = "'Sixty-one,' said {lsMentor}. 'I counted them in. I should have counted sixty-two.' They showed you the hook where the key lives." } },
	{ "Paint the door red", { charisma = 2, setFlags = { "ls_key_red" }, page = "You painted the shelter door red, so people could find it.", log = "The boss was furious. Then a lost child walked straight to it, because it was red. It's stayed red." } },
}, { gate = true }))
add(card("ls_door_h_2", "gate_street", "The Bucket", "Your first day with a real crew. The one who runs it is called {lsMentor}, and you aren't going in. {lsMentor} sits you down by the Gate on an upturned bucket, with a clicker. 'Count them in. Count them out,' they say. Nine went in. It's been an hour. You've counted eight.", {
	{ "Count again, out loud", { intelligence = 2, page = "On your first day you counted nine people out of a Gate.", log = "The ninth one had come out first. He was standing behind you, eating your sandwich. 'You're very thorough,' he said." } },
	{ "Shout the missing one's name", { charisma = 2, remember = { k = "saved", what = "the ninth one out", where = "the Gate with the bucket" }, page = "On your first day you shouted a name into a Gate until somebody shouted back.", log = "Eleven times. On the twelfth, somebody shouted back. She'd been walking the wrong way. She walked to your voice." } },
	{ "Don't get off the bucket", { willpower = 2, person = { role = "mentor", bond = 12 }, page = "On your first day you sat on a bucket until the last one came out.", log = "It got dark. The ninth one came out at ten. {lsMentor} had put a coat round you at some point. You hadn't noticed when." } },
}, { gate = true }))
add(card("ls_door_h_3", "hunter_market", "The Wrong Boots", "Your first day with a real crew. The one who runs it is called {lsMentor}. {lsMentor} takes one look at your feet, and sends the others in without you. 'Those will get you killed,' they say. There's a shop four streets away. The Gate shuts in forty minutes.", {
	{ "Run for it", { agility = 2, money = -1, page = "On your first day you ran four streets for a pair of boots.", log = "Thirty-eight minutes. You went in with the price still on them. {lsMentor} peeled it off, and stuck it on your helmet." } },
	{ "Ask to borrow some", { charisma = 2, remember = { k = "kind", what = "the porter in her socks", where = "your first Gate" }, page = "On your first day somebody lent you her boots.", log = "A porter your size sat on the curb in her socks for three hours. You brought her a crystal the size of a pea. She's wearing it as an earring." } },
	{ "Stay out, and carry the crates", { strength = 2, page = "On your first day you had the wrong boots, and carried crates.", log = "Forty crates. Nobody had asked you to. The next morning there was a pair of boots on your locker. Second-hand. Your size." } },
}, { gate = true }))
add(card("ls_door_c_2", "night", "The Night Bell", "First week in a real job. {lsMentor} leaves you alone for one night. 'Nobody ever rings the bell,' they say. At ten past three, somebody rings the bell. It's a woman holding a bowl of goldfish. 'Is this the shelter?' she says.", {
	{ "'Come in. Mind the step.'", { charisma = 2, remember = { k = "kind", what = "the woman with the goldfish", where = "the night bell" }, page = "You let in a woman and two goldfish, and there wasn't even a siren.", log = "There'd been no siren. She just didn't want to be on her own. You put the goldfish on the desk, where they could see out." } },
	{ "'The siren hasn't gone, though.'", { intelligence = 1, sanity = -1, page = "You told a woman with a goldfish bowl that the siren hadn't gone.", log = "'I know,' she said. She looked at the bowl. 'They were frightened.' She went home. You thought about those fish for a month." } },
	{ "Ask what the fish are called", { sanity = 3, luck = 1, remember = { k = "kind", what = "the woman with the goldfish", where = "the night bell" }, page = "You learned the names of two goldfish at three in the morning.", log = "Admiral and Mrs Admiral. By four, you'd been told everything. {lsMentor} found all four of you asleep in the morning." } },
}, { gate = true }))
add(card("ls_door_c_3", "office", "Nineteen Names", "First week in a real job. {lsMentor} gives you a list: everyone on the street who'll need carrying if the siren goes. Nineteen names. The last one is {lsMentor}'s own. 'You needn't mention that,' they say.", {
	{ "Learn it by heart", { intelligence = 2, page = "You learned the names of everyone who'd need carrying.", log = "Name, floor, which side of the bed. You still say it, some nights, instead of counting sheep. It's changed a lot. It's never got shorter." } },
	{ "Go and meet all nineteen", { charisma = 2, remember = { k = "kind", what = "number seven on the list", where = "the street list" }, page = "You had tea with everyone who'd need carrying.", log = "Eighteen cups of tea. Number seven used to be a wrestler. 'YOU'LL carry ME?' he said, and laughed till he had to sit down." } },
	{ "Practice carrying {lsMentor}", { strength = 2, person = { role = "mentor", bond = 14 }, page = "You practiced carrying {lsMentor} down the stairs.", log = "Twice round the office. They complained about your shoulder. When you put them down, they turned away and cleaned their glasses. They don't wear glasses." } },
}, { gate = true }))
add(card("ls_door_q", "office", "The First Key", "First week in a real job. {lsMentor} gives you the key to the building. 'First in, last out,' they say. 'You'll hate it. Then one day it'll be yours, and you'll hate everybody who leaves a light on.'", {
	{ "Come in even earlier", { willpower = 2, page = "You were first in and last out.", log = "You saw the sun come up over {district} every day for a year. Nobody had told you it did that." } },
	{ "Learn everyone's name", { charisma = 2, person = { role = "mentor", bond = 8 }, page = "You learned everybody's name in your first week.", log = "Forty-four names. The cleaner cried. She'd been there for years." } },
	{ "Ask why they do it", { intelligence = 2, page = "You asked {lsMentor} why they stayed.", log = "'Somebody left the light on for me once,' said {lsMentor}. They wouldn't say who." } },
}))

-- ══ 4. THE LAST POCKET (it comes back in 7, and in the box in 8) ══
local pocket = {
	{ "Something from home", { sanity = 2, setFlags = { "ls_pk_photo", "ls_pocket" }, page = "You packed your bag. In the last pocket: a photo from home.", log = "A photo with a thumb over half of it. {lsMentor} looked at it for a while. 'Good thumb,' they said." } },
	{ "A second whistle", { intelligence = 1, setFlags = { "ls_pk_whistle", "ls_pocket" }, page = "You packed your bag. In the last pocket: a second whistle.", log = "'Who's that one for?' asked {lsMentor}. 'Whoever hasn't got one,' you said. {lsMentor} turned away to look at something." } },
	{ "Leave it empty", { agility = 1, setFlags = { "ls_pk_empty", "ls_pocket" }, page = "You packed your bag, and left the last pocket empty.", log = "'In case I find something,' you said. {lsMentor} nodded slowly. 'Or someone small,' they said." } },
}
add(card("ls_pocket_h", "hunter_office", "The Last Pocket", "{lsMentor} teaches you to pack. Water. Rope. Chalk. A whistle. 'Nobody ever died of having a whistle,' they say. The bag has one pocket left. {lsMentor} doesn't say what goes in it. 'That one's yours.'", pocket, { gate = true }))
add(card("ls_pocket_c", "home", "The Bag by the Door", "Everyone in {district} keeps a bag by the door for when the siren goes. {lsMentor} checks yours. Water. Torch. Blanket. A whistle. There's one pocket left. 'That one's yours,' they say.", table.clone(pocket), { gate = true }))
add(card("ls_pocket_h_2", "street", "The Last Pocket", "{lsMentor} tips your bag out on the pavement and packs it again, properly: food at the bottom, rope on top, whistle where your hand falls. One pocket is left over. 'I can't tell you what goes in that,' they say.", table.clone(pocket), { gate = true }))
add(card("ls_pocket_c_2", "office", "The Bag by the Door", "There's a siren drill tonight. {lsMentor} goes through your emergency bag like a customs officer. 'Three tins,' they say, 'and nothing to open them with.' One pocket is still empty. 'And that one's up to you.'", table.clone(pocket), { gate = true }))
add(card("ls_pocket_q", "home", "The Bag by the Door", "The river floods every few years, so everybody in {district} keeps a bag by the door. {lsMentor} checks yours. Water. Torch. Blanket. A whistle. There's one pocket left. 'That one's yours,' they say.", table.clone(pocket)))

-- ══ 6. WHAT IT COSTS (one a life; the _2 card comes back to it two years on) ══
add(card("ls_cost_pal", "clinic", "Say Something Funny", "A wall came down on {lsPal}. They'd gone back in for a stranger. They'll live. They won't run again. You promised {lsPal} once that you'd {lsPromise}. 'Say something funny,' they tell you, from the bed.", {
	{ "'You still owe me lunch.'", { charisma = 1, sanity = -2, setFlags = { "ls_cp_funny" }, person = { role = "pal", bond = 12 }, page = "{lsPal} was badly hurt. You made them laugh.", log = "They laughed, and it hurt them, and they did it again. The nurse asked you to leave. You came back at two." } },
	{ "Move in and look after them", { money = -8, vitality = -3, setFlags = { "ls_cp_stayed" }, person = { role = "pal", bond = 25 }, page = "{lsPal} was badly hurt. You moved in for a year.", log = "A year on a sofa. You learned to cook four things. {lsPal} can now throw a slipper and hit the light switch." }, "It costs you a year of work." },
	{ "Find out why the wall fell", { intelligence = 2, sanity = -3, setFlags = { "ls_cp_why" }, person = { role = "pal", bond = 4 }, page = "{lsPal} was badly hurt. You found out why the wall fell.", log = "Sand where there should have been cement. Four men lost their licenses. {lsPal} said, 'Lovely. Now come and sit down.'" } },
	{ "Stay away for a while", { sanity = -6, setFlags = { "ls_cp_away" }, person = { role = "pal", bond = -30 }, page = "{lsPal} was badly hurt, and you couldn't face it.", log = "You sent a card. Then it had been a month, and then it was too late to say why it had been a month." }, "You'll have to live with it." },
}, { gate = true }))
add(card("ls_cost_pal_2", "park", "Wheels", "{lsPal} runs a running club now, from a chair, with a loudhailer. Forty kids. They're all terrified of {lsPal}, and none of them would miss it. 'You,' says the loudhailer. 'You're late. {lsAgo}.'", {
	{ "Run a lap", { agility = 1, sanity = 4, person = { role = "pal", bond = 12 }, page = "{lsPal} started a running club, from a chair.", log = "You came last. A girl of eight told you to pick your feet up. {lsPal} gave you a sticker." } },
	{ "'I should have been here.'", { willpower = 2, sanity = 3, person = { role = "pal", bond = 18 }, page = "You said sorry to {lsPal}, in front of forty kids.", log = "'Yes,' said {lsPal}, through the loudhailer. Then they switched it off. 'You're here now,' they said. 'Hold the clipboard.'" } },
	{ "Buy the club new shoes", { money = -5, charisma = 1, remember = { k = "kind", what = "a kid in new shoes", where = "the running club", kid = true }, page = "You bought {lsPal}'s running club their shoes.", log = "Forty pairs. {lsPal} made you tie every one. The smallest kid wore hers home, and to bed." }, "-5 million won", { min = { money = 5 } } },
}))
add(card("ls_cost_mentor", "gate_street", "The Last Whistle", "The team comes out of the Gate. They count, and count again. {lsMentor} went back to hold a door. The leader gives you {lsMentor}'s bag. It's very light. The last pocket isn't empty: it's a photo of you, on your first day.", {
	{ "Carry the bag from now on", { willpower = 3, sanity = -4, setFlags = { "ls_cm_carry" }, person = { role = "mentor", dies = "{lsMentor} went back to hold the door. Eleven people came out through it.", where = "the last door" }, page = "{lsMentor} died holding a door for eleven people. You carry the bag now.", log = "It smells of peppermint and rope. You've never told anyone what's in the last pocket." } },
	{ "Give it to their family", { charisma = 2, sanity = -3, setFlags = { "ls_cm_family" }, person = { role = "mentor", dies = "{lsMentor} went back to hold the door. Eleven people came out through it.", where = "the last door" }, page = "{lsMentor} died holding a door. You took the bag home to their family.", log = "Their sister opened the last pocket, and looked at the photo, and looked at you. 'Oh,' she said. 'You're the one.'" } },
	{ "Hang it up for the next rookie", { intelligence = 2, sanity = -3, setFlags = { "ls_cm_rookie" }, person = { role = "mentor", dies = "{lsMentor} went back to hold the door. Eleven people came out through it.", where = "the last door" }, page = "{lsMentor} died holding a door. The bag hangs where the rookies can take it.", log = "You took your photo out and left the pocket empty. 'That one's yours,' says a label, in your handwriting." } },
}, { gate = true }))
add(card("ls_cost_mentor_2", "hunter_office", "First Day", "A new recruit is staring at a bag much too big for them. They're holding a roll of yellow tape as if it might go off. 'They said to find you,' they say. 'They said you'd know what the last pocket's for.'", {
	{ "'That one's yours.'", { charisma = 2, sanity = 4, remember = { k = "kind", what = "the recruit with the tape", where = "their first day" }, page = "You taught a rookie to pack a bag, the way {lsMentor} taught you.", log = "They thought about it for a whole minute. Then they put in a biscuit. {lsMentor} would have liked that very much." } },
	{ "Tell them about {lsMentor}", { willpower = 2, sanity = 2, remember = { k = "kind", what = "the recruit with the tape", where = "their first day" }, page = "You told a rookie about {lsMentor}.", log = "You only meant to tell them the good parts. You told them all of it. They held the tape a little lower, and steadier." } },
	{ "Send them home", { sanity = -3, intelligence = 1, page = "You sent a rookie home on their first day.", log = "'You're too young,' you said. They were older than you'd been. They came back on the Monday and asked someone else." } },
}, { gate = true }))
add(card("ls_cost_street", "hunter_riverside", "A View of the River", "Eleven minutes. That's how long it took. When the dust comes down, the street you grew up on is a view of the river. Everybody got out. Nobody is going home. They're all looking at you, for some reason.", {
	{ "'We build it again. Here.'", { money = -15, strength = 1, charisma = 2, setFlags = { "ls_cs_built" }, page = "Your street was flattened. You built it again.", log = "It took two years. You laid the first brick, crooked. People tap it for luck on their way past." }, "-15 million won", { min = { money = 15 } } },
	{ "Find everyone a bed tonight", { charisma = 2, vitality = -2, setFlags = { "ls_cs_beds" }, remember = { k = "kind", what = "someone who slept on your floor", where = "your street" }, page = "Your street was flattened. You found all of it a bed.", log = "A hundred and six people. You had seven on your own floor. Somebody snored in four different keys." } },
	{ "Look for the street sign", { luck = 1, sanity = -2, setFlags = { "ls_cs_sign" }, page = "Your street was flattened. You found the sign.", log = "Bent in half, under a bath. You straightened it over your knee. People came and touched it, one at a time." } },
	{ "Hold the last wall up", { vitality = -6, strength = 2, setFlags = { "ls_cs_wall" }, remember = { k = "saved", what = "who was under the last wall", where = "your street" }, page = "Your street was flattened, all but one wall. You were holding it.", log = "Somebody was still under it. You put your back to the bricks and stood there for an hour. It's in the new street now, that wall. It's got a dent the shape of you." }, "A build made for heavy things.", { build = { "breaker", "shieldram", "livingwall", "nightbutcher" } } },
}, { gate = true }))
add(card("ls_cost_street_2", "street", "New Paint", "The new street opens today. The doors are all one color. The council gives you scissors for the ribbon. In the crowd is someone who grew up at number six, and she's asking which one of these is number six.", {
	{ "Walk it with her, step by step", { charisma = 2, sanity = 4, remember = { k = "kind", what = "the woman from number six", where = "the new street" }, page = "The new street opened. You helped number six find itself.", log = "Forty-one steps from the corner, left at where the tree was. She put her hand flat on a wall. 'Here,' she said. 'This is the kitchen.'" } },
	{ "Hand out paint", { luck = 1, sanity = 3, page = "The new street opened, and everyone painted the doors.", log = "By evening there were no two doors the same. The council sent a letter. You framed it and hung it on yours." } },
	{ "Give her the scissors", { willpower = 1, sanity = 3, page = "The new street opened. Number six cut the ribbon.", log = "She cut it, and kept half, and gave you the other half. Hers is on the fridge at the new number six." } },
}))
add(card("ls_cost_hand", "clinic", "The Shake", "Your right hand shakes. It started after the last bad one, and it hasn't stopped. The Healer says rest it for a year. Your team says Thursday. You drop your keys on the stairs, and nobody sees except {lsKinA}.", {
	{ "Rest it. A whole year.", { money = -10, vitality = 6, sanity = 2, setFlags = { "ls_ch_rested" }, page = "Your hand began to shake. You stopped for a year.", log = "You learned to be bad at being still. By spring you could hold a full cup. By summer you could hold it and talk." }, "A year of no pay." },
	{ "Hide it", { money = 10, vitality = -6, sanity = -5, setFlags = { "ls_ch_hid" }, page = "Your hand began to shake, and you hid it.", log = "You got good at pockets. You got good at 'you go first'. {lsKin} started opening your jars without saying anything." }, "Keep earning. Keep quiet." },
	{ "Teach, with the other one", { intelligence = 2, charisma = 1, setFlags = { "ls_ch_taught" }, page = "Your hand began to shake, so you taught with the other one.", log = "Your whole class holds a blade left-handed now. It confuses everybody they meet." } },
	{ "Learn to mend it, slowly", { willpower = 2, vitality = 2, setFlags = { "ls_ch_mended" }, page = "Your hand began to shake. You learned to steady it, one finger at a time.", log = "One finger a month. You did it at the kitchen table, with a bowl of dried peas. {lsKin} timed you. By spring you could pick up all of them." }, "A mage's or a healer's build.", { build = { "stormscholar", "hexbinder", "spellknight", "venomhand", "dawnbringer", "deepmender" } } },
}, { gate = true }))
add(card("ls_cost_hand_2", "hunter_training", "Steady", "It's been {lsAgoWords}. A student is watching your hands while you pour the tea. Half the class is pretending not to. 'Does it ever stop?' she asks. She's hiding one of hers under the table.", {
	{ "Show her yours", { willpower = 2, sanity = 4, remember = { k = "kind", what = "the student with the shake", where = "the tea table" }, page = "You showed a student that your hand shakes too.", log = "You held it out flat. It shook. She put hers next to it. You sat there like that, two leaves on a windy day." } },
	{ "'No. You get bigger cups.'", { charisma = 2, sanity = 3, page = "You taught a student about bigger cups.", log = "The whole class laughed, and she did too, with her whole face. The next week, all of them brought enormous cups." } },
	{ "Change the subject", { sanity = -3, page = "A student asked about your hand, and you changed the subject.", log = "You talked about footwork. She put her hand back under the table. You thought about it all night." } },
}))
add(card("ls_cost_two", "night", "Two Phones", "Two phones, the same minute. On one: the shelter by the bridge, forty people, smoke. On the other: {lsKinA}'s building, smoke. You can get to one of them. You once promised to {lsPromise}.", {
	{ "Go to {lsKin}", { vitality = -3, sanity = -4, setFlags = { "ls_c2_kin" }, person = { role = "kin", bond = 20 }, remember = { k = "left", what = "a brother", where = "the shelter by the bridge" }, page = "Two fires at once. You went to {lsKin}.", log = "{lsKin} was on the stairs with the neighbor's cat. The shelter got out too, most of it, late. 'Most of it' is a thing you know now." } },
	{ "Go to the shelter", { vitality = -3, sanity = -4, charisma = 1, setFlags = { "ls_c2_shelter" }, person = { role = "kin", bond = -15 }, remember = { k = "saved", what = "one of forty", where = "the shelter by the bridge" }, page = "Two fires at once. You went to the shelter.", log = "Forty people. {lsKin} got out alone, down a drainpipe, at their age. 'I waited,' they said. 'Then I stopped waiting.'" } },
	{ "Send {lsRival} to {lsKin}", { sanity = 2, charisma = 2, setFlags = { "ls_c2_both" }, person = { role = "rival", bond = 20 }, remember = { k = "saved", what = "one of forty", where = "the shelter by the bridge" }, page = "Two fires at once. You had {lsRival}, so you didn't have to choose.", log = "One word down the phone: 'Please.' {lsRival} was already running. That night the four of you sat on one curb and shared one blanket." }, "You have someone to send.", { flags = { "ls_rival_ally" } } },
	{ "Run. Both of them.", { vitality = -8, agility = 2, setFlags = { "ls_c2_both" }, person = { role = "kin", bond = 18 }, remember = { k = "saved", what = "one of forty", where = "the shelter by the bridge" }, page = "Two fires at once. You ran to both.", log = "Over the roofs, because the roads bend. {lsKin} first, down a drainpipe, on your back. Then the bridge. You don't remember the bridge. Forty people do." }, "A build made for speed.", { build = { "bladedancer", "silentedge", "fareye", "skirmisher", "trapper" } } },
}, { gate = true }))
add(card("ls_cost_two_2", "home", "What You Picked", "{lsKinB} is quiet at dinner. It's {lsAgoWords} since the two phones. Neither of you has ever talked about it. 'I'd like to say something,' says {lsKin}, 'and I'd like you not to help.'", {
	{ "Listen", { willpower = 2, sanity = 4, person = { role = "kin", bond = 16 }, page = "{lsKin} finally talked about the two phones, and you listened.", log = "It took them the whole pot of tea. 'So that's it,' they said. 'I'd have picked the same. I just wanted to be asked.'" } },
	{ "'I'd do it again.'", { willpower = 1, sanity = -2, person = { role = "kin", bond = -6 }, page = "{lsKin} talked about the two phones. You said you'd do it again.", log = "'I know,' said {lsKin}. 'That's the bit I like about you. It's also the other bit.'" } },
	{ "'I still dream about it.'", { sanity = 5, person = { role = "kin", bond = 20 }, page = "You told {lsKin} you still dreamed about the two phones.", log = "'Which one rings first?' asked {lsKin}. You'd never told anyone that part. 'They both do,' you said." } },
}))
add(card("ls_cost_seat", "hall", "Row Two, Seat Four", "You said you'd be there. Then the phone went, the way it always does. It's a quarter past nine now, and the hall's dark. {lsKinB} is sitting on the step outside in good shoes, with two programs. 'You'd have liked the second half,' says {lsKin}.", {
	{ "'Tell me all of it.'", { sanity = 2, charisma = 1, way = { heart = 1 }, setFlags = { "ls_cse_told" }, person = { role = "kin", bond = 8 }, page = "You missed {lsKin}'s big night. They told you all of it, on the step.", log = "{lsKin} did all the voices. You clapped in the right places, in the dark, by yourself. Somebody opened a window to see what was going on." } },
	{ "Throw the phone in the river", { money = -12, way = { nerve = 1 }, loop = { home = 10, name = -6 }, setFlags = { "ls_cse_off" }, person = { role = "kin", bond = 20 }, page = "You missed {lsKin}'s big night, and threw your phone in the river.", log = "They have to send somebody on a bicycle to find you now. You've been to everything since. Some of it was awful. You clapped at all of it." }, "It'll cost you work." },
	{ "'Somebody needed me.'", { willpower = 2, way = { word = 1, heart = -1 }, loop = { home = -6 }, setFlags = { "ls_cse_right" }, person = { role = "kin", bond = -14 }, page = "You missed {lsKin}'s big night. Somebody needed you, you said.", log = "'I know,' said {lsKin}. 'They always do. I'm not even allowed to be cross.' They gave you your program, and walked on ahead." } },
}))
add(card("ls_cost_seat_2", "hall", "The Coat On The Chair", "{lsKinB} has kept you a seat again. Row two, seat four. It's {lsAgoWords} since the last time. There's a coat on it, so that nobody else sits down. The lights go off. Your pocket starts to buzz.", {
	{ "Let it buzz", { sanity = 5, way = { heart = 1 }, loop = { home = 6 }, person = { role = "kin", bond = 14 }, page = "You sat in row two, seat four, and let it buzz.", log = "It was about a duck who wanted to be a king. You cried twice. The phone was only next door, about a parcel." } },
	{ "Go. Wave from the door.", { money = 6, willpower = 1, way = { nerve = 1 }, loop = { home = -4, name = 4 }, person = { role = "kin", bond = -6 }, page = "You left {lsKin}'s play in the first five minutes.", log = "{lsKin} waved back, with the coat. Eleven people went home that night because you got up. One of them sent you a drawing of a duck. You've no idea how they knew." } },
	{ "Answer it, out loud, in row two", { charisma = 2, luck = 1, way = { word = 1 }, person = { role = "kin", bond = 6 }, page = "'I'm at a PLAY,' you told your phone, in the middle of the play.", log = "The whole hall clapped. The duck bowed. Somebody else went instead of you, and they were fine. You'd never thought of that." } },
}))
-- (a life with no Gates in it any more pays too)
add(card("ls_cost_quiet", "office", "The Wrong Year", "Ten years at the same desk. You're good at it. Today you found your childhood notebook, and the you in there wanted to {lsPromise}. {lsPal} rings, as it happens. 'I'm leaving {district},' they say. 'Come and wave.'", {
	{ "Go with them", { money = -10, luck = 3, sanity = 3, setFlags = { "ls_cq_went" }, person = { role = "pal", bond = 25 }, page = "You gave up your desk and went with {lsPal}.", log = "You rang work from the train. They asked when you'd be back. You looked at {lsPal}, who was eating your sandwich." } },
	{ "Wave", { sanity = -4, willpower = 2, setFlags = { "ls_cq_waved" }, person = { role = "pal", bond = 6 }, page = "{lsPal} left {district}, and you waved.", log = "You waved until your arm hurt. Then you went back to your desk, and did very good work, and couldn't have said what it was." } },
	{ "'Stay. We'll do it here.'", { charisma = 2, setFlags = { "ls_cq_stayed" }, person = { role = "pal", bond = 14 }, page = "You talked {lsPal} into staying.", log = "They unpacked in the street. You've got a shared shed now, a list on the wall, and a very loud drill." }, nil, { min = { charisma = 96 } } },
}))
add(card("ls_cost_quiet_2", "park", "What You Did Instead", "{lsPal} turns up with two folding chairs and no explanation. You sit in the park and look at the pond. 'So,' says {lsPal}, after a while. 'Was it worth it?'", {
	{ "'Most days.'", { sanity = 4, willpower = 1, person = { role = "pal", bond = 10 }, page = "{lsPal} asked if it was worth it. Most days, you said.", log = "'Most days is a lot,' said {lsPal}. A duck got out of the pond and looked at you both as if it agreed." } },
	{ "'Ask me tomorrow.'", { luck = 1, sanity = 3, person = { role = "pal", bond = 10 }, page = "{lsPal} asked if it was worth it. Ask me tomorrow, you said.", log = "They did. They rang at eight in the morning. They've rung every day since. You still haven't answered." } },
}))

-- ══ 7. THE LONG NIGHT ══
-- the forecast: who do you want with you?
local forecast = {
	{ "Call in everyone who owes you", { charisma = 1, setFlags = { "ls_fc_people" }, page = "The forecast said {district}. You rang everyone you'd ever helped.", log = "You went through the whole phone. Some of the numbers were dead. More of them weren't than you'd thought." }, "Everyone you helped will be asked." },
	{ "Drill the whole street", { intelligence = 1, vitality = -1, setFlags = { "ls_fc_drill" }, page = "The forecast said {district}. You drilled the street every Sunday.", log = "By the ninth Sunday, the old ladies on the third floor were beating the fire station by two minutes." }, "Fewer people get hurt." },
	{ "Buy lamps, water and doors", { money = -25, setFlags = { "ls_fc_doors" }, page = "The forecast said {district}. You bought real doors for the shelter.", log = "Steel, on proper hinges. The children drew on them the same afternoon. You left the drawings on." }, "-25 million won", { min = { money = 25 } } },
	{ "Give everyone one job", { charisma = 2, setFlags = { "ls_fc_people", "ls_fc_drill" }, page = "The forecast said {district}. You gave everybody in the street one job.", log = "One each. The twins have the torch. Mr Baek has the door. The baby at number nine has the job of being quiet, and has been told." }, "A leader's build. They'll be asked, and they'll be ready.", { build = { "warleader", "oathkeeper", "choirlight" } } },
}
add(card("ls_forecast", "hunter_plaza", "The Red Circle", "The Association's map has a red circle on it. It's {district}. 'Some time in the next few years,' says the clerk. 'It'll be big. It'll be at night. Who do you want with you?'", forecast, { gate = true }))
add(card("ls_forecast_q", "hunter_riverside", "The High Mark", "There's a line scratched on the bridge from the worst flood there ever was. The river is a hand's width under it, and it's only October. 'It'll be this winter or next,' says the lock-keeper. 'Who have you got?'", table.clone(forecast)))

-- the night. {lsCrew}: who came. The Hunter's is a fight with a reason, at the rank they are.
-- (one card for each thing the last pocket can hold: its choice is the last one)
local PK = {
	whistle = { "Blow both whistles", { luck = 2, setFlags = { "ls_night_out" }, page = "The long night. You blew both whistles, and the whole street answered.", log = "One for you, one for whoever hadn't got one. You gave it to a girl on the stairs. She blew it for two hours, until everybody was down.{lsDid}" }, "From the last pocket." },
	empty = { "Go back in for number nine", { vitality = -8, charisma = 2, setFlags = { "ls_night_out" }, remember = { k = "saved", what = "the baby from number nine", where = "the long night", kid = true }, page = "The long night. You carried a baby out in the last pocket.", log = "Room for someone small, you'd been told once. She fitted. She slept through all of it, zipped up to the chin.{lsDid}" }, "The last pocket is empty. She'd fit." },
	photo = { "Look at the photo. Then hold.", { vitality = -6, willpower = 3, setFlags = { "ls_night_held" }, page = "The long night. You held the shelter door till morning.", log = "You put it on the wall where you could see it. A thumb, and half a family. You held that door for four hours, for the thumb.{lsDid}" }, "From the last pocket." },
}
local FOES = {
	{ "goblin_chief", "bat_matriarch" }, { "hob_captain", "bone_captain" }, { "orc_warlord", "elf_huntmaster" },
	{ "wraith_lord", "forge_lord" }, { "golem_lord", "hive_matron" }, { "dragonkin_tyrant", "hollow_king" },
}
for _, pk in { "photo", "whistle", "empty" } do
	for r = 1, 6 do
		local l = C.LETTER[r]
		add(card("ls_night_" .. l .. "_" .. pk, "night", "The Long Night", "Three in the morning. The siren. The Gate at the end of your street has broken. {lsCrew}", {
			{ "Hold the end of the street", false, "The big one is coming this way. Whoever came is beside you." },
			{ "Get everyone out by the old road", { vitality = -4, setFlags = { "ls_night_out" }, page = "The long night. You led the street out by the old road.", log = "You'd walked that road since you were eight. You did it in the dark, in front, with a hundred people holding on to the one ahead.{lsDid}" } },
			table.clone(PK[pk]),
		}, { gate = true, minAge = 16, choice = { [1] = {
			go = true, with = "crew", halls = { "halls_" .. l }, battle = FOES[r], stageName = "What came out of it", clash = C.monster(r, 0.85),
			win = { charisma = 2, setFlags = { "ls_night_held" }, page = "The long night. You held the end of the street.", log = "It came as far as the corner shop. Not one step further. There's a crack in the pavement where it stopped, and the children jump over it.{lsDid}" },
			lose = { vitality = C.HURT(r, 0.5), setFlags = { "ls_night_lost" }, page = "The long night. You held as long as you could.", log = "It went over you, and got eleven doors down before the guilds came. Everybody in those eleven had already gone. You'd held for long enough.{lsDid}", cause = "Died holding the end of the street" },
			fled = { sanity = -4, setFlags = { "ls_night_lost" }, page = "The long night. You fell back to the shelter.", log = "You fell back, door by door, and shut each one behind you. It took the street. It didn't take the people.{lsDid}" },
		} } }))
	end
	add(card("ls_night_civ_" .. pk, "night", "The Long Night", "Three in the morning. The siren. The Gate at the end of your street has broken, and yours is the red dot on everyone's map. {lsCrew}", {
		{ "Open the door. Count them in.", { sanity = -2, willpower = 2, setFlags = { "ls_night_held" }, page = "The long night. You counted everybody in.", log = "Every one. You counted them again, out loud, with the ground shaking. Then you shut it, and put your back against it, till morning.{lsDid}" } },
		{ "Go door to door", { vitality = -6, charisma = 2, setFlags = { "ls_night_out" }, page = "The long night. You knocked on every door in the street.", log = "Forty doors. Mr Baek wanted his teeth. The twins wanted their fish. You got them all, and the teeth, and the fish.{lsDid}" } },
		table.clone(PK[pk]),
	}, { gate = true, minAge = 16 }))
	add(card("ls_night_q_" .. pk, "hunter_riverside", "The Long Night", "Three in the morning. The river comes over the wall without any noise at all. By the time the siren goes, it's in the shops. {lsCrew}", {
		{ "Make a chain. Pass the sandbags.", { strength = 1, vitality = -4, setFlags = { "ls_night_held" }, page = "The long night. You held back the river with sandbags.", log = "Two hundred people in a line in their pajamas. Nobody let go. At half past six, the water stopped, a finger from the top.{lsDid}" } },
		{ "Take the boat, door to door", { vitality = -5, charisma = 2, setFlags = { "ls_night_out" }, page = "The long night. You rowed up your own street.", log = "You tied up at the bakery. Eleven trips. Mr Baek wanted his teeth. The twins wanted to know if their fish would be happy now.{lsDid}" } },
		table.clone(PK[pk]),
	}, { minAge = 16 }))
end

-- the morning: what it was worth is who was there
add(card("ls_morning_many", "street", "Roll Call", "Morning. Smoke, and somebody making tea. You count. You count again, because the number's too good. {lsCrewShort} are asleep in a row against your wall. Everybody you ever helped seems to be in your street.", {
	{ "Sit down in the row", { sanity = 8, charisma = 1, setFlags = { "ls_peak_done" }, page = "In the morning, everyone was there.", log = "Somebody's head fell on your shoulder. You didn't move for an hour. You don't think you've ever been so tired or so well." } },
	{ "Make the tea", { sanity = 6, luck = 1, setFlags = { "ls_peak_done" }, page = "In the morning, everyone was there. You made the tea.", log = "Thirty-one cups. No two alike. You knew how everybody took it. That was when you had to go and stand behind the van." } },
}, { flags = { "ls_crew_many" } }))
add(card("ls_morning_few", "street", "Roll Call", "Morning. You count. {lsCrewShort}: here. The street: here, nearly all of it. {lsHurt} is on a stretcher, giving orders. It was close. You keep thinking how a few more hands would have done it.", {
	{ "Go with {lsHurt} to the hospital", { sanity = 3, willpower = 1, setFlags = { "ls_peak_done" }, remember = { k = "kind", what = "one of the few who came", where = "the end of the street" }, page = "In the morning, most of you were there. {lsHurt} was hurt.", log = "They complained about your driving the whole way. You've never been so glad of a complaint." } },
	{ "Learn the names of who came", { charisma = 2, sanity = 2, setFlags = { "ls_peak_done" }, page = "In the morning, a few of you were there. You learned every name.", log = "People from three streets off, who'd heard it and just come. You wrote them all on the shelter wall. It's still there." } },
}, { flags = { "ls_crew_few" } }))
add(card("ls_morning_none", "street", "Roll Call", "Morning. It doesn't take long to count. The street got out, most of it, because you stayed. {lsHurt} didn't get out in time, and is in the hospital, asking who the person at the end of the road was. Nobody knew what to say.", {
	{ "Go and tell {lsHurt} your name", { charisma = 2, sanity = 3, setFlags = { "ls_peak_done" }, remember = { k = "kind", what = "the one who asked your name", where = "the end of the street" }, page = "In the morning there was hardly anybody. You went and told {lsHurt} your name.", log = "'I've lived opposite you for eleven years,' they said. 'I'm glad you've got one.' You go for tea there now, on Sundays." } },
	{ "Go home", { sanity = -5, willpower = 2, setFlags = { "ls_peak_done" }, page = "In the morning there was hardly anybody.", log = "You ran a bath and sat next to it. In the evening there was a pie on the step. You never found out whose." } },
}, { flags = { "ls_crew_none" } }))

-- ══ 8. WHAT YOU LEAVE ══
add(card("ls_box", "home", "The Box in the Hall", "You're packing for a smaller flat. One box won't go anywhere sensible. {lsBox} None of it is worth anything. Somebody has to have it.", {
	{ "Give it to {lsHeir}", { sanity = 5, luck = 1, setFlags = { "ls_box_family" }, page = "You gave the box in the hall to {lsHeir}.", log = "{lsHeirC} went through it very slowly and asked about every single thing. It took until dark. You'd forgotten you knew all that." } },
	{ "Give it to {lsPal}", { sanity = 5, charisma = 1, setFlags = { "ls_box_pal" }, person = { role = "pal", bond = 10 }, page = "You gave the box in the hall to {lsPal}.", log = "'What am I supposed to do with this?' said {lsPal}, holding it with both arms, not putting it down." }, nil, { flags = { "ls_has_pal" } } },
	{ "Leave it at the shelter", { charisma = 2, sanity = 3, setFlags = { "ls_box_street" }, page = "You left the box in the hall at the shelter.", log = "They put it on a shelf by the door with a card: 'Take one if you need one.' You check, sometimes. It's never empty." } },
}))
add(card("ls_last", "home", "The Real Story", "A small person from downstairs has stopped on the landing. 'My teacher says you were there,' they say. 'She told us the big story. I want the real one.' They sit down. They've brought a biscuit each.", {
	{ "Tell them about {lsPal}", { sanity = 8, setFlags = { "ls_end_pal", "ls_ended" }, remember = { k = "deed", what = "the story on the stairs", where = "the landing" }, page = "At the end, you told the story of {lsPal}, and a promise to {lsPromise}.", log = "You started with the promise. 'And did you?' said the small person. You thought about it for as long as the biscuit lasted. 'Yes,' you said." } },
	{ "Tell them about the long night", { sanity = 8, setFlags = { "ls_end_night", "ls_ended" }, remember = { k = "deed", what = "the story on the stairs", where = "the landing" }, page = "At the end, you told the story of the long night, and who came.", log = "You told them who was there, and why each one had come. 'So it wasn't the fighting,' said the small person. No. It wasn't." }, nil, { flags = { "ls_peak_done" } } },
	{ "Tell them about {lsRival}", { sanity = 8, setFlags = { "ls_end_rival", "ls_ended" }, remember = { k = "deed", what = "the story on the stairs", where = "the landing" }, page = "At the end, you told the story of {lsRival}.", log = "'So were they good or bad?' asked the small person. 'They were on the same bus,' you said. It got a very long look." } },
	{ "'Sit down. Shh. Listen.'", { sanity = 8, luck = 2, setFlags = { "ls_end_quiet", "ls_ended" }, page = "At the end, you kept the story, and shared the biscuits.", log = "You ate the biscuits. You listened to the building. After a while the small person leaned on you, and that was the real one." } },
}))

return out
