--[[
	THE NEWS'S WORDS FOR A GATE (Engine/HunterWorld's HW.headline reads these through
	Spec.hunterWorld.news). ORIGINAL GAME CONTENT: no canon guild, Hunter or incident is named
	here. The canon events keep their own headlines, on their own years.

	One pool of headlines for each way a Gate can end, plus short blurbs that can follow one.
	A line is { "text", key = value... }. It can be picked only when every key it sets matches
	the Gate. A line that sets more keys is a little likelier when it fits, so the place, the
	rank and the year show through. The keys:
		c   = "none" | "some"     the people the Gate hurt: nobody, or some lost
		hl  = "none" | "some"     Hunters lost or injured in the raid
		r   = "low" | "mid" | "high"   the reading: E and D, C and B, A and S
		u   = true | false        in the city, or out in the hills, the farms, the coast
		m   = "crisis"            only in a High-Danger World
		e   = "first" | "settled" | "story" | "after"   the year: the first Gates (0-1), the
		      years after (2-7), the years of the story (8-12), and after it
		k   = "korea" | "japan" | "usa" | "china" | "india" | "uk" | ...   the country (Countries.luau)
		t   = "calm" | "loud" | "official" | "proud" | "worried"   the city's news tone (newsTone)
		g   = true                a guild is named for the raid
	The words fill in from the Gate:
		{rank} C-rank    {where} the place, the city    {place}    {city}    {country}
		{assoc} / {Assoc} its Hunter Association    {guild} / {Guild} who raided it
		{monster} / {Monster} what came out    {env} what's inside
		{people} "1 person" / "12 people" the Gate hurt    {hunters} "1 Hunter" / "4 Hunters" lost
	Roblox-safe: people are "lost", "missing" or "injured"; nothing is described.
	HW.headline never shows one player the same line twice in a row.
]]

local N = {}

-- the headlines, by outcome
N.headlines = {
	-- a Gate raided and closed (the news names who raided it)
	cleared = {
		{ "{rank} Gate at {where} cleared by {guild}." },
		{ "{Guild} closes {aRank} Gate at {where}." },
		{ "Gate closed at {where}: {guild} cleared the {rank} dungeon in a day." },
		{ "The {rank} Gate at {where} is gone. {Guild} took the raid." },
		{ "{Guild} walks out of {aRank} Gate at {where} with its boss down." },
		{ "{Guild} clears {aRank} Gate full of {monster} at {where}." },
		{ "{Assoc} confirms: {guild} cleared the {rank} Gate at {where}." },
		{ "{ARank} Gate opens at {where}; {guild} has it closed by evening.", u = true },
		{ "Traffic is moving again at {place} after {guild} cleared {aRank} Gate.", u = true },
		{ "Hikers kept back while {guild} cleared {aRank} Gate at {where}.", u = false },
		{ "{ARank} Gate out past {city} is cleared by {guild}.", u = false },
		{ "Small Gate, quick job: {guild} clears the {rank} Gate at {where}.", r = "low" },
		{ "{Guild} clears {aRank} Gate at {where}, and brings everyone home.", r = "mid", hl = "none" },
		{ "A hard raid at {where}, but {guild} cleared the {rank} Gate.", r = "high" },
		{ "{Guild}'s first team pulled back hurt; a second team cleared the {rank} Gate at {where}.", hl = "some" },
		{ "{rank} Gate at {where} cleared on the second try. {hunters} injured.", hl = "some" },
		{ "Hunters are still a new word, and {guild} just cleared a Gate at {where}.", e = "first" },
		{ "Another week, another Gate: {guild} closes {aRank} at {where}.", e = "settled" },
		{ "In a year of bigger Gates, {guild} clears {aRank} one at {where}.", e = "story" },
		{ "The Gates keep coming, and {guild} keeps closing them: {aRank} at {where}.", m = "crisis" },
		{ "{Guild} clears {aRank} Gate at {where} with the next one already open across town.", m = "crisis", u = true },
		{ "Korea's Hunters clear another: {guild} closes {aRank} Gate at {where}.", k = "korea" },
		{ "{Guild} clears {aRank} Gate at {where}, and the trains run on time again.", k = "japan", u = true },
		{ "{Assoc} signs off on {aRank} clear at {where} by {guild}.", k = "usa" },
		{ "{Guild} clears {aRank} Gate at {where}; {assoc} reports the area safe.", k = "china" },
		{ "Crowds cheer as {guild} walks out of {aRank} Gate at {where}.", k = "india", u = true },
	},
	-- an S-rank Gate, raided and closed
	s_cleared = {
		{ "S-RANK GATE at {where}. {Assoc} fielded its top guilds; the Gate is closed." },
		{ "The S-rank Gate at {where} is gone. {city} breathes out." },
		{ "S-RANK RAID: the top guilds of {country} close a Gate at {where}." },
		{ "An S-rank Gate at {where} is cleared before it could break. {Assoc} thanks every Hunter who went in." },
		{ "S-rank Gate at {where} is closed. {Guild} led the raid.", g = true },
		{ "S-rank Gate at {where} closed. {hunters} injured holding the line.", hl = "some" },
		{ "S-rank Gate at {where} closed, and every Hunter came home.", hl = "none" },
		{ "In a year of S-rank Gates, one more at {where} is closed.", m = "crisis" },
		{ "Another S-rank Gate, at {where}, is closed. The Gates are getting bigger.", e = "story" },
		{ "An S-rank Gate in the wilds near {city} is closed before it reached the roads.", u = false },
	},
	-- a Gate broke, and Hunters held it
	break_contained = {
		{ "Dungeon Break at {where} ({rank}) contained. No one was hurt.", c = "none" },
		{ "{rank} monsters broke out at {where}; Hunters stopped them before anyone was hurt.", c = "none" },
		{ "Close call at {place}: {aRank} Dungeon Break, held at the edge of {city}. No injuries.", c = "none", u = true },
		{ "Dungeon Break contained at {where} ({rank}). {people} lost.", c = "some" },
		{ "The {rank} Dungeon Break at {where} is over. {people} lost, many more injured.", c = "some" },
		{ "Hunters hold {aRank} Dungeon Break at {where}. {city} counts {people} lost.", c = "some" },
		{ "{ARank} Gate broke at {where}. The response team held the line." },
		{ "{Monster} came out of {aRank} Gate at {where}; Hunters held them in the street.", u = true },
		{ "Evacuation drills pay off at {where}: {aRank} Dungeon Break is held.", u = true },
		{ "{rank} monsters out of a Gate near {where} were stopped before they reached a town.", u = false },
		{ "Another Dungeon Break, at {where} ({rank}), held by Hunters stretched thin.", m = "crisis" },
		{ "A Gate at {where} broke, and the city's few Hunters held it.", e = "first" },
		{ "{ARank} Dungeon Break at {where} is contained after a long night.", r = "high" },
	},
	-- a Gate nobody had found broke, and Hunters held it
	break_unseen = {
		{ "An unreported {rank} Gate near {where} broke. Hunters contained it; {people} lost.", c = "some" },
		{ "Nobody had reported the Gate near {where} until its {rank} monsters came out. Contained; {people} lost.", c = "some" },
		{ "{ARank} Gate nobody had found broke near {where}. Hunters held it, and no one was hurt.", c = "none" },
		{ "Hunters contain {aRank} Dungeon Break from a Gate nobody knew was there, near {where}." },
		{ "{Assoc} asks people near {city} to report anything strange after a hidden {rank} Gate broke." },
		{ "A Gate hidden in the hills near {city} broke before anyone found it. Contained.", u = false },
	},
	-- a Gate broke, and its monsters got out
	break_spread = {
		{ "DUNGEON BREAK at {where}: {rank} monsters spread before Hunters could contain them. {people} lost.", c = "some" },
		{ "{ARank} Gate broke at {where} and Hunters could not hold it. {people} lost.", c = "some" },
		{ "DUNGEON BREAK in {city}: {monster} pour out of {aRank} Gate at {place}." },
		{ "Monsters from {aRank} Gate at {where} reached the next district before Hunters stopped them.", u = true },
		{ "{city} under emergency orders after {aRank} Dungeon Break at {place}." },
		{ "{rank} DUNGEON BREAK: {where} evacuated as {monster} spread.", r = "high" },
		{ "Another break the guilds couldn't stop: {rank} monsters loose from {where}.", m = "crisis" },
		{ "{rank} monsters from a Gate near {where} reached the villages before Hunters did.", u = false },
		{ "Nobody knew what to do yet: {aRank} Dungeon Break spreads from {where}.", e = "first" },
		{ "{rank} Dungeon Break at {where}. {Assoc} calls in every guild it can reach.", e = "story" },
	},
	-- an S-rank break nobody could hold
	zone_lost = {
		{ "CATASTROPHE: an S-rank Dungeon Break overruns {city}. The area is being evacuated and sealed." },
		{ "{city} evacuated: an S-rank Dungeon Break could not be held, and the area is sealed." },
		{ "An S-rank Gate broke at {where}. {Assoc} has drawn a line around {city} and closed it." },
		{ "S-RANK DUNGEON BREAK: {city} is lost. Everyone who could leave has left." },
		{ "The district around {place} is sealed after an S-rank Dungeon Break. {people} lost.", c = "some" },
		{ "{country} mourns {city}: an S-rank Dungeon Break has overrun it." },
		{ "Another city sealed in a High-Danger year: an S-rank Dungeon Break overruns {city}.", m = "crisis" },
	},
	-- a Red Gate: nobody came out
	red_lost = {
		{ "{ARank} raid at {where} has not come out. {Assoc} says the Gate turned red." },
		{ "RED GATE at {where}: the {rank} raid party is missing." },
		{ "The Gate at {where} turned red with {guild} inside. Nobody has come out.", g = true },
		{ "{hunters} missing after {aRank} Gate at {where} turned red." },
		{ "The reading said {rank}. Then the Gate at {where} turned red, and the raid did not return." },
		{ "Families wait outside a red Gate at {where}. The raid party is still missing." },
		{ "Another Red Gate, at {where}. Another raid party missing.", m = "crisis" },
		{ "Something new: a Gate at {where} turned red after the raid went in. The raid is missing.", e = "first" },
	},
	-- a Red Gate: some came out
	red_survivors = {
		{ "Survivors walk out of a Red Gate at {where}. {hunters} lost inside." },
		{ "The Red Gate at {where} opens again: {guild}'s raid party is out, {lost} fewer than went in.", g = true },
		{ "RED GATE at {where}: the raid fought its way to the boss and out. {hunters} lost." },
		{ "Survivors of a Red Gate at {where} speak of {env}, and of the cold." },
		{ "A Gate at {where} read {rank} and turned red. The raid came out injured, {lost} short." },
		{ "{Assoc} confirms survivors from the Red Gate at {where}, and {hunters} missing." },
	},
	-- a Double Dungeon: nobody came out
	double_lost = {
		{ "A low-rank raid at {where} has not come out. {Assoc} is investigating what was inside." },
		{ "The {rank} Gate at {where} was hiding something. The raid party is missing." },
		{ "Hunters missing in {aRank} Gate at {where}; investigators speak of a second dungeon inside." },
		{ "{hunters} missing after a routine {rank} raid at {where}. Nobody can explain it." },
		{ "A dungeon inside a dungeon? {Assoc} closes the Gate at {where} after its raid vanished." },
	},
	-- a Double Dungeon: a few came out
	double_survivors = {
		{ "A low-rank raid at {where} ended in disaster. {Assoc} is investigating what was inside." },
		{ "Survivors of {aRank} raid at {where} say there was a second dungeon behind the first." },
		{ "A few Hunters walk out of {aRank} Gate at {where}. {hunters} are missing." },
		{ "The {rank} Gate at {where} was not what it read. {hunters} lost; the survivors won't talk." },
		{ "{Assoc} seals {aRank} Gate at {where} after survivors describe a hidden door in the boss room." },
	},
}

-- which blurbs go with which headlines
N.groups = {
	cleared = "clear", s_cleared = "clear",
	break_contained = "break", break_unseen = "break", break_spread = "break", zone_lost = "break",
	red_lost = "red", red_survivors = "red", double_lost = "double", double_survivors = "double",
}

-- the short lines that can follow a headline: its group's, and the ones any Gate can have
N.blurbs = {
	clear = {
		{ "Crystal collectors went in after the boss fell." },
		{ "The Gate closed about an hour after its boss fell." },
		{ "The porters carried the crystals out by hand." },
		{ "Nobody nearby was hurt.", c = "none" },
		{ "Shops near the Gate reopen tomorrow.", u = true },
		{ "Local schools reopen in the morning.", u = true },
		{ "Rangers will check the area for strays.", u = false },
		{ "The guild's healers treated {hunters} on site.", hl = "some" },
		{ "The crystals go to auction next week.", r = "high" },
	},
	["break"] = {
		{ "Shelters near {place} stay open tonight.", u = true },
		{ "Hunters are sweeping the area for stragglers." },
		{ "Families can check the shelter lists at city hall.", c = "some" },
		{ "{Assoc} is asking why the Gate wasn't raided in time." },
		{ "Volunteers are bringing food and blankets to the shelters." },
		{ "Roads around {place} are closed until further notice.", u = true },
		{ "Rescue teams are still searching for the missing.", c = "some" },
		{ "Farms nearby are being checked for strays.", u = false },
	},
	red = {
		{ "Red Gates are rare. That is no comfort to the families." },
		{ "Nobody can go in until its boss falls." },
		{ "Time may run differently inside a Red Gate." },
		{ "{Assoc} has posted guards at the Gate." },
	},
	double = {
		{ "{Assoc} has sealed the site." },
		{ "Investigators say the reading was wrong." },
		{ "The Gate is closed to every guild until further notice." },
	},
	any = {
		{ "Emergency services are stretched across the country.", m = "crisis" },
		{ "In a High-Danger year, no Gate is small.", m = "crisis" },
		{ "Most people still don't know what a Hunter is.", e = "first" },
		{ "Gates have been opening faster this year.", e = "story" },
		{ "Every Gate still makes people nervous.", e = "after" },
		{ "People still stop to watch the Hunters go in.", e = "after" },
		{ "Nobody is sure yet how the Gates choose where to open.", e = "first" },
		{ "Gate alerts come with the weather report now.", e = "settled" },
		{ "Most people know the drill by now.", e = "settled" },
		{ "The guilds say they have never been busier.", e = "story" },
		{ "{Assoc} will publish its report this week." },
		{ "Hunter licence applications rose again this month." },
		{ "The Gate's readings are posted on the Hunter app." },
		{ "Korea's guild offices are watching closely.", k = "korea" },
		{ "{Assoc} has asked for calm.", k = "japan" },
		{ "Bureau agents are taking statements.", k = "usa" },
		{ "A full report is due tomorrow.", k = "china" },
		{ "Crowds gathered at the barriers to watch.", k = "india" },
		-- the rest of the Hunter world (Countries.luau)
		{ "The Association's map shows the area safe again.", k = "uk" },
		{ "The Bureau thanked the people who stayed indoors.", k = "france" },
		{ "The Office says the Gate was measured to the decimal.", k = "germany" },
		{ "The Directorate gave the all-clear by radio.", k = "russia" },
		{ "People clapped from their windows as the Hunters left.", k = "brazil" },
		{ "Volunteers handed out hot drinks at the barriers.", k = "canada" },
		-- how the city's own news sounds (a district's newsTone)
		{ "Local news covered it with a calm, careful report.", t = "calm" },
		{ "Nobody on the street seemed very surprised.", t = "calm" },
		{ "The local papers put it on the front page in giant letters.", t = "loud" },
		{ "Talk shows argued about it all evening.", t = "loud" },
		{ "The official statement was three lines long.", t = "official" },
		{ "State news ran the report without pictures.", t = "official" },
		{ "The city's paper called its Hunters the best in the country.", t = "proud" },
		{ "Locals say their guilds would have done it faster.", t = "proud" },
		{ "People are asking how many more Gates the city can take.", t = "worried" },
		{ "Some families have started to keep a bag packed by the door.", t = "worried" },
	},
}

-- how often a headline has a blurb after it
N.blurbChance = 0.7

return N
