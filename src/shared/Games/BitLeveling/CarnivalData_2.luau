--[[
	THE NIGHT CARNIVAL, EIGHTEEN TO THIRTY-TWO (BitLeveling, ORIGINAL GAME CONTENT; Carnival.luau tells it).
	A Gate stands where the ticket booth was. who = "hunter" | "civ" | "low" | "high": an answer only that life
	is shown (a licence, none, E or D, C and up), so everybody has two.
]]

return {
	{
		id = "a01", age = 18, art = "carnival_gate", special = "turn",
		title = "Your First Badge",
		text = "Tonight a Gate stands in place of the ticket booth. The Hunter hall needs a crew. City hall needs a night desk. Which badge is yours?",
		back = {
			{ "white_mark", "Your copy catches a bad line in your first work contract. You get your nights back." },
			{ "new_forms", "Your whole starting class gets a contract with a firm closing time." },
		},
		choices = {
			{ "Take the Hunter oath", "Sen hands you a badge with room for a rank.", set = "hunter", who = "hunter", str = 1, agi = 1, bond = { sen = 2 }, to = "a02", after = 1 },
			{ "Work the city desk", "Moss teaches you the night radio calls.", set = "civilian", int = 1, cha = 1, bond = { moss = 2 }, to = "a03", after = 1 },
			{ "Walk the tape line", "You hold the tape, a flask and a list of names. By dawn every name on it has a tick.", set = "civilian", int = 1, cha = 1, bond = { moss = 2 }, to = "a03", after = 1, who = "civ" },
		},
	},
	{
		id = "a02", age = 19, art = "hunter_office", needs = { "hunter" },
		title = "What The Gauge Says",
		text = "The Hunter gauge has two doors. The small door leads to rescue work. The wide door leads to the front line. Which one is yours?",
		choices = {
			{ "E or D: the small door", "Your light is faint. Sen shows you a way to use it as a signal.", set = "weak", who = "low", agi = 1, int = 1, bond = { sen = 2 }, to = "a04", after = 1 },
			{ "Ask Sen which door is worse", "'The wide one is louder,' says Sen. 'The small one is longer.' You take the small one, and learn to carry a light low.", set = "weak", int = 1, bond = { sen = 2 }, to = "a04", after = 1, who = "low" },
			{ "C or up: the wide door", "The gauge floods the wall with light. You are asked to carry a gate brace.", set = "strong", str = 2, bond = { sen = 1 }, to = "a05", after = 1, who = "high" },
			{ "Take the brace before they ask", "The gauge is still ringing when you pick it up. 'Good,' says Sen. 'Now learn to put it down.'", set = "strong", str = 1, agi = 1, bond = { sen = 1 }, to = "a05", after = 1, who = "high" },
		},
	},
	{
		id = "a03", age = 19, art = "office", needs = { "civilian" },
		title = "The Civilian Line",
		text = "You can hear the people inside the Gate through an old bus radio. A clerk says to shut it off. A tired voice asks how long the shift has left.",
		choices = {
			{ "Keep the channel open", "You find a voice at each stop. The clerk files a complaint.", set = "open_radio", cha = 2, hp = -2, bond = { moss = 3, ona = -1 }, to = "a06", after = 2 },
			{ "Move to the city line", "Ona gives you a desk and a public phone number.", set = "city_line", int = 1, bond = { ona = 2 }, to = "a06", after = 2 },
		},
	},
	{
		id = "a04", age = 20, art = "carnival", special = "wonder", needs = { "hunter", "weak" },
		title = "A Light Too Small",
		text = "A ride has stopped inside the Gate. Strong lamps wake the wooden animals. Your faint rank light is just enough to read the rails.",
		choices = {
			{ "Lead the riders on foot", "Your lamp leaves a trail like small green seeds.", set = "seed_trail", agi = 2, bond = { sen = 2 }, to = "a06", after = 1 },
			{ "Mark the release pins", "The riders free their own doors. Nobody has to carry them.", set = "pin_trail", int = 2, bond = { pell = 2 }, to = "a06", after = 1 },
		},
	},
	{
		id = "a05", age = 20, art = "carnival", special = "wonder", needs = { "hunter", "strong" },
		title = "Strong Enough To Lift It",
		text = "The Gate grows a second mouth. Sen asks you to lift a fallen ride. Pell points to a room under it where the masks are made.",
		choices = {
			{ "Carry the ride clear", "The whole rescue line walks under your hands.", set = "lift_ride", str = 2, hp = -2, bond = { sen = 3 }, to = "a06", after = 1 },
			{ "Brace the workshop first", "Pell gets the mask patterns out. You work till dawn.", set = "brace_shop", str = 1, int = 1, bond = { pell = 3 }, to = "a06", after = 1 },
		},
	},
	{
		id = "a06", age = 21, art = "clock_shop",
		title = "A Place To Sleep",
		text = "The hearing runs late, and a burst pipe has closed your street for the night. The clock shop is still lit.",
		back = {
			{ "cords", "Your cord labels help the new drivers stop in time." },
			{ "pass", "Your old pass gets the night crew a free ride." },
			{ "hunter", "Your badge lets a medic through the cordon." },
			{ "civilian", "Your log names the workers still inside." },
		},
		choices = {
			{ "Use your old key", "Iva has made up the spare room.", set = "old_key", hp = 4, bond = { iva = 2 }, needs = { "home_close" }, to = "a08", after = 1 },
			{ "Bring the files home", "Iva clears a bench for your papers.", set = "workbench", int = 1, bond = { iva = 1 }, needs = { "home_close" }, to = "a08", after = 1 },
			{ "Call through the letter slot", "Iva answers from the hall. The chain stays on.", set = "door_chain", cha = 1, bond = { iva = 1 }, needs = { "home_rift" }, to = "a07", after = 1 },
			{ "Stay at the depot", "Moss leaves a blanket on the office sofa.", set = "sofa", hp = 2, bond = { moss = 2 }, needs = { "home_rift" }, to = "a07", after = 1 },
		},
	},
	{
		id = "a07", age = 22, art = "night", special = "family", needs = { "home_rift" },
		title = "The Long Way Home",
		text = "Outside, Iva admits she stopped the clock to save one word for herself. Can she come back to your table?",
		back = {
			{ "trusted_key", "Iva honors the promise. A key waits in the mail." },
			{ "recorded_key", "Iva changed the lock when she heard about Kit's file." },
			{ "home_rift", "You still have the train ticket from the row." },
		},
		choices = {
			{ "Set two plates tonight", "The first meal is quiet. The next one is easier.", set = "mended", cha = 1, hp = 6, bond = { iva = 5 }, to = "a09", after = 1 },
			{ "Keep the distance", "You take her note and return the train ticket.", set = "distant", int = 1, bond = { iva = -3 }, to = "a09", after = 1 },
		},
	},
	{
		id = "a08", age = 22, art = "clock_tower", special = "family", needs = { "home_close" },
		title = "Hands At Eight",
		text = "Iva shows you the tower. For one minute the fair hears nothing. Will you take a turn at the clock?",
		back = {
			{ "home_close", "Iva kept the lamp lit for you." },
			{ "trusted_key", "Iva trusts you with the real key." },
			{ "recorded_key", "Kit returns your note. Iva keeps the key." },
		},
		choices = {
			{ "Share the work", "On alternate years you hold the quiet minute for her.", set = "mended", str = 1, cha = 1, bond = { iva = 4 }, to = "a09", after = 1 },
			{ "Tell her to quit", "She hears an order in your voice. You both stop calling.", set = "distant", int = 1, hp = -2, bond = { iva = -4 }, to = "a09", after = 1 },
		},
	},
	{
		id = "a09", age = 23, art = "carnival_gate", special = "turn",
		title = "The Last Bus",
		text = "A bus with no riders rolls out of the Gate. Moss is stuck at the wheel. You have one pull on the lever.",
		back = {
			{ "apple", "The apple on the bus tells you it is Moss." },
			{ "route_sketch", "Your map puts a tow crew at the stop." },
			{ "weak", "Your small rank light marks the latch." },
			{ "strong", "Your brace keeps one lane clear." },
			{ "open_radio", "Your open radio gives the road crew time to move." },
			{ "city_line", "Callers on your line get the road cleared." },
		},
		choices = {
			{ "Send him into the sand bed", "The bus stops in soft sand. You help Moss climb down.", set = "moss_home", agi = 1, bond = { moss = 5 }, to = "a10", after = 1 },
			{ "Seal the Gate with the barrier", "The bus stops before the Gate can spread. Moss dies in the crash.", set = "moss_lost", str = 1, hp = -6, bond = { moss = -5, sen = 1 }, needs = { "apple" }, to = "a10", after = 1 },
			{ "Signal the tow crew to catch him", "Your early map put a crew in the right place. A tow cable catches the bus and seals the Gate. Moss walks away.", set = { "moss_home", "tow_rescue" }, int = 2, cha = 1, bond = { moss = 5, sen = 1 }, needs = { "route_sketch" }, to = "a10", after = 1 },
		},
	},
	{
		id = "a10", age = 24, art = "hall",
		title = "Who Drove First?",
		text = "The hearing opens. Who sent the first bus through the Gate? Ona has a record of every trip but that one.",
		back = {
			{ "open_line", "Witnesses bring Ona the right book because you left space for the facts." },
			{ "clerk_story", "A crowd blames Ona because of the old headline. The hearing has to move indoors." },
		},
		choices = {
			{ "Let Moss speak", "The room goes quiet for him.", set = "driver_floor", cha = 1, bond = { moss = 3 }, needs = { "moss_home" }, to = "a11", after = 1 },
			{ "Show the bus log", "Moss waits outside while you read.", set = "driver_log", int = 1, bond = { moss = -1 }, needs = { "moss_home" }, to = "a11", after = 1 },
			{ "Hold a minute for Moss", "The clock runs. Nobody speaks.", set = "memorial", cha = 1, bond = { kit = 2 }, needs = { "moss_lost" }, to = "a12", after = 1 },
			{ "Ask about the barrier", "You sign your own name under the order to close it.", set = "confess", cha = 2, hp = -2, bond = { ona = 2 }, needs = { "moss_lost" }, to = "a12", after = 1 },
		},
	},
	{
		id = "a11", age = 25, art = "night_bus", needs = { "moss_home" },
		title = "A Driver's Secret",
		text = "Moss admits he drove the first empty bus into the fair. The route home is printed backward. He can still read it with a mirror.",
		back = {
			{ "moss_home", "Moss gives you his whistle. He is done driving in circles." },
			{ "tow_rescue", "The tow crew gets a rescue medal." },
		},
		choices = {
			{ "Ask him to teach you", "You read a map together in a parked bus.", set = "mirror", int = 1, bond = { moss = 2 }, to = "a13", after = 2 },
			{ "Let him train the crew", "The drivers turn a break room into a night school.", set = "bus_school", cha = 1, bond = { moss = 3 }, to = "a13", after = 2 },
		},
	},
	{
		id = "a12", age = 25, art = "night_bus", needs = { "moss_lost" },
		title = "Under The Driver's Seat",
		text = "Inside the retired bus you find a note from Moss. He drove the first empty trip. A small mirror shows a route printed backward.",
		back = {
			{ "moss_lost", "Your hand remembers the pull that closed the barrier. The road is still quiet." },
		},
		choices = {
			{ "Give the note to his crew", "They clean the old mirror and hang it in the hall.", set = "crew_note", cha = 1, bond = { kit = 1 }, to = "a13", after = 2 },
			{ "Keep it with the case", "You wrap the mirror in his spare timetable.", set = "case_note", int = 1, bond = { ona = 1 }, to = "a13", after = 2 },
		},
	},
	{
		id = "a13", age = 27, art = "mask_shop", special = "story",
		title = "Under The Smile",
		text = "Pell lifts the painted smile. Under it is a city form. Pell hid the first written refusal.",
		back = {
			{ "dated_bill", "Your bill proves the date." },
			{ "seam_photo", "Your photo shows the hidden seam." },
			{ "old_key", "Witnesses wait in Iva's spare room." },
			{ "workbench", "Iva's lamp shows two inks." },
			{ "door_chain", "Iva slips a note under the door." },
			{ "sofa", "A receipt turns up under the sofa." },
			{ "driver_floor", "The clerks accept Moss's word." },
			{ "driver_log", "The log clears a night worker." },
			{ "memorial", "The drivers bring records in thanks." },
			{ "confess", "Your honesty draws out a witness." },
		},
		choices = {
			{ "Give Pell the floor", "Pell signs the true story and stays to help.", set = "pell_named", cha = 1, bond = { pell = 4 }, to = "a14", after = 2 },
			{ "Hand over the mask alone", "The board blames the maker. Pell leaves town that night.", set = "pell_gone", int = 1, bond = { pell = -5, ona = 1 }, to = "a14", after = 2 },
		},
	},
	{
		id = "a14", age = 29, art = "office", special = "turn",
		title = "A Name In The Margin",
		text = "Kit finds their father's full name on the first volunteer list. He wants it kept private. The city wants to see the list. Kit waits by the press.",
		choices = {
			{ "Cover his name", "The proof loses a line. Kit stays to check the rest.", set = "kit_trust", cha = 1, bond = { kit = 4 }, to = "a15", after = 2 },
			{ "Print it all", "His name is on every doorstep by dawn. Kit takes the morning train out.", set = "kit_breach", int = 1, bond = { kit = -5 }, to = "a16", after = 2 },
		},
	},
	{
		id = "a15", age = 31, art = "office", needs = { "kit_trust" },
		title = "Two Desks",
		text = "Kit sets a spare desk by the press. The paper can keep a reporter here or send one to check whether other cities have seen the same fair.",
		back = {
			{ "kit_trust", "Kit slips you a clean proof with one name safely under black ink." },
		},
		choices = {
			{ "Work side by side", "You split late shifts and share a pot of tea.", set = "kit_close", cha = 2, bond = { kit = 3 }, to = "a17", after = 1 },
			{ "Back the trip abroad", "Kit builds a life overseas. Your letters slowly stop.", set = "kit_away", int = 1, bond = { kit = 1 }, to = "a17", after = 1 },
		},
	},
	{
		id = "a16", age = 31, art = "home", needs = { "kit_breach" },
		title = "The Letter You Owe",
		text = "Kit writes from a port town. Their father cannot go to the market in peace. Kit wants a correction as big as the first story.",
		back = {
			{ "kit_breach", "The train ticket in Kit's last letter has no return date." },
		},
		choices = {
			{ "Print the apology", "You give it the whole front page. Years pass without an answer.", set = "kit_back", cha = 2, bond = { kit = 3 }, to = "a17", after = 1 },
			{ "Defend the story", "Kit sends your letter back unopened. On the back is one line. I hate you.", set = "kit_hates", int = 1, hp = -2, bond = { kit = -5 }, to = "a17", after = 1 },
		},
	},
	{
		id = "a17", age = 32, art = "night_bus",
		title = "A Hand Vote",
		text = "The depot crew holds a vote about the next carnival night. The fair answers yes out of every loudspeaker before the workers can vote.",
		back = {
			{ "choice_board", "The board gives silent workers a vote at the old depot." },
			{ "two_knocks", "Two knocks pass down the line. The depot crew turns down a forced shift together." },
		},
		choices = {
			{ "Let hands decide", "The workers vote to leave one bus ready by the exit.", set = "ready_bus", cha = 1, bond = { sen = 1 }, to = "a18", after = 1 },
			{ "Cut the loudspeakers", "The room goes still and the workers pick a quiet meeting place.", set = "quiet_depot", str = 1, bond = { ona = 1 }, to = "a18", after = 1 },
		},
	},
}
