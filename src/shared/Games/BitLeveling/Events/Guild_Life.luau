--[[
	LIFE IN AN NPC GUILD (ORIGINAL GAME CONTENT). The cards of Games/BitLeveling/Guilds.luau:
	applying (a test Gate or an interview, by the guild's tier), being poached, and a member's
	years (pay, promotion, the vice master's chair, training camps, rivals, meeting the master).

	Their words are the guild's own: {gdGuild}, {gdShort}, {gdMaster}, {gdOfficer}, {gdMotto},
	{gdRival}, {gdRank}, {gdNext}, {gdOther}... (Guilds.guildTokens, set before a card shows:
	Guilds.apply and the poaching offer queue theirs, and the member cards' are your guild's,
	refreshed every year). What a choice does to your membership is a Guilds step:
	result.raidCall = { guild = "accept" | "refuse" | "withdraw" | "switch" | "stay" | "recruit" |
	"decline" | "vice" | "meet" | "favour" | "loyalty" } (Engine/HunterWorld.seekRaid hands it to Guilds.op).
	Membership is the guild careers (Careers.luau: Guild Hunter, Major Guild Strike Team): a
	promotion here is the career's own.
]]

local MEMBER = { "gd_member" }
-- (a member's cards need the guild career too, and a world that still has Gates)
local CAREERS = { "guild_hunter", "elite_guild" }
local NOT = { "world_rewritten" }

local cards = {}
local function add(e)
	table.insert(cards, e)
end

-- ── applying: a test Gate or an interview, harder the bigger the guild ─────────
local TIERS = {
	{ id = "small", base = 3, coins = 1, power = 2 },
	{ id = "mid", base = 7, coins = 2, power = 3 },
	{ id = "major", base = 12, coins = 3, power = 4 },
	{ id = "top", base = 17, coins = 3, power = 6 },
}
for _, t in TIERS do
	add({
		id = "gd_trial_" .. t.id,
		title = "{gdShort}'s Test Gate",
		text = "{gdOfficer} meets you at the guild's training Gate, a measured one the guild keeps for exactly this, with a clipboard and a stopwatch. 'Everyone who wants a {gdShort} badge goes through that,' they say. 'We're not looking for a clear. We're looking at how you get there.'",
		weight = 0,
		tags = { "gate" },
		choices = {
			{
				label = "Go through it hard and fast",
				hint = "Show them what you can do in a fight.",
				clash = { stat = "strength", foe = "{gdShort}'s test Gate", coins = t.coins, base = t.base, coinPower = t.power, fight = true, fixed = true },
				win = { strength = 1, raidCall = { guild = "accept" }, log = "You came out under the time with nothing broken. {gdOfficer} clicked the stopwatch, looked at it, and wrote something with a small smile." },
				lose = { vitality = { -10, -3 }, raidCall = { guild = "refuse" }, log = "You came out over the time and limping. {gdOfficer} was kind about it, which was worse." },
			},
			{
				label = "Go through it with the others",
				hint = "They watch how you work with people you've never met.",
				clash = { stat = "charisma", foe = "Three strangers and a test Gate", coins = t.coins, base = math.max(2, t.base - 2), coinPower = t.power },
				win = { charisma = 1, raidCall = { guild = "accept" }, log = "You kept the other three together and out of trouble. {gdOfficer} signed your form before you'd got your breath back." },
				lose = { raidCall = { guild = "refuse" }, log = "The group fell apart in the second hall. Nobody was hurt, and nobody was signed." },
			},
			{ label = "Withdraw your application", hint = "You can apply again next year.", result = { raidCall = { guild = "withdraw" }, log = "You thanked them and left the clipboard where it was." } },
		},
	})
	add({
		id = "gd_interview_" .. t.id,
		title = "An Interview at {gdShort}",
		text = "{gdMaster} sees you personally: {gdShort} is {gdTier}, and its master still meets everyone who wants in. A cup of barley tea, your Association record on the desk between you, and the guild's words framed on the wall behind: '{gdMotto}'",
		weight = 0,
		choices = {
			{
				label = "Tell them why this guild",
				hint = "They want to know you mean it.",
				clash = { stat = "charisma", foe = "{gdMaster}'s questions", coins = t.coins, base = math.max(2, t.base - 3), coinPower = t.power },
				win = { charisma = 1, raidCall = { guild = "accept" }, log = "You talked for an hour. At the end {gdMaster} poured a second cup and said, 'When can you start?'" },
				lose = { raidCall = { guild = "refuse" }, log = "{gdMaster} listened politely and said they'd be in touch. They weren't, this year." },
			},
			{
				label = "Walk them through your record",
				hint = "Every Gate, every clear, every mistake.",
				clash = { stat = "intelligence", foe = "Your own Association record", coins = t.coins, base = math.max(2, t.base - 3), coinPower = t.power },
				win = { intelligence = 1, raidCall = { guild = "accept" }, log = "You didn't hide the bad ones. {gdMaster} said that was the answer they'd been waiting for." },
				lose = { raidCall = { guild = "refuse" }, log = "You lost your place twice. {gdMaster} closed your file gently." },
			},
			{ label = "Thank them and withdraw", result = { raidCall = { guild = "withdraw" }, log = "You finished the tea and said it wasn't the right time." } },
		},
	})
end

-- ── being poached ───────────────────────────────────────────────────────────
add({
	id = "gd_poach",
	title = "An Offer from {gdOtherShort}",
	text = "{gdOtherMaster}, master of {gdOther}, asks you to lunch and gets to the point before the food arrives: a place on their strike list, better Gates, and the same rank you hold at {gdShort}. 'Think about it,' they say, and pay for both of you.",
	weight = 0,
	choices = {
		{ label = "Sign with {gdOtherShort}", hint = "You keep your rank. {gdShort} won't forget it.", result = { raidCall = { guild = "switch" }, log = "You signed on the back of the lunch receipt, then properly the next day. {gdShort}'s master didn't call." } },
		{ label = "Stay with {gdShort}", hint = "Loyalty counts for something in a guild.", result = { raidCall = { guild = "stay" }, log = "You said no. Word got back to {gdMaster} somehow, and the next strike list had your name near the top." } },
		{
			label = "Take the offer to {gdMaster}",
			hint = "See what your own guild will do to keep you.",
			clash = { stat = "charisma", foe = "{gdMaster}'s patience", coins = 2, base = 8, coinPower = 3 },
			win = { money = { 4, 12 }, raidCall = { guild = "stay" }, log = "{gdMaster} matched it, and added a bonus 'for telling me to my face'." },
			lose = { raidCall = { guild = "loyalty", n = -20 }, log = "{gdMaster} heard you out and said, 'Then go.' You didn't, but something changed between you." },
		},
	},
})

-- ── a scout's letter: a guild wants a licensed Hunter who isn't in one ────────
-- (Guilds.scoutFor picks the guild; the client shows the offer as a letter, UI/GuildInvite)
add({
	id = "gd_recruit",
	title = "A Letter from {gdOtherShort}",
	text = "The envelope has {gdOther}'s crest pressed into the wax. Inside, a letter signed by {gdOtherMaster} themselves: the guild has watched your raids, it has a place for you on its books, and it would like an answer by the end of the month. A {gdOtherTier} doesn't write to everyone.",
	weight = 0,
	choices = {
		{ label = "Sign with {gdOtherShort}", hint = "A guild buys the Gates; you go in on its strike list.", result = { raidCall = { guild = "recruit" }, log = "You signed and posted it back the same afternoon. A badge with {gdOtherShort}'s crest arrived two days later." } },
		{ label = "Say no, for now", hint = "There are other guilds, and other years.", result = { raidCall = { guild = "decline" }, log = "You wrote back politely. {gdOtherMaster} replied with one line: 'The door stays open.'" } },
		{
			label = "Join if they pay a bonus",
			hint = "Win the negotiation to sign with this guild. Lose and the offer expires.",
			clash = { stat = "charisma", foe = "{gdOtherMaster}'s budget", coins = 2, base = 7, coinPower = 3 },
			win = { money = { 3, 10 }, raidCall = { guild = "recruit" }, log = "{gdOtherMaster} laughed on the phone and wrote a signing bonus into the contract. You signed it." },
			lose = { raidCall = { guild = "decline" }, log = "{gdOtherMaster} said the offer was the offer. By the time you'd thought it over, the place had gone to someone else." },
		},
	},
})

-- ── a member's years ───────────────────────────────────────────────────────
add({
	id = "gd_payday",
	title = "{gdShort}'s Good Quarter",
	text = "{gdShort} cleared every Gate it bought this quarter, and the master splits the bonus pool the way the guild always has: by contribution, posted on the board for everyone to read. Your name is on it.",
	weight = 3,
	cooldown = 3,
	when = { minAge = 17, flags = MEMBER, career = CAREERS, notFlags = NOT },
	choices = {
		{ label = "Take your share", result = { money = { 2, 10 }, raidCall = { guild = "favour", n = 2 }, log = "A bonus in your account, and your name on the board in the hall." } },
		{ label = "Put it toward the porters' fund", hint = "The collection crews get the smallest share.", result = { charisma = 2, raidCall = { guild = "favour", n = 8 }, log = "You signed your share over to the porters' fund. Nobody said anything, but the crews started saving you the good coffee." } },
	},
})
add({
	id = "gd_promotion",
	title = "The Strike Board",
	text = "{gdMaster} calls you up to the office. Your favour with the guild is the talk of the strike board, and there's a place open: {gdNext}. 'It's more Gates and more paperwork,' they say. 'Mostly paperwork.'",
	weight = 3,
	cooldown = 2,
	when = { minAge = 18, flags = { "gd_member", "gd_favoured" }, career = CAREERS, notFlags = NOT },
	choices = {
		{ label = "Take it", result = { promote = true, raidCall = { guild = "favour", n = -20 }, log = "A new badge, a new desk, and a stack of raid reports to sign by Friday." } },
		{ label = "Ask to stay where you are", hint = "Some people would rather be in the Gates.", result = { raidCall = { guild = "loyalty", n = 6 }, log = "{gdMaster} nodded slowly. 'The board will still be here.'" } },
	},
})
add({
	id = "gd_vice",
	title = "The Vice Master's Chair",
	text = "{gdShort}'s vice master is stepping down. {gdMaster} closes the office door and says the guild wants you in the chair: the licence bids, the strike lists, the late nights when a Gate goes wrong. '{gdMotto} You've lived it longer than most.'",
	weight = 2,
	once = true,
	when = { minAge = 24, flags = { "gd_member", "gd_officer", "gd_favoured", "gd_loyal" }, career = CAREERS, notFlags = NOT },
	choices = {
		{ label = "Accept", result = { charisma = 3, raidCall = { guild = "vice" }, log = "The guild stood up when you came into the hall the next morning. You didn't know where to look." } },
		{ label = "Decline", hint = "You'd rather lead in a Gate than from a desk.", result = { raidCall = { guild = "loyalty", n = 10 }, log = "You said no, and {gdMaster} said they'd half expected it." } },
	},
})
add({
	id = "gd_camp",
	title = "{gdShort}'s Training Camp",
	text = "Once a year {gdShort} takes its strike teams to the mountains for a week: drills at dawn, sparring at noon, and {gdOfficer} running everyone up the same hill until they stop complaining.",
	weight = 3,
	cooldown = 2,
	when = { minAge = 17, flags = MEMBER, career = CAREERS, notFlags = NOT },
	choices = {
		{ label = "Run the hill until you're first up it", clash = { stat = "agility", foe = "The hill, and {gdOfficer}", coins = 2, base = 8, coinPower = 3 }, win = { agility = 2, strength = 1, raidCall = { guild = "favour", n = 6 }, log = "First up the hill on the last morning. {gdOfficer} handed you the water bottle first, which in this guild is a medal." }, lose = { vitality = { -6, -2 }, agility = 1, log = "You were sick behind a tree on day two and first up the hill never. You came home fitter anyway." } },
		{ label = "Spar with the officers all week", result = { strength = 2, willpower = 1, raidCall = { guild = "meet", who = "officer" }, log = "A week of losing to people better than you. By Friday you were losing more slowly." } },
	},
})
add({
	id = "gd_rivals",
	title = "{gdShort} and {gdRival}",
	text = "{gdRival} outbid {gdShort} on three licences this month, each by exactly one step. The guild hall is in a mood. Somebody has pinned a {gdRival} badge to the dartboard.",
	weight = 2,
	cooldown = 3,
	when = { minAge = 18, flags = MEMBER, career = CAREERS, notFlags = NOT },
	choices = {
		{ label = "Volunteer for the next contested Gate", hint = "Show them what the licence was worth.", clash = { stat = "strength", foe = "A Gate {gdRival} wanted", coins = 2, base = 9, coinPower = 4, fight = true }, win = { strength = 1, money = { 2, 8 }, raidCall = { guild = "favour", n = 10 }, log = "You cleared it faster than {gdRival}'s team clears anything. The guild hall was in a much better mood." }, lose = { vitality = { -14, -5 }, raidCall = { guild = "favour", n = 2 }, log = "It went badly, but you went. The guild remembered that part." } },
		{ label = "Find out how they keep knowing the bids", hint = "Three times by one step isn't luck.", clash = { stat = "intelligence", foe = "A leak in the guild", coins = 2, base = 8, coinPower = 3 }, win = { intelligence = 2, raidCall = { guild = "favour", n = 12 }, log = "A clerk at the auction desk had been talking to the wrong people. {gdMaster} thanked you quietly and changed how the guild sends its bids." }, lose = { log = "You couldn't find it. The bids kept losing by one step." } },
		{ label = "Stay out of it", result = { log = "You did your Gates and let the officers have their feud." } },
	},
})
add({
	id = "gd_master",
	title = "Supper with {gdMaster}",
	text = "{gdMaster} eats with the strike teams once a month, a different table each time. Tonight it's yours. They ask about your family, your last Gate, and the thing you're worst at, in that order.",
	weight = 3,
	cooldown = 4,
	when = { minAge = 17, flags = MEMBER, career = CAREERS, notFlags = { "gd_met_master", "world_rewritten" } },
	choices = {
		{ label = "Answer honestly", result = { charisma = 1, raidCall = { guild = "meet", who = "master", bond = 38 }, log = "You told the truth about the thing you're worst at. {gdMaster} laughed and told you theirs." } },
		{ label = "Talk about the guild's Gates", result = { intelligence = 1, raidCall = { guild = "meet", who = "master", bond = 32 }, log = "You talked shop for an hour. {gdMaster} remembered your name the next time, and the time after." } },
	},
})
add({
	id = "gd_officer",
	title = "{gdOfficer}'s Strike List",
	text = "{gdOfficer} runs the strike lists and reads every raid report the guild files. Today they've read yours, and they've come down to the hall to say so.",
	weight = 3,
	cooldown = 4,
	when = { minAge = 17, flags = MEMBER, career = CAREERS, notFlags = { "gd_met_officer", "world_rewritten" } },
	choices = {
		{ label = "Ask what you did wrong", result = { intelligence = 1, raidCall = { guild = "meet", who = "officer", bond = 36 }, log = "'Nothing,' they said. 'That's why I came down.' They walked you through the report line by line anyway." } },
		{ label = "Ask for a harder Gate", result = { strength = 1, raidCall = { guild = "meet", who = "officer", bond = 30 }, log = "They looked at you for a long moment and wrote your name on the next one." } },
	},
})
add({
	id = "gd_loyalty",
	title = "A Longer Contract",
	text = "{gdShort} offers you a three-year contract: a signing bonus, the guild's Healers on call for your family, and your name on the guild's licence bids. It also means saying no to anyone else who asks.",
	weight = 2,
	cooldown = 3,
	when = { minAge = 19, flags = MEMBER, career = CAREERS, notFlags = NOT },
	choices = {
		{ label = "Sign it", result = { money = { 5, 15 }, raidCall = { guild = "loyalty", n = 25 }, log = "You signed. {gdMaster} framed the first page, which is apparently a guild custom." } },
		{ label = "Keep your options open", result = { raidCall = { guild = "loyalty", n = -5 }, log = "You said you'd think about it. The offer stayed on the table, a little cooler." } },
	},
})
add({
	id = "gd_dues",
	title = "{gdShort}'s Open Day",
	text = "Once a year {gdShort} opens its doors to newly licensed Hunters. The guild needs someone to show the rookies round: the gear room, the Healers' ward, the strike board, the wall of names.",
	weight = 2,
	cooldown = 3,
	when = { minAge = 19, flags = MEMBER, career = CAREERS, notFlags = NOT },
	choices = {
		{ label = "Show the rookies round", result = { charisma = 2, raidCall = { guild = "favour", n = 5 }, log = "You answered the same nine questions forty times. Two of the rookies applied that afternoon because of you." } },
		{ label = "Skip it and train", result = { strength = 1, log = "You spent the day in the gym. The rookies found the wall of names without you." } },
	},
})

return cards
