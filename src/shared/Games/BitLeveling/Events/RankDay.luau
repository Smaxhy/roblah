--[[
	RANK DAY, THE LEVELER AND RE-ASSESSMENT (BitLeveling, ORIGINAL game content).

	RANK DAY (Engine/HunterWorld.awakening, pack.hunterWorld.awakening.rankDay): every child
	goes to the Association's exam centre at twelve (a life already older when the Association
	opened goes that year), puts a hand on the orb, and gets a rank: E common, S very rare
	(E 27%, D 26%, C 24.5%, B 21%, A 1%, S 0.5%). The client plays the orb's cutscene before the
	card (client/UI/RankDay). A Korean child can't read S before canon's 10th S-rank (Gate Year
	10): after it, an S-rank is "Korea's 11th S-rank Hunter" (or later), and it's national news:
	reporters, the guilds' offers, the family, the school, and the ceremony years later. An
	A-rank gets a story in the local paper.

	THE LEVELER: about one life in 250, the orb can't read the child at all. The reading climbs
	past S and doesn't stop. The card says E (the last number the machine could hold) and
	"UNBOUNDED". A Leveler is re-tested every year and climbs all the way to S, and as a Hunter
	has no level ceiling (Hunter/Progression). Original to this game: no voice, no messages, no
	shadows, no daily tasks; only an orb that can't find the top of you.

	RE-ASSESSMENT (aw_reassess_<rank>): a rank goes up only when it's earned (a Gate record and a
	main stat the old rank can't explain): surely up to B, rarely to A and S. One rank on record at a time: taking the new
	reading records it, turning it down keeps the old one (the old "second awakening" kept the
	old licence while the body changed rank: two rankings at once).

	Never drawn at random (weight 0): HunterWorld queues them.
]]

local RANKS = { "E", "D", "C", "B", "A", "S" }
local RankExams = require(script.Parent.Parent:WaitForChild("RankExams")) :: any
local FORMS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }

local ODDS = "Rank Day odds: E 27%, D 26%, C 24.5%, B 21%, A 1%, S 0.5%. One child in 250, the orb can't read at all."

local OPENING = "Rank Day. Every twelve-year-old in {gCity} lines up at the Association's exam center. You put your hand on the orb, a ball of glass as big as a car tire."

local REVEAL = {
	E = "A faint glow, low in the glass. 'E-rank,' says the tester, kindly. {gClass}. Most of the hall got the same. Most Hunters ever have.",
	D = "Light climbs a little way up the glass and holds. 'D-rank. {gClass}.' A few kids behind you clap.",
	C = "The orb glows a steady blue, halfway up. The tester looks up for the first time today. 'C-rank. {gClass}. A good number.'",
	B = "Light floods the glass. A supervisor hurries over. 'B-rank. {gClass}.' Phones come out all down the line.",
	A = "The orb blazes white and the hall goes quiet. The supervisor checks it three times. 'A-rank. {gClass}.' Your parent grips the railing.",
	S = "The orb blazes white, then cracks like ice. A second orb reads the same: S-rank, {gClass}. Nobody moves. Then every phone in the hall rings.",
}

-- THE LICENCE COMES WITH THE RANK (the owner: "be able to get ur license at 12 with no other
-- hassle"): every way home from Rank Day but one has the licence in it. "Not now" is a real
-- answer too; GET MY LICENCE then waits on the life screen (Engine/HunterWorld.getLicence).
local FREE = "Free. No exam. Gates and the city open to you. "
local TAKE = { E = "Take my Hunter license", D = "Take my Hunter license", C = "Take my Hunter license", B = "Take my Hunter license", A = "Take my Hunter license", S = "Take my license and wave" }

local FLAVOUR = {
	E = { label = "Ask how Hunters get stronger", result = { willpower = 2, log = "The tester smiles. 'Gates, training, years. Some E-ranks get called back for a re-assessment. Not many. Some.'" } },
	D = { label = "Shake the tester's hand", result = { charisma = 1, log = "The tester shakes it like you're grown up. 'Good luck out there, Hunter.'" } },
	C = { label = "Grin all the way home", result = { charisma = 1, willpower = 1, log = "You grin on the bus, on the stairs, at dinner. Your family grins back." } },
	B = { label = "Wave at the phones", result = { charisma = 2, log = "You wave. Somewhere a video of it gets ten thousand views by dinner." } },
	A = { label = "Hold your parent's hand", result = { willpower = 2, log = "Your parent's hand is shaking. Yours isn't." } },
	S = { label = "Hide behind your family", result = { willpower = 2, log = "Your family stands in front of you all the way to the car." } },
}

local cards = {}
for i, L in RANKS do
	-- (the S-rank's news and the A-rank's local paper come either way)
	local follow = if L == "S" then { trigger = "rd_s_news" } elseif L == "A" then { trigger = "rd_a_local" } else {}
	local main = {
		form = FORMS[i],
		setFlags = { "awakened", "licensed" },
		clearFlags = { "hw_on_aw_rankday_" .. L, "unregistered" },
		codex = { "lore_rank_day", "lore_ranks", "lore_classes", "lore_kha" },
		log = "Your license says {gRank}, {gClass}, archetype {gArch}. The photo is terrible. You're a Hunter.",
	}
	local later = {
		form = FORMS[i],
		willpower = 1,
		setFlags = { "awakened", "unregistered", "rd_licence_offered" },
		clearFlags = { "hw_on_aw_rankday_" .. L },
		codex = { "lore_rank_day", "lore_ranks", "lore_classes" },
		log = "You went home with a rank and no license: {gRank}, {gClass}. The clerk put yours in a drawer with your name on it.",
	}
	local extra = table.clone(FLAVOUR[L].result)
	extra.form = FORMS[i]
	extra.setFlags = { "awakened", "licensed" }
	extra.clearFlags = { "hw_on_aw_rankday_" .. L, "unregistered" }
	extra.codex = { "lore_rank_day", "lore_ranks", "lore_classes", "lore_kha" }
	for k, v in follow do
		main[k] = v
		extra[k] = v
		later[k] = v
	end
	table.insert(cards, {
		id = "aw_rankday_" .. L,
		title = "Rank Day: {gRank}",
		text = OPENING .. " " .. REVEAL[L],
		weight = 0,
		art = "hunter_plaza",
		when = { flags = { "hw_on_aw_rankday_" .. L } },
		tags = { "awakening", "rankday" },
		choices = {
			{
				label = TAKE[L],
				-- (the odds, shown: the user's "odds shown")
				hint = FREE .. ODDS,
				result = main,
			},
			{ label = FLAVOUR[L].label, hint = "Your license comes with it.", result = extra },
			{ label = "Not now", hint = "No license yet. GET MY LICENSE stays on your life screen.", result = later },
		},
	})
end

-- ── THE LEVELER ──
table.insert(cards, {
	id = "aw_leveler",
	title = "Rank Day: The Orb Can't Read You",
	text = "Rank Day, at the exam center in {gCity}. The orb lights: E. Then it keeps climbing, past A, past S, until the screen shows only question marks and the orb rings like a bell. They write E on your card, the last number it could hold, and under it: UNBOUNDED. A Leveler. No voice, no messages, just you.",
	weight = 0,
	art = "hunter_plaza",
	rare = true,
	when = { flags = { "hw_on_aw_leveler" } },
	tags = { "awakening", "rankday", "strange" },
	choices = {
		{
			label = "Keep it quiet",
			hint = "Your license comes with it. Re-tested as you grow, all the way to S. No level ceiling, but walls you break yourself.",
			result = { form = "hunter_e", setFlags = { "awakened", "licensed", "leveler_quiet" }, clearFlags = { "hw_on_aw_leveler", "unregistered" }, willpower = 2, codex = { "lore_kha", "lore_rank_day", "lore_leveler", "lore_ranks", "lore_classes" }, log = "Your license says E. The note under it says UNBOUNDED. You fold the note very small and keep it in your shoe." },
		},
		{
			label = "Tell your family everything",
			hint = "Your license comes with it. One child in 250, re-tested every year, all the way to S.",
			result = { form = "hunter_e", setFlags = { "awakened", "licensed", "leveler_told" }, clearFlags = { "hw_on_aw_leveler", "unregistered" }, charisma = 2, codex = { "lore_kha", "lore_rank_day", "lore_leveler", "lore_ranks", "lore_classes" }, log = "Your family reads the note four times. Then your grandmother puts it on the fridge, under the best magnet." },
		},
		{
			label = "Not now",
			hint = "No license yet. GET MY LICENSE stays on your life screen.",
			result = { form = "hunter_e", setFlags = { "awakened", "unregistered", "leveler_quiet", "rd_licence_offered" }, clearFlags = { "hw_on_aw_leveler" }, willpower = 1, codex = { "lore_rank_day", "lore_leveler", "lore_ranks", "lore_classes" }, log = "You left the license on the desk and kept the note. UNBOUNDED. You read it again on the bus, and again at home." },
		},
	},
})

-- ── THE S-RANK: national news, the school, and the ceremony years later ──
local LATER = { { event = "rd_s_school", inYears = 1 }, { event = "rd_s_recognised", inYears = 7 } }
table.insert(cards, {
	id = "rd_s_news",
	title = "{gHeadline}",
	text = "By evening it's on every channel: {gHeadline}, a twelve-year-old from {gCity}. Reporters wait outside your door. Envelopes come from the biggest guilds in the country, offering to pay for everything until you're grown. Your family sits at the kitchen table, reading them quietly.",
	weight = 0,
	art = "hunter_street",
	when = { flags = { "awakened" }, form = "hunter_s" },
	tags = { "awakening", "rankday", "news" },
	choices = {
		{ label = "Answer one question for the cameras", result = { charisma = 3, setFlags = { "rd_s_public" }, schedule = LATER, log = "'What will you do now?' a reporter asks. 'Finish school,' you say. It's the headline by morning." } },
		{ label = "Stay inside until it blows over", result = { willpower = 2, setFlags = { "rd_s_quiet" }, schedule = LATER, log = "You stay in for a week. The reporters get bored. The envelopes keep coming." } },
		{ label = "Let your family take a guild's offer", hint = "Money for your family now, and a guild that will want you later.", result = { money = 30, setFlags = { "rd_s_scholar" }, schedule = LATER, log = "Your family picks the offer that sounds kindest. A scholarship, a car for the school run, and a promise to wait until you're grown." } },
	},
})
table.insert(cards, {
	id = "rd_s_school",
	title = "The S-Rank in Class 2",
	text = "Back at school, nobody treats you the same. The little kids follow you down the halls. Your old friends don't know what to say. Your teacher asks you to stay after class. 'You're still twelve,' she says. 'Be twelve.'",
	weight = 0,
	art = "school",
	when = { flags = { "rank_day" }, form = "hunter_s" },
	tags = { "school", "rankday" },
	choices = {
		{ label = "Try to be ordinary", result = { charisma = 2, log = "You sit in your old seat and laugh at the same jokes. Slowly, people laugh with you again." } },
		{ label = "Look out for the kids who look up to you", result = { willpower = 2, charisma = 1, log = "You learn every little kid's name. Nobody picks on them now." } },
	},
})
table.insert(cards, {
	id = "rd_s_recognised",
	title = "On the Wall",
	text = "You're grown now, and the Association holds the ceremony it promised on Rank Day. Your name goes up on the wall of the country's S-ranks: {gHeadline}. Cameras again, but this time you're ready for them.",
	weight = 0,
	art = "hunter_plaza",
	when = { flags = { "rank_day" }, form = "hunter_s" },
	tags = { "rankday", "news" },
	choices = {
		{ label = "Give a speech", result = { charisma = 3, setFlags = { "s_recognised" }, log = "You thank the tester who brought the second orb. Nobody else remembers her. You do." } },
		{ label = "Keep it short", result = { willpower = 2, setFlags = { "s_recognised" }, log = "'Thank you. I'll do my best.' Seven words. The papers print all of them." } },
	},
})

-- ── THE A-RANK: the local paper ──
table.insert(cards, {
	id = "rd_a_local",
	title = "In the Local Paper",
	text = "The {gCity} paper runs a short story with your school photo: 'Local twelve-year-old measures A-rank.' The corner shop puts it in the window. Your grandmother buys ten copies.",
	weight = 0,
	art = "hunter_street",
	when = { flags = { "awakened" }, form = "hunter_a" },
	tags = { "rankday", "news" },
	choices = {
		{ label = "Sign one for the shop", result = { charisma = 2, setFlags = { "rd_a_local" }, log = "The shopkeeper frames it. It's still there years later, a little faded." } },
		{ label = "Ask them to take it down", result = { willpower = 1, setFlags = { "rd_a_local" }, log = "The shopkeeper takes it down, and gives you a free ice cream for asking nicely." } },
	},
})

-- ── LICENCE DAY: a life that has a rank and no licence, and was never asked (a save from when the
-- licence came at 16; somebody a story made a Hunter). Asked once, the next birthday
-- (Engine/HunterWorld.awakening); the button on the life screen doesn't wait for it. ──
table.insert(cards, {
	id = "rd_licence",
	title = "License Day",
	text = "An envelope from the Association: your Hunter license, printed and waiting for a yes. No exam, no fee. With it you can walk into Gates, join a guild and be paid. Without it, you're a Hunter on paper only, and that's allowed too.",
	weight = 0,
	art = "hunter_plaza",
	when = { notFlags = { "licensed" } },
	tags = { "awakening", "rankday" },
	choices = {
		{ label = "Get my license", hint = "Gates, guilds and pay. Danger too.", result = { setFlags = { "licensed" }, clearFlags = { "unregistered" }, codex = { "lore_kha" }, log = "You signed your name and that was that: licensed. The card is heavier than it looks." } },
		{ label = "Not yet", hint = "GET MY LICENSE stays on your life screen.", result = { willpower = 1, log = "You put the envelope in a drawer. The Gates aren't going anywhere." } },
	},
})

-- ── THE LIMIT BREAK (an S-rank's stat past the normal cap: Engine/Body forms[].limitBreak) ──
table.insert(cards, {
	id = "rd_limit_break",
	title = "Limit Break",
	text = "Your trainer's chart runs out of lines. One of your numbers went past the limit an ordinary Hunter can ever reach. An S-rank's body doesn't stop where others do. From here, it just keeps going.",
	weight = 0,
	art = "hunter_training",
	once = true,
	when = { flags = { "limit_broken" } },
	tags = { "rankday", "strange" },
	choices = {
		{ label = "Keep pushing", result = { strength = 2, agility = 2, log = "LIMIT BREAK. Your stats can grow far past the old cap now." } },
	},
})

-- ── RE-ASSESSMENT: earned, one rank on record. To D, C and B there is an EXAM as well (RankExams.luau):
-- walked, fought, with somebody at the end of it, for more than the rank. The orb alone still gives it ──
local WAY = {
	D = "'You can stand in front of the orb,' says Proctor Ha at the desk. 'Or you can come down to the yard and show me.'",
	C = "'One place this month, and two names on the list,' says Proctor Ha. 'You can take the orb and wait for a quiet week. Or you can go up the hill and settle it.'",
	B = "Upstairs, people are finding their seats. 'The orb's in the back, if you'd like it quiet,' says the desk. 'The house is that way.'",
}
for i, L in RANKS do
	if i > 1 then
		local choices = {}
		if RankExams.defs[L] then
			table.insert(choices, RankExams.choice(L, FORMS[i]))
		end
		table.insert(choices, {
			label = if RankExams.defs[L] then "Only the orb, please" else "Take the new rank",
			hint = if RankExams.defs[L] then "You get the rank at once: " .. L .. ". No fight, and no weapon." else "Your rank on file becomes " .. L .. ". Harder Gates, better pay.",
			result = { form = FORMS[i], setFlags = { "reassessed" }, clearFlags = { "hw_on_aw_reassess_" .. L, "hw_reassess_waiting" }, codex = { "lore_reassessment" }, log = "Re-assessed at {gRank}. Your old card goes in a drawer. The new one is the only one on file." },
		})
		table.insert(choices, {
			label = "Turn it down for now",
			hint = if RankExams.defs[L] then "You keep your old rank. They ask again after a few more Gates." else "You keep your old rank. They may call you in again later.",
			result = { setFlags = if RankExams.defs[L] then { "hw_letter_later" } else nil, clearFlags = { "hw_on_aw_reassess_" .. L, "hw_reassess_waiting" }, willpower = 1, log = "You keep your old rank, and your old card. They say the door stays open." },
		})
		table.insert(cards, {
			id = "aw_reassess_" .. L,
			title = if RankExams.defs[L] then L .. "-rank: the exam" else "Re-assessment: {gRank}",
			text = if RankExams.defs[L]
				then "A letter from the Association. {gRaids} Gates, and numbers {gTrueRank} can't explain: they want to measure you again. " .. WAY[L] .. "{gLeap}"
				else "A letter from the Association. Your Gate record ({gRaids} raids) and your numbers have grown past {gTrueRank}, and they want to measure you again. Back at the exam center, the same kind of orb. This time the light climbs higher than it did on Rank Day: {gRank}.",
			weight = 0,
			art = "hunter_plaza",
			when = { flags = { "hw_on_aw_reassess_" .. L } },
			tags = { "awakening", "rankday" },
			choices = choices,
		})
	end
end

-- ── THE DOUBLE RANK-UP (Engine/HunterWorld.leapNeed): every star earned, and the letter is for two ranks at once.
-- The exam of the rank it gives is open to them as well, where there is one ──
local function double(choice: any): any
	local c = table.clone(choice)
	for _, key in { "result", "win" } do
		if c[key] then
			c[key] = table.clone(c[key])
			c[key].setFlags = table.clone(c[key].setFlags or {})
			table.insert(c[key].setFlags, "double_ranked")
		end
	end
	return c
end
for i, L in RANKS do
	if i >= 3 and i <= 5 then
		local clear = { "hw_on_aw_double_" .. L, "hw_reassess_waiting" }
		local choices = { {
			label = "Take both ranks",
			hint = "You skip a rank: " .. L .. " at once. It happens once in a life.",
			result = { form = FORMS[i], strength = 2, agility = 2, willpower = 2, setFlags = { "reassessed", "double_ranked" }, clearFlags = clear, codex = { "lore_reassessment" }, log = "DOUBLE RANK-UP. {gTrueRank} on Monday, {gRank} on Tuesday. The clerk checked the card three times." },
		} }
		if RankExams.defs[L] then
			local exam = double(RankExams.choice(L, FORMS[i]))
			for _, key in { "win", "lose", "fled" } do
				exam[key] = table.clone(exam[key])
				exam[key].clearFlags = clear
			end
			table.insert(choices, exam)
		end
		table.insert(choices, {
			label = "Turn it down for now",
			hint = "You keep your old rank. They ask again after a few more Gates.",
			result = { setFlags = { "hw_letter_later", "hw_leap_later" }, clearFlags = clear, willpower = 1, log = "Two ranks at once is a lot. You keep your old card, for now. They keep the letter." },
		})
		table.insert(cards, {
			id = "aw_double_" .. L,
			title = "DOUBLE RANK-UP: {gRank}",
			text = "A letter with a red stamp: URGENT. You won Gates you had no business winning, and you won them clean. The Association doesn't want to measure you one rank up. They want to skip one. From {gTrueRank}, straight to {gRank}.",
			weight = 0,
			art = "hunter_plaza",
			when = { flags = { "hw_on_aw_double_" .. L } },
			tags = { "awakening", "rankday" },
			choices = choices,
		})
	end
end

return cards
