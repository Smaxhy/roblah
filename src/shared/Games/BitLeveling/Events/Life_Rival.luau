--[[
	THE LIFE'S OWN STORY: THE RIVAL (BitLeveling, ORIGINAL GAME CONTENT; LifeStory.luau deals them).
	A life is dealt ONE rival story, about the rival it was born to meet ({lsRival}):
		mirror    they come first, you come second, and it's costing them
		easy      they always know a shorter way, and it's always somebody else who pays
		wound     they think your family took their family's seat on the bus
	Beats: 1 how it starts (chapter 2), 2 the clash (4), 3 the turn (5: ls_rival_ally,
	ls_rival_even or ls_rival_enemy), and the end of it (8), which reads the turn. The turn is
	also who stands beside you in chapters 6 and 7.
]]

local K = require(script.Parent.Parent:WaitForChild("LifeStoryKit"))
local card = K.card

return {
	-- ── mirror ──
	card("lsr_mirror_1", "school", "By One Mark", "The results are on the wall. {lsRival} is first. You're second. {lsRival} isn't smiling. 'By one mark,' they say. 'I checked yours too. Twice.'", {
		{ "'Next time.'", { willpower = 1, page = "{lsRival} beat you by one mark.", log = "'Next time,' {lsRival} agreed, as if you'd made an appointment. You had." } },
		{ "'Want to study together?'", { charisma = 1, person = { role = "rival", bond = 8 }, page = "{lsRival} beat you by one mark, so you studied together.", log = "They brought a timetable. It had a column for snacks. You were impressed, and slightly afraid." } },
		{ "Check the marks yourself", { intelligence = 1, person = { role = "rival", bond = -4 }, page = "You and {lsRival} tied, once you'd checked the sums.", log = "The teacher had added yours up wrong. A tie. {lsRival} looked at the new number as if it were a wasp." }, nil, { min = { intelligence = 12 } } },
	}),
	card("lsr_mirror_2", "hall", "One Place", "One place left on the team everybody wants, and two names on the list. {lsRival} is already here. They've been here since five. 'You could've come at four,' they say.", {
		{ "Win it on your feet", { agility = 1, strength = 1, setFlags = { "ls_rv_won" }, person = { role = "rival", bond = -6 }, page = "You took the last place on the team from {lsRival}.", log = "It was close. It's always close. {lsRival} shook your hand and forgot to let go of it." }, nil, { min = { agility = 28 } } },
		{ "'Take it. I'll get the next one.'", { willpower = 2, setFlags = { "ls_rv_gave" }, person = { role = "rival", bond = 10 }, page = "You gave {lsRival} the last place on the team.", log = "{lsRival} stared at you. 'Why would you say that?' They got the place. They looked as if they'd lost something." } },
		{ "'Take us both, or neither.'", { charisma = 2, money = -1, setFlags = { "ls_rv_both" }, person = { role = "rival", bond = 14 }, page = "You talked the team into taking you and {lsRival} both.", log = "Half pay each for a year. {lsRival} kept a record of every coin, and paid for lunch exactly half the time." }, nil, { min = { charisma = 26 } } },
		{ "Walk out and find your own team", { luck = 1, setFlags = { "ls_rv_left" }, page = "You left {lsRival} the place, and found your own people.", log = "Yours is smaller. It's got a kettle. Nobody has ever been here since five." } },
	}),
	card("lsr_mirror_3", "apartment", "Two in the Morning", "{lsRival} is on your doorstep at two in the morning, in very expensive shoes. 'I've been first for ten years,' they say. 'I can't sleep. I don't think I even like it.'", {
		{ "Let them in", { charisma = 2, setFlags = { "ls_rival_ally" }, person = { role = "rival", bond = 30, kind = "friend" }, page = "{lsRival} stopped being your rival at two in the morning.", log = "They slept for fourteen hours on your sofa. When they woke up they did the washing-up, twice, and checked yours." } },
		{ "'Then lose, for once. Race me.'", { agility = 2, setFlags = { "ls_rival_even" }, person = { role = "rival", bond = 14 }, page = "You raced {lsRival} round the block at two in the morning.", log = "Round the block, in the rain. You won by a mile. {lsRival} was laughing too hard to run." } },
		{ "Shut the door", { willpower = 1, sanity = -4, setFlags = { "ls_rival_enemy" }, person = { role = "rival", bond = -25 }, remember = { k = "grudge", who = "rival", what = "the door you shut", where = "your doorstep" }, page = "{lsRival} came to your door for help, and you shut it.", log = "You stood behind the door till you heard them go down. They stopped on every landing." } },
	}),

	-- ── the easy way ──
	card("lsr_easy_1", "school", "Next Week's Test", "{lsRival} opens their bag, just a little. Inside is next week's test. All of it. 'It's too heavy for one person,' they whisper. 'Want half?'", {
		{ "Take half", { intelligence = 1, setFlags = { "ls_rv_owed" }, person = { role = "rival", bond = 10 }, page = "You took half of {lsRival}'s stolen test.", log = "Full marks. {lsRival} got full marks as well, and winked at you across the room. You felt that wink for a week." }, "They'll remember you did." },
		{ "'No. Put it back.'", { willpower = 1, page = "You told {lsRival} to put the test back.", log = "'You're no fun,' said {lsRival}. They did put it back. They photographed it first." } },
		{ "Tell the teacher", { charisma = 1, sanity = -1, setFlags = { "ls_rv_told" }, person = { role = "rival", bond = -14 }, page = "You told on {lsRival}.", log = "Two weeks of lunchtimes in detention. {lsRival} waved at you through the window, every day, without smiling." } },
	}),
	card("lsr_easy_2", "underpass", "Blue Glass", "The mana lamps in your street's shelter go out, one by one. They aren't mana lamps. They're glass, painted blue. The receipt has {lsRival}'s name on it. They're selling more, two streets away.", {
		{ "Buy the rest and smash them", { money = -6, strength = 1, setFlags = { "ls_rv_smashed" }, page = "You bought {lsRival}'s fake lamps, and smashed them.", log = "Forty-one lamps. {lsRival} watched, and held the money, and for once had nothing to say." }, "-6 million won", { min = { money = 6 } } },
		{ "Make them tell every buyer", { charisma = 2, setFlags = { "ls_rv_owned_up" }, person = { role = "rival", bond = 6 }, page = "You walked {lsRival} to every door they'd sold a fake lamp to.", log = "Nineteen doors. By the sixth they'd stopped making excuses. At the last one, an old man gave them a glass of water." }, nil, { min = { charisma = 24 } } },
		{ "Report them", { willpower = 1, setFlags = { "ls_rv_reported" }, person = { role = "rival", bond = -20 }, remember = { k = "grudge", who = "rival", what = "a court date", where = "the lamp stall" }, page = "You reported {lsRival} for selling fake lamps.", log = "A fine, a record, and a year of no work. {lsRival} mailed you a lamp. Blue glass." } },
		{ "Fit real ones and say nothing", { intelligence = 1, money = -3, setFlags = { "ls_rv_covered" }, person = { role = "rival", bond = 4 }, page = "You covered up {lsRival}'s fake lamps.", log = "You did it at night. In the morning there was a coffee on your step, and no note." } },
	}, { gate = true }),
	card("lsr_easy_3", "alley", "A Name by Friday", "{lsRival} is thinner. The people who make the fake lamps got caught, and they want somebody to blame by Friday. 'They said any name would do,' says {lsRival}. 'I thought of yours. Then I came here instead.'", {
		{ "Hide them, and go to the police", { charisma = 2, setFlags = { "ls_rival_ally" }, person = { role = "rival", bond = 32, kind = "friend" }, page = "You hid {lsRival}, and they gave the police every name but yours.", log = "They told the whole truth, for the first time, and it took all night. They were hoarse. They looked ten years younger." } },
		{ "'Give them your own.'", { willpower = 2, setFlags = { "ls_rival_even" }, person = { role = "rival", bond = 6 }, page = "{lsRival} gave their own name, because you told them to.", log = "They did. A year inside. You got a postcard: 'No shortcuts in here. I looked.'" } },
		{ "'You came to the wrong door.'", { sanity = -4, setFlags = { "ls_rival_enemy" }, person = { role = "rival", bond = -30 }, remember = { k = "grudge", who = "rival", what = "a name by Friday", where = "the alley" }, page = "{lsRival} came to you for help, and you sent them away.", log = "On Friday, two officers asked where you'd been. It took a month to clear your name. {lsRival} had spelled it right." } },
	}, { gate = true }),

	-- ── the wound ──
	card("lsr_wound_1", "bus", "Two Seats", "{lsRival} won't sit near you. On Friday they finally say why. 'The night of the flood, your family got the last two seats on the bus. Mine walked.' They've known since they were four.", {
		{ "'I didn't know.'", { charisma = 1, person = { role = "rival", bond = 4 }, page = "{lsRival} says your family took their seats on the flood bus.", log = "'Well,' said {lsRival}. 'Now you do.' They sat down one row nearer after that. Only one." } },
		{ "Ask at home if it's true", { intelligence = 1, setFlags = { "ls_rv_asked" }, page = "You asked at home about the flood bus. Nobody would answer.", log = "The table went quiet. 'Eat your dinner,' somebody said. That was an answer, you thought. You were half right." } },
		{ "'That's not my fault.'", { willpower = 1, person = { role = "rival", bond = -10 }, page = "{lsRival} blames you for a bus you don't remember.", log = "'No,' said {lsRival}. 'It isn't.' They still moved to another seat." } },
	}),
	card("lsr_wound_2", "underpass", "One Bed", "The shelter has one bed left and two names on the list: your neighbour, who is eighty, and {lsRival}'s father, who can't walk far. {lsRival} is standing right there. You're the one holding the pen.", {
		{ "Write {lsRival}'s father", { charisma = 1, sanity = -2, setFlags = { "ls_rv_paid" }, person = { role = "rival", bond = 16 }, page = "You gave the last bed to {lsRival}'s father.", log = "{lsRival} didn't thank you. They carried your neighbour home on their back, four floors, and stayed until morning." } },
		{ "Write your neighbour", { willpower = 1, sanity = -2, person = { role = "rival", bond = -16 }, remember = { k = "grudge", who = "rival", what = "a bed", where = "the shelter list" }, page = "You gave the last bed to your neighbour, not {lsRival}'s father.", log = "'Of course,' said {lsRival}. They spread a coat on the floor for their father, and lay down in the draught." } },
		{ "Find another bed", { intelligence = 2, setFlags = { "ls_rv_paid" }, person = { role = "rival", bond = 12 }, page = "You found a second bed for {lsRival}'s father.", log = "Two benches, a door and seven coats. {lsRival} tested it. 'It'll do,' they said, and gave you the pen back." }, nil, { min = { intelligence = 28 } } },
		{ "Give up your own", { vitality = -3, willpower = 2, setFlags = { "ls_rv_paid" }, person = { role = "rival", bond = 20 }, page = "You gave up your own bed in the shelter.", log = "You slept sitting up. When you woke, there was a coat over you. It wasn't yours." }, "You'll sleep on the floor." },
	}, { gate = true }),
	card("lsr_wound_3", "bus", "Four Seats", "{lsRival} drives the night bus now. You're the last one on it. They turn the engine off. 'I looked it up,' they say. 'That bus had four seats left. Four. Somebody lied to both of us.'", {
		{ "'Let's find out who.'", { intelligence = 2, setFlags = { "ls_rival_ally" }, person = { role = "rival", bond = 30, kind = "friend" }, page = "You and {lsRival} found the man who lied about the flood bus.", log = "A driver, very old, in a home by the sea. He'd been scared, and he'd shut the doors. He cried. You had tea with him." } },
		{ "Sit with them a while", { sanity = 3, setFlags = { "ls_rival_even" }, person = { role = "rival", bond = 16 }, page = "{lsRival} told you the flood bus had four seats.", log = "The windows steamed up. {lsRival} drew a little bus on the glass, with four people in it." } },
		{ "'It was thirty years ago.'", { sanity = -3, setFlags = { "ls_rival_enemy" }, person = { role = "rival", bond = -20 }, remember = { k = "grudge", who = "rival", what = "four seats", where = "the night bus" }, page = "{lsRival} told you the truth about the bus, and you didn't care.", log = "'Not for me,' said {lsRival}. They opened the doors. It wasn't your stop." } },
	}),

	-- ── the end of it (chapter 8) ──
	card("lsr_end_ally", "park", "Best of Three", "You and {lsRival} meet every Thursday on the same bench and argue about who's older. They've brought a small box. 'I've been meaning to give you this back,' they say. 'It was {lsRivalThing}.'", {
		{ "Keep it", { luck = 2, sanity = 4, page = "{lsRival}, who used to be your rival, sat with you every Thursday.", log = "You keep it by the bed. On Thursdays you take it with you, so that {lsRival} can check you still have it." } },
		{ "'You keep it. You'll only worry.'", { charisma = 2, sanity = 3, page = "{lsRival}, who used to be your rival, sat with you every Thursday.", log = "'I will not,' said {lsRival}, and put it straight back in their pocket, and patted it." } },
	}, { flags = { "ls_rival_ally" } }),
	card("lsr_end_even", "street", "An Old Score", "You and {lsRival} are both too old for this. You're also both on the same corner, waiting for the same green light, and you both know exactly where the next corner is.", {
		{ "Go", { agility = 1, sanity = 5, page = "You and {lsRival} raced to the corner, at your age.", log = "A bus stopped to let you finish. Nobody knows who won. You've both told it very differently." } },
		{ "Let them have this one", { charisma = 1, sanity = 3, page = "You let {lsRival} win, in the end.", log = "{lsRival} got there, turned round, and saw your face. 'You LET me,' they said. They've never been so angry." } },
	}, { flags = { "ls_rival_even" } }),
	card("lsr_end_enemy", "clinic", "Visiting Hours", "A nurse rings. {lsRival} is ill, and there's nobody else on the form. Under 'who should we call', in handwriting you'd know anywhere, they've put you. The box says 'relationship'. They've left it empty.", {
		{ "Go", { sanity = 5, charisma = 1, person = { role = "rival", bond = 40 }, page = "At the very end, {lsRival} asked for you, and you went.", log = "'You took your time,' said {lsRival}. You stayed until they put the lights out. You filled in the box." } },
		{ "Send flowers", { money = -1, sanity = -1, page = "{lsRival} asked for you at the end. You sent flowers.", log = "They came back with a note from the nurse. 'They laughed,' it said. 'They said it was exactly what you'd do.'" } },
		{ "Don't go", { sanity = -5, willpower = 1, page = "{lsRival} asked for you at the end, and you didn't go.", log = "You got as far as the bus stop. You let three buses go. Then you went home." } },
	}, { flags = { "ls_rival_enemy" } }),
}
