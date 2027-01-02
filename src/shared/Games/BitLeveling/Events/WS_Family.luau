--[[
	THE WORLD'S STORY: FAMILY (BitLeveling, ORIGINAL GAME CONTENT). Family that changes what you
	are and what happens to you: bonds that make you stronger or weaker, family Hunters, an
	inheritance, family asking for help (and what happens if you don't come), and deaths that
	matter. {mother} {father} {sibling} {child} {grandparent} are the life's own.

		ws_fam_*         cards that come by themselves, if the life has the person
		ws_fam_mourn     a year after someone in the family dies (WorldStory.luau queues it):
		                 {lost}, {lostKind}
		ws_fam_mourn_hunter   the same, for one who was a Hunter: their weapon comes to you
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))

local HUNTERS = K.HUNTERS
local NOT = { "world_rewritten" }

local events={
	{
		id = "ws_fam_dinner", title = "The extra bowl", weight = 3, once = true, tags = { "people", "family" }, art = "home",
		text = "Every Sunday {mother} sets one extra place. Tonight a stranger in a bus uniform sits there. ‘Your family fed me the night the first Gate opened,’ she says. ‘I’ve been trying to return the bowl for years.’",
		when = { hasRelation = "mother", minAge = 18, maxAge = 60 },
		choices = {
			{ label = "Go every week", result = { relationBond = { kind = "mother", amount = 10 }, setFlags={"sundayMina"}, willpower = 2, sanity = 5, log = "You learned her name, Mina. She taught you how to get home from any part of the city on the last bus." } },
			{ label = "Go when you can", result = { relationBond = { kind = "mother", amount = 3 }, sanity = 2, log = "Most weeks. Not all. {mother} saves you a plate either way." } },
			{ label = "Use Sundays to train", result = { strength = 2, relationBond = { kind = "mother", amount = -8 }, log = "You got stronger. The phone stopped ringing on Sundays after a while." } },
		},
	},
	{
		id = "ws_fam_old_licence", title = "{father}'s Old License", weight = 3, once = true, tags = { "people", "family" }, art = "home",
		text = "In a shoebox at the back of a cupboard you find a Hunter's license with {father}'s face on it, much younger. An E-rank, from the first years of the Gates. They never once said.",
		when = { hasRelation = "father", minAge = 12, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Ask them about it", clash = K.check("charisma", 2, 5, 3, "a story nobody tells"),
				win = { relationBond = { kind = "father", amount = 12 }, willpower = 2, setFlags = { "ws_fam_hunter_line" }, log = "They showed you a little brass bell. ‘We rang once for a living person. Twice if we needed a rope. Then the cave started ringing back.’ They put the bell away before you could touch it." },
				lose = { relationBond = { kind = "father", amount = 2 }, setFlags = { "ws_fam_hunter_line" }, log = "\"Another life,\" they said, and changed the subject. But they kept smiling for the rest of the evening." } },
			{ label = "Put it back", result = { intelligence = 1, log = "Everyone has things they don't talk about. You'll ask one day." } },
		},
	},
	{
		id = "ws_fam_sibling_wakes", title = "{sibling} Awakens", weight = 3, once = true, tags = { "people", "family" }, art = "clinic",
		text = "{sibling} comes home pale and shaking, holding a clinic paper. They've awakened. A Hunter now, just like that. The family doesn't know whether to throw a party or cry.",
		when = { hasRelation = "sibling", minAge = 13, minYear = 2, notFlags = NOT },
		choices = {
			{ label = "Train them yourself", requires = { form = HUNTERS }, result = { relationBond = { kind = "sibling", amount = 12 }, charisma = 2, willpower = 1, setFlags = { "ws_fam_hunter_line" }, log = "Every morning at six, in the park. They hated it. They got good." } },
			{ label = "Be happy for them", result = { relationBond = { kind = "sibling", amount = 6 }, sanity = 3, setFlags = { "ws_fam_hunter_line" }, log = "You threw them a party. They cried anyway. Good crying." } },
			{ label = "Feel jealous", result = { relationBond = { kind = "sibling", amount = -8 }, sanity = -4, willpower = 2, setFlags = { "ws_fam_jealous" }, log = "Why them? You didn't say it. You didn't have to." } },
		},
	},
	{
		id = "ws_fam_shop", title = "{mother} Needs Help", weight = 3, once = true, tags = { "people", "family" }, art = "market",
		text = "{mother}'s little shop is in trouble. A Gate opened on the street last year and the customers never came back. There are letters from the bank on the counter that nobody has opened.",
		when = { hasRelation = "mother", minAge = 20, maxAge = 60 },
		choices = {
			{ label = "Pay off the debt", result = { money = { -12, -4 }, relationBond = { kind = "mother", amount = 14 }, charisma = 1, log = "You paid it all. {mother} cried, then shouted at you for spending your money, then cried again." } },
			{ label = "Work in the shop on weekends", clash = K.check("charisma", 2, 6, 3, "the empty street"),
				win = { relationBond = { kind = "mother", amount = 10 }, charisma = 2, log = "You put up new signs and talked to everyone who walked past. By winter, the bell over the door was ringing again." },
				lose = { relationBond = { kind = "mother", amount = 6 }, money = { -3, -1 }, log = "It closed in the end. But you were there, every weekend, and {mother} won't forget that." } },
			{ label = "Say you can't", result = { relationBond = { kind = "mother", amount = -12 }, sanity = -5, log = "\"I understand,\" {mother} said. You both knew it wasn't true." } },
		},
	},
	{
		id = "ws_fam_trapped", title = "{sibling} Is in a Gate", weight = 2, once = true, tags = { "danger", "family", "gate" }, art = "gate_street",
		text = "The phone rings at work. A Gate opened under {sibling}'s office and the floor fell in. They're inside, with twenty others, and the rescue team is an hour away.",
		when = { hasRelation = "sibling", minAge = 18, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Go in after them", requires = { form = HUNTERS, flags = { "licensed" } }, clash = K.check("strength", 3, 10, 4, "the Gate under the office"),
				win = { relationBond = { kind = "sibling", amount = 20 }, strength = 2, willpower = 2, log = "You found them on the second level, holding a door shut with a filing cabinet. You brought out all twenty-one." },
				lose = { vitality = { -18, -6 }, killRelation = "sibling", sanity = -10, log = "You got to the second level too late for {sibling}. You carried out everyone else. It doesn't feel like enough. It never will.", cause = "Killed going into a Gate after their sibling" } },
			{ label = "Call every Hunter you know", clash = K.check("charisma", 2, 7, 3, "a city of busy phones"),
				win = { relationBond = { kind = "sibling", amount = 12 }, charisma = 2, log = "Three teams answered. They had everyone out in forty minutes. {sibling} bought them all dinner." },
				lose = { killRelation = "sibling", sanity = -10, log = "Nobody picked up in time. The rescue team came in the end. Not in time for {sibling}." } },
			{ label = "Wait at the tape", result = { sanity = -6, relationBond = { kind = "sibling", amount = 4 }, log = "Four hours at the tape. Then they walked out, gray with dust, and you ran under it." } },
		},
	},
	{
		id = "ws_fam_will", title = "The Will", weight = 2, once = true, tags = { "people", "family" }, art = "office",
		text = "{grandparent} has died, quietly, in their sleep, at a good age. At the reading of the will, the lawyer clears his throat and looks at you. There's something they wanted you to have.",
		when = { hasRelation = "grandparent", minAge = 14 },
		choices = {
			{ label = "The little house by the sea", result = { killRelation = "grandparent", money = { 15, 40 }, sanity = 3, log = "You sold it in the end. You kept the key on your key ring." } },
			{ label = "The old box in the attic", result = { killRelation = "grandparent", addTrait = "relic_ws_heirloom", willpower = 2, log = "Inside: their old watch, a photo of them at your age, and a letter that starts with your name." } },
			{ label = "Share it all with the family", result = { killRelation = "grandparent", relationBond = { kind = "family", amount = 8 }, charisma = 3, log = "Everyone got something. Nobody fought. {grandparent} would have liked that." } },
		},
	},
	{
		id = "ws_fam_feud", title = "The Long Silence", weight = 2, once = true, tags = { "people", "family" }, art = "home",
		text = "You and {sibling} haven't spoken for a year, over something about money that seems smaller every month. It's their birthday tomorrow.",
		when = { hasRelation = "sibling", minAge = 24 },
		choices = {
			{ label = "Call them", result = { relationBond = { kind = "sibling", amount = 16 }, sanity = 5, log = "They picked up on the first ring. \"I was going to call you,\" they said. \"I know,\" you said." } },
			{ label = "Send a card", result = { relationBond = { kind = "sibling", amount = 6 }, log = "Two lines, a bad joke and your name. A card came back the next week. Two lines, a worse joke." } },
			{ label = "Wait for them to call", result = { relationBond = { kind = "sibling", amount = -6 }, sanity = -3, log = "They didn't. Neither did you." } },
		},
	},
	{
		id = "ws_fam_child_hunter", title = "{child} Wants to Be a Hunter", weight = 3, once = true, tags = { "people", "family" }, art = "home",
		text = "{child} has awakened, and they want to be a Hunter. They've already got the forms. They're asking you to sign.",
		when = { hasRelation = "child", minAge = 32, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Sign, and be proud", result = { relationBond = { kind = "child", amount = 10 }, sanity = -2, setFlags = { "ws_fam_hunter_line" }, log = "You signed. Then you went into the bathroom and held on to the sink for a while." } },
			{ label = "Train them first", requires = { form = HUNTERS }, result = { relationBond = { kind = "child", amount = 14 }, willpower = 2, charisma = 1, setFlags = { "ws_fam_hunter_line" }, log = "A year of training with you before the license. They're better than you were at their age. Much better." } },
			{ label = "Refuse", result = { relationBond = { kind = "child", amount = -14 }, log = "They signed it themselves the day they turned old enough. They didn't tell you until after." } },
		},
	},
	{
		id = "ws_fam_reunion", title = "The Family Reunion", weight = 2, once = true, tags = { "people", "family" }, art = "park",
		text = "Forty relatives in one park, three barbecues, one aunt who asks everyone when they're getting married, and a cousin you've never met who turns out to be your favorite person.",
		when = { minAge = 10 },
		choices = {
			{ label = "Play with the little cousins", result = { vitality = 1, sanity = 5, relationBond = { kind = "family", amount = 3 }, log = "You were a horse, a monster, and a Gate, in that order." } },
			{ label = "Listen to the old stories", result = { intelligence = 2, relationBond = { kind = "family", amount = 3 }, log = "Great-uncle Ho was there the day the first Gate opened. He tells it differently every year." } },
			{ label = "Hide from the aunt", result = { agility = 1, log = "Behind the barbecue, under a table, up a tree. She found you anyway." } },
		},
	},
	{
		id = "ws_fam_old_parent", title = "{father} Is Getting Old", weight = 2, once = true, tags = { "people", "family" }, art = "home",
		text = "{father} fell on the stairs last week. Nothing broken, but they're slower now, and they forget where they put their glasses. The doctor says someone should keep an eye on them.",
		when = { hasRelation = "father", minAge = 38 },
		choices = {
			{ label = "Move them in with you", result = { money = { -6, -2 }, relationBond = { kind = "father", amount = 14 }, sanity = -2, willpower = 2, log = "It's crowded. It's loud. They tell the same three stories. You wouldn't change it." } },
			{ label = "Visit every day", result = { relationBond = { kind = "father", amount = 8 }, vitality = -1, log = "Every evening after work. You learned to love the bus." } },
			{ label = "Pay for a nurse", result = { money = { -10, -4 }, relationBond = { kind = "father", amount = 2 }, log = "The nurse is very good. {father} asks for you anyway." } },
		},
	},
	-- ── a year after a death in the family (WorldStory.luau) ──
	{
		id = "ws_fam_mourn", title = "The Empty Chair", weight = 0, once = false, tags = { "people", "family" }, art = "home",
		text = "It's been a year since {lostWho} died. Some days you forget, and reach for the phone to tell them something. Then you remember.",
		when = { minAge = 6 },
		choices = {
			{ label = "Visit the grave", result = { willpower = 2, sanity = 6, log = "You told them everything that's happened this year. It took a while." } },
			{ label = "Carry on what they started", result = { charisma = 2, intelligence = 1, setFlags = { "ws_fam_carried_on" }, log = "Their garden, their recipes, their way of saying good morning to everyone. You do it now." } },
			{ label = "Keep busy", result = { strength = 1, sanity = -3, log = "Work, training, more work. It helps. It doesn't." } },
		},
	},
	{
		id = "ws_fam_mourn_2", title = "Whose Turn It Is", weight = 0, once = false, tags = { "people", "family" }, art = "home",
		text = "A year since {lost}. The whole family's in one kitchen, and it's very loud, and then nobody's talking. It's the moment where your {lostKind} would have told that story. Everybody knows it. Everybody's looking at the table.",
		when = { minAge = 6 },
		choices = {
			{ label = "Tell it", result = { charisma = 3, sanity = 5, log = "You got the ending wrong. Four people shouted at you at once, and that was it, that was exactly how it used to go." } },
			{ label = "Wash up", result = { willpower = 2, sanity = 1, log = "Somebody came and dried. You did every plate in the house, clean ones too." } },
			{ label = "Step outside", result = { sanity = -2, willpower = 1, log = "It was cold, and there were stars. You could hear them starting to laugh, in there. You went back in." } },
		},
	},
	{
		id = "ws_fam_mourn_3", title = "The Jacket", weight = 0, once = false, tags = { "people", "family" }, art = "street",
		text = "A year since {lost} died. You've stopped expecting it. Then somebody walks past you in the street, in the same jacket, with the same walk, and you've followed them for half a street before you know you're doing it.",
		when = { minAge = 6 },
		choices = {
			{ label = "Let them go", result = { willpower = 3, sanity = 2, log = "They turned a corner. It was only a jacket. You stood there and said the name, once, out loud." } },
			{ label = "'Sorry. Nice jacket.'", result = { charisma = 2, sanity = 4, log = "'It was my dad's,' they said. You talked for ten minutes about jackets. Neither of you was talking about jackets." } },
			{ label = "Go home and find the photos", result = { sanity = 5, intelligence = 1, log = "In half of them your {lostKind} has their eyes shut. In one, they're looking at you." } },
		},
	},
	{
		id = "ws_fam_mourn_4", title = "The Last Jar", weight = 0, once = false, tags = { "people", "family" }, art = "home",
		text = "There's one jar left that {lost} made. You've all been very careful not to mention it. It's been a year. Tonight there's nothing else in the cupboard, and somebody has put it in the middle of the table.",
		when = { minAge = 6 },
		choices = {
			{ label = "Open it", result = { sanity = 5, charisma = 1, log = "It was far too salty. It had always been far too salty. Nobody left any." } },
			{ label = "Work out how it was made", result = { intelligence = 3, sanity = 2, log = "It took nine tries and every pan. The ninth one was wrong in the right way. You've got a shelf of it now." } },
			{ label = "Put it back", result = { willpower = 2, log = "It's still there. Some jars aren't food. Everyone has toast, and nobody minds." } },
		},
	},
	{
		id = "ws_fam_mourn_5", title = "Messages (1)", weight = 0, once = false, tags = { "people", "family" }, art = "night",
		text = "You've had the phone a year, and there's still a 1 next to {lost}. You never listened to it. It's eleven seconds long. You've worked out when it must have been. It'd have been that afternoon.",
		when = { minAge = 6 },
		choices = {
			{ label = "Listen", result = { sanity = 6, willpower = 1, log = "'It's me. Nothing. We're out of milk.' You played it again. It's the best thing anyone's ever said to you." } },
			{ label = "Keep the 1", result = { willpower = 2, sanity = 1, log = "As long as it's there, they haven't finished talking. You bought the milk, though. You had a feeling." } },
			{ label = "Play it to everyone", result = { charisma = 2, sanity = 4, log = "You put the phone on the table. Eleven seconds. Then your whole family said 'milk', all at once, and that was that." } },
		},
	},
	{
		id = "ws_fam_mourn_6", title = "The Seat In The Third Row", weight = 0, once = false, tags = { "people", "family" }, art = "hall",
		text = "{lost} had paid for two seats at the theater, for the whole year, and never told anyone who the other one was for. You found the tickets in a coat. It's tonight. It's been exactly a year.",
		when = { minAge = 6 },
		choices = {
			{ label = "Go, and keep the seat empty", result = { willpower = 2, sanity = 3, log = "You put your coat on it. At the break, an usher brought two ice creams without being asked. 'Regulars,' she said." } },
			{ label = "Take somebody who's never been", result = { charisma = 3, sanity = 3, log = "They held your sleeve for the whole second half. You could see why two seats. It's no good on your own." } },
			{ label = "Find out who it was for", result = { intelligence = 2, sanity = 2, log = "There was a very old man on the steps with flowers. He'd come to tell {lost} that he was sorry. You let him tell you." } },
		},
	},
	{
		id = "ws_fam_mourn_hunter", title = "What They Carried", weight = 0, once = false, tags = { "people", "family" }, art = "hunter_office",
		text = "A year after {lost} died, the Association sends a box. Your {lostKind} was a Hunter. Inside: their license, their gloves, worn soft, and the weapon they carried into every Gate.",
		when = { minAge = 10 },
		choices = {
			{ label = "Carry their weapon", requires = { form = HUNTERS }, result = { loot = { chance = 1, minStars = 2 }, addTrait = "relic_ws_heirloom", willpower = 3, log = "It fits your hand like it was waiting for you." } },
			{ label = "Hang it on the wall", result = { willpower = 3, sanity = 4, log = "Above the door, where you see it every time you go out. Every time you come home." } },
			{ label = "Give it to the Association's museum", result = { charisma = 2, sanity = 2, log = "There's a little card under it now, with their name. Children press their noses to the glass." } },
		},
	},
}

-- Personal mysteries. Forced cards always lead to a decision, never a random roll.
local function scene(id,title,text,choices,art)
    table.insert(events,{id="ws_case_"..id,title=title,text=text,choices=choices,art=art or "home",
        weight=0,once=true,takesSlot=true,tags={"people","family"},when={notFlags={"world_rewritten"}}})
end
local function go(label,id,log,hint)
    return {label=label,hint=hint,result={trigger="ws_case_"..id,log=log}}
end
local function endCase(label,key,log,bonus,delay)
    bonus.log=log
    bonus.setFlags={key}
    if delay then bonus.schedule={event="ws_case_"..delay,inYears=2} end
    return {label=label,result=bonus}
end
scene("empty","One shoe on the stairs","Someone has kidnapped {missingPerson}. The caller wants the family photo from your hall. No money. No police. Just the photo.\n\nBehind his voice you hear three notes. A bus door closing. Then the same three notes again.",{
    go("Play the call to Mina","depot","Mina played it three times, and then reached for her coat.","The bus driver might know that sound."),
    go("Take the photo out of its frame","negative","There was something stuck to the back of it. Older. Folded once.","There’s a second picture behind it."),
})
-- (only while there's somebody left to take: the card can wait for years)
events[#events].when.hasRelation={"mother","father","sibling","grandparent","child","partner"}
scene("depot","A bus that never stops","Mina taps the dashboard. ‘That chime? Old line nine. We retired those buses years ago.’ A bus rolls into the depot with every window painted black. A hand wipes a tiny circle in the paint.",{
    go("Get Mina to block the exit","witness","She parked her own bus across the gate and folded her arms. The black bus stopped a hand’s width away."),
    go("Answer the tapping on the glass","taps","You knocked back. Everything inside went quiet. Then it started again, faster."),
})
scene("negative","The stranger at the table","In the older picture a man sits beside you. He’s worn a hole through the paper trying to scratch his face away. The back says ‘If I forget again, take me to my daughter.’",{
    go("Bring the picture to the depot","witness","You held it up in the headlights. The bus stopped."),
    go("Call him back and ask about his daughter","daughter","There was a very long breath. Then he gave you an address."),
})
scene("witness","Twelve people on board","The doors open. Your family runs to you. Eleven strangers stumble out behind them, each carrying a picture of the same kitchen. The driver hands you the keys. ‘I never touched the wheel.’",{
    endCase("Give the keys to the investigators","caseWitness","The depot crew opened every abandoned bus in the city. Six more families came home.",{charisma=3,willpower=2},"keys"),
    endCase("Let Mina drive them all home","caseDriver","At every stop a family joins the ride. Nobody wants the bus to be empty again.",{sanity=7,charisma=2},"keys"),
})
scene("taps","Your secret knock","Two taps. A pause. Three quick ones. You used that knock as a kid when the doorbell broke. Your family is pointing down at a little red lever under the door.",{
    endCase("Pull it and catch them","caseLeap","You roll across the depot floor together. At breakfast, nobody lets go of your sleeve.",{agility=4,sanity=4},"keys"),
    endCase("Get everyone to pull at once","caseAll","All twelve windows swing open. The empty bus drives into the wall and comes out as a toy.",{willpower=3,charisma=3},"keys"),
})
scene("daughter","The price of a face","‘I took them,’ he says. ‘Every time a family gets off my bus, I remember a little more of mine.’ He lets your family go. The girl in the picture turns to face you.",{
    endCase("Tell him the girl’s name","caseMercy","The little girl takes his hand. Mina finds the bus abandoned the next morning, full of fresh flowers.",{sanity=6,charisma=3},"keys"),
    endCase("Make him face the other families","caseTrial","Your family testifies beside you. The first person in the public gallery is his daughter.",{willpower=4,charisma=2},"keys"),
})
scene("keys","Lost property","Years after the kidnapping, Mina brings you a box of bus tickets. The last passenger has your name. The ticket is dated nine years from now.",{
    endCase("Keep it for the last train","caseFare","You stitched the ticket inside your jacket. It gets warm near a station.",{willpower=2}),
    endCase("Give it to a family still waiting","caseGift","The next train brings home a woman who hasn’t aged a day.",{charisma=3}),
})
scene("double","Someone already spent your birthday","Your friends send photos of a party you never went to. In every one, someone wearing your face is laughing harder than you ever do. They just invited you to the roof.",{
    go("Meet the other you","roof","They’d brought you a slice of cake. It was your favorite. Of course it was."),go("Ask your best friend to test them","password","Your friend stood between the two of you and cracked their knuckles."),
})
scene("roof","The wish you forgot","‘I got all the days you wished would end,’ your double says. ‘I did the homework. I sat through the arguments. Can I keep one good day?’",{
    endCase("Give them every birthday morning","caseTwins","Every birthday you wake up at noon with cake on your shirt and a new photograph.",{sanity=8},"birthday"),
    endCase("Invite them to stay for dinner","caseGuest","You introduced your double as a cousin. For once, the family believed the stranger story.",{charisma=4},"birthday"),
})
scene("password","One wrong answer","Your friend asks which of you broke the classroom window. You both say ‘Me.’ Your friend looks horrified. ‘Neither of you. It was me.’",{
    endCase("Admit you took the blame","caseBlame","Your friend remembers who stood up for them. Your double gives you the rest of your birthday back.",{willpower=3,sanity=4}),
    endCase("Let your double tell their version","caseMirror","In their world the ball went through a mirror. They wrote you directions home in backward letters.",{intelligence=4},"birthday"),
})
scene("birthday","A present from next year","A second cake arrives. The candles burn downward, each flame spelling a name. One is yours. One belongs to someone you haven’t met yet.",{
    endCase("Save a slice for them","caseSlice","A stranger knocks that evening. ‘I think I’m meant to be here.’",{charisma=2}),
    endCase("Blow out both candles","caseWish","For one whole afternoon the two of you remember exactly the same childhood.",{sanity=5}),
})
scene("court","Wanted for saving the city","A news clip shows you opening a Gate in the market. The police have fourteen witnesses. You remember closing it. In the corner of the video, rain is falling up.",{
    go("Ask to see the original film","projector","The clerk went to get it. She came back walking backwards."),go("Find the first witness","vendor","He saw you coming, and started to pack up his stall."),
})
scene("projector","Eight seconds missing","The footage runs backwards. In the missing seconds, a masked Hunter pushes a little boy through the Gate. The prosecutor quietly asks if you recognize the mask.",{
    endCase("Show the whole courtroom","caseExpose","The boy steps out of the screen. He points at the prosecutor. ‘You left me in there.’",{willpower=4,charisma=2}),
    endCase("Take the boy’s hand","caseFilm","You pull him into the courtroom. The film burns to ash and every witness stands up for you.",{strength=3,sanity=4}),
})
scene("vendor","The fishmonger’s alibi","The fishmonger hands you a bag of melting ice. ‘The man who paid me to lie said this would never melt.’ Inside is a tiny frozen street. A tiny version of you waves for help.",{
    endCase("Melt it in the courtroom","caseThaw","The courtroom fills with market stalls. A hundred shoppers give you an alibi.",{charisma=4}),
    endCase("Trade it for the name of his buyer","caseBuyer","The buyer turns out to be you, ten years older. Your older self pays the fine and refuses to explain.",{intelligence=4}),
})
scene("whale","A whale above the flats","A huge shadow crosses the laundry. A whale the size of a block is swimming through the clouds, trailing a fishing net full of apartment balconies. Yours just came loose.",{
    go("Climb the net","cloud","Forty balconies up, somebody’s washing was still dry."),go("Tune the old radio to its song","song","The whale stopped. It turned one enormous eye to your window."),
})
scene("cloud","A lighthouse in the clouds","At the top, a lighthouse keeper is winding a giant reel. ‘The sea was here yesterday,’ she says. On her chart your city is still underwater.",{
    endCase("Help her redraw the coast","caseCoast","The whale follows your pencil out to sea. For weeks it brings lost fishing boats home.",{intelligence=3,willpower=2}),
    endCase("Cut the net before it tightens","caseNet","Balconies drift gently home. Your neighbor gets a much bigger one with a piano.",{agility=4}),
})
scene("song","The loneliest frequency","A second song answers from the water tower. A calf is trapped inside. You can open the hatch, but the whole neighborhood will lose water.",{
    endCase("Open it and warn the neighbors","caseCalf","Everyone brings buckets. The calf sneezes, and for a minute it rains over one street.",{charisma=3,sanity=4}),
    endCase("Get the fire crew to build a slide","caseSlide","The calf races down a canvas slide. A firefighter asks for another turn.",{intelligence=3,charisma=2}),
})
scene("auction","The memory auction","A stranger offers you a seat at a midnight auction. Lot 17 is the happiest five minutes of your life. The highest bidder is a tired nurse in a borrowed coat.",{
    go("Ask her why she needs it","nurse","She looked at you for a bit, and moved her bag off the next chair."),go("Sneak backstage","vault","The door said PRIVATE. The one after it said PLEASE."),
})
scene("nurse","Five minutes without fear","She works in a Gate shelter. ‘The lights go out every night at ten. Five minutes of happiness would get the kids through it.’ You remember what it felt like in there.",{
    endCase("Give them the memory","caseDonate","You forget the punchline of a favorite joke. Three hundred children suddenly start laughing.",{charisma=5,sanity=-2},"refund"),
    endCase("Go to the shelter at ten","caseJoke","You tell a terrible joke in the dark. The groans are so loud nobody hears the monsters.",{charisma=3,willpower=2},"refund"),
})
scene("vault","A shelf of firsts","First steps. First wins. First days at school. Each memory is a little bottle. The owner keeps the corks in his pocket.",{
    endCase("Switch the labels","caseSwap","The richest man in town spends the morning remembering how to ride a bicycle.",{intelligence=4},"refund"),
    endCase("Open every bottle","caseRain","All night, warm memories fall like snow. A street cleaner remembers her son’s voice.",{willpower=4},"refund"),
})
scene("refund","A refund in a paper bag","You get a memory back. It belongs to the person who first held you. You were very small. They were terrified.",{
    endCase("Watch until the end","caseHeld","You finally understand that nobody felt ready. They loved you anyway.",{sanity=6}),
    endCase("Pass it to someone starting a family","casePass","The new parents stop apologizing for getting everything wrong.",{charisma=3}),
})
scene("mutiny","Your guild just voted you out","A rogue Hunter has copied your signature onto a surrender order. Half the team is missing. The other half thinks you sold them out.",{
    go("Challenge the new captain","duel","The whole hall made a circle. Nobody cheered for either of you."),go("Follow the supply truck","cargo","It stopped at a red light. You got in the back."),
})
scene("duel","A duel with no weapons","The captain takes off her gloves. Your signature is tattooed on her wrist. ‘They print these on every clone. Which one of us do you think came first?’",{
    endCase("Call off the duel and compare scars","caseClone","She has your scars. You have her childhood. Between you, you remember where the missing team is locked up.",{intelligence=3,willpower=2}),
    endCase("Ask the team who they want leading","caseCaptain","They pick the medic. She finds the missing team and puts both of you on kitchen duty.",{charisma=4}),
})
scene("cargo","A truck full of uniforms","A sleeve grabs your wrist. The missing Hunters are invisible. Their uniforms are all you can see. Dawn is six minutes away and sunlight will make it permanent.",{
    endCase("Drive into the nearest tunnel","caseTunnel","In the dark the team turns visible again. Nobody ever teases you about your driving after that.",{agility=3,willpower=2}),
    endCase("Cover the windows with your cape","caseCape","The team stitches a tiny sunrise into your torn cape. The rogue captain is waiting when you get back.",{strength=3,charisma=2}),
})
return events
