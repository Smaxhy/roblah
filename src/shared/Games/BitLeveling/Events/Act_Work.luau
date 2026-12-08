--[[
	GROWN-UP WORK, TRAVEL AND HELPING OUT: THE CARDS (BitLeveling, ORIGINAL GAME CONTENT).
	Opened from the DO tab (Activities_Work.luau). Every card here is a follow-up: weight 0.
	The apprenticeships end in a wardrobe piece (Hunter/Wearables' story pieces) and a person
	in the people list. Every guild and person here is this game's own.
]]
local MP = "willpower" -- the Mana stat (MP)

return {
	-- ── jobs ──
	{ id = "acx_jobfair", title = "Job Fair", text = "Rows of booths, free pens, and a lot of handshakes.", weight = 0,
		choices = {
			{ label = "Visit the guild booths", result = { charisma = 1, meet = { text = "a guild recruiter at a job fair", rank = 0, age = { 28, 45 }, work = "Guild recruiter" }, log = "A guild recruiter took your number and actually called." } },
			{ label = "Visit the Association booth", result = { intelligence = 1, codex = { "lore_ranks" }, log = "You learned how many jobs the Association has that aren't Hunting." } },
			{ label = "Collect the free snacks", result = { vitality = 1, luck = 1, log = "You came home with forty pens and a lot of biscuits." } },
		} },
	{ id = "acx_raise", title = "The Raise Talk", text = "Your boss has ten minutes. Make them count.", weight = 0,
		choices = {
			{ label = "Show your results", clash = { stat = "intelligence", foe = "Your boss", coins = 2, base = 4, coinPower = 2 },
				win = { paycheck = 0.3, log = "Your boss read the numbers and gave you a bonus." },
				lose = { intelligence = 1, log = "'Next quarter,' your boss said. You'll hold them to it." } },
			{ label = "Talk about the team", clash = { stat = "charisma", foe = "Your boss", coins = 2, base = 4, coinPower = 2 },
				win = { paycheck = 0.25, charisma = 1, log = "Your boss agreed, and the whole team got a bonus." },
				lose = { charisma = 1, log = "Your boss nodded a lot and changed nothing." } },
		} },
	-- ── the Forge ──
	{ id = "acx_forge_apply", title = "The Forge Master", text = "A smith with burn-scarred arms looks at your hands. 'Why steel?'", weight = 0,
		choices = {
			{ label = "'Because it lasts.'", clash = { stat = "strength", foe = "The master's doubts", coins = 2, base = 4, coinPower = 2 },
				win = { strength = 1, setFlags = { "ac_smith" }, meet = { text = "the Forge master who took you on", kind = "mentor", rank = 0, age = { 52, 66 }, work = "Forge master", bond = 40 }, log = "'Good answer,' the master said. 'Start tomorrow.'" },
				lose = { strength = 1, log = "'Come back when your arms are ready.' You will." } },
			{ label = "'Because Hunters need it.'", clash = { stat = "charisma", foe = "The master's doubts", coins = 2, base = 4, coinPower = 2 },
				win = { charisma = 1, setFlags = { "ac_smith" }, meet = { text = "the Forge master who took you on", kind = "mentor", rank = 0, age = { 52, 66 }, work = "Forge master", bond = 45 }, log = "The master grunted, which meant yes." },
				lose = { charisma = 1, log = "'Everyone says that.' Try again next year." } },
			{ label = "Show a blade sketch", clash = { stat = "intelligence", foe = "The master's doubts", coins = 2, base = 4, coinPower = 2 },
				win = { intelligence = 1, setFlags = { "ac_smith" }, meet = { text = "the Forge master who took you on", kind = "mentor", rank = 0, age = { 52, 66 }, work = "Forge master", bond = 40 }, log = "The master studied your sketch, then pinned it to the wall." },
				lose = { intelligence = 1, log = "'Pretty. It would snap.' Back to the drawing board." } },
		} },
	{ id = "acx_forge_work", title = "A Day at the Forge", text = "The furnace roars. Your master points at three jobs.", weight = 0,
		choices = {
			{ label = "Work the bellows", result = { strength = { 1, 2 }, vitality = -1, log = "Your arms ached, and the fire never went out." } },
			{ label = "Study the old blades", result = { intelligence = { 1, 2 }, setFlags = { "ac_smith_blade" }, log = "You finally understood why the old blades never break." } },
			{ label = "Forge your first blade", clash = { stat = "strength", foe = "Stubborn monster steel", coins = 2, base = 4, coinPower = 2 },
				win = { strength = 1, setFlags = { "ac_smith_blade" }, log = "Your first blade was ugly, sharp, and yours." },
				lose = { strength = 1, log = "The steel cracked. Your master said everyone's first one does." } },
		} },
	{ id = "acx_forge_test", title = "The Master's Test", text = "Forge a blade your master will put their name to.", weight = 0,
		choices = {
			{ label = "Fold the steel slowly", hint = "Pass, and finish the apprenticeship.", clash = { stat = "intelligence", foe = "The master's test", coins = 2, base = 5, coinPower = 2 },
				win = { intelligence = 2, setFlags = { "ac_smith_done" }, clearFlags = { "ac_smith" }, addTrait = "ac_perk_smith", gear = "wr_mentor_gloves", log = "Your master tested the edge, nodded, and gave you their old gloves." },
				lose = { intelligence = 1, log = "It cracked on the last quench. Next year." } },
			{ label = "Strike hard and true", clash = { stat = "strength", foe = "The master's test", coins = 2, base = 5, coinPower = 2 },
				win = { strength = 2, setFlags = { "ac_smith_done" }, clearFlags = { "ac_smith" }, addTrait = "ac_perk_smith", gear = "wr_mentor_gloves", log = "The blade rang like a bell, and your master gave you their old gloves." },
				lose = { strength = 1, log = "Too much force, and the edge chipped. Next year." } },
		} },
	-- ── the Association's desk ──
	{ id = "acx_clerk_apply", title = "The Branch Interview", text = "A tired branch manager and a very tall stack of forms.", weight = 0,
		choices = {
			{ label = "Talk about Gate rules", clash = { stat = "intelligence", foe = "The interview", coins = 2, base = 4, coinPower = 2 },
				win = { intelligence = 1, setFlags = { "ac_clerk" }, gear = "wr_assoc_lanyard", log = "You start Monday, with a field lanyard of your own." },
				lose = { intelligence = 1, log = "They hired someone with more experience. Next year." } },
			{ label = "Talk about helping people", clash = { stat = "charisma", foe = "The interview", coins = 2, base = 4, coinPower = 2 },
				win = { charisma = 1, setFlags = { "ac_clerk" }, gear = "wr_assoc_lanyard", log = "The manager smiled for the first time, and handed you a lanyard." },
				lose = { charisma = 1, log = "Nice answer, wrong day. Try again." } },
		} },
	{ id = "acx_clerk_work", title = "At the Desk", text = "Files, stamps, and a Hunter in a hurry.", weight = 0,
		choices = {
			{ label = "File the raid reports", result = { intelligence = 1, money = 1, log = "You filed two hundred raid reports and knew every Gate in the city." } },
			{ label = "Calm a shouting Hunter", clash = { stat = "charisma", foe = "An angry Hunter", coins = 2, base = 4, coinPower = 2 },
				win = { charisma = 2, meet = { text = "a Hunter you calmed at the licence desk", hunter = true, rank = { 1, 3 }, age = { 20, 40 }, bond = 35 }, log = "The Hunter left calm, and came back with coffee." },
				lose = { charisma = 1, log = "The Hunter stormed off, and your manager said you did fine." } },
			{ label = "Check the numbers twice", result = { intelligence = 1, setFlags = { "ac_clerk_noticed" }, log = "You spotted a mistake in the branch's Gate logs." } },
		} },
	{ id = "acx_clerk_favour", title = "A Quiet Mistake", text = "A Gate was logged a rank too low. Only you noticed.", weight = 0,
		choices = {
			{ label = "Report it to the chief", result = { charisma = 1, setFlags = { "ac_clerk_done" }, clearFlags = { "ac_clerk" }, gear = "wr_branch_signet",
				meet = { text = "the branch chief", kind = "mentor", rank = { 2, 4 }, age = { 45, 60 }, work = "Association branch chief", bond = 45 }, log = "The chief fixed it fast, and gave you a signet ring." } },
			{ label = "Recheck it yourself first", clash = { stat = "intelligence", foe = "Messy records", coins = 2, base = 4, coinPower = 2 },
				win = { intelligence = 2, setFlags = { "ac_clerk_done" }, clearFlags = { "ac_clerk" }, gear = "wr_branch_signet", log = "Your report was perfect, and the chief gave you a signet ring." },
				lose = { intelligence = 1, log = "The records were too messy. You'll keep digging." } },
		} },
	-- ── a guild's intern ──
	{ id = "acx_gintern_apply", title = "Guild Interview", text = "A mid-sized guild needs interns who stay calm.", weight = 0,
		choices = {
			{ label = "Show your planning", clash = { stat = "intelligence", foe = "The officers", coins = 2, base = 4, coinPower = 2 },
				win = { intelligence = 1, setFlags = { "ac_gintern" }, log = "You're the guild's new intern. Your desk is a box." },
				lose = { intelligence = 1, log = "They picked someone else. Next year." } },
			{ label = "Show your calm", clash = { stat = MP, foe = "The officers", coins = 2, base = 4, coinPower = 2 },
				win = { [MP] = 1, setFlags = { "ac_gintern" }, log = "An alarm went off mid-interview, and you didn't flinch. Hired." },
				lose = { [MP] = 1, log = "The alarm made you jump. Maybe next year." } },
		} },
	{ id = "acx_gintern_work", title = "Intern Life", text = "Three errands, and only time for one.", weight = 0,
		choices = {
			{ label = "Log the crystals", result = { intelligence = 1, money = 1, log = "You counted four thousand crystals, and got them all right." } },
			{ label = "Sit in on a raid briefing", result = { intelligence = 1, setFlags = { "ac_gintern_brief" }, log = "You took notes so good the officers asked for copies." } },
			{ label = "Fetch coffee for everyone", result = { charisma = 1, meet = { text = "a guild officer who liked your coffee runs", hunter = true, rank = { 3, 4 }, age = { 30, 45 }, work = "Guild officer", bond = 35 }, log = "An officer learned your name, and your coffee order." } },
		} },
	{ id = "acx_gintern_offer", title = "A Place in the Guild", text = "The officers will hear you out. Ask for a real job.", weight = 0,
		choices = {
			{ label = "Ask them straight", clash = { stat = "charisma", foe = "The officers", coins = 2, base = 4, coinPower = 2 },
				win = { money = 2, setFlags = { "ac_gintern_done" }, clearFlags = { "ac_gintern" }, gear = "wr_guildhall_earring", log = "You got a real job, and the guild's colours on a silver hoop." },
				lose = { charisma = 1, log = "'Not yet,' said the officers. 'Keep it up.'" } },
			{ label = "Show them your logs", clash = { stat = "intelligence", foe = "The officers", coins = 2, base = 4, coinPower = 2 },
				win = { money = 2, setFlags = { "ac_gintern_done" }, clearFlags = { "ac_gintern" }, gear = "wr_guildhall_earring", log = "Your logs said it for you. You're staff now." },
				lose = { intelligence = 1, log = "Good logs, but no opening yet." } },
		} },
	-- ── trips ──
	{ id = "acx_trip", title = "Weekend Away", text = "Two days, one bag. Where to?", weight = 0,
		choices = {
			{ label = "Old temples in the hills", result = { intelligence = 1, [MP] = 1, log = "You rang an old bell and felt very calm." } },
			{ label = "A seaside town", result = { vitality = 2, log = "You ate grilled fish on the pier and swam twice." } },
			{ label = "A mountain cabin", result = { agility = 1, meet = { text = "a hiker you met on a mountain trail" }, log = "You climbed at dawn, and shared a snack with a stranger at the top." } },
		} },
	{ id = "acx_abroad", title = "A Week Abroad", text = "New streets, new food, new signs you can't read.", weight = 0,
		choices = {
			{ label = "See the famous sights", result = { intelligence = 1, charisma = 1, log = "You took a thousand photos and kept twelve." } },
			{ label = "Eat everything", result = { vitality = 1, [MP] = 1, log = "You ate at every stall on the street, twice." } },
			{ label = "Visit a Hunter museum", result = { intelligence = 2, codex = { "lore_ranks" }, log = "Their Gates look different, and their Hunters do too." } },
		} },
	-- ── helping out ──
	{ id = "acx_shelter", title = "Shelter Shift", text = "Families from a broken Gate's street sleep here this month.", weight = 0,
		choices = {
			{ label = "Play with the kids", result = { charisma = { 1, 2 }, [MP] = 1, log = "You played tag for three hours, and lost every time." } },
			{ label = "Sort the donations", result = { strength = 1, intelligence = 1, log = "You sorted a mountain of blankets into neat piles." } },
			{ label = "Listen to an old man", result = { [MP] = 1, meet = { text = "an old man you met at a shelter", age = { 70, 82 }, rank = 0 }, log = "He told you about his shop, and you promised to visit." } },
		} },
	{ id = "acx_drill", title = "Drill Day", text = "The siren test goes off. Your block needs a guide.", weight = 0,
		choices = {
			{ label = "Lead your block", clash = { stat = "charisma", foe = "A slow crowd", coins = 2, base = 3, coinPower = 2 },
				win = { charisma = 2, setFlags = { "ac_drill_lead" }, log = "Your block reached the shelter in record time." },
				lose = { charisma = 1, log = "Someone went back for a cat. You'll drill again." } },
			{ label = "Help the slow walkers", result = { strength = 1, setFlags = { "ac_drill_lead" }, log = "You carried a grandmother's bag and walked at her pace." } },
			{ label = "Time the drill", result = { intelligence = 1, codex = { "lx_life_drills" }, log = "Four minutes and twelve seconds. You wrote it down." } },
		} },
	{ id = "acx_rescue", title = "Armband Course", text = "The evacuation team's final test: carry, guide, treat.", weight = 0,
		choices = {
			{ label = "Ace the carry test", hint = "Pass, and earn the orange armband.", clash = { stat = "strength", foe = "The final test", coins = 2, base = 4, coinPower = 2 },
				win = { strength = 1, setFlags = { "ac_rescue" }, gear = "wr_rescue_armband", addTrait = "ac_perk_rescue", log = "You passed, and got your orange armband." },
				lose = { strength = 1, log = "Close. You'll retake it next year." } },
			{ label = "Ace the first-aid exam", clash = { stat = "intelligence", foe = "The final test", coins = 2, base = 4, coinPower = 2 },
				win = { intelligence = 1, setFlags = { "ac_rescue" }, gear = "wr_rescue_armband", addTrait = "ac_perk_rescue", log = "Perfect score. The orange armband is yours." },
				lose = { intelligence = 1, log = "You mixed up two bandages. Next year." } },
		} },
}
