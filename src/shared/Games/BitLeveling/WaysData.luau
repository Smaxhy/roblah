--[[
	WHAT A CHOICE SAYS ABOUT YOU, AND WHAT IT OPENS (BitLeveling, ORIGINAL GAME CONTENT). Data for
	Ways.luau: for cards written before it, which way each choice leans, and the door it opens or
	shuts. (A card written after it says so itself: way = { heart = 1 }, door = { ... }.)

		CARDS[card id][choice] = { "h1 n-1 w2", door? }
			h  heart: + kind, - hard        n  nerve: + bold, - careful
			w  word: + straight, - crooked
		door = { k, shut?, id?, role?, name, line, why }
			k     job (id = a career), guild, person (role = pal, rival, kin, mentor), district,
			      shop, exam, heirloom
			shut  true: it closes. A shut door always has another way in (Ways.luau).
			line  what it means, told within two years and shown on the page
			why   finishes "Because ...": it starts with "you"
	{lsKin}, {lsPal}, {lsRival}, {lsMentor} work in name, line and why (LifeStory's cast).
]]

local D = {}

local function job(id: string, name: string, line: string, why: string, shut: boolean?): any
	return { k = "job", id = id, name = name, line = line, why = why, shut = shut }
end
local function person(role: string, line: string, why: string, shut: boolean?): any
	local token = ({ pal = "{lsPal}", rival = "{lsRival}", kin = "{lsKin}", mentor = "{lsMentor}" })[role]
	return { k = "person", role = role, name = token, line = line, why = why, shut = shut }
end
local function place(k: string, name: string, line: string, why: string, shut: boolean?): any
	return { k = k, name = name, line = line, why = why, shut = shut }
end

D.CARDS = {
	-- ── the family's lines ──
	lsk_shop_1 = { { "h1" }, { "h1" }, { "n-1" } },
	lsk_shop_2 = {
		{ "h1", place("shop", "The shops on your street", "You pay a tenth less in shops.", "you worked evenings to keep the family's shop open") },
		{ "w1", place("shop", "The shops on your street", "You pay a tenth less in shops.", "you stood up to the landlord for the family's shop") },
		{ "n-1", person("kin", "With no shop to open, {lsKin} comes to see you off.", "you said it was all right to close") },
	},
	lsk_shop_3a = {
		{ "h-1", place("shop", "The shops on your street", "You pay a bit more in shops.", "you sold the family's shop to the chain", true) },
		{ "h1", place("shop", "The cook's friends", "You pay a tenth less in shops.", "you lent the cook the money") },
		{ "n1", place("district", "Your street", "Prices are kinder here, and people talk to you first.", "you took the shop on yourself") },
	},
	lsk_nights_1 = { { "h1" }, { "h1" }, { "n1" } },
	lsk_nights_2 = {
		{ "n1" },
		{ "h1", job("collection_crew", "The night shift", "They'd have you on the shift tomorrow.", "you worked every other night so {lsKin} could sleep") },
		{ "w-1" },
	},
	lsk_nights_3b = { { "w1" }, { "h1" }, { "h1", person("kin", "{lsKin} waits up, and sees you off.", "you moved {lsKin} in with you") } },
	lsk_band_1 = { { "n-1" }, { "n1" }, { "h1" } },
	lsk_band_2 = { { "h2" }, { "w1", person("kin", "{lsKin} comes when you ask.", "you said out loud that you wanted {lsKin} there") }, { "h1 n1" } },
	lsk_band_3a = { { "w1" }, { "h1" }, { "n1" } },
	lsk_band_3b = { { "w1 h1" }, { "h1", place("shop", "The music shop on the corner", "They never charge you for anything small.", "you put {lsKin}'s band back together") }, { "n1" } },
	lsk_two_1 = { { "h1" }, { "w-1" }, { "n1" } },
	lsk_two_2 = {
		{ "n1", person("kin", "{lsKin} knows the crews. If you're going in, so are they.", "you said they'd be good at it") },
		{ "n-1" }, { "n-1" },
	},
	lsk_two_3a = { { "h1" }, { "n-1" }, { "h1" } },
	lsk_gran_1 = { { "w1" }, { "w-1" }, { "h1" } },
	lsk_gran_2 = { { "h1" }, { "n-1" }, { "h1", job("paramedic", "The ambulance station", "The ward sister put your name forward.", "you never missed a day at the doctor's") } },
	lsk_money_1 = { { "h1" }, { "n1" }, { "h1" } },
	lsk_money_2 = {
		{ "n1 w2", place("district", "The old blocks", "People here know your name, and make room.", "you put the letter on the long table") },
		{ "n1 w2", job("reporter", "The paper", "They'd keep a desk for you.", "you sent the paper that letter") },
		{ "w-2", job("office", "The family firm", "There's a desk with your name on it. Nobody asks why.", "you put the letter back in the drawer") },
	},
	lsk_money_3a = { { "w1" }, { "h1" }, { "w1" } },
	lsk_money_3b = {
		{ "w2", place("district", "The street by the wall", "People here know your name, and make room.", "you gave the inquiry the copy") },
		{ "w-2", job("police", "The police", "Somebody there still wonders about a fire in your sink.", "you burned the copy", true) },
		{ "h2", place("shop", "The eleven families", "You pay a tenth less in shops.", "you paid the eleven yourself") },
	},
	lsk_gone = { { "h1" }, false, { "h1" } },

	-- ── the rival ──
	lsr_mirror_1 = { { "n1" }, { "h1" }, { "w-1" } },
	lsr_mirror_2 = {
		{ "n1", place("guild", "The guilds", "They ask one rank less of you.", "you won that place on your feet") },
		{ "h1", person("rival", "{lsRival} turns up when it matters.", "you gave {lsRival} the place") },
		{ "h1 n1" },
		{ "n1", job("freelance_hunter", "Going it alone", "There's always work for you with no guild at all.", "you walked out and found your own team") },
	},
	lsr_mirror_3 = {
		{ "h1", person("rival", "{lsRival} is on your side now. Loudly.", "you let {lsRival} in at two in the morning") },
		{ "n1" },
		{ "h-1", person("rival", "{lsRival} won't stand next to you.", "you shut the door on {lsRival}", true) },
	},
	lsr_easy_1 = { { "w-2", person("rival", "{lsRival} will cover for you.", "you took half of it and told nobody") }, { "w1" }, { "w1 h-1" } },
	lsr_easy_2 = {
		{ "n1 w-1" }, { "w2" },
		{ "w1 h-1", job("police", "The police", "They'd have you. They liked how you put things.", "you reported the blue glass") },
		{ "h1 w-1", place("shop", "Everyone who bought one", "You pay a tenth less in shops.", "you fitted real ones, and said nothing") },
	},
	lsr_easy_3 = {
		{ "h1 n1", person("rival", "{lsRival} is on your side now. Quietly.", "you hid {lsRival}'s family") },
		{ "w1" },
		{ "h-2", person("rival", "{lsRival} won't stand next to you.", "you said it was the wrong door", true) },
	},
	lsr_wound_1 = { { "h1" }, { "w1" }, { "h-1" } },
	lsr_wound_2 = {
		{ "h1", person("rival", "{lsRival} turns up when it matters.", "you gave {lsRival}'s father the bed") },
		{ "w1", place("district", "Your street", "Prices are kinder here, and people talk to you first.", "you gave your neighbour the bed") },
		{ "h1" },
		{ "h2", person("rival", "{lsRival} turns up when it matters.", "you gave up your own bed") },
	},
	lsr_wound_3 = {
		{ "w1", person("rival", "{lsRival} is on your side now.", "you said 'let's find out who'") },
		{ "h1" },
		{ "h-1", person("rival", "{lsRival} won't stand next to you.", "you said it was thirty years ago", true) },
	},
	lsr_end_even = { { "n1" }, { "h1" } },
	lsr_end_enemy = { { "h1" }, { "n-1" }, { "h-1" } },

	-- ── a door of your own, and what it costs ──
	ls_door_h = { { "h1" }, { "n-1", job("assoc_staff", "The cordon", "The Association would have you on it tomorrow.", "you held the tape when a boy begged you to lift it") }, { "h1 n1" } },
	ls_door_h_2 = { { "n-1", job("collection_crew", "The porters", "They'd trust you to count them in and out.", "you counted twice on your first day") }, { "h1" }, { "n1" } },
	ls_door_h_3 = { { "n1" }, { "w1" }, { "n-1", job("collection_crew", "The porters", "They'd have you on the crew tomorrow.", "you carried forty crates that nobody had asked you to") } },
	ls_door_c = { { "n-1" }, { "w1" }, { "n1" } },
	ls_door_c_2 = { { "h1" }, { "w1" }, { "h1" } },
	ls_door_c_3 = { { "n-1" }, { "h1" }, { "n1" } },
	ls_cost_pal = {
		{ "h1" },
		{ "h2", job("paramedic", "The ambulance station", "The ward sister put your name forward.", "you moved in and looked after {lsPal}") },
		{ "w1 n1", job("construction", "The builders", "They'd have you. They'd rather have you than the inspector.", "you found out why the wall fell") },
		{ "h-1 n-1", person("pal", "{lsPal} doesn't come when you ring.", "you stayed away when {lsPal} was hurt", true) },
	},
	ls_cost_mentor = {
		{ "n1", place("guild", "The guilds", "They ask one rank less of you.", "you carry the bag now, and they all know it") },
		{ "h1", place("district", "{lsMentor}'s street", "Prices are kinder here, and people talk to you first.", "you took the bag home to {lsMentor}'s family") },
		{ "h1", place("exam", "The examiners", "They call you in sooner to be read again.", "you hung the whistle up for the next rookie") },
	},
	ls_cost_mentor_2 = { { "h1" }, { "h1" }, { "n-1" } },
	ls_cost_street = {
		{ "n1", place("district", "Your street", "Prices are kinder here, and people talk to you first.", "you built it again, here") },
		{ "h1", place("shop", "Everyone who got a bed", "You pay a tenth less in shops.", "you found every one of them a bed that night") },
		{ "w1" },
		{ "n2", place("guild", "The guilds", "They ask one rank less of you.", "you held the last wall up") },
	},
	ls_cost_hand = {
		{ "n-1" },
		{ "w-1 n1", place("exam", "The examiners", "They watch your hands now, and ask for more.", "you hid the shake", true) },
		{ "h1", place("guild", "The guilds", "They ask one rank less of you.", "you taught with the other hand") },
		{ "n-1" },
	},
	ls_cost_two = {
		{ "h1", place("district", "The shelter's street", "They charge you a bit more, and look at the floor.", "you went to {lsKin}, and the shelter waited", true) },
		{ "w1", person("kin", "{lsKin} doesn't ring first any more.", "you went to the shelter, not to {lsKin}", true) },
		{ "h1", person("rival", "{lsRival} turns up when it matters.", "you trusted {lsRival} with {lsKin}") },
		{ "n2" },
	},
	ls_cost_quiet = { { "n1" }, { "n-1" }, { "h1" } },

	-- ── the city ──
	lc_stairs = { { "n-1" }, { "h1" }, { "h-1", place("district", "The people on your stairs", "They charge you a bit more here.", "you heard the family on fourteen, and went to bed", true) }, { "n1" } },
	lc_maps = { { "h1" }, { "h1" }, { "w1" }, { "n1" } },
	lc_crocodile = { { "h1" }, { "n-1" }, { "h1" }, { "n-1" } },
	lc_porters = {
		{ "w1", job("collection_crew", "The porters", "They'd have you on the crew tomorrow.", "you read their contract out loud") },
		{ "h1", job("collection_crew", "The porters", "They'd have you on the crew tomorrow.", "you sat down with them") },
		{ "h-1", job("collection_crew", "The porters", "They remember who lifted it.", "you carried the crystals past them", true) },
		{ "h1" },
	},
	lc_wedding = {
		{ "h1", place("district", "Number Forty", "Prices are kinder here, and people talk to you first.", "you moved a whole wedding") },
		{ "n1" },
		{ "n-1 h-1", place("district", "Number Forty", "They charge you a bit more here.", "you cleared the wedding off the street", true) },
		{ "n1" },
	},
	lc_q_lift = { { "n1" }, { "h1" }, { "n2" }, { "n-1" } },
	lc_lamp = { { "n-1" }, { "h1", place("shop", "The whole block", "You pay a tenth less in shops.", "you got nine floors to build one lamp") }, false },
	lc_q_form = {
		{ "w1", job("assoc_staff", "The counters", "They'd rather have you behind the counter than in front of it.", "you stayed until it was fixed") },
		{ "n1" }, { "h1" }, { "w-1" },
	},
	lc_first_day = {
		{ "n-1" }, { "h1" },
		{ "h-1 n1", place("guild", "The guilds", "They ask one rank more of you.", "you took somebody in on their first day", true) },
		{ "h1" },
	},
	lc_q_piano = { { "n1" }, { "n-1" }, { "w1" }, { "n1" } },
	lc_radio = { { "n1" }, { "n-1" }, { "h1" }, { "w1", job("reporter", "The paper", "They'd keep a desk for you.", "you put the voice at eleven on the front page") } },
	lc_q_night_school = { { "h1", place("exam", "The examiners", "They call you in sooner to be read again.", "you taught the slowest class in the city, and they all passed") }, { "w1" } },
	lc_soup = { { "h1" }, { "n1" }, { "n-1" }, { "w-1" } },

	-- ── what comes back ──
	mem_saved_2 = { { "n1", job("assoc_staff", "{memWho}'s office", "They'd have you there. {memWho} still waters the plant.", "you got {memWho} out of {memWhere}") }, { "h1" } },
	mem_saved_1 = { { "h1" }, false, { "w-1" } },
	mem_saved_kid = { { "n1" }, { "n-1" }, { "h-1" } },
	mem_left_1 = { { "w2" }, { "w1" }, { "w-2", { k = "person", name = "{memWho}", line = "{memWho} won't come to a Gate of yours.", why = "you said you didn't remember", shut = true } } },
	mem_left_2 = { { "w1" }, { "w-1" }, { "w-1" } },
	mem_debt_1 = { { "h1" }, { "w1" }, { "h-1" } },
	mem_debt_2 = { { "h1 w1" }, { "h1" }, { "n-1" } },
	mem_kind_1 = { { "h1", place("shop", "{memWho}'s place", "You pay a tenth less in shops.", "you met {memWho} at {memWhere}, and stopped") }, { "w1" }, false },
	mem_grudge_1 = { { "h1" }, { "n1" }, { "h-1", { k = "person", name = "{memWho}", line = "{memWho} won't come to a Gate of yours.", why = "you kept the letter, and never wrote back", shut = true } } },
	mem_passed_1 = { { "h1" }, { "h-1" } },

	-- ── the long stories (they say their own way): what the harder answer opens or shuts ──
	ms_lamps_2_lo = { { nil, place("district", "Lamp Street", "They charge you a bit more here.", "you walked down it for Mr Pyo's money", true) } },
	ms_lamps_4 = { [3] = { nil, job("reporter", "The paper", "They'd keep a desk for you.", "you brought them all forty-one letters") } },
	ms_shift_2 = { { nil, person("rival", "{lsRival} tells you things first now.", "you took the box home, and looked after it") } },

	-- ── home, work, money (the yearly cards): which way they lean ──
	llh_vase = { { "w1" }, { "w-1" }, { "w-1" } }, llh_dark = { { "n-1" }, { "n1" }, false }, llh_later = { false, { "h-1" }, { "w1" } },
	llh_cold = { { "h1" }, false, { "h-1" } }, llh_steps = { { "h1" }, { "w1" }, false }, llh_same = { { "h1" }, { "w1" }, { "n-1" } },
	llk_lie = { { "h1" }, { "h-1" }, { "w1" } }, llk_hunter = { { "n1" }, { "n-1" }, { "n-1" } }, llk_loan = { { "h1" }, { "w1" }, { "h-1" } },
	llm_lend = { { "h1" }, { "w1" }, { "h-1" } }, llm_flat = { { "h1" }, { "h-1" }, false }, llm_shares = { { "w-1" }, { "w1" }, { "n-1" } },
	llm_debt2 = { { "n-1" }, { "h1 n1" }, { "n1" } }, llm_debt1 = { { "w1" }, { "w1" }, { "w-1" } }, llm_rich = { { "h1" }, { "h1" }, { "n-1" }, { "n1" } },
	llm_tax = { { "h1 w-1" }, { "h-1" }, { "w2" } },
	llw_blame = { { "w2" }, { "w-2" }, { "n-1" } }, llw_strike = { { "h1 n1" }, { "h-1", place("shop", "The cafe across from work", "You pay a bit more in shops.", "you went in past the line", true) }, { "h1" } },
	llw_rev_4 = { { "h-1", job("assoc_staff", "The Association's office", "They want somebody who can say the hard part in person.", "you told all nine yourself, to their faces") }, { "h1" }, { "h1" } },
	llw_build_1 = { { "h1 n1" }, { "h-1" }, { "h1" } },
	llw_build_2 = {
		{ "w1" }, { "w-2" },
		{ "w2 n1", job("police", "The inspectors", "They'd have you. They read your letter twice.", "you rang about the steel") },
	},
	llw_medic_1 = { { "h1" }, { "n-1" }, { "n1" } },
	llw_police_1 = { { "n-1" }, { "h1 n1" }, false },
	llw_police_2 = { { "w2", job("reporter", "The paper", "They'd keep a desk for you.", "you wrote down what you saw") }, { "w-2" }, { "w-1" } },
	llw_news_1 = { { "h-1 n1" }, { "w1" }, { "h1 w-1" } }, llw_news_2 = { { "n1" }, { "w1" }, { "n-1" } },
	llw_lab_1 = { { "n1" }, { "w1" }, false }, llw_lab_2 = { { "w1" }, { "n-1" }, { "w-2" } },
	llw_desk_1 = { { "n1" }, { "n-1" }, { "h-1" } },
	llw_desk_2 = { { "h1" }, { "w-1", place("guild", "The big guild", "The guilds ask one rank less of you.", "you stamped theirs first") }, { "w1" } },
	llw_young = { { "h1" }, { "h-1" }, false }, llw_hunt_1 = { { "n1" }, { "h1" }, false }, llw_hunt_2 = { { "w1" }, { "w-1" }, { "h1" } },
	llw_agent_1 = { { "n-1" }, { "h-1" }, { "h1" } }, llw_top1 = { { "n1" }, { "h1" }, false }, llw_top2 = { false, { "h-1" }, { "h1 w1" } },
	llt_50_boss = {
		{ "w1" },
		{ "w2 n1", place("district", "Everyone under that alarm", "Prices are kinder here, and people talk to you first.", "you wouldn't sign") },
		{ "w-2", place("district", "Everyone under that alarm", "They charge you a bit more here.", "you signed", true) },
	},
	llt_50_kid = { { "h1 w1" }, { "w-1 h1" }, { "w1" } }, llt_50_street = { { "h1" }, { "n-1" }, { "h-1" } }, llt_65_gate = { { "n2" }, { "n-1" } },
	llt_35_hunt = { { "n-1", place("district", "Your street", "Prices are kinder here, and people talk to you first.", "you were home for supper, and they got to know you") }, { "n1" }, { "h1" } }, llt_65_rich = { { "h1" }, { "n1" }, { "n-1" } },
	llx_envelope = { { "w1" }, { "w-2" }, { "w2" } }, llx_bag = { { "w-1" }, { "h1" }, { "n-1" } }, llx_car = { { "w2" }, { "n-1" }, { "n1" } },
	llx_ask = { { "w1 n1" }, { "w-2" }, { "h1" } }, llx_knock = { { "w2" }, { "n-1" }, { "w-1 h-1" } }, llx_inside = { { "w2" }, { "w-1" } },
	llx_after = { { "h1" }, { "w1" }, { "n-1" } }, llf_debt = { { "h1" }, false, { "h-1" } }, llf_ladder = { { "n1" }, { "n-1" } },
	lln_letter = { { "w1" }, false, { "h-1" } }, lln_fake = { { "h1" }, { "w1" }, { "h-1" } }, lln_use = { { "n1" }, { "h1" }, { "h-1" } },
}

-- ── who you turn out to be ──
-- [way][+ or -] = { word, line at 4, line at 8, what it does, what it costs }
D.ENDS = {
	heart = {
		[1] = { word = "Kind", line = "People bring you their troubles.", deep = "There's always somebody asleep on your sofa.", gives = "Your healing goes a bit further, and your team gets you back up sooner.", costs = "The rough jobs go to somebody else." },
		[-1] = { word = "Hard", line = "People ask for you when it has to be done.", deep = "People stop talking when you walk in.", gives = "You bring a bit more home from a Gate, and your team hits a bit harder.", costs = "It takes them a bit longer to help you up." },
	},
	nerve = {
		[1] = { word = "Bold", line = "You're usually through the door first.", deep = "Nobody lets you hold the map.", gives = "Your moves cost a bit less.", costs = "Nobody asks you to walk the school home." },
		[-1] = { word = "Careful", line = "You count the ways out.", deep = "Nobody's ever been lost while you had the list.", gives = "Blows hurt you a bit less.", costs = "Nobody dares you any more." },
	},
	word = {
		[1] = { word = "Straight", line = "Your word's good on this street.", deep = "People leave you their keys.", gives = "Shops will let you pay later.", costs = "Nobody offers you the quiet way." },
		[-1] = { word = "Crooked", line = "You know a man who knows a man.", deep = "There are two stories about you. You wrote both.", gives = "Weapons are cheaper, round the back.", costs = "Offices look at you twice, and nobody lets you pay later." },
	},
}

-- the end, in a line: the two that said most about you
D.LAST = {
	["heart+nerve+"] = "You went in first, and you came out carrying somebody.",
	["heart+nerve-"] = "You counted everyone in, and you counted everyone out.",
	["heart+word+"] = "People left you their keys, their cats and their children.",
	["heart+word-"] = "You broke a good few rules, and nearly all of them were for somebody else.",
	["heart-nerve+"] = "You did what had to be done, and you did it first.",
	["heart-nerve-"] = "You kept your distance. It kept you alive.",
	["heart-word+"] = "You never lied to anyone. Not even when it would've been kinder.",
	["heart-word-"] = "Nobody ever knew what you wanted. They got out of your way all the same.",
	["nerve+word+"] = "You said it out loud, to their faces, and then you opened the door.",
	["nerve+word-"] = "You got away with it. Nearly always.",
	["nerve-word+"] = "You did it slowly, and properly, and it's all still standing.",
	["nerve-word-"] = "You always had another way out. You never told anyone where it was.",
	["heart+"] = "You were kind. It isn't a small thing. It never was.",
	["heart-"] = "You were hard. People leaned on it.",
	["nerve+"] = "You were never once late for the frightening part.",
	["nerve-"] = "You were careful, and a lot of people got home because of it.",
	["word+"] = "You said what you'd do, and then you did it.",
	["word-"] = "Half of what they say about you is true. You never said which half.",
}

return D
