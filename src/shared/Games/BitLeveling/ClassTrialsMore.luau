--[[
	THE OTHER FIVE CLASSES' TRIALS (Games/BitLeveling/ClassTrials says how to read one, and has the
	Fighter's). ORIGINAL GAME CONTENT: nothing here is a canon place, monster or person.
	  Mage       placing a move, and when       seals, cast, far, seal
	  Assassin   not being seen                 lamps, marks, back, quiet, dash
	  Tanker     standing in front of a thing   guard, hold, block, heavy
	  Ranger     the right one, from far off    marks, far, still
	  Healer     mending is the fight           tend, guard, gift
]]
local SEO = "Warden Seo"
local out: { [string]: { any } } = {}

local function said(who: string, line: string, tone: string?): any
	return { who = who, line = line, tone = tone }
end
-- (what is said on the way in, at the keeper, and after: one line each)
local function beats(enter: string, boss: string, won: string, lost: string, fled: string): any
	return { enter = { said(SEO, enter) }, boss = { said("{boss}", boss, "boss") }, won = { said(SEO, won) }, lost = { said(SEO, lost) }, fled = { said(SEO, fled) } }
end

-- ══ MAGE: the right place, at the right moment ═══════════════════════════════
out.mage = {
	{
		theme = "ridge",
		title = "The Storm's Seals (S+ trial)",
		bossName = "The Sealbearer",
		bossTitle = "It has carried one storm for four hundred years",
		bossKind = "storm_elemental",
		bossScale = 2.6,
		trial = { tier = 1, hp = 5.91, dmg = 3.45, lead = 1.55, most = 3.3, line = "Hitting hard is easy up here. Hitting the right place is not." },
		stages = {
			{ name = "The Lit Ring", goal = "seals", count = 9, radius = 9, alive = 5, hp = 1.4, dmg = 2.4, say = "Only what falls inside the lit ring counts. It moves every time.", tip = "Hurt them outside the ring, then stand on its far side so they walk in. Finish them there." },
			{ name = "Bare Hands Won't Do", goal = "duel", foes = { 1, 1 }, hp = 4.2, dmg = 2.8, kind = "dragonkin_flamecaller", rule = "cast", say = "Your bolts slide off it. Only a real move gets through.", tip = "A move opens it for three seconds, and then your bolts bite too. Don't spend two moves at once." },
			{ name = "The Long Shelf of Rock", goal = "duel", foes = { 1, 1 }, hp = 4.4, dmg = 2.8, kind = "dragonkin", rule = "far", say = "It has to be struck from twenty paces. It would rather be closer.", tip = "Keep walking backwards round the edge. Slow it or push it, then turn and strike." },
			{ name = "The Eye" },
		},
		keeper = {
			{ rule = "cast", say = "Only your moves reach it through the wind.", tip = "First half: a move opens it for three seconds. One at a time." },
			{ rule = "seal", say = "It has dropped the storm on one spot. Hurt it there.", tip = "Second half: it is open only inside the lit ring. Stand behind the ring and let it come to you." },
		},
		beats = beats("The storm up there is held down by nine seals, {you}. Somebody has to put them back.", "*the thunder stops, and starts again in time with its steps*", "It put the storm down. I didn't know it could do that.", "Down you come. What you sealed stays sealed.", "The storm will still be there. So will your seals."),
		crown = "The storm asks before it moves now, and it asks you.",
	},
	{
		theme = "forge",
		title = "The Burning Library (SS+ trial)",
		bossName = "The Last Reader",
		bossTitle = "It is reading as fast as the shelves burn",
		bossKind = "ash_regent",
		bossScale = 2.2,
		trial = { tier = 2, hp = 4.57, dmg = 2.80, lead = 1.85, most = 4.2, line = "Every spell in there is on fire. Take what you can carry." },
		stages = {
			{ name = "The Shelf by the Door", goal = "guard", thing = "shelves", what = "The shelves", time = 36, alive = 5, bite = 4, dmg = 2.3, say = "Keep them off the shelves. They want the paper, not you.", tip = "Hit one and it turns on you for a few seconds. Moves that reach everybody are worth the most here." },
			{ name = "Read Aloud", goal = "duel", foes = { 1, 1 }, hp = 5, dmg = 2.8, kind = "dragonkin_flamecaller", rule = "cast", say = "It only listens to whole words. Moves, not bolts.", tip = "Open it with your cheapest move, then use the three seconds." },
			{ name = "The Reading Rings", goal = "seals", count = 13, radius = 8, alive = 6, hp = 1.5, dmg = 2.4, say = "Thirteen, inside the lit ring. The ring is smaller than it was.", tip = "Gather them first. A pull or a slow at the ring is worth more than damage outside it." },
			{ name = "The Three Lecterns", goal = "duel", foes = { 1, 1, 1 }, hp = 4, dmg = 2.8, kind = "dragonkin", rule = "mix", rules = { "far", "cast", "heavy" }, each = true, say = "Three teachers, and each one marks differently.", tip = "Read the line at the top: it says what opens this one." },
			{ name = "The Last Shelf" },
		},
		keeper = {
			{ rule = "seal", say = "It reads in one spot of light at a time. Hurt it there.", tip = "First: it is open only inside the lit ring." },
			{ rule = "cast", say = "It has found the page about you. Only moves reach it.", tip = "Second: a move, then three seconds." },
			{ rule = "mix", rules = { "far", "cast" }, every = 12, say = "It is skipping pages. Watch the line.", tip = "Third: it changes every twelve seconds. Read before you cast." },
		},
		beats = beats("There's a library in there that burned down before you were born, {you}. It's still burning.", "*it turns a page, and the page is alight*", "It closed the book. Then it held it out to you. SS+.", "We've got you. The shelves you saved are still standing.", "Out of the smoke. Good. It will burn just as well tomorrow."),
		crown = "The last page is blank, and it has your name at the top.",
	},
	{
		theme = "throne",
		title = "The Sky That Was Written (SSS+ trial)",
		bossName = "The Handwriting",
		bossTitle = "Somebody wrote the stars. This is what is left of them",
		bossKind = "grand_orrery",
		bossScale = 2,
		trial = { tier = 3, hp = 3.48, dmg = 2.14, lead = 2.55, most = 5.3, line = "Everything above you in there was put there by hand. Find the hand." },
		stages = {
			{ name = "The First Line", goal = "duel", foes = { 1, 1, 1 }, hp = 4.3, dmg = 2.8, kind = "dragonkin_flamecaller", rule = "mix", rules = { "cast", "far", "heavy" }, each = true, say = "Three of them, and all you learned behind the first two doors.", tip = "Read the line at the top before you cast anything." },
			{ name = "Falling Stars", goal = "seals", count = 15, radius = 8, alive = 6, hp = 1.6, dmg = 2.4, say = "Fifteen, each inside the lit ring.", tip = "Stand on the far side of the ring from them. Let the ring do the aiming." },
			{ name = "The Named Ones", goal = "marks", count = 9, gap = 11, alive = 6, hp = 1.7, dmg = 2.4, say = "Only the marked one. Fell another, and you lose one.", tip = "Save a move that hits one foe for each mark. The wide ones will cost you here." },
			{ name = "The Margin", goal = "hold", time = 38, radius = 13, alive = 5, dmg = 2.3, say = "Stay inside the line for as long as it takes to read.", tip = "Slow them at the edge. Dodge along the ring and not out of it." },
			{ name = "The Two Pens", goal = "duel", foes = { 2 }, hp = 5, dmg = 2.8, kind = "dragonkin_flamecaller", rule = "turn", say = "Two of them write one line. Only the marked one is open.", tip = "Turn when the mark turns. Keep your big move for right after it changes." },
			{ name = "The Top of the Page" },
		},
		keeper = {
			{ rule = "cast", say = "Bolts are only ink to it. Use whole moves.", tip = "First: a move, then three seconds." },
			{ rule = "seal", say = "It writes in one place at a time. Hurt it there.", tip = "Second: only inside the lit ring." },
			{ rule = "mix", rules = { "cast", "far", "seal" }, every = 11, say = "It is crossing things out. Watch the line.", tip = "Third: it changes every eleven seconds." },
			{ rule = "none", say = "It has run out of ink. Finish the line yourself.", tip = "Last: nothing guards it, and it hits its hardest. Keep your distance." },
		},
		beats = beats("People say the stars in there spell something, {you}. Nobody who read it all came back to say what.", "*all the stars in one corner of the sky go out*", "I looked up when it ended. There's a new one, {you}.", "We've got you. The lines you finished are still up there.", "The sky isn't going anywhere."),
		crown = "There was one line left to write, and you wrote it.",
	},
}

-- ══ ASSASSIN: not being seen ═════════════════════════════════════════════════
out.assassin = {
	{
		theme = "crypt",
		title = "The Hall of Lamps (S+ trial)",
		bossName = "The Lamplighter",
		bossTitle = "It has never once let the dark in",
		bossKind = "masque_of_the_court",
		bossScale = 2.2,
		trial = { tier = 1, hp = 3.19, dmg = 2.34, lead = 2.20, most = 4.7, line = "Somebody in there hates the dark. You're going to put out the lights." },
		stages = {
			{ name = "Five Lamps", goal = "lamps", count = 5, sweeps = 2, alive = 3, hp = 1.2, dmg = 2.3, say = "Put out five lamps. Stay out of the moving light.", tip = "A dash goes through the light unseen. Watch both circles before you walk to the next lamp." },
			{ name = "Eyes in Front", goal = "duel", foes = { 1, 1 }, hp = 4, dmg = 2.8, kind = "dark_elf_inquisitor", rule = "back", say = "Its shield covers all of its front. Go round.", tip = "Dodge past it as it swings. It is slow to turn round afterwards." },
			{ name = "Everyone Looks Alike", goal = "marks", count = 7, gap = 10, alive = 5, hp = 1.4, dmg = 2.3, say = "Only the marked one. Fell another, and you lose one.", tip = "Walk through the others. You are faster than all of them." },
			{ name = "The Lit Room" },
		},
		keeper = {
			{ rule = "back", say = "It holds the lamp out in front of it. Its back is dark.", tip = "First half: strike from behind. Dodge through it as it swings." },
			{ rule = "dash", say = "It has turned all the lamps up. Come in fast.", tip = "Second half: a blow out of a dash opens it for three seconds." },
		},
		beats = beats("No killing on the way in if you can help it, {you}. Just the lamps.", "*it turns up its lamp until there isn't a shadow in the room*", "It blew out its own lamp. Take that as a compliment.", "Got you. The rooms you put out are still dark.", "Out quietly. That's a skill too."),
		crown = "The last lamp went out by itself when you came in.",
	},
	{
		theme = "fort",
		title = "The House With No Doors (SS+ trial)",
		bossName = "The Housekeeper",
		bossTitle = "It knows where every guest is, always",
		bossKind = "curtain_king",
		bossScale = 2,
		trial = { tier = 2, hp = 2.40, dmg = 1.81, lead = 3.30, most = 6.1, line = "Nobody has ever found a way in. Nobody is going to ask how you did." },
		stages = {
			{ name = "The Guest List", goal = "marks", count = 9, gap = 9, alive = 6, hp = 1.5, dmg = 2.4, say = "Nine names, and only those nine.", tip = "Don't use wide moves. One wrong one costs you a right one." },
			{ name = "Behind the Curtain", goal = "duel", foes = { 1, 1 }, hp = 4.8, dmg = 2.8, kind = "dark_elf_inquisitor", rule = "quiet", say = "It guards for as long as you keep hitting it. Let it forget you.", tip = "Leave it alone for two seconds, then strike: it stays open for three. Then leave it alone again." },
			{ name = "The Night Lights", goal = "lamps", count = 6, sweeps = 3, alive = 3, hp = 1.2, dmg = 2.3, say = "Six lamps now, and three lights moving.", tip = "Do the lamps at the far end first, while you still have your dodges." },
			{ name = "Three Locked Rooms", goal = "duel", foes = { 1, 1, 1 }, hp = 3.9, dmg = 2.8, kind = "dark_elf_inquisitor", rule = "mix", rules = { "back", "dash", "answer" }, each = true, say = "Three keepers, three ways past.", tip = "Read the line at the top: it says what opens this one." },
			{ name = "The Room in the Middle" },
		},
		keeper = {
			{ rule = "back", say = "It can feel you in front of it. Not behind.", tip = "First: from behind." },
			{ rule = "quiet", say = "It is listening for you. Be quiet for a moment.", tip = "Second: two seconds without a blow, then three seconds of blows." },
			{ rule = "mix", rules = { "dash", "back" }, every = 12, say = "It is closing every way in, one after another.", tip = "Third: it changes every twelve seconds. Read the line." },
		},
		beats = beats("The house has no doors, {you}. People still go in. Think about that.", "*somewhere above you, a chair is moved so that it faces you*", "It asked me who had been in. I said nobody. SS+.", "You were seen. It happens. The rooms you got through are still open.", "It never knew you were there. Come back when you want it to."),
		crown = "The house has one door now, and only you know where it is.",
	},
	{
		theme = "throne",
		title = "The King Who Never Sleeps (SSS+ trial)",
		bossName = "The King Who Never Sleeps",
		bossTitle = "Nine hundred years awake, waiting for one visitor",
		bossKind = "demon_noble",
		bossScale = 2.6,
		trial = { tier = 3, hp = 2.63, dmg = 1.68, lead = 3.60, most = 7.6, line = "It hasn't closed its eyes since it was crowned, because of somebody like you." },
		stages = {
			{ name = "The Long Corridor", goal = "lamps", count = 7, sweeps = 3, alive = 4, hp = 1.3, dmg = 2.3, say = "Seven lamps. It is watching all of them.", tip = "Keep one dodge for the light. Being seen costs you more than waiting does." },
			{ name = "The Food Taster", goal = "duel", foes = { 1, 1 }, hp = 5, dmg = 2.8, kind = "dark_elf_inquisitor", rule = "quiet", say = "It expects a blow every second of its life. Don't give it one.", tip = "Two seconds of nothing, then everything you have for three." },
			{ name = "One After Another", goal = "chain", count = 18, gap = 5, alive = 6, hp = 1.3, dmg = 2.3, say = "Eighteen in a row, five seconds apart. Before anybody can shout.", tip = "Leave two of them nearly beaten before you finish the first." },
			{ name = "The Court", goal = "marks", count = 11, gap = 8, alive = 7, hp = 1.6, dmg = 2.4, say = "Eleven of them are the king's eyes. Only those.", tip = "Move before the mark does. The next one is hardly ever the closest." },
			{ name = "The Two Guards", goal = "duel", foes = { 2 }, hp = 4.8, dmg = 2.8, kind = "dark_elf_inquisitor", rule = "turn", say = "They sleep in turns. The marked one is asleep.", tip = "Only the marked one can be hurt. Keep the other one in sight." },
			{ name = "The Bedroom" },
		},
		keeper = {
			{ rule = "quiet", say = "It is wide awake. Give it nothing to hear.", tip = "First: two seconds of quiet, then strike." },
			{ rule = "back", say = "It has put its back to the wall. Get behind it anyway.", tip = "Second: only from behind. Slip through as it swings." },
			{ rule = "mix", rules = { "dash", "back", "quiet" }, every = 11, say = "Nine hundred years of practice, all at once.", tip = "Third: it changes every eleven seconds. Read the line." },
			{ rule = "none", say = "Its eyes are closing. Finish it before they open.", tip = "Last: nothing guards it, and it hits its hardest. Don't stand still." },
		},
		beats = beats("It has been waiting for you longer than there's been a city here, {you}. Try not to wake it.", "*it looks straight at you, and it doesn't blink*", "They say it smiled. Nine hundred years, and it finally got to close its eyes.", "It saw you. It always does, the first time. The halls behind you are still yours.", "It's still awake. It will be awake tomorrow."),
		crown = "It closed its eyes at last, because there was nobody else left to fear.",
	},
}

-- ══ TANKER: standing in front of something ═══════════════════════════════════
out.tanker = {
	{
		theme = "cavern",
		title = "The Ferry Gate (S+ trial)",
		bossName = "The Toll",
		bossTitle = "It takes one passenger in every ten",
		bossKind = "mountainback",
		bossScale = 1.7,
		trial = { tier = 1, hp = 3.47, dmg = 4.44, lead = 1.65, most = 4.3, line = "There are people on that boat. You're the reason they get across." },
		stages = {
			{ name = "Loading", goal = "guard", thing = "ferry", what = "The ferry", time = 34, alive = 4, bite = 3.5, dmg = 2.8, say = "They go for the ferry. Make them go for you.", tip = "Provoke them. A foe you've hit or taunted leaves the ferry alone for a few seconds." },
			{ name = "The Man at the Rope", goal = "duel", foes = { 1, 1 }, hp = 3.4, dmg = 3.4, kind = "minotaur_champion", rule = "block", say = "It's only open right after it hits your guard.", tip = "Raise your guard and face it. The moment it lands, let go and strike: you have three seconds." },
			{ name = "The Landing", goal = "hold", time = 34, radius = 12, alive = 4, dmg = 2.8, say = "Stand on the landing until everybody is off.", tip = "Stay in the ring. Don't chase anybody." },
			{ name = "The Middle of the River" },
		},
		keeper = {
			{ rule = "block", say = "Let it hit your guard. Then hit it back.", tip = "First half: take its blow on your guard, then strike." },
			{ rule = "heavy", say = "It has pulled its head in. Only heavy blows get through.", tip = "Second half: heavy blows, or strings that end on one." },
		},
		beats = beats("Forty people on that ferry, {you}. They can't fight. You can.", "*the rope goes tight, and the whole boat stops*", "Forty got on and forty got off. That has never happened before.", "They pulled you onto the boat. That's the wrong way round. Try again.", "Rest. The ferry waits for you, not the other way round."),
		crown = "The ferry has a name now. It's yours.",
	},
	{
		theme = "fort",
		title = "The Long Wall (SS+ trial)",
		bossName = "The Ram",
		bossTitle = "It has brought down every wall but this one",
		bossKind = "glacier_ram",
		bossScale = 2,
		trial = { tier = 2, hp = 2.30, dmg = 4.83, lead = 2.20, most = 5.6, line = "Four miles of wall, and one Tanker. They sent the right number." },
		stages = {
			{ name = "The Gap", goal = "hold", time = 36, radius = 11, alive = 5, dmg = 2.8, say = "There's a gap in the wall. Be the wall.", tip = "Stay in the ring. Your guard costs you nothing while you wait for the next swing." },
			{ name = "The Gatehouse", goal = "guard", thing = "door", what = "The gate", time = 38, alive = 5, bite = 3.5, dmg = 2.8, say = "The gate is all that's left of the gatehouse. Keep it up.", tip = "Taunt them all as soon as they arrive, then keep hitting whoever lets go." },
			{ name = "The Champions' Road", goal = "duel", foes = { 1, 1, 1 }, hp = 3.2, dmg = 3.3, kind = "minotaur_champion", rule = "mix", rules = { "block", "heavy", "answer" }, each = true, say = "They send three champions, one at a time.", tip = "Read the line at the top: it says what opens this one." },
			{ name = "The Supply Cart", goal = "guard", thing = "cart", what = "The cart", time = 38, alive = 6, bite = 4, dmg = 2.8, say = "That cart is all the food there is. Six of them want it.", tip = "Don't finish the weak ones first. Every one you're holding is one that isn't biting the cart." },
			{ name = "The Wall Itself" },
		},
		keeper = {
			{ rule = "block", say = "It's coming straight at you. Let it.", tip = "First: take it on your guard, then strike." },
			{ rule = "hand", hand = "minotaur_champion", handName = "The Standard Bearer", say = "Its Standard Bearer keeps it standing. Put that one down first.", tip = "Second: drop the Standard Bearer, then you have twelve seconds." },
			{ rule = "mix", rules = { "block", "heavy" }, every = 12, say = "It has stopped charging, and started to think.", tip = "Third: it changes every twelve seconds. Read the line." },
		},
		beats = beats("The wall is four miles long, {you}. They always come to the gap.", "*it lowers its head, and the stones begin to shake loose*", "It walked round the wall in the end. That's how you know you've won. SS+.", "The wall's still up. You held it long enough for that.", "Go and sleep. We'll put a cart in the gap."),
		crown = "The gap is still there. Nobody has asked for it to be mended.",
	},
	{
		theme = "street",
		title = "The Night the City Stood (SSS+ trial)",
		bossName = "What Knocked",
		bossTitle = "It has knocked on every door in the city, and one didn't open",
		bossKind = "colossus",
		bossScale = 2.1,
		trial = { tier = 3, hp = 1.85, dmg = 3.91, lead = 3.95, most = 7, line = "It happened once, in one night, on this street. Somebody has to stand where they stood." },
		stages = {
			{ name = "The First Knock", goal = "guard", thing = "shelter", what = "The shelter", time = 38, alive = 5, bite = 3.5, dmg = 2.8, say = "There are children in that shelter. Nothing gets to it.", tip = "Taunt early. A foe that is looking at you isn't looking at the shelter." },
			{ name = "The Big Ones", goal = "duel", foes = { 1, 1 }, hp = 3.9, dmg = 3.4, kind = "minotaur_champion", rule = "block", say = "Let them hit you. They open when they do.", tip = "Guard up, face it, and strike the moment it lands." },
			{ name = "Both Ends of the Street", goal = "hold", time = 42, radius = 11, alive = 6, dmg = 2.7, say = "A minute in the middle of the street, with both ends open.", tip = "Turn your guard to whoever is swinging. Drink early, not late." },
			{ name = "The Twins", goal = "duel", foes = { 2 }, hp = 4, dmg = 3.2, kind = "minotaur_champion", rule = "turn", say = "Two of them, and one is always covering for the other.", tip = "Only the marked one can be hurt. Block the other one and hit this one." },
			{ name = "The Last Knock", goal = "guard", thing = "shelter", what = "The shelter", time = 44, alive = 7, bite = 3.5, dmg = 2.8, say = "They all come now. One more minute.", tip = "Save every taunt and every wide move for this. Let nothing stand still beside it." },
			{ name = "The Corner Where It Turned Back" },
		},
		keeper = {
			{ rule = "block", say = "It knocks. Answer it.", tip = "First: take it on your guard, then strike." },
			{ rule = "heavy", say = "It has stopped knocking politely.", tip = "Second: only heavy blows get through." },
			{ rule = "mix", rules = { "block", "answer", "heavy" }, every = 11, say = "It is trying every door you have.", tip = "Third: it changes every eleven seconds. Read the line." },
			{ rule = "none", say = "It has nothing left but its weight. Stand up in front of it.", tip = "Last: nothing guards it, and it hits its hardest. Guard first, strike second." },
		},
		beats = beats("I was in that shelter, {you}. I was six. I'd like to see how it ends from out here.", "*it knocks once on the ground, and every light in the street goes out*", "The door opened from the inside, after. They wanted to see who it was. It was you.", "We've got you. The street's still standing. So will you be.", "It's all right. The door held. It'll hold again."),
		crown = "Every door on the street opened, and they were all looking at you.",
	},
}

-- ══ RANGER: the right one, from far off ══════════════════════════════════════
out.ranger = {
	{
		theme = "grove",
		title = "One White Stag (S+ trial)",
		bossName = "The White Stag",
		bossTitle = "Four hundred hunts, and nobody has seen it twice",
		bossKind = "duskcrown_stag",
		bossScale = 2.4,
		trial = { tier = 1, hp = 3.96, dmg = 1.55, lead = 1.80, most = 4.1, line = "There's a whole herd in there. You only want one of them." },
		stages = {
			{ name = "The Herd", goal = "marks", count = 8, gap = 11, alive = 6, hp = 1.4, dmg = 2.3, say = "Only the marked one. Fell another, and you lose one.", tip = "Move until nothing stands between you and the mark. Then shoot." },
			{ name = "Downwind", goal = "duel", foes = { 1, 1 }, hp = 4.4, dmg = 2.8, kind = "dragonkin", rule = "far", say = "From twenty paces, or not at all.", tip = "Back away round the edge, never into a corner. Use your dodges to make room, not to flee." },
			{ name = "Held Breath", goal = "duel", foes = { 1, 1 }, hp = 4.2, dmg = 2.8, kind = "duskcrown_stag", rule = "still", say = "Stand still for one second. Then loose.", tip = "Dodge its rush, plant your feet and breathe out. The next arrow opens it for three seconds." },
			{ name = "The Clearing" },
		},
		keeper = {
			{ rule = "still", say = "It bolts from anything that moves. Stand still.", tip = "First half: a second of standing still, then strike." },
			{ rule = "far", say = "It has turned to face you. Give it room.", tip = "Second half: from twenty paces or more." },
		},
		beats = beats("People have hunted it for four hundred years, {you}. Mostly it hunts them.", "*it lifts its head, and the whole wood stops making a sound*", "It let you come close at the end. It has never done that.", "It went round behind you. It does that. What you've won is still yours.", "It's still in there. It'll remember you."),
		crown = "It bowed its head, and walked home beside you.",
	},
	{
		theme = "snowfield",
		title = "The Valley of Bells (SS+ trial)",
		bossName = "The Bellwether",
		bossTitle = "Where it walks, the whole valley follows",
		bossKind = "storm_bell",
		bossScale = 2.2,
		trial = { tier = 2, hp = 2.45, dmg = 2.27, lead = 2.55, most = 5.3, line = "A bell for every Ranger who missed. It's a loud valley." },
		stages = {
			{ name = "The Small Bells", goal = "marks", count = 11, gap = 9, alive = 6, hp = 1.5, dmg = 2.3, say = "Eleven marks, nine seconds each.", tip = "Look for the next mark while the last arrow is still in the air." },
			{ name = "Across the Ice", goal = "duel", foes = { 1, 1 }, hp = 5, dmg = 2.8, kind = "ice_elf_rimesinger", rule = "far", say = "It shoots back. From twenty paces, so must you.", tip = "Step sideways between shots. Closing in only makes it safe." },
			{ name = "The Avalanche", goal = "chain", count = 16, gap = 6, alive = 6, hp = 1.4, dmg = 2.3, say = "Sixteen in a row, six seconds apart. Don't let the noise die down.", tip = "Hurt three of them before you finish the first." },
			{ name = "Three Bells, Three Notes", goal = "duel", foes = { 1, 1, 1 }, hp = 4, dmg = 2.8, kind = "ice_elf_rimesinger", rule = "mix", rules = { "still", "far", "answer" }, each = true, say = "Three of them, and each has a note of its own.", tip = "Read the line at the top: it says what opens this one." },
			{ name = "The Great Bell" },
		},
		keeper = {
			{ rule = "far", say = "Its ringing pushes everything away. Stay there.", tip = "First: from twenty paces or more." },
			{ rule = "still", say = "It is listening for footsteps.", tip = "Second: a second of standing still, then strike." },
			{ rule = "mix", rules = { "far", "still" }, every = 12, say = "It has lost the beat. Watch the line.", tip = "Third: it changes every twelve seconds. Read the line." },
		},
		beats = beats("Every bell in that valley was hung for somebody who missed, {you}. Don't add one.", "*one bell rings, very low, and all the others answer it*", "It's quiet in there. Listen to that. Nobody has ever heard it quiet. SS+.", "They rang one for you. We took it down again. Go back up.", "Cover your ears and come home. It'll keep."),
		crown = "They took down every bell but one, and that one rings when you come home.",
	},
	{
		theme = "ridge",
		title = "What Flies Above the Weather (SSS+ trial)",
		bossName = "What Flies Above the Weather",
		bossTitle = "Its shadow has been on the maps longer than the city",
		bossKind = "sky_mantle",
		bossScale = 2,
		trial = { tier = 3, hp = 2.90, dmg = 1.42, lead = 2.90, most = 6.7, line = "Nobody has ever seen the top of it. Bring a long bow." },
		stages = {
			{ name = "The Last Trees", goal = "marks", count = 12, gap = 8, alive = 7, hp = 1.6, dmg = 2.3, say = "Twelve marks, eight seconds each.", tip = "Don't shoot through a crowd. Take two steps, and the line is clear." },
			{ name = "Thin Air", goal = "duel", foes = { 1, 1 }, hp = 4.8, dmg = 2.8, kind = "duskcrown_stag", rule = "still", say = "There's hardly any air up here. Stand still, or you'll miss.", tip = "Dodge, plant your feet, breathe out, loose." },
			{ name = "The Camp", goal = "guard", thing = "cart", what = "The camp", time = 38, alive = 5, bite = 3.5, dmg = 2.3, say = "That camp is the only way back down. Keep them off it.", tip = "One arrow each turns them on you. Then run them round in a circle." },
			{ name = "The Drop", goal = "duel", foes = { 1, 1 }, hp = 5, dmg = 2.8, kind = "dragonkin", rule = "far", say = "From twenty paces, with your back to the edge.", tip = "Circle. Always leave yourself one way out, and a dodge to take it." },
			{ name = "Two Shadows", goal = "duel", foes = { 2 }, hp = 4.8, dmg = 2.8, kind = "ice_elf_rimesinger", rule = "turn", say = "Two shadows on the snow, and only one of them is real.", tip = "Hit the marked one. When the mark moves, so should you." },
			{ name = "Above the Clouds" },
		},
		keeper = {
			{ rule = "far", say = "Up here it has all the room it wants. Take some for yourself.", tip = "First: from twenty paces or more." },
			{ rule = "still", say = "The wind has dropped. So should your breathing.", tip = "Second: a second of standing still, then strike." },
			{ rule = "mix", rules = { "still", "far", "answer" }, every = 11, say = "It folds its wings, and falls at you.", tip = "Third: it changes every eleven seconds. Read the line." },
			{ rule = "none", say = "It is low enough to touch. Bring it down.", tip = "Last: nothing guards it, and it hits its hardest. Keep moving." },
		},
		beats = beats("Keep climbing until the weather is under you, {you}. Then look up.", "*what you took for the sky turns over, and has eyes*", "Its shadow's gone from the map. They're drawing a small one instead. It looks like you.", "You fell a long way. The heights you took are still yours.", "Come down where there's air. It isn't going to land."),
		crown = "From down here, they think the shadow is still up there. It's you.",
	},
}

-- ══ HEALER: mending is the fight ═════════════════════════════════════════════
out.healer = {
	{
		theme = "snowfield",
		title = "The Field Tent (S+ trial)",
		bossName = "The Long Fever",
		bossTitle = "It goes from bed to bed",
		bossKind = "aurora_moth",
		bossScale = 2.4,
		trial = { tier = 1, hp = 1.40, dmg = 6.74, lead = 2.90, most = 3, line = "Three beds, one Healer, and no way out until morning." },
		stages = {
			{ name = "Three Beds", goal = "tend", count = 3, time = 38, drain = 2.2, bite = 6, alive = 3, dmg = 2.2, say = "Keep all three alive. Your heals reach the beds.", tip = "Heal when the worst one is at half, not at a tenth. Hit whatever gets close: it leaves the bed and comes for you." },
			{ name = "The Orderly", goal = "duel", foes = { 1, 1 }, hp = 3.2, dmg = 2.7, kind = "ice_elf_rimesinger", rule = "gift", say = "It only opens when you give something away. Heal, then strike.", tip = "Any heal will do, on yourself too. Then you have three seconds." },
			{ name = "The Tent Flap", goal = "hold", time = 30, radius = 13, alive = 4, dmg = 2.2, say = "Keep the cold out. Stand in the way until the wind drops.", tip = "Stay in the ring and heal through it. You're the one Hunter who can." },
			{ name = "Before Morning" },
		},
		keeper = {
			{ rule = "gift", say = "It feeds on people who keep everything for themselves. Give.", tip = "First half: heal, then strike." },
			{ rule = "answer", say = "It has come down to your own bed. Slip it, then strike.", tip = "Second half: dodge or parry its blow, then strike." },
		},
		beats = beats("I can't send anybody in with you, {you}. I can only send people for you to look after.", "*every candle in the tent leans towards it*", "Three went in on stretchers. Three walked out. I counted twice.", "Now it's our turn to look after you. The nights you've won are still won.", "You got them out. That's enough for one night."),
		crown = "Three people learned your name today, and they'll tell it to everyone.",
	},
	{
		theme = "street",
		title = "The Plague Street (SS+ trial)",
		bossName = "The Landlord",
		bossTitle = "It owns every sickbed on the street",
		bossKind = "fungal_elder",
		bossScale = 2.4,
		trial = { tier = 2, hp = 1.60, dmg = 6.34, lead = 3.20, most = 4, line = "They shut both ends of the street. You're on the right side of it." },
		stages = {
			{ name = "Number Four", goal = "tend", count = 4, time = 40, drain = 2.3, bite = 6, alive = 4, dmg = 2.2, say = "Four beds in one room. All four of them.", tip = "Stand between the beds, so that one heal reaches them all." },
			{ name = "The Pump", goal = "guard", thing = "cart", what = "The water", time = 35, alive = 5, bite = 3.2, dmg = 2.2, say = "It's the only clean water on the street. Keep them off it.", tip = "Hit each one once. They'll come for you instead, and you can take it." },
			{ name = "The Bad Doctors", goal = "duel", foes = { 1, 1 }, hp = 3.8, dmg = 2.7, kind = "demon_warlock", rule = "gift", say = "They take. So give, and they've nothing to hold on to.", tip = "Heal, then strike for three seconds. Use your cheapest heal." },
			{ name = "Number Nine", goal = "tend", count = 5, time = 42, drain = 2.5, bite = 6, alive = 4, dmg = 2.2, say = "Five beds now, and the lamp is going out.", tip = "Keep one heal back. Something always goes wrong at the end." },
			{ name = "The End of the Street" },
		},
		keeper = {
			{ rule = "gift", say = "It has never been given anything. Heal, then strike.", tip = "First: heal, then strike." },
			{ rule = "answer", say = "It is putting up the rent. Slip it, and answer.", tip = "Second: dodge or parry, then strike." },
			{ rule = "mix", rules = { "gift", "answer" }, every = 12, say = "It is throwing everybody out. Watch the line.", tip = "Third: it changes every twelve seconds. Read the line." },
		},
		beats = beats("They shut the street, {you}. Both ends. I need somebody who'd go in anyway.", "*all along the street, the windows close, one after another*", "They've opened the street. Somebody has hung out washing. SS+.", "Lie still. The rooms you cleared are still clean.", "Come out and breathe. They'll hold on. They've got hope now, and that's new."),
		crown = "Every window on the street is open, and somebody is singing.",
	},
	{
		theme = "grove",
		title = "The Heart of the Ward (SSS+ trial)",
		bossName = "The Last Patient",
		bossTitle = "The one nobody could mend",
		bossKind = "elder_treant",
		bossScale = 2.5,
		trial = { tier = 3, hp = 1.35, dmg = 6.67, lead = 3.95, most = 5, line = "Every Healer who ever came this far lost one. This is the one." },
		stages = {
			{ name = "The Morning Round", goal = "tend", count = 4, time = 36, drain = 2.5, bite = 6, alive = 4, dmg = 2.2, say = "Four beds before breakfast.", tip = "Stand in the middle. One good heal is worth four small ones." },
			{ name = "The Ones Who Refuse", goal = "duel", foes = { 1, 1 }, hp = 4.2, dmg = 2.7, kind = "dragonkin_flamecaller", rule = "gift", say = "They only open to somebody who gives first.", tip = "Heal, then strike. Don't heal and then wait." },
			{ name = "The Dispensary", goal = "guard", thing = "shelves", what = "The medicine", time = 36, alive = 6, bite = 3, dmg = 2.2, say = "Everything that's left to mend them with is on that shelf.", tip = "Hit each one once and lead them away from it." },
			{ name = "The Long Shift", goal = "hold", time = 38, radius = 13, alive = 5, dmg = 2.2, say = "Nobody is coming to take over. Stand there.", tip = "You mend faster than they can hurt you. Don't let them chase you out of the ring." },
			{ name = "All of Them at Once", goal = "tend", count = 6, time = 42, drain = 2.6, bite = 5.5, alive = 5, dmg = 2.2, say = "Six beds. You can't save everybody, they said.", tip = "Your widest heal first, your strongest for whoever is lowest." },
			{ name = "The Quiet Room" },
		},
		keeper = {
			{ rule = "gift", say = "It doesn't believe in you. Show it.", tip = "First: heal, then strike." },
			{ rule = "answer", say = "It's frightened, and it's lashing out.", tip = "Second: dodge or parry, then strike." },
			{ rule = "mix", rules = { "gift", "still", "answer" }, every = 11, say = "It is every patient you ever had. Watch the line.", tip = "Third: it changes every eleven seconds. Read the line." },
			{ rule = "none", say = "It has let go of your hand. End it gently, and quickly.", tip = "Last: nothing guards it, and it hits its hardest. Keep yourself mended." },
		},
		beats = beats("I had a Healer once who lost one in there, {you}. She never went back in. Go in for her.", "*something in the last bed says your name, quite calmly*", "It's gone quiet. The good kind of quiet, {you}.", "Now lie down. Healers are the worst patients. It'll still be there.", "Nobody will blame you for coming out. I'd have come out too."),
		crown = "The last bed on the ward is empty, and somebody has opened the curtains.",
	},
}

return out
