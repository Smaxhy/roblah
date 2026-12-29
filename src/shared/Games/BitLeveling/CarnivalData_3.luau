--[[
	THE NIGHT CARNIVAL, THIRTY-THREE TO THE END (BitLeveling, ORIGINAL GAME CONTENT; Carnival.luau tells it).
	`out`: how a card reads for somebody without a licence. They never go into the Gate: they stand at the tape,
	and what has to be done can be done from there.
]]

return {
	{
		id = "a18", age = 33, art = "carnival_maze",
		title = "A Hall Of Almosts",
		text = "Inside the Gate a maze of doors offers time off or a better rank. All the handles are on your side.",
		back = {
			{ "seed_trail", "Workers remember your green dots and follow them out of the maze." },
			{ "pin_trail", "The old riders know which pins to pull. They open the maze from inside." },
			{ "lift_ride", "The rescue crew repays the lift by shouldering a wall of the maze." },
			{ "brace_shop", "Pell's patterns show the marks on the false doors of the maze." },
			{ "open_radio", "The old radio channel turns the maze into a relay. Each worker calls out one good turn." },
			{ "city_line", "The city phone rings behind the right door. You follow its cable through the maze." },
		},
		out = {
			text = "The tent wall is rolled up as far as the tape. Behind it is a maze of doors, offering time off or a better rank. All the handles are on your side.",
		},
		choices = {
			{ "Prop the doors open", "The adult workers see the path out and take it.", set = "open_maze", str = 1, bond = { sen = 2 }, to = "a19", after = 1 },
			{ "Draw a guide on the wall", "You leave a map for anyone who comes later.", set = "wall_map", agi = 1, int = 1, bond = { sen = 1 }, to = "a19", after = 1 },
		},
		fight = {
			gate = "cv_maze", name = "The Usher", label = "Go to the last door yourself", hint = "The one who shuts them. A fight.",
			win = { "The Usher folds up like a deck chair. Every door in the maze swings open, and people come out holding their own coats.", 1 },
			lose = { "Sen pulls you out by the collar. You draw the way from memory, on the wall, with the hand that still works.", 2 },
		},
	},
	{
		id = "a19", age = 34, art = "carnival_tent", special = "turn",
		title = "A Sleeve Of Names",
		text = "Each stitch marks a worker Sen once made stay. The roof gives way. The crew is out, but Sen holds the last brace alone.",
		back = {
			{ "hand_code", "Two fingers stop a crew that cannot hear the order to leave." },
			{ "exit_plan", "Your old floor plan gets a crew out through the hidden door behind the board." },
		},
		out = {
			text = "Each stitch marks a worker Sen once made stay. The roof gives way. The crew is out, and Sen holds the last brace alone. The winch is out here, by the tape, in your hands.",
		},
		choices = {
			{ "Release the roof into the empty lot", "The ride is lost. Sen rolls free and looks up at the sky.", set = "sen_free", str = 1, agi = 2, bond = { sen = 5 }, to = "a20", after = 1 },
			{ "Keep the brace fixed", "The ride stays up for the next opening. Sen dies keeping the Gate shut.", set = "sen_lost", int = 1, hp = -6, bond = { sen = -5 }, to = "a21", after = 1 },
			{ "Pull Sen through the hidden door", "The exit you found as a teen is still there. Sen slips out. The brace settles into the door frame and holds.", set = { "sen_free", "spare_exit" }, str = 1, agi = 1, int = 1, bond = { sen = 5 }, needs = { "exit_plan" }, to = "a20", after = 1 },
		},
	},
	{
		id = "a20", age = 35, art = "hunter_office", needs = { "sen_free" },
		title = "The Old Order",
		text = "Sen asks to strike the order to stay from the Hunter book. A room of high ranks wants a reason.",
		back = {
			{ "sen_free", "Sen returns the sleeve with a new white stitch." },
			{ "ready_bus", "A bus is waiting for the last crew. Nobody has to walk home." },
			{ "quiet_depot", "The old meeting room opens as a place for rescued workers to sleep." },
			{ "spare_exit", "The ride still stands." },
		},
		choices = {
			{ "Call the former workers", "The workers speak until the room votes to end the order.", set = "witnesses", cha = 2, bond = { sen = 2 }, to = "a22", after = 1 },
			{ "Read the rule on the back", "It says a leader must stay until the last worker goes.", set = "leader_rule", int = 2, bond = { sen = 1 }, to = "a22", after = 1 },
		},
	},
	{
		id = "a21", age = 35, art = "hall", needs = { "sen_lost" },
		title = "The Empty Hook",
		text = "Sen's cuff holds an order to stay forever. The hall asks you to read it aloud.",
		back = {
			{ "ready_bus", "A bus is waiting for the last crew. Nobody has to walk home." },
			{ "quiet_depot", "The old meeting room opens as a place for rescued workers to sleep." },
			{ "sen_lost", "A white sleeve comes to the hall in place of a Hunter." },
		},
		choices = {
			{ "Cut the last word off", "The hall writes an end time in its place. Every shift stops at dawn.", set = "short_order", agi = 1, bond = { ona = 2 }, to = "a22", after = 1 },
			{ "Read the names instead", "You count all the stitches. The hall votes to retire the order.", set = "read_names", cha = 2, bond = { ona = 1 }, to = "a22", after = 1 },
		},
	},
	{
		id = "a22", age = 36, art = "office", special = "story",
		title = "The Invitation",
		text = "Ona reads the form. WILLING HELP FOR ONE NIGHT. Fine print adds EVERY YEAR. Why can't she recall signing it?",
		back = {
			{ "blank_stub", "Your gold slip fits a hole in the form." },
			{ "star_badge", "Your badge earns a seat but its paper has cracked." },
			{ "mirror", "The mirror reads RETURN EACH ANSWER." },
			{ "bus_school", "The crew reads the old route backward." },
			{ "crew_note", "The crew uses Moss's mirror to find the words." },
			{ "case_note", "The timetable wins a fresh hearing." },
		},
		choices = {
			{ "Make the back public", "The market fills with people reading the fine print.", set = "public_copy", cha = 2, bond = { ona = -1 }, to = "a23", after = 1 },
			{ "Give the original to a judge", "A seal keeps the ink from fading.", set = "sealed_copy", int = 2, bond = { ona = 2 }, to = "a23", after = 1 },
		},
	},
	{
		id = "a23", age = 37, art = "hall",
		title = "The City's Wish",
		text = "Ona remembers asking for willing hands. The Gate took the form and her memory. The board wants a name.",
		back = {
			{ { "mended", "home_rift" }, "Iva brings a hot meal to the hearing." },
			{ { "distant", "home_rift" }, "Iva writes. Her chair stays empty." },
			{ { "mended", "home_close" }, "Iva holds your hand as the clock strikes." },
			{ { "distant", "home_close" }, "Iva sends your key back. You sit alone." },
			{ "open_maze", "The workers you led out fill the back row." },
			{ "wall_map", "A stranger follows your map out with more forms." },
		},
		choices = {
			{ "Ask Ona to stay and answer", "She takes the desk for claims and opens the book to all.", set = "ona_stays", cha = 2, bond = { ona = 4 }, to = "a24", after = 1 },
			{ "Demand her resignation", "She leaves the city with one coat and a case of pens.", set = "ona_exile", str = 1, cha = 1, bond = { ona = -5 }, to = "a24", after = 1 },
		},
	},
	{
		id = "a24", age = 38, art = "mask_shop",
		title = "The First Refusal",
		text = "Under the last coat of paint, a small word appears. NO. The fair has been cutting it out of people and using the pieces to fill a single empty seat.",
		back = {
			{ "pell_named", "Pell walks in carrying the original mask and a jar of paint remover." },
			{ "pell_gone", "A parcel comes from the coast. Pell has sent the old mask without a return address." },
		},
		choices = {
			{ "Trace the word in gold", "It shines through the mask when a lamp is near.", set = "gold_no", agi = 1, bond = { iva = 1 }, to = "a25", after = 2 },
			{ "Make a rubbing", "The mark looks like a row number when you turn it over.", set = "row_no", int = 1, bond = { iva = 1 }, to = "a25", after = 2 },
		},
	},
	{
		id = "a25", age = 40, art = "clock_tower", special = "wonder",
		title = "A Minute To Spend",
		text = "You match the old tape to the town clock. At eight, Iva's key gives you one minute when the Gate has no voice. What will you put there?",
		back = {
			{ "silence", "A full minute of room sound fits the missing stretch of the city clock exactly." },
			{ "voice", "The voice sample identifies the first visitor, but it lacks the missing minute." },
		},
		choices = {
			{ "Leave the minute empty", "You give the full stretch of silence to the workers.", set = "kept_minute", int = 2, bond = { iva = 2 }, to = "a26", after = 2 },
			{ "Record directions out", "Your voice names each turn from the tent to the street.", set = "spoken_minute", cha = 2, bond = { iva = 1 }, to = "a26", after = 2 },
		},
	},
	{
		id = "a26", age = 42, art = "cafe",
		title = "An Old Byline",
		text = "A hearing about the last fair is printed in six cities on the same day. You open the paper and search for a familiar name.",
		back = {
			{ "kit_close", "Kit is at your elbow with a fresh ribbon and the whole story in order." },
			{ "kit_away", "You find Kit's foreign account in a week-old paper. It tells you the fair uses many doors." },
			{ "kit_back", "Years after that train, Kit walks in with the apology folded in a coat pocket. They take the next shift." },
			{ "kit_hates", "Kit returns only to speak against you. The board gives your seat to a worker." },
		},
		choices = {
			{ "Invite the other cities", "A night train brings their clerks to your town.", set = "other_towns", cha = 1, bond = { ona = 1 }, to = "a27", after = 1 },
			{ "Keep the room small", "You reserve every chair for a local worker.", set = "local_seats", int = 1, bond = { iva = 1 }, to = "a27", after = 1 },
		},
	},
	{
		id = "a27", age = 43, art = "carnival_tent", special = "wonder",
		title = "The Quiet House",
		text = "Inside the Gate, practice puppets clap as a crowned host bows. Strings pull their wrists to the seats. One puppet stays still. Its knot falls open.",
		back = {
			{ "witnesses", "The witnesses return to guard the exits without being asked." },
			{ "leader_rule", "The leaders take the last shift and let the workers go first." },
			{ "short_order", "The guards point to the new end time and open the exits at dawn." },
			{ "read_names", "People whose names you read stand guard so everyone else can leave." },
		},
		out = {
			text = "The tent wall is rolled up. From the tape you see practice puppets clap as a crowned host bows. Strings pull their wrists to the seats, and run out past your feet. One puppet stays still. Its knot falls open.",
			[2] = "The strings go slack in the grass. The puppets file out through the service door, and you see which way.",
		},
		choices = {
			{ "Copy the still puppet", "You learn to count three lamps without moving a hand.", set = "quiet_bow", agi = 1, int = 1, bond = { iva = 1 }, to = "a28", after = 1 },
			{ "Cut the other strings", "The puppets file through the service door. You follow their route.", set = "cut_strings", str = 1, agi = 1, bond = { iva = 1 }, to = "a28", after = 1 },
		},
	},
	{
		id = "a28", age = 44, art = "carnival_tent",
		title = "Seat Thirteen",
		text = "The host must sit until a guest sets it free. Twelve seats are painted copies. One has a warm brass hook.",
		back = {
			{ "public_copy", "A hundred people bring copies. The fair cannot hide the last line again." },
			{ "sealed_copy", "The judge breaks the seal. The last line is still there." },
			{ "gold_no", "The letters shine on the true seat. All the painted copies stay dark." },
			{ "row_no", "The number leads you past the painted copies to the true seat." },
		},
		out = {
			text = "The crew has carried the seats out to the lot. The host must sit until a guest sets it free. Twelve seats are painted copies. One has a warm brass hook.",
			[1] = "Now the chair can be led anywhere, by anybody.",
		},
		choices = {
			{ "Take down the hook", "You can lead the chair out of the tent.", set = "hook", str = 1, bond = { iva = 1 }, to = "a29", after = 1 },
			{ "Rub out the row number", "The chair no longer belongs to the fair.", set = "no_row", agi = 1, bond = { ona = 1 }, to = "a29", after = 1 },
		},
	},
	{
		id = "a29", age = 45, art = "carnival_tent", special = "wonder",
		title = "The Last Guest",
		text = "Paper wings rise. The mask splits. Three eyes beg you to stay and say yes when everyone goes home.",
		back = {
			{ "ona_stays", "Ona brings the claims book herself." },
			{ "ona_exile", "Ona sends her stamp by courier." },
			{ "kept_minute", "The workers keep one minute free of orders." },
			{ "spoken_minute", "Your voice leads the last ushers out." },
			{ "quiet_bow", "At the third lamp your still hands undo the knot." },
			{ "cut_strings", "The free puppets hold a side door for you." },
		},
		out = {
			text = "The Last Guest comes as far as the tape, and stops. Paper wings rise. The mask splits. Three eyes beg you to stay and say yes when everyone goes home.",
		},
		choices = {
			{ "Ask it to bow", "The three eyes close. Your hand reaches the book under the seat.", set = "asked_bow", cha = 2, bond = { iva = 1 }, to = "a30", after = 0 },
			{ "Offer your work badge", "The host takes the badge. You take the book while its hands are full.", set = "badge_trade", agi = 2, bond = { ona = 1 }, to = "a30", after = 0 },
		},
		fight = {
			gate = "cv_last", name = "The Last Guest", label = "Step into the ring", hint = "It won't let go by itself. A fight.",
			win = { "It goes down on one knee, and stays there, and bows. The three eyes close. Your hand reaches the book under the seat.", 1 },
			lose = { "It has you by both sleeves. You push your badge into its hands, and it lets go to look. You take the book and roll.", 2 },
		},
	},
	{
		id = "a30", age = 45, art = "carnival", special = "turn",
		title = "Who Gets The Last Word?",
		text = "The first page holds every stolen word. Dawn is close. Take the seat or change the book?",
		back = {
			{ "other_towns", "The visiting clerks wait to take your answer home." },
			{ "local_seats", "Local workers fill the seats and hold a vote." },
			{ "asked_bow", "The bow earns you the first line in the book." },
			{ "badge_trade", "Your job is gone from the book. Your name stays." },
		},
		choices = {
			{ "Take the empty chair outside", "The tent folds behind you. The chair waits in the lot for a final ruling.", set = "seat_path", str = 1, bond = { iva = 1 }, to = "l01", after = 1 },
			{ "Carry the book to city hall", "A line of adults forms at your desk, each waiting for a word.", set = "book_path", int = 1, bond = { ona = 1 }, to = "l02", after = 2 },
			{ "Slip a blank ticket into the quiet minute", "The old tape turns in silence. A small door opens where the thirteenth seat should be.", set = "third_path", agi = 1, int = 1, bond = { kit = 1 }, needs = { "blank_stub", "silence", "kept_minute", "quiet_bow" }, to = "l03", after = 3 },
		},
	},
	{
		id = "l01", age = 46, art = "empty_lot", special = "story", needs = { "seat_path" },
		title = "The Chair In The Lot",
		text = "The route on the seat leads out of town. Send the fair down the empty track or guard the chair each year?",
		back = {
			{ "hook", "The hook will let you lift the chair safely." },
			{ "no_row", "No number means the chair needs no ticket." },
			{ "seat_path", "Rain washes off the paint. You see a route carved in the wood." },
		},
		choices = {
			{ "Send it down the empty track", "The workers lay rails beyond the last street. The gate opens onto a field of stars.", set = "rail_end", str = 1, bond = { iva = 1 }, to = "l04", after = 6 },
			{ "Take the night watch", "You carry a chair into the old booth and sit facing the empty seat.", set = "watch_end", int = 1, hp = 2, bond = { iva = 1 }, to = "l05", after = 7 },
		},
	},
	{
		id = "l02", age = 47, art = "office", special = "story", needs = { "book_path" },
		title = "A Word At A Time",
		text = "You can give each visitor a page. Or wash the book clean and lose every memory of the fair.",
		back = {
			{ "book_path", "For {cvSince} you sorted the words. Today the last page is ready." },
			{ "hook", "The brass hook is now the book clasp." },
			{ "no_row", "With the number gone, the seat has no claim on the book." },
		},
		choices = {
			{ "Open the public desk", "The first visitor asks for a page and says no to a receipt. You both laugh.", set = { "desk_end", "via_book" }, cha = 2, bond = { ona = 1 }, to = "l06", after = 7 },
			{ "Wash the pages clean", "The ink runs into the rain. The whole city forgets the tents, including you.", set = "rain_end", int = -1, hp = 4, bond = { iva = 1 }, to = "l07", after = 8 },
		},
	},
	{
		id = "l03", age = 48, art = "carnival_maze", special = "wonder", needs = { "third_path" },
		title = "A Door For One Word",
		text = "The host is a chair made of folded answers. Your blank slip could give even the chair a choice.",
		back = {
			{ "third_path", "The door has stayed open for {cvSince}. The slip is still blank." },
			{ "hook", "The hook serves as a handle." },
			{ "no_row", "With no seat number, you can enter freely." },
		},
		choices = {
			{ "Ask the chair if it wants to stay", "It writes NO in a very small hand. The first free answer in the fair belongs to the fair itself.", set = "free_end", int = 2, cha = 1, bond = { iva = 2 }, to = "l08", after = 8 },
			{ "Give the slip to the town", "The blank paper becomes the first claim form. Everyone can ask for a page.", set = { "desk_end", "via_slip" }, cha = 2, bond = { ona = 1 }, to = "l06", after = 6 },
		},
	},
	{
		id = "l04", age = 52, art = "sky_rail", special = "wonder", needs = { "rail_end" }, ending = "depart",
		title = "The Last Train Out",
		text = "One rail runs through the meadow. High over the fields, a train carries the tents in a ring of cold stars. No tracks lead back.",
		back = {
			{ "rail_end", "You sent the fair away. At eight, the only sound in the lot is grass in the wind." },
		},
		choices = {
			{ "Turn the station into a garden", "The old clock waters a bed of red flowers at eight.", set = "garden", hp = 6, bond = { iva = 2 }, after = 1 },
			{ "Keep the signal lit", "You leave a warning for any town that sees the wheels overhead.", set = "beacon", int = 1, bond = { ona = 1 }, after = 1 },
		},
	},
	{
		id = "l05", age = 53, art = "empty_lot", special = "story", needs = { "watch_end" }, ending = "watch",
		title = "Keeper Of The Lot",
		text = "The city sleeps well. You know the sound of every loose board. This year there are two chairs in your booth. Someone has come to offer you a night off.",
		back = {
			{ "watch_end", "You have kept the watch for {cvSince}, one night in each. Nobody else has had to sit." },
		},
		choices = {
			{ "Train a circle of keepers", "Each volunteer signs up for just one night.", set = "keepers", cha = 2, bond = { iva = 2 }, after = 1 },
			{ "Keep the key yourself", "You send the other keeper home with thanks. The booth becomes your second house.", set = "lone_watch", str = 1, hp = -4, bond = { iva = -1 }, after = 1 },
		},
	},
	{
		id = "l06", age = 54, art = "office", special = "story", needs = { "desk_end" }, ending = "claims",
		title = "Office Of Small Refusals",
		text = "The last visitor claims his word. He tries it on your offer of tea. His smile is slow and crooked. The Gate closes like a book.",
		back = {
			{ "via_book", "The line at your desk has gone around the block for years. Today one person is left." },
			{ "via_slip", "The slip has worn thin from years of copying. Today the desk has one claim left." },
		},
		choices = {
			{ "Keep the office open", "You take smaller cases now. A long shift. An unwanted speech. A hard call home.", set = "open_desk", cha = 2, bond = { iva = 1 }, after = 1 },
			{ "Close with a street meal", "People bring their own plates and leave whenever they please.", set = "street_meal", hp = 6, bond = { iva = 2 }, after = 1 },
		},
	},
	{
		id = "l07", age = 55, art = "clock_shop", special = "story", needs = { "rain_end" }, ending = "rain",
		title = "A Town With No Fair",
		text = "A clock has lost a minute. A note in your hand says you traded a memory for the city's voice. You have no idea what that means.",
		back = {
			{ "rain_end", "You chose a city without that memory. For years, nobody knew why the lot stayed empty." },
		},
		choices = {
			{ "Save the note", "You label a drawer THINGS I CHOSE TO FORGET.", set = "note_saved", int = 1, bond = { iva = 1 }, after = 1 },
			{ "Use it to mend the clock", "A strip of paper fits the gap. Eight o'clock finally lasts as long as it should.", set = "clock_fixed", agi = 1, bond = { iva = 2 }, after = 1 },
		},
	},
	{
		id = "l08", age = 56, art = "empty_lot", special = "wonder", needs = { "free_end" }, ending = "invitation",
		title = "A Guest At Its Own Door",
		text = "A chair waits outside with a tiny paper tent. For once the host has signed its own name on the invitation. Under it are two empty boxes.",
		back = {
			{ "free_end", "Each time the chair chose to leave, another stolen answer found its way home." },
		},
		choices = {
			{ "Accept for one afternoon", "The fair opens in your yard. The chairs get up and walk home before dark.", set = "afternoon", cha = 2, bond = { iva = 2 }, after = 1 },
			{ "Write no, thank you", "The little tent folds itself into a bird. The chair tips its seat like a hat and leaves.", set = "kind_no", hp = 6, bond = { iva = 1 }, after = 1 },
		},
	},
}
