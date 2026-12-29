--[[
	THE NIGHT CARNIVAL, SIX TO SEVENTEEN (BitLeveling, ORIGINAL GAME CONTENT; Carnival.luau tells it and says
	what every field means). A fair nobody asked for comes to an empty lot, and the grown-ups who go in come
	home without one word. Twenty-two cards; the other thirty-eight are in CarnivalData_2 and CarnivalData_3.
	No canon person, guild or place is in it.
]]

return {
	{
		id = "c01", age = 6, art = "clock_shop", special = "story",
		title = "A Roof In The Rain",
		text = "You and Aunt Iva watch the old lot from her warm clock shop. By lunch it has a red roof, a broken wheel and a sign that reads ADULTS ONLY. Nobody can say who asked it here.",
		choices = {
			{ "Draw the wheel", "You count twelve seats and one empty hook.", set = "wheel_map", int = 1, bond = { iva = 1 }, to = "c02", after = 0 },
			{ "Draw the street", "You add every shop sign, even the one behind the bus.", set = "street_map", int = 1, cha = 1, bond = { iva = 2 }, to = "c02", after = 0 },
		},
	},
	{
		id = "c02", age = 6, art = "clock_shop",
		title = "The Shop Bell",
		text = "Kit from your class waits with you for the rain to stop. From the window you see grown-ups coming home from the fair. Each holds a coat in one hand and waves with the other. All at once.",
		choices = {
			{ "Make a flip book", "Kit draws the coats. You draw the same hand on every page.", set = "same_hand", int = 1, bond = { kit = 2 }, to = "c03", after = 1 },
			{ "Ask Iva to watch", "Iva writes the time on a clock box.", set = "wave_time", cha = 1, bond = { iva = 2 }, to = "c03", after = 1 },
		},
	},
	{
		id = "c03", age = 7, art = "library",
		title = "Two Sides Of A Ticket",
		text = "Ona is the city clerk. At the library she hands out old city paper for crafts. A strip has a gold star on one side. The other is quite blank.",
		choices = {
			{ "Keep it blank", "Ona puts it in a clear sleeve for you.", set = "blank_stub", int = 1, bond = { ona = 2 }, to = "c04", after = 0 },
			{ "Make a star badge", "Ona helps you fold five sharp points.", set = "star_badge", agi = 1, bond = { ona = 1 }, to = "c04", after = 0 },
		},
	},
	{
		id = "c04", age = 7, art = "clock_shop",
		title = "Soup Again",
		text = "Moss drives the bus. He comes to the shop for lunch, and he used to hate pea soup. Now he says yes to every bowl Iva offers. She puts the ladle down.",
		choices = {
			{ "Ask which food he likes", "After a long pause he draws an apple.", set = "apple", cha = 1, bond = { moss = 2 }, to = "c05", after = 1 },
			{ "Offer a pencil and paper", "He draws the last stop on his route.", set = "route_sketch", int = 1, bond = { moss = 1 }, to = "c05", after = 1 },
		},
	},
	{
		id = "c05", age = 8, art = "school",
		title = "The Mask Lesson",
		text = "Pell makes masks, and runs a craft hour at school. Every paper face has a wide smile. Pell says a face should have more than one job.",
		choices = {
			{ "Cut a mouth that moves", "A paper hinge lets yours frown.", set = "paper_hinge", agi = 1, bond = { pell = 2 }, to = "c06", after = 1 },
			{ "Paint two different sides", "Happy on one side, cross on the other.", set = "two_sides", agi = 1, int = 1, bond = { pell = 1 }, to = "c06", after = 1 },
		},
	},
	{
		id = "c06", age = 9, art = "school",
		title = "A Day Off For Heroes",
		text = "Sen {cvSen} visits your school in plain clothes. The class wants a {cvTale} tale. Sen would like ten quiet minutes to finish a bun.",
		choices = {
			{ "Ask for a quiet break", "Sen saves the story for after lunch.", set = "rest_break", cha = 1, bond = { sen = 2 }, to = "c07", after = 0 },
			{ "Tell a story yourself", "Your tale about a lost shoe lasts the whole break.", set = "shoe_tale", cha = 2, bond = { sen = 1 }, to = "c07", after = 0 },
		},
	},
	{
		id = "c07", age = 9, art = "home",
		title = "A Very Long Minute",
		text = "Iva lets you wind a desk clock at home. It stops at eight, just as the fair lights start up across town. Iva knows why. She changes the subject.",
		choices = {
			{ "Wait beside her", "Neither of you speaks until the hand moves.", set = "shared_minute", hp = 4, bond = { iva = 3 }, to = "c08", after = 1 },
			{ "Mark the dial", "You draw a blue dot where the hand stopped.", set = "blue_dot", int = 1, bond = { iva = -1 }, to = "c08", after = 1 },
		},
	},
	{
		id = "c08", age = 10, art = "office",
		title = "Small Print",
		text = "On a class trip to city hall you see a poster for the Night Carnival. The line for the host is empty. Ona checks both sides twice.",
		choices = {
			{ "Ask for a copy", "Ona stamps it as a public record.", set = "copy", int = 1, bond = { ona = 2 }, to = "c09", after = 0 },
			{ "Ask who put it up", "Ona finds an old pin with the bus company mark.", set = "pin", cha = 1, bond = { ona = 1, moss = 1 }, to = "c09", after = 0 },
		},
	},
	{
		id = "c09", age = 10, art = "night_bus",
		title = "The Bus Museum",
		text = "On a parked bus at the museum, Moss shows you a red cord and a green one. One asks to stop. One asks to start. There are no signs.",
		choices = {
			{ "Make labels", "Moss hangs your labels on the cords.", set = "cords", agi = 1, int = 1, bond = { moss = 2 }, to = "c10", after = 1 },
			{ "Draw a bus pass", "Moss signs it in blue pencil.", set = "pass", agi = 1, cha = 1, bond = { moss = 2 }, to = "c10", after = 1 },
		},
	},
	{
		id = "c10", age = 11, art = "clock_shop", special = "story",
		title = "A Word Missing",
		text = "At Iva's table Kit reads a list of words adults used before the fair came. One word is hard to find in the new talks. It has two letters.",
		choices = {
			{ "Write NO on a card", "Kit pins it above the little desk.", set = "no_card", int = 1, bond = { kit = 2 }, to = "t01", after = 1 },
			{ "Write YES and leave a space", "Iva leaves the space empty. A choice needs room, she says.", set = "space", cha = 1, bond = { iva = 2 }, to = "t01", after = 1 },
		},
	},
	{
		id = "t01", age = 12, art = "carnival_lot", special = "story",
		title = "A Second Roof",
		text = "From school you see the red roof rise again. On the city map the lot is empty. Your teacher opens the class file.",
		back = {
			{ "wheel_map", "Your drawing proves the thirteenth seat was missing before the first ride." },
			{ "street_map", "Your street map saves a shop from being left off the new city plan." },
		},
		choices = {
			{ "Give the school a copy", "Your teacher starts a box of old maps.", set = "school_file", int = 1, bond = { kit = 1 }, to = "t02", after = 0 },
			{ "Keep the original at home", "Iva gives it a dry drawer of its own.", set = "home_file", int = 1, hp = 2, bond = { iva = 2 }, to = "t02", after = 0 },
		},
	},
	{
		id = "t02", age = 12, art = "school",
		title = "Next Year's Club",
		text = "The only thing you have to pick today is a school club for next year. Kit wants a partner on the school paper. Pell offers a seat at the craft table.",
		choices = {
			{ "Join Kit", "You promise to learn how to check a story.", set = "school_press", cha = 1, bond = { kit = 3 }, to = "t03", after = 1 },
			{ "Join Pell", "Pell sets aside a pair of left and right scissors.", set = "school_craft", agi = 1, bond = { pell = 3 }, to = "t04", after = 1 },
		},
	},
	{
		id = "t03", age = 13, art = "school", needs = { "school_press" },
		title = "The Empty Quote",
		text = "Kit brings an interview with a tired bus driver. Where he tried to turn down another shift, the page has a gap.",
		choices = {
			{ "Print the gap", "People draw circles around the white space.", set = "gap_print", cha = 1, bond = { kit = 2 }, to = "t05", after = 1 },
			{ "Ask him first", "He draws a small square to stand for the word.", set = "square", int = 1, bond = { moss = 2 }, to = "t05", after = 1 },
		},
	},
	{
		id = "t04", age = 13, art = "mask_shop", needs = { "school_craft" },
		title = "A Spare Chin",
		text = "Pell sets a chipped mask under a lamp. There is a piece of paper between the layers of paint.",
		choices = {
			{ "Lift the edge", "The paper is the same blue as a city form.", set = "blue_fiber", agi = 1, bond = { pell = 1 }, to = "t05", after = 1 },
			{ "Hold it to the light", "You can read a few letters without peeling it.", set = "light_test", int = 1, bond = { pell = 2 }, to = "t05", after = 1 },
		},
	},
	{
		id = "t05", age = 14, art = "home", special = "story",
		title = "The Family Tape",
		text = "Kit plays you an old tape. On it, Kit's dad says yes to a night shift. He takes a breath. A whole minute passes without a word.",
		back = {
			{ "same_hand", "In the flip book even Kit's dad waves with the wrong hand." },
			{ "wave_time", "The time on Iva's box matches a click on the tape." },
			{ "school_press", "As a fellow reporter you get the original." },
			{ "school_craft", "You mend the reel with Pell's tools." },
		},
		choices = {
			{ "Save the whole quiet minute", "You mark the gap and keep the reel whole.", set = "silence", int = 2, bond = { kit = 2 }, to = "t06", after = 0 },
			{ "Save his spoken words", "You make a clear voice sample. The old reel goes back to the family.", set = "voice", cha = 1, bond = { kit = 3 }, to = "t06", after = 0 },
		},
	},
	{
		id = "t06", age = 14, art = "mask_shop",
		title = "Under The Paint",
		text = "Pell peels a test mask. Under the smile is a line for a signature. The city bought these masks before the carnival even had a name.",
		back = {
			{ "paper_hinge", "Pell copies your hinge onto the first mask a visitor can open from inside." },
			{ "two_sides", "Pell uses your design to spot which side of the fair masks was painted first." },
		},
		choices = {
			{ "Ask for the bill", "Pell lets you copy a date and a stamp.", set = "dated_bill", int = 1, bond = { pell = 2 }, to = "t07", after = 1 },
			{ "Take a photo of the seam", "Pell puts a thumb beside it for scale.", set = "seam_photo", agi = 1, bond = { pell = 1 }, to = "t07", after = 1 },
		},
	},
	{
		id = "t07", age = 15, art = "hunter_training",
		title = "Hunter Hall",
		text = "Sen lets you watch a rescue drill from the gallery. Every adult on the floor obeys a bell, even after the drill ends. Sen stops it by pulling the plug.",
		back = {
			{ "rest_break", "Sen remembers who allowed a rest and offers you the quiet desk at the hall." },
			{ "shoe_tale", "Sen asks you to read your shoe tale on air. People start calling the hall about lost things." },
		},
		choices = {
			{ "Learn hand signals", "You can call a halt with two fingers.", set = "hand_code", agi = 2, bond = { sen = 2 }, to = "t08", after = 0 },
			{ "Study the exits", "You count a door behind the rank board.", set = "exit_plan", int = 2, bond = { sen = 1 }, to = "t08", after = 0 },
		},
	},
	{
		id = "t08", age = 15, art = "office",
		title = "Who Asked For It?",
		text = "Ona finds no host on file. Kit wants a headline before the lights go on. The name line is blank.",
		back = {
			{ "copy", "Your stamped poster proves the fair was here." },
			{ "pin", "The pin leads to more posters in the garage." },
			{ "school_file", "The class backs Kit with a box of maps." },
			{ "home_file", "Your dry drawer saved the only map from a flood." },
		},
		choices = {
			{ "Leave the name blank", "Readers fill the margin with questions.", set = "open_line", int = 1, bond = { ona = 2 }, to = "t09", after = 1 },
			{ "Call it the clerk's fair", "The headline sticks. Ona closes her office door.", set = "clerk_story", cha = 1, bond = { ona = -3, kit = 1 }, to = "t09", after = 1 },
		},
	},
	{
		id = "t09", age = 16, art = "clock_shop",
		title = "The Clock Key",
		text = "Iva shows you a key that can hold the town clock still. For one minute each year she keeps it from saying eight. She asks you to keep that quiet.",
		back = {
			{ "shared_minute", "Iva trusts you with the time of the missing minute because you waited with her." },
			{ "blue_dot", "The blue dot helps you line up two clocks, even though Iva will not explain the gap." },
		},
		choices = {
			{ "Make the promise", "Iva lets you try the key at home.", set = "trusted_key", agi = 1, bond = { iva = 3 }, to = "t10", after = 0 },
			{ "Tell Kit in private", "Kit puts the note in a sealed file.", set = "recorded_key", int = 1, bond = { iva = -2, kit = 2 }, to = "t10", after = 0 },
		},
	},
	{
		id = "t10", age = 16, art = "home", special = "story",
		title = "A Question For Dad",
		text = "Kit asks their dad if he wants another shift. His mouth says yes. His hands say something else. For the first time you see how the fair pays for its lights.",
		back = {
			{ "no_card", "Kit's father points at your old card when his voice will not work." },
			{ "space", "Kit's father puts a cross in your empty space. His hand can say what his voice cannot." },
		},
		choices = {
			{ "Make a choice board", "The first row says stop, rest and go home.", set = "choice_board", cha = 1, bond = { kit = 2 }, to = "t11", after = 1 },
			{ "Teach a knock for no", "One knock for yes, two for no. He knocks twice.", set = "two_knocks", agi = 1, bond = { kit = 3 }, to = "t11", after = 1 },
		},
	},
	{
		id = "t11", age = 17, art = "hunter_office",
		title = "The Sign-up Sheet",
		text = "The Hunter hall wants adult volunteers next year. A new line on the sheet says the shift may never end. Sen has crossed it out in white thread.",
		back = {
			{ "gap_print", "A reader sends the paper a whole list of gaps in work orders." },
			{ "square", "A driver puts the square on a shift sheet and gets an evening off." },
			{ "blue_fiber", "Your scrap matches the work orders at the Hunter hall." },
			{ "light_test", "The letters spell VOLUNTEER. Sen stops using that form for new shifts." },
		},
		choices = {
			{ "Copy Sen's mark", "You learn how to spot the extra line.", set = "white_mark", int = 1, bond = { sen = 2 }, to = "t12", after = 0 },
			{ "Ask Ona for new forms", "She starts a stack with a clear end time.", set = "new_forms", cha = 1, bond = { ona = 2 }, to = "t12", after = 0 },
		},
	},
	{
		id = "t12", age = 17, art = "home", special = "family",
		title = "Dinner Goes Cold",
		text = "Iva wants you far from the fair at eighteen. You plan to stay. She puts a train ticket beside your plate. How does dinner end?",
		choices = {
			{ "Talk it out over dinner", "You stay in town. Iva listens. You agree to leave a light on for each other.", set = "home_close", cha = 1, hp = 2, bond = { iva = 4 }, to = "a01", after = 1 },
			{ "Walk out after the row", "You slam the shop door. From then on you trade notes instead of talking.", set = "home_rift", str = 1, hp = -2, bond = { iva = -5 }, to = "a01", after = 1 },
		},
	},
}
