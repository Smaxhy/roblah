--[[
	A HUNTER'S YEAR, OUTSIDE THE GATES: THE CARDS (BitLeveling, ORIGINAL GAME CONTENT). Opened
	from the DO tab (Activities_Hunter.luau). Every card here is a follow-up: weight 0. Every
	person, guild and brand here is this game's own; canon's Hunters stay on the news.
]]
local MP = "willpower" -- the Mana stat (MP)

return {
	{ id = "acx_spar", title = "Practice Hall", text = "Three free mats. Who do you spar with today?", weight = 0,
		choices = {
			{ label = "A stronger Hunter", clash = { stat = "strength", foe = "A stronger Hunter", coins = 2, base = 5, coinPower = 3 },
				win = { strength = 2, agility = 1, log = "You landed the last blow, and they asked for your name." },
				lose = { strength = 1, vitality = -2, log = "You lost, badly, and learned three new things." } },
			-- (a duel in turns with the hall's instructor, Engine/Pvp.startNpc: the clash is the
			-- one-tap fallback where fights aren't fought in turns)
			{ label = "A full round with the instructor", spar = { name = "Instructor Yoo Da-bin", strength = 1, class = "fighter" },
				clash = { stat = "strength", foe = "The hall's instructor", coins = 2, base = 5, coinPower = 3 },
				win = { strength = 2, agility = 1, log = "You won the round. The instructor bowed and wrote your name on the board." },
				lose = { strength = 1, agility = 1, log = "The instructor won the round, then showed you exactly where you opened up." } },
			{ label = "A nervous rookie", result = { charisma = 1, strength = 1, log = "You went easy, and taught them to keep their guard up." } },
			{ label = "Footwork drills alone", result = { agility = 2, log = "You danced around the mat until your feet knew the way." } },
		} },
	{ id = "acx_crystals", title = "Crystal Day", text = "A bag of mana crystals, and three ways to sell them.", weight = 0,
		choices = {
			{ label = "The Association's fixed price", result = { money = { 2, 4 }, log = "A fair price, a stamped receipt, and no fuss." } },
			{ label = "Haggle with a broker", clash = { stat = "charisma", foe = "A sharp broker", coins = 2, base = 4, coinPower = 2 },
				win = { money = { 4, 8 }, charisma = 1, log = "The broker sighed and paid your price." },
				lose = { money = { 1, 2 }, log = "The broker was sharper than you. Lesson learned." } },
			{ label = "Sell to a Forge directly", result = { money = { 2, 3 }, intelligence = 1, log = "The smith showed you what your crystals would become." } },
		} },
	-- ── a rookie of your own ──
	{ id = "acx_mentor", title = "A Rookie of Your Own", text = "A nervous new E-rank asks if you'll show them the ropes.", weight = 0,
		choices = {
			{ label = "Teach them the basics", result = { charisma = 1, setFlags = { "ac_mentoring" }, meet = { text = "the rookie you took under your wing", kind = "friend", hunter = true, rank = { 1, 1 }, age = { 18, 22 }, bond = 50 }, log = "You taught them to check every corner, twice." } },
			{ label = "Teach them to run first", result = { agility = 1, setFlags = { "ac_mentoring" }, meet = { text = "the rookie you took under your wing", kind = "friend", hunter = true, rank = { 1, 1 }, age = { 18, 22 }, bond = 50 }, log = "'Know where the exit is,' you said, and they wrote it down." } },
			{ label = "Not this year", result = { [MP] = 1, log = "You pointed them to the academy instead." } },
		} },
	{ id = "acx_rookie_raid", title = "The Rookie's First Gate", text = "An E-rank Gate. Your rookie's hands are shaking.", weight = 0,
		choices = {
			{ label = "Let them lead", clash = { stat = "charisma", foe = "Your rookie's nerves", coins = 2, base = 4, coinPower = 2 },
				win = { charisma = 2, [MP] = 1, setFlags = { "ac_mentor_done" }, log = "Your rookie led the whole raid, and cried a little at the end." },
				lose = { charisma = 1, log = "They froze, and you stepped in. Next time." } },
			{ label = "Stay one step ahead", clash = { stat = "strength", foe = "A goblin ambush", coins = 2, base = 4, coinPower = 2 },
				win = { strength = 1, setFlags = { "ac_mentor_done" }, gear = "wr_survivor_mask", log = "You blocked the ambush, your rookie cleared the boss, and you kept the mask you wore." },
				lose = { vitality = { -4, -1 }, log = "The ambush was bigger than it looked. You both got out, and you'll try again." } },
		} },
	-- ── charity ──
	{ id = "acx_charity", title = "Charity Raid", text = "A small Gate. Every crystal goes to a good cause.", weight = 0,
		choices = {
			{ label = "For the shelters", result = { charisma = 2, setFlags = { "ac_charity" }, log = "Your crystals paid for a winter of hot meals at the shelter." } },
			{ label = "For the children's hospital", result = { charisma = 1, [MP] = 1, setFlags = { "ac_charity" }, log = "The hospital bought a new scanner with your crystals." } },
			{ label = "Clear it fast for the cameras", clash = { stat = "strength", foe = "The Gate's boss", coins = 2, base = 4, coinPower = 2 },
				win = { strength = 1, charisma = 1, setFlags = { "ac_charity", "ac_media" }, log = "The cameras caught your clear, and donations doubled." },
				lose = { vitality = -2, setFlags = { "ac_charity" }, log = "It took all day, but the crystals still went to the shelter." } },
		} },
	{ id = "acx_gala", title = "The Charity Gala", text = "Big chandeliers, small sandwiches, and a speech waiting for you.", weight = 0,
		choices = {
			{ label = "Give a short speech", clash = { stat = "charisma", foe = "A room full of strangers", coins = 2, base = 4, coinPower = 2 },
				win = { charisma = 2, setFlags = { "ac_charity_done" }, gear = "wr_commendation_circlet", log = "Your speech got a standing ovation and a silver circlet." },
				lose = { charisma = 1, setFlags = { "ac_charity_done" }, gear = "wr_commendation_circlet", log = "You mumbled, they clapped anyway, and you got a silver circlet." } },
			{ label = "Just shake hands all night", result = { charisma = 1, setFlags = { "ac_charity_done" }, gear = "wr_commendation_circlet", log = "You shook three hundred hands and got a silver circlet." } },
		} },
	-- ── teaching ──
	{ id = "acx_instructor", title = "Head Instructor", text = "The academy board wants a head of field training.", weight = 0,
		choices = {
			{ label = "Show your training plan", clash = { stat = "intelligence", foe = "The academy board", coins = 2, base = 4, coinPower = 2 },
				win = { money = 3, setFlags = { "ac_instructor" }, addTrait = "ac_perk_teacher", gear = "wr_veteran_cloak", log = "The board said yes, and gave you a veteran's raid cloak." },
				lose = { intelligence = 1, log = "The board wants another year of your teaching first." } },
			{ label = "Let your cadets speak", clash = { stat = "charisma", foe = "The academy board", coins = 2, base = 4, coinPower = 2 },
				win = { money = 3, setFlags = { "ac_instructor" }, addTrait = "ac_perk_teacher", gear = "wr_veteran_cloak", log = "Your cadets spoke for you, and the cloak was yours." },
				lose = { charisma = 1, log = "Your cadets tried their best. Next year." } },
		} },
	-- ── a name in the news ──
	{ id = "acx_interview", title = "The Interview", text = "A reporter, a camera, and a question about safety.", weight = 0,
		choices = {
			{ label = "Talk about safety", result = { charisma = 1, setFlags = { "ac_media" }, log = "Your safety tips ran on the evening news." } },
			{ label = "Tell your best raid story", clash = { stat = "charisma", foe = "The camera", coins = 2, base = 4, coinPower = 2 },
				win = { charisma = 2, setFlags = { "ac_media", "ac_endorse_offer" }, log = "Your story went everywhere, and a brand called the next day." },
				lose = { charisma = 1, setFlags = { "ac_media" }, log = "You rambled a bit, but the reporter kept the good parts." } },
			{ label = "Keep it short", result = { intelligence = 1, log = "Three sentences, then back to work." } },
		} },
	{ id = "acx_tvshow", title = "On Air", text = "A chatty host, a live audience, and bright lights.", weight = 0,
		choices = {
			{ label = "Tell a funny story", clash = { stat = "charisma", foe = "A tough audience", coins = 2, base = 4, coinPower = 2 },
				win = { charisma = 2, setFlags = { "ac_endorse_offer" }, log = "The audience laughed until the host had to stop the show." },
				lose = { charisma = 1, log = "The joke landed with one person. Your mother." } },
			{ label = "Do a strength stunt", clash = { stat = "strength", foe = "A very heavy table", coins = 2, base = 4, coinPower = 2 },
				win = { strength = 1, charisma = 1, setFlags = { "ac_endorse_offer" }, log = "You lifted the host's desk with one hand, host included." },
				lose = { strength = 1, log = "The desk won. The audience cheered anyway." } },
			{ label = "Plug the shelters", result = { charisma = 1, [MP] = 1, log = "Donations to the shelter jumped that night." } },
		} },
	{ id = "acx_endorse", title = "The Contract", text = "Two brands want your face. Or neither.", weight = 0,
		choices = {
			{ label = "A sports drink", result = { money = 5, setFlags = { "ac_endorse" }, log = "Your face is on a sports drink now. It tastes like lemons." } },
			{ label = "A gear maker", result = { money = 3, luck = 1, setFlags = { "ac_endorse" }, log = "You signed with a gear maker, and got free boots for life." } },
			{ label = "Turn them down", result = { [MP] = 1, clearFlags = { "ac_endorse_offer" }, log = "You said no. Your face is your own." } },
		} },
	-- ── a guild's duties ──
	{ id = "acx_guild_plan", title = "Planning Meeting", text = "A map of the next Gate, and an officer who loves his plan.", weight = 0,
		choices = {
			{ label = "Suggest a safer route", clash = { stat = "intelligence", foe = "A stubborn officer", coins = 2, base = 4, coinPower = 2 },
				win = { intelligence = 2, charisma = 1, log = "Your route got used, and nobody got hurt." },
				lose = { intelligence = 1, log = "The officer kept his plan. It worked, mostly." } },
			{ label = "Volunteer for the vanguard", result = { strength = 1, [MP] = 1, log = "You'll go in first. The team looked at you differently." } },
			{ label = "Take careful notes", result = { intelligence = 1, log = "Your notes became the guild's new raid checklist." } },
		} },
	{ id = "acx_openday", title = "Open Day", text = "The guild hall is full of curious families.", weight = 0,
		choices = {
			{ label = "Show kids the armoury", result = { charisma = 2, log = "A kid tried to lift a shield and declared it 'too heavy for anyone'." } },
			{ label = "Run a mini drill", result = { agility = 1, charisma = 1, log = "Fifty kids practised getting to safety, and loved it." } },
			{ label = "Answer parents' questions", result = { intelligence = 1, charisma = 1, log = "You explained Gate ranks to forty worried parents." } },
		} },
}
