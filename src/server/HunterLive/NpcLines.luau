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

return Lines
