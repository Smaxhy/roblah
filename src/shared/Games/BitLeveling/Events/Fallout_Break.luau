--[[
	THE DAY AFTER A NO (BitLeveling, ORIGINAL GAME CONTENT): the cards of Fallout.luau that come at
	once, when a Gate you let go is still there on its last day (hw_call_<L>), and when it breaks
	(fo_now_...). FalloutData.NOW says which one fits what happened, FalloutData.AFTER what an answer
	does to the city and to the one it's about. None is drawn at random, none comes twice.

	{foToll} is who died or was hurt, with a name; {foF} is that person's first name; {foNear} is
	somebody you know. No child is ever the one who's hurt.
]]

local Games = script.Parent.Parent
local HW = require(Games.Parent.Parent:WaitForChild("Engine"):WaitForChild("HunterWorld")) :: any
local Guilds = require(Games:WaitForChild("Guilds")) :: any
local K = require(Games:WaitForChild("LifeStoryKit"))

local out = {}
local function card(id: string, special: string?, art: string, title: string, text: string, choices: { any }, extra: any?)
	local x = table.clone(extra or {})
	x.notFlags = { "world_rewritten" }
	local e = K.card(id, art, title, text, choices, x)
	e.special = special
	table.insert(out, e)
end

-- ── the last call: a real Gate, the way a raid card is one (Incidents.luau) ──
local BOSS = {
	{ "goblin_chief", "kobold_tunnel_boss" }, { "brood_mother", "bone_captain" }, { "orc_warlord", "elf_huntmaster" }, { "frost_bear", "forge_lord" },
	{ "golem_lord", "ice_elf_warchief", "hive_matron" }, { "dragonkin_tyrant", "frost_jarl", "lich_archivist", "demon_noble" },
}
local HURT = { { -14, -6 }, { -26, -11 }, { -44, -20 }, { -75, -34 }, { -130, -60 }, { -240, -110 } }
for r = 1, 6 do
	local L = HW.RANKS[r]
	local foe, pay = HW.foe(r), Guilds.PAY[r]
	local id = "hw_call_" .. L
	table.insert(out, {
		id = id, weight = 0, art = "gate_street", special = "turn", tags = if r >= 3 then { "danger", "gate" } else { "gate" }, when = { flags = { "hw_on_" .. id } },
		title = "The Phone Again",
		text = "Day {foDay}. Nobody has gone into {foGate} yet. {foCall} The desk rings you once more. 'I've tried everyone,' says the desk. 'After this I stop ringing.'",
		choices = {
			{
				label = "Go now", hint = "{gRank}. Two people off the night shift will go in behind you.", hw = "raided", go = true, halls = "halls_" .. string.lower(L), battle = BOSS[r], stageName = "{gMonster}",
				clash = { stat = "strength", foe = "{gMonster}", enemy = "gate_" .. string.lower(L), coins = foe.coins, base = math.max(1, math.floor(foe.base * 0.95 + 0.5)), coinPower = foe.coinPower, fight = true, fixed = true, boss = true, party = { rank = r, kind = "raid" } },
				win = { strength = 1 + math.floor(r / 2), willpower = 2, sanity = 4, charisma = 1, money = { math.max(1, pay[1]), math.max(1, pay[2]) }, loot = { rank = r, chance = 0.7, shinyBoost = 1.3 }, log = "You came out at four in the morning, sat down on the kerb, and couldn't remember how shoes work." },
				lose = { vitality = HURT[r], sanity = -2, log = "They carried you out on a shutter. The other two went back, and had it shut by morning. 'You'd done the hard half,' one of them said.", cause = "Killed by a Gate's boss" },
				fled = { sanity = -3, log = "You backed out. The two from the night shift finished it, very slowly. They were grey when they came out. They said thank you for coming." },
			},
			{ label = "Ring {foNearF}: get out, now", hint = "One person will be safe. The street won't be.", hw = "warned", result = { sanity = -1, log = "'Leave the pan on,' you said. 'Leave everything.' There was a very short silence. Then you heard a door." } },
			{ label = "Put the phone down", hint = "It breaks tomorrow if nobody goes.", hw = "declined", result = { sanity = -2, log = "You put the phone down. It was very light, for something so heavy." } },
		},
	})
end

-- ── it broke, and there are names ──
card("fo_now_names", "loss", "office", "The Names At Six", "{foGateC} broke on the {foNth} day. {foToll} The woman on the news reads out the list. She waits one second after every name.", {
	{ "Go and help clear the street", { willpower = 1, sanity = -1, way = { heart = 1 }, page = "{foGateC} broke after you said no. You went and carried chairs.", log = "You carried chairs out of a café for two days. Nobody asked who you were. A woman gave you half her sandwich. You've still got the paper it was in." } },
	{ "Send money. Don't say who it's from.", { means = -1, way = { heart = 1, word = -1 }, page = "{foGateC} broke. You sent money, and no name with it.", log = "The bank rang up. 'What shall I put it's for?' said the bank. You couldn't think of the word either." } },
	{ "Turn it off", { sanity = -3, way = { heart = -1 }, page = "{foGateC} broke. You turned the news off before the list was done.", log = "The screen went dark, and there you were in it." } },
})
card("fo_now_phones", "loss", "hall", "They All Say Home", "Everything they found at {foPlace} is on long tables in a school hall: shoes, umbrellas, a cello. {foToll} The phones keep lighting up. Every one of them says the same thing. HOME.", {
	{ "Pick one up", { charisma = 1, sanity = -2, way = { heart = 1 }, page = "You answered a stranger's phone, after {foPlace}, and stayed on the line.", log = "'I'm only the person who picked up,' you said. She talked to you for an hour. When you put it down it lit up again. So you picked up the next one." } },
	{ "Find the other shoe", { intelligence = 1, sanity = 3, page = "You matched up shoes after {foPlace}, till midnight.", log = "You turned out to be good at pairs. By midnight there was one shoe left, small and red. Then a girl came in, hopping. She put it on, and went home." } },
	{ "You can't. Go home.", { sanity = -4, page = "You saw the long tables, after {foPlace}, and went home.", log = "Your own phone rang on the way. You looked at it for a while before you picked it up. It said HOME." } },
})
card("fo_now_row", "loss", "hall", "The Last Chair", "Everybody who ever met {foWho} has come to say goodbye. {foF} {foWhat}. There's one free chair, right at the back. The man beside it picks up his umbrella, to make room for you. {foWhy}", {
	{ "Sit down", { sanity = 1, way = { heart = 1 }, page = "You went to {foWho}'s funeral, and sat at the back.", log = "He shared his song sheet. You didn't know the tune. Neither did he, so you both got louder. He thought you were family." } },
	{ "Stand across the road", { willpower = 1, sanity = -2, page = "You stood across the road from {foWho}'s funeral, in the rain.", log = "You stood in the rain till it was over. The man with the umbrella came straight across the road, gave it to you, and walked home wet." } },
	{ "Send flowers, with no card", { money = -1, sanity = -1, way = { word = -1 }, page = "You sent {foWho} flowers, and didn't sign them.", log = "Every bunch had a card on it but one. So that was the one everybody talked about." } },
})
card("fo_now_nobody", nil, "gate_street", "Nobody Died", "'Nobody died,' says everyone, about {foPlace}. They say it a lot. It broke on the {foNth} day. {foHurtP}, and the bakery is a hole with a sign hung over it. The sign says BACK SOON.", {
	{ "Take the baker some bread", { charisma = 1, sanity = 2, way = { heart = 1 }, page = "{foGateC} broke. You baked bread for a baker.", log = "He looked at it for some time. 'Did you make this?' said the baker. You had. He ate all of it, to be polite, and then he showed you what you'd done wrong." } },
	{ "Say it too", { sanity = -1, way = { word = -1 }, page = "'Nobody died,' you said, about {foPlace}, like everybody else.", log = "'Nobody died,' you told the man at the bus stop. He had his arm in a sling. 'No,' he said. 'Nobody did.' He couldn't get his ticket out. You did it for him." } },
	{ "'I could have gone.'", { willpower = 1, sanity = 1, way = { word = 1 }, page = "You said it out loud, about {foPlace}: you could have gone.", log = "You said it in the queue for the tap. Nobody shouted. Somebody said, 'Well. Next time,' and moved up to make room for your bucket." } },
})
card("fo_now_blankets", "loss", "hall", "Four Hundred Blankets", "{foToll} Everyone who's left from {foPlace} is on the floor of the sports hall, under grey blankets. The door won't stay open by itself. Somebody has to stand there and hold it.", {
	{ "Hold the door", { willpower = 2, sanity = -2, way = { heart = 1 }, page = "You held a door for nine hours, after {foPlace}.", log = "You held it for nine hours. Four hundred people said thank you, one after another. By the end you'd have given anything for one of them to shout at you." } },
	{ "Take a family home with you", { charisma = 1, way = { heart = 2 }, loop = { home = -3, name = 5 }, page = "A family from {foPlace} lived with you for five weeks.", log = "They stayed five weeks. Every night the youngest lined up all the shoes by the door, pointing out. 'Just in case,' she said. You still do it." } },
	{ "Walk on", { sanity = -4, way = { heart = -1 }, page = "You walked past the sports hall, after {foPlace}, and heard the door bang.", log = "You'd got to the corner when you heard it bang shut. Then somebody opened it. Then it banged again. It went on like that all night." } },
})
card("fo_now_field", nil, "outskirts", "Forty Cows", "It came out past the last houses, at {foPlace}, on the {foNth} day. {foToll} This morning there are forty cows in the car park of the town hall. They seem to have formed a queue.", {
	{ "Find out whose cows they are", { charisma = 1, sanity = 3, way = { heart = 1 }, page = "You walked forty cows home, after {foPlace}.", log = "Their farmer had one arm strapped up and her boots on the wrong feet. You walked them home together. It took four hours, and she told you all forty names." } },
	{ "Walk the road and knock at every house", { willpower = 1, way = { nerve = 1 }, page = "You knocked at every house past {foPlace}.", log = "Eleven houses. Nine of them had smoke coming out of the chimney. You went back to the other two every day, until they did." } },
	{ "Read about it", { sanity = -1, page = "{foGateC} broke, and it was a small piece on page thirty.", log = "It was a very small piece, on page thirty, under a big photo of a cow." } },
})
card("fo_now_table", "turn", "guild_office", "Pass The Salt", "Your guild eats together on Fridays. Nobody mentions {foPlace}. {foToll} The desk rang five of you before it gave up, and all five are at this table. Somebody passes you the salt before you've asked.", {
	{ "'I said no to it.'", { sanity = 3, way = { word = 1 }, page = "You said it at the guild's table: you'd said no to {foGate}.", log = "It went very quiet. 'So did I,' said the one with the salt. Then the next one said it. It went all the way round the table. It was the best dinner you ever had there, and nobody ate it." } },
	{ "Talk about the weather", { sanity = -3, way = { word = -1 }, page = "Nobody at the guild's table said {foPlace}. You talked about the weather.", log = "It was going to be fine on Sunday. Everybody agreed about Sunday. You've never talked so long about a Sunday in your life." } },
	{ "Sign for the next three Gates", { willpower = 2, way = { nerve = 1 }, loop = { work = 4 }, page = "After {foPlace}, you put your name down three times.", log = "You wrote your name on three lines, one under the other. When you looked up, there was a queue behind you for the pen." } },
})
card("fo_now_again", "turn", "gate_street", "The Same Broom", "{foPlaceC}, this time. {foToll} You know the man who's sweeping up. You've seen him with that broom before, in another street. 'You came!' he says. Then he looks again. 'No. Sorry. I took you for somebody else.'", {
	{ "Take the other broom", { willpower = 1, sanity = 1, way = { heart = 1 }, page = "It happened again, at {foPlace}. You swept the street with a man you half knew.", log = "He showed you how. Glass first, then dust, and anything with a name on it goes in the box. At the end he shook your hand, as if you'd only just met. You had." } },
	{ "'I'm the one who didn't come.'", { willpower = 1, way = { word = 2 }, page = "You told the man with the broom that you were the one who didn't come. Both times.", log = "'Both times?' said the man. You nodded. He gave you the broom, and went and sat on the kerb. He'd been on his feet since Tuesday." } },
	{ "Nod, and keep walking", { sanity = -4, way = { heart = -1 }, page = "It happened again, at {foPlace}. You walked past the man with the broom.", log = "You could hear the broom all the way to the corner. He never missed a stroke." } },
})
card("fo_now_clip", "turn", "gate_street", "Second Nine", "You filmed {foGate} when it was only a light in the air. {foToll} Eleven million people have watched your clip. {foF} is in it, at second nine, waving somebody past.", {
	{ "Send it to {foF}'s family", { sanity = 1, way = { heart = 1 }, page = "You sent {foF}'s family the clip. {foF} was laughing in it.", log = "They wrote back. It was the only film anybody had of {foF} laughing. You hadn't noticed the laughing. You'd been filming the light." } },
	{ "Take it down", { sanity = -2, page = "You took the clip from {foPlace} down. It didn't stay down.", log = "It was gone by noon, and up again by one, with somebody else's name on it. They'd cut it at second eight." } },
	{ "Leave it up. It pays.", { means = 1, sanity = -2, way = { heart = -2 }, page = "The clip from {foPlace} paid for a very good chair.", log = "It paid for a very good chair. You don't sit in it much." } },
})
card("fo_now_form", "turn", "office", "Reason For Not Going", "A clerk rings, about {foPlace}. It isn't a telling-off. There's a form for when a Gate was offered to somebody, and then it broke. {foToll} 'Reason for not going,' she reads out. 'You can say anything. Nobody checks.'", {
	{ "'I was tired.'", { sanity = 1, way = { word = 1 }, page = "You told the form the truth about {foPlace}: you were tired.", log = "She typed it. It took five seconds. 'Me too,' she said, and you could tell that part wasn't for the form." } },
	{ "'I was afraid.'", { willpower = 2, way = { word = 1 }, page = "You told the form the truth about {foPlace}: you were afraid.", log = "The typing stopped. 'There's a box for that,' said the clerk. 'I've been here nineteen years, and nobody's ever used it.' She ticked it quite gently." } },
	{ "'Put that I was ill.'", { sanity = -2, way = { word = -2 }, page = "You told the form you'd been ill, the week {foGate} broke.", log = "'Get well soon,' said the clerk. A week later a card came, signed by the whole office. It keeps turning up." } },
})
card("fo_now_tape", nil, "gate_street", "One Glove", "The tape at {foPlace} is still up, where you ducked under it and went home. {foToll} People have been tying things to it: a scarf, a bus ticket, one glove. You can hardly see the tape.", {
	{ "Tie something on", { sanity = 2, page = "You tied your own door key to the tape at {foPlace}.", log = "All you had on you was your door key. You tied it on. You slept at a friend's for two nights, and didn't mind it at all." } },
	{ "Find it a wall, and a roof", { charisma = 1, way = { heart = 1 }, page = "You found a wall for the things people tied to the tape at {foPlace}.", log = "You asked everybody first. That took a week. It's all on a wall now, under a little roof, so the scarf stays dry." } },
	{ "Go round by the other street", { sanity = -2, way = { heart = -1 }, page = "You go round by the other street now, not past {foPlace}.", log = "The other street's nice. It has a tree. You know that tree very well by now." } },
})

-- ── somebody you know was near it ──
card("fo_now_gone", "loss", "home", "Two Cups", "{foNearC} was near {foPlace} when it broke. A policeman told you, with his hat under his arm. That was hours ago. There are two cups on the table. You put them both out, without thinking.", {
	{ "Ring everyone. Fill the kitchen.", { sanity = 3, way = { heart = 1 }, loop = { home = 5 }, page = "{foNearF} died at {foPlace}. You filled the kitchen with people.", log = "Nobody knew what to say. So they said what {foNearF} used to say. By midnight the whole kitchen was doing the voice." } },
	{ "Go to the street, and dig", { willpower = 2, sanity = -2, way = { nerve = 1 }, page = "{foNearF} died at {foPlace}. You dug till somebody took the shovel.", log = "You dug until somebody took the shovel out of your hands. He'd come to dig for his brother. You did the rest of the street together, and never asked his name." } },
	{ "Wash the cup. Hang it up.", { sanity = -1, page = "{foNearF} died at {foPlace}. The second cup is still on its hook.", log = "It's still on its hook. Nobody uses it, and nobody has ever asked you why." } },
})
card("fo_now_ward", "family", "clinic", "Bed Nine", "{foNearC} is in bed nine, in plaster up to the shoulder. {foGateC} broke on the {foNth} day. {foNearF} is pleased to see you, and that's the worst of it. 'They said somebody would come,' says {foNearF}. 'For the Gate, I mean. So I waited a bit.'", {
	{ "'It was me they rang.'", { willpower = 1, sanity = 3, way = { word = 1 }, page = "You told {foNearF}, in bed nine, that it was you they'd rung.", log = "{foNearF} looked at the plaster for a long time, and then held out the pen. 'Then you're signing it first,' said {foNearF}. 'Neatly.'" } },
	{ "Stay till they throw you out", { sanity = 2, way = { heart = 1 }, page = "You sat by bed nine till they threw you out, and then you came back.", log = "They threw you out at eight. At nine you came back in a white coat you'd found on a hook. It said SANDRA. You lasted until the second biscuit." } },
	{ "'Who did they ring?'", { sanity = -5, way = { word = -2 }, page = "{foNearF} never found out who they'd rung, about {foPlace}. You asked who it was.", log = "'No idea,' said {foNearF}. 'Somebody busy.' You peeled an orange, very carefully. It took you the whole of visiting time." } },
})
card("fo_now_gym", "family", "school", "Nine Hours In The Gym", "{foGateC} broke on the {foNth} day. {foToll} {foNearF} is fine. They all sat in the gym for nine hours, and sang till they'd run out of songs. {foNearF} has hold of your sleeve, and isn't going to let go.", {
	{ "Carry {foNearF} home", { strength = 1, sanity = 4, way = { heart = 1 }, page = "You carried {foNearF} home from the gym, after {foPlace}.", log = "It was two miles. {foNearF} was much too big for it, and said so, and was asleep before the first corner. You couldn't lift a cup for a week." } },
	{ "'What did you sing last?'", { sanity = 3, page = "{foNearF} sang the alphabet backwards all the way home.", log = "'The alphabet,' said {foNearF}. 'Then we did it backwards.' They did it backwards the whole way home. You can join in from Q." } },
	{ "'It's over now.'", { sanity = -2, way = { heart = -1 }, page = "'Is it over?' said {foNearF}, after {foPlace}.", log = "'Is it?' said {foNearF}, and let go of your sleeve. You'd hoped they'd hold on a bit longer." } },
})
card("fo_now_rang", "turn", "bus", "The Last Bus Out", "{foNearC} was on the last bus out of {foPlace}, because you rang. {foToll} {foNearF} keeps turning the phone over. 'There were people waiting for the next one,' says {foNearF}. 'How did you know?'", {
	{ "Tell it from the start", { willpower = 1, sanity = 2, way = { word = 1 }, page = "You rang {foNearF}, and nobody else. You told {foNearF} why.", log = "{foNearF} didn't say anything for two stops. Then: 'I'd have rung you, too.' It was true. It didn't help as much as you'd both hoped." } },
	{ "'I just had a feeling.'", { sanity = -2, way = { word = -1 }, page = "'I had a feeling,' you told {foNearF}, about {foPlace}.", log = "'You and your feelings,' said {foNearF}. These days {foNearF} asks you if it's going to rain." } },
	{ "Start a list of everyone's number", { charisma = 1, way = { heart = 2 }, page = "After {foPlace}, you and {foNearF} wrote down everybody's number.", log = "You went up and down the stairs together with a notebook. There are three hundred and twelve numbers in it now. When the next one opens, it's your phone that starts it." } },
})
card("fo_now_alone", "family", "clinic", "Carried Out On A Door", "Nobody went to {foPlace}. So {foNear} did, alone, and it broke anyway. {foToll} A man carried {foNearF} out on a door. It was his own front door. 'I thought you'd be right behind me,' says {foNearF}.", {
	{ "'I should have been.'", { willpower = 1, sanity = 1, way = { word = 1 }, page = "{foNearF} went into {foGate} alone. You should have been right behind.", log = "'Yes,' said {foNearF}. Then, after a bit: 'Next one, you go first. I'll be right behind you. I'll be SO close.'" } },
	{ "Take the man his door back", { strength = 1, sanity = 3, way = { heart = 1 }, page = "You carried a man's front door home, after {foPlace}, and hung it.", log = "It had a nine on it. You hung it yourself, and it sticks. He says it never used to. He says he likes knowing when somebody's home." } },
	{ "'Nobody asked you to go.'", { sanity = -4, way = { heart = -2 }, page = "'Nobody asked you to go,' you told {foNearF}.", log = "'No,' said {foNearF}. 'Nobody did.' It was quiet for so long that a nurse looked in to see if you'd gone." } },
})

return out
