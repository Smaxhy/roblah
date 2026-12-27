--[[
	WHAT PEOPLE SAY, SORTED BY WHO SAYS IT AND WHEN (ORIGINAL GAME CONTENT; server, plain data).

	Short: it stands over somebody's head for three seconds (server/HunterLive/NpcTalk says when, how
	seldom, and never two at once). In a Gate: Lines.gate[when][who]. who is a class (tanker, healer,
	assassin, ranger, mage, fighter), a nature (Lines.NATURES: brave, careful, cheerful, proud, dry,
	quiet), "close" (somebody you are bonded with) or "any".

	{first} the Hunter's first name   {rank} their rank   {guild} their guild   {gate} their last Gate
	{boss}  what they put down in it
]]
local Lines = {}

Lines.NATURES = { "brave", "careful", "cheerful", "proud", "dry", "quiet" }

-- ══ THE ONES WHO COME INTO A GATE WITH YOU ══
Lines.gate = {
	-- just inside
	start = {
		any = { "Watch your feet in here.", "Slow first. Then fast.", "Count the doors on the way.", "Straps tight? Good.", "Smells like wet stone.", "Same rule as ever. We all walk out.", "Stay where I can see you." },
		tanker = { "I go in first.", "Keep my shield in front of you.", "If it's big, leave it to me." },
		healer = { "If it bleeds, tell me early.", "Don't run where I can't reach.", "I packed extra. Don't need it." },
		assassin = { "I'll go round.", "Don't look for me.", "Two ways out. I counted." },
		ranger = { "I'll keep the long view.", "Give me a clear line.", "No wind in here. Good." },
		mage = { "Don't crowd me when I cast.", "The air's thick. I can use that.", "Let them bunch up." },
		fighter = { "Let's get some work done.", "I sharpened this for today.", "I'll hold the left." },
		brave = { "Finally.", "Come on, then." },
		careful = { "Nobody runs ahead.", "We can still turn round. Just saying." },
		cheerful = { "Home by supper.", "I had two breakfasts for this." },
		proud = { "Try to keep up.", "I've done worse alone." },
		dry = { "Lovely place. Who's the decorator?", "Another hole in the world. Great." },
		quiet = { "Ready.", "After you." },
		close = { "I'm not losing you in here.", "You watch your left. I'll do the rest." },
	},
	-- a hall wakes
	fight = {
		any = { "Here they come.", "Spread out.", "One at a time.", "Don't let them get round us.", "The left one's mine.", "Eyes up." },
		tanker = { "On me!", "Get behind me!", "Look at me. Only at me." },
		healer = { "I'm right behind you.", "Stay near the shield." },
		assassin = { "Keep them looking at you.", "Their backs are open." },
		ranger = { "I've got the far ones.", "Shooters at the back." },
		mage = { "Bunch them up for me.", "Cover me. Two breaths." },
		fighter = { "I'll take this side.", "Good. I was getting cold." },
		brave = { "Now we're talking.", "More! Bring more!" },
		careful = { "Slow. Let them come to us.", "Backs to the wall." },
		cheerful = { "Oh good, company.", "Who invited all of you?" },
		proud = { "Is that all of them?", "Leave some. No, don't." },
		dry = { "They don't look pleased.", "Of course there's more." },
		quiet = { "Yours. Mine.", "Here." },
	},
	-- one of them is not like the others
	big = {
		any = { "That one's not like the others.", "Big one. Careful.", "Mind that one's arms." },
		tanker = { "The big one's mine.", "I've got it. Hit its back." },
		healer = { "Nobody gets clever with that one." },
		assassin = { "Big ones have soft backs." },
		ranger = { "I'll slow the big one." },
		mage = { "That one will take two." },
		fighter = { "Leave the big one till last." },
		brave = { "Dibs on the big one." },
		dry = { "Somebody ate well." },
	},
	-- before the boss (never over its own words)
	boss = {
		any = { "That's the one.", "Everybody breathe.", "Same as the small ones. Only more." },
		tanker = { "When it turns, you hit.", "It looks at me. Nobody else." },
		healer = { "I'll keep you standing. Go.", "Don't bleed all at once." },
		assassin = { "Give me its back.", "Ten seconds behind it. That's all." },
		ranger = { "I can see its neck from here.", "I'll find the soft part." },
		mage = { "I'm saving the good one.", "Make it stand still for me." },
		fighter = { "Stay out of its front.", "I'll be on its other side." },
		brave = { "I like this part." },
		careful = { "Watch the floor. Always the floor." },
		cheerful = { "It's smaller than the last one. No?" },
		proud = { "Watch and learn." },
		dry = { "It has our names on it. Rude." },
		quiet = { "Now." },
		close = { "If I say run, you run.", "Nobody's dying today. Not you." },
	},
	half = {
		any = { "It's slowing down.", "Halfway.", "Don't get greedy now." },
		healer = { "Half done. Don't get careless." },
		brave = { "It felt that one!" },
		careful = { "It gets worse from here." },
		dry = { "Now it's angry. Lovely." },
	},
	-- one word, and it has to be right (which way is worked out from where you look)
	left = { any = { "Left!", "Go left!", "Left, left!" } },
	right = { any = { "Right!", "Go right!", "Right, right!" } },
	back = { any = { "Back!", "Get back!", "Step back!" } },
	front = { any = { "Forward!", "Go through!", "Under it!" } },
	behind = { any = { "Behind you!", "Your back!", "Turn round!" } },
	-- you are badly hurt
	low = {
		any = { "You're bleeding. Step back.", "Drink something!", "Enough. Back off a second." },
		healer = { "Hold still. I've got you.", "Come to me. Now.", "Step back. Let me work." },
		tanker = { "Behind the shield. Go!", "Get behind me. Now." },
		fighter = { "Get behind me. Now." },
		close = { "Don't you dare, {first}." },
	},
	-- they fall, and are helped up
	down = {
		any = { "I'm down...", "Legs are gone.", "Give me a hand here.", "That one got me." },
		brave = { "It's nothing. Help me up." },
		cheerful = { "Floor's nice, actually." },
		proud = { "I slipped." },
		dry = { "Well. Ow." },
		quiet = { "Hey. Here." },
	},
	up = {
		any = { "Thanks.", "I owe you one.", "I'm good. I'm good.", "That'll leave a mark." },
		brave = { "Where is it? I'm not done." },
		careful = { "Never again. I mean it." },
		cheerful = { "Did anybody see that? No? Good." },
		proud = { "I had it." },
		dry = { "Best rest I had all week." },
		close = { "I knew you'd come." },
	},
	-- a hall is done
	clear = {
		any = { "Clear.", "That's all of them.", "Nobody hurt? Good.", "Catch your breath.", "Next door, then.", "Check the corners." },
		tanker = { "Arm's still on. Good." },
		healer = { "Show me your hands. Fine. Go." },
		assassin = { "None left breathing." },
		ranger = { "I want my arrows back." },
		mage = { "Give me a moment. Head's ringing." },
		fighter = { "That's my warm-up." },
		cheerful = { "I got four. Who's counting?" },
		proud = { "I got the most. Obviously." },
		dry = { "Somebody has to mop this." },
	},
	-- standing about
	still = {
		any = { "My boots are full of sand.", "I could eat.", "You hear dripping?", "Somebody scratched a name here.", "One more and I can pay for the roof.", "I sleep better after these. Odd.", "My knee says rain.", "Who packed the rope?", "It's older than it looks, this place.", "Is it always this cold?", "I left the window open at home." },
		tanker = { "Shield's got a new dent. That's nine.", "My back will talk about this tomorrow.", "My mother thinks I lift boxes." },
		healer = { "Water. All of you. Now.", "I still count everybody twice.", "Used to faint at blood. True story." },
		assassin = { "Somebody walked here before us.", "I don't like walls that listen.", "That door opens inward. Remember it." },
		ranger = { "Eleven left. Eleven's enough.", "String's damp. I hate damp.", "Something nested up there." },
		mage = { "My teeth hum in here.", "Cold hands, warm spells. Old joke.", "The stones are still warm. Why?" },
		fighter = { "My wrist clicks. Hear it?", "I had this blade before I had a job.", "I owe my landlord two months." },
		brave = { "I could do this all night.", "Why did we stop?" },
		careful = { "I wrote my sister before we came.", "We stay together. Yes?" },
		cheerful = { "Next time I bring soup.", "Good acoustics in here." },
		proud = { "I was on a poster once.", "They'll want to hear about this one." },
		dry = { "Nice. Quiet. Something's wrong.", "I turned down an office for this." },
		quiet = { "Hm.", "Nice, this." },
		close = { "You're different in here. Better.", "Remember to eat tonight, {first}." },
	},
	-- you have been here a while and there is a way on
	way = {
		any = { "This way.", "The way on's over here.", "Through here, I think.", "Door's on this side." },
		ranger = { "I saw the way on. Here." },
		dry = { "We've been round twice. This way." },
		careful = { "I feel air from here." },
		quiet = { "Here." },
	},
	-- it is over
	win = {
		any = { "That's it. That's it!", "Everybody in one piece?", "We all walk out. Told you.", "I want a bath.", "Quiet again. Nice.", "My arms are dead." },
		tanker = { "Never moved me. Not once.", "New shield. I'm buying a new shield." },
		healer = { "All breathing. My favourite number.", "Sit. Let me look at that." },
		assassin = { "It never saw me.", "Cleaner than last time." },
		ranger = { "Did you see that last shot?", "Not one wasted. Well. One." },
		mage = { "I can't feel my fingers. Worth it.", "Somebody catch me if I fall." },
		fighter = { "That's rent.", "Good work. All of you." },
		brave = { "Again! Let's go again!" },
		careful = { "Out. Now. Before it changes its mind." },
		cheerful = { "First round's on me!" },
		proud = { "As expected." },
		dry = { "Well, it's dead. Lunch?" },
		quiet = { "Good.", "Done." },
		close = { "Glad it was you in there with me.", "You scared me twice. Twice, {first}." },
	},
}

function Lines.count(t: any?): number
	local n = 0
	for _, v in t or Lines do
		if type(v) == "string" then
			n += 1
		elseif type(v) == "table" then
			n += Lines.count(v)
		end
	end
	return n
end

-- ══ THE PEOPLE OF THE CITY ══ (server/HunterLive/StreetLife: one line near you every 20 to 40 seconds,
-- about what is so right now. {gate}: the rank of the Gate you just came out of. {guild}: yours)
Lines.street = {
	-- your badge, by rank
	rank = {
		{ "New badge? Good luck in there.", "They start everybody on the small ones.", "Eat something first, Hunter.", "You look about my son's age. Be careful.", "Small Gates bite too.", "First week? Buy better boots." },
		{ "Morning, Hunter.", "Is it true you get used to the smell?", "That badge suits you.", "D-rank. Good. Our street needs one.", "You people never walk slowly, do you?" },
		{ "A Hunter on our street. I'll sleep tonight.", "C-rank. That's proper work.", "Do you take requests? My cellar hums.", "You'd carry my shopping, wouldn't you? I'm joking." },
		{ "That's a B-rank. Don't point.", "B-rank. You've seen things, haven't you.", "I moved my chair so I could watch you go by.", "One of the real ones. Look at the walk." },
		{ "Is that an A-rank? Here?", "Act normal. Act normal.", "Make some room. A-rank coming through.", "I'll tell this at supper and nobody will believe it.", "The good coffee's on the left, Hunter. Trust me." },
		{ "S-rank. That's an S-rank.", "Nobody's going to believe me.", "The air's different when you walk by.", "I queue for bread on the same street as an S-rank.", "Don't stare. All right, stare." },
	},
	-- you came out of a Gate and it is shut
	won = {
		"That was the {gate} Gate? And you walked out?", "It's gone. Look, the light's gone.", "You closed it. My shop's right there. Thank you.",
		"Drink something. You've earned it.", "I counted the minutes for you.", "Did it hurt?", "One {gate} less. Good work, Hunter.",
		"You've got dust in your hair. Gate dust!", "Somebody's going to sleep well tonight. Me.", "I had my bag packed. I can unpack it.",
		"That's how it's done.", "My window stopped shaking. Was that you?",
	},
	lost = {
		"You're out. That's what counts.", "Sit down a minute. Nobody's looking.", "Water? Take mine.", "It'll still be there tomorrow. So will you.",
		"Smart. You came back.", "Bad one, was it?", "Even the big names walk out sometimes.",
	},
	armed = {
		"Is that thing sharp? Don't show me.", "I'll just go round you.", "Is something coming? Should I run?", "There's people here, Hunter. Point it down.",
		"Mind the awning with that.", "My insurance doesn't cover swords.",
	},
	ran = { "Go, go!", "Mind out! Hunter!", "Where's the fire?", "Slow down, the kerb's wet!", "Late for a Gate?", "My hat!" },
	-- a Gate stands open somewhere near
	open = {
		"Up there. Over the roofs. See it?", "Is it meant to hum like that?", "Blue, you walk. Red, you run.", "That's two streets from my mother's.",
		"Don't film it. Walk.", "The shops are shutting. That says enough.", "Every dog on the street went quiet.", "How long before it opens properly?",
		"Somebody's going in, right? Right?", "I felt it in my teeth.",
	},
	broke = { "Run!", "This way! This way!", "Leave the bags!", "Not that street!", "The shelter's round the corner!", "Don't look back!" },
	calm = { "Is it over?", "I left my soup on.", "Everybody here? Count.", "I need to sit down.", "My knees are still running." },
	rain = {
		"Of course I left it at home.", "It was sunny an hour ago.", "Mind the puddle.", "These shoes are finished.", "Smells good, though. Rain.",
		"Two people fit under this. Three don't.", "My washing's out. My washing's out!", "It only rains when I carry paper bags.",
	},
	fog = { "Can't see the tower today.", "Keep by the wall.", "Something could stand right there and we'd never know.", "I waved at a lamp post." },
	morning = { "First coffee. Then words.", "Late. I'm so late.", "Bread's still warm. Go.", "Quiet night. I checked twice.", "They open at seven. It's seven. Hello?", "I like the street before everybody's on it." },
	noon = { "Dumplings or noodles?", "The queue's round the corner again.", "Twenty minutes for lunch. Twenty!", "I walked here for the soup and I'd do it again." },
	evening = { "Long day.", "The lights are coming on. I like this bit.", "Home. Feet up.", "One more shop, then home.", "Sky's a good colour tonight." },
	night = {
		"Quiet tonight.", "The last bus is gone.", "Walk where the lamps are.", "I can't sleep since the siren.", "You're out late too, Hunter.",
		"Even the pigeons went home.", "It's never this quiet for long.",
	},
	-- what each part of the city talks about
	place = {
		downtown = { "The lift's broken. Forty floors.", "That screen never sleeps.", "A meeting about meetings.", "You can see three Gates from my desk. Could, I mean.", "I eat lunch by the fountain. It drowns out the phones." },
		guild = { "They're hiring at the tall one.", "My cousin polishes their armour.", "Don't look at the crest too long. They come over and talk.", "Everyone here walks like they own a sword.", "New banners. Somebody made a good week." },
		hillside = { "My neighbour sings. Badly.", "The stairs keep me young.", "Best view in the city and no lift.", "The cat's on the roof again.", "You can hear the whole city from up here." },
		market = { "Never pay the first price.", "Third stall. Trust me.", "They moved the spice man again.", "Two for one, today only. Every day.", "I came for onions. I have a lamp now." },
		harbor = { "Crane three's stuck again.", "The night shift pays double. The night shift is cold.", "That box has been here since spring.", "You smell the sea first, then the diesel." },
		river = { "The water's high today.", "I saw a light down there. Under it.", "Fish are back. My uncle says.", "This bridge hums when the wind's right.", "Best place to think. Or not to." },
		southbank = { "School's out at three. Mind the bikes.", "Quiet street. We like it quiet.", "We all know each other here.", "Somebody planted tulips by the bus stop." },
		park = { "The ducks came back.", "I walk here so I don't think.", "The best bench is by the pond.", "Run on the grass, not the path.", "The trees were taller before the Break. They're trying." },
		newtown = { "They build faster than we can move in.", "Dust. Everywhere, dust.", "My flat's got no number yet. The post hates me.", "That crane is my alarm clock." },
	},
	guild = { "{guild}. I know that crest.", "You're with {guild}? Good people.", "Is {guild} taking anyone on? Asking for me.", "My street sleeps better since {guild} walks it.", "{guild} fixed my door. After breaking it." },
	-- somebody who sells things
	seller = {
		"Fresh! Fresh this morning!", "Hunter price! Because I like you!", "Last three, then I go home.", "Taste first. Then you'll pay.", "Not that one. That one's for looking at.",
		"Hot, hot, mind your fingers!", "No, no change for a mana stone.", "You again? Good. You again!",
	},
	-- two who talk: one says it, the other answers
	pairs = {
		{ "Did you lock the door?", "I locked it. You checked it. Twice." },
		{ "My sister wants to be a Hunter.", "Tell her about the paperwork." },
		{ "What's a mana stone cost now?", "More than my car." },
		{ "They say you can hear one before it opens.", "That's your fridge." },
		{ "Do you think they get scared? Hunters?", "The good ones do." },
		{ "He bought a sword. He works in a bank.", "Safest bank in the city, then." },
		{ "One more month and we move.", "You said that three Gates ago." },
		{ "Rain or snow?", "Soup." },
		{ "Your tea's going cold.", "I like it when it gives up." },
		{ "Grandpa wants to see a Gate up close.", "Grandpa can watch the news." },
		{ "I saw somebody jump over the bus.", "Over it? Not onto it?" },
		{ "There's a new bakery on the corner.", "The old one was a crater." },
		{ "How's the new flat?", "No windows yet. Great view." },
		{ "They fixed the road already.", "They've had practice." },
		{ "If you could have one power?", "Parking." },
		{ "You look tired.", "I look employed." },
		{ "They named a noodle after an S-rank.", "Is it any good?" },
		{ "I counted nine Hunters this morning.", "Last winter I counted none." },
		{ "Do you still pack a bag?", "It's by the door. It's always by the door." },
		{ "My boss wants us in at eight.", "Your boss has a shelter. We have a desk." },
		{ "She went in as a porter.", "And came out with a house. I heard." },
		{ "What do they do with the big ones? After?", "I don't ask. I like meat." },
		{ "The kids play Gate now. One's always the boss.", "Mine wants to be the boss." },
		{ "I miss when the news was boring.", "I miss when I watched it for the weather." },
		{ "Did you feed the cat?", "The cat says no. The cat lies." },
		{ "Is that him? From the poster?", "Shorter. Definitely shorter." },
		{ "Do you want half?", "I want the bigger half." },
		{ "How's your back?", "It knows when a Gate's coming. So, busy." },
	},
}

return Lines
