--[[
	THE SHATTERED SKY, A LIFE'S STORY (twenty-eight to the end) (BitLeveling, ORIGINAL GAME CONTENT; SkyStory.luau tells it and says
	what every field means). The two pins, the missing page, the great pump, and what sixty islands do with the wind they have left.
]]

return {
	{
		id = "a13", age = 28, art = "skyc_reef",
		title = "Under The Walking Arch",
		back = {
			{ "shell", "The fish comes back with a shell from the dry well." },
			{ "still", "A still reflection shows you the old well floor." },
			{ "@sky_met_breakwater", "You've met it before. So has your back." },
		},
		text = "Breakwater gets up over the empty well. Its gauge still points to deep water. You need its feet to cross the well three times.",
		choices = {
			{ "Lead it across yourself", "You dodge the horns on the last step. The gauge falls to empty.", set = "feet", agi = 3, bond = { nel = 1 }, to = "a14", after = 1 },
			{ "Use a trail of salt", "The guardian follows the scent of its old shore. The gauge settles.", set = "salt", int = 3, bond = { miri = 1 }, to = "a14", after = 1 },
		},
	},
	{
		id = "a14", age = 29, art = "skyc_reef",
		title = "The Dry Pin",
		back = {
			{ "knot_save", "The crew teaches your rescue knot to every rider." },
		},
		text = "You lift the first pin. A small dry click rings out. On the other side of the arch, Miri waits with a cart of medicine.",
		choices = {
			{ "Carry her case", "She trusts you with an address missing from the list.", set = "case", str = 2, bond = { miri = 2 }, to = "a15", after = 1 },
			{ "Make room on the cart", "The frame rides on top. The extra space holds fresh jars.", set = "jars", int = 2, bond = { miri = 1 }, to = "a15", after = 1 },
		},
	},
	{
		id = "a15", age = 30, art = "skyc_grove",
		title = "A Roof Of Fruit",
		back = {
			{ "stone_count", "Your stone count gives the cart a shorter route." },
			{ "mirrors", "Three mirrors guide the cart through the dark." },
		},
		text = "Nightpomes drop from the branches. A bell rope reaches your hand. Miri needs a clear road to the next awning.",
		choices = {
			{ "Ring the far bell", "The birds dive at the sound. The cart rolls through.", set = "far_bell", agi = 2, bond = { miri = 2 }, to = "a16", after = 1 },
			{ "Walk under the cart cover", "You shield the jars with both arms until the birds pass.", set = "cover", str = 3, bond = { miri = 2 }, to = "a16", after = 1 },
		},
	},
	{
		id = "a16", age = 31, art = "skyc_grove", special = "story",
		title = "Black Dust On A Flower",
		back = {
			{ "t_repairs", "The new pins hold through the first gale." },
			{ "t_ban", "The new smiths fit the pins a week late." },
		},
		text = "Miri shows you her private beds. Half her land feeds homes the list forgot. Today a flower from the snow line has soot on it.",
		choices = {
			{ "Ask the ward to open a clinic", "Miri gives the beds to the public path.", set = "m_clinic", cha = 3, bond = { miri = 4 }, to = "a17", after = 1 },
			{ "Fund a traveling clinic", "She sells the orchard to buy a room on the whale.", set = "m_road", int = 2, bond = { miri = 3 }, to = "a17", after = 1 },
		},
	},
	{
		id = "a17", age = 32, art = "skyc_whale",
		title = "The Scarf Comes Off",
		back = {
			{ "bench", "Nel finds your bench again and tells you the truth." },
			{ "timer", "Nel brings back the flight times you measured." },
		},
		text = "Nel says flying hurts her hands. The mage office wants her to carry the soot to Frost Landing before the wind turns.",
		choices = {
			{ "Take it by mount", "Nel walks to the school and asks for a teaching desk.", set = "n_ground", agi = 3, bond = { nel = 4 }, to = "a18", after = 1 },
			{ "Split the flight into shifts", "Six mages each take a short leg. Nel flies the last one.", set = "n_flight", cha = 3, bond = { nel = 3 }, to = "a18", after = 1 },
		},
	},
	{
		id = "a18", age = 33, art = "skyc_snow",
		title = "What The Soot Means",
		back = {
			{ "case", "The missing home receives its first full case." },
			{ "jars", "Spare jars cover a week of missed visits." },
		},
		text = "The soot moved up through a vent that should blow down. A scrap of old cloth clings to the inside.",
		choices = {
			{ "Trace the weave", "You match the cloth to grain sacks.", set = "weave", int = 2, bond = { miri = 1 }, to = "a19", after = 1 },
			{ "Follow the draft", "It leads through a crack behind the ice.", set = "draft", str = 2, bond = { nel = 2 }, to = "a19", after = 1 },
		},
	},
	{
		id = "a19", age = 34, art = "skyc_office", special = "story",
		title = "A Flood On Paper",
		back = {
			{ "feet", "The tracks you left prove the sea is gone." },
			{ "salt", "A salt line shows exactly where the water ended." },
		},
		text = "The old charts still show water above every roof. The pump thinks each new shadow means a higher sea.",
		choices = {
			{ "Count today's shadows", "You record the change when a cloth roof opens.", set = "shadow", int = 3, bond = { rusk = 2 }, to = "a20", after = 1 },
			{ "Bring a bowl of dry soil", "The old chart calls your dry sample a lake.", set = "soil", cha = 2, bond = { rusk = -1 }, to = "a20", after = 1 },
		},
	},
	{
		id = "a20", age = 35, art = "skyc_office",
		title = "A Blank Space",
		back = {
			{ "glass_case", "A visitor spots a vent number through the glass." },
			{ "spare_page", "The wrapper shows the number of a hidden page." },
		},
		text = "Rusk shows you the book of orders. A page is gone. Somebody sealed the downwind vent and took the proof.",
		choices = {
			{ "Take the message to class", "Kessa sends her best runners ahead.", set = "runners", needs = { "k_school" }, cha = 2, bond = { kessa = 2 }, to = "a22", after = 2 },
			{ "Write to the stable", "Kessa's students carry your note to every stop.", set = "post", needs = { "k_school" }, int = 2, bond = { kessa = 1 }, to = "a22", after = 2 },
			{ "Send an apology", "You tell Kessa you were wrong.", set = "first_letter", needs = { "rift" }, cha = 3, bond = { kessa = 2 }, to = "a21", after = 1 },
			{ "Ask after the missing page", "You write to Kessa about work alone.", set = "work_letter", needs = { "rift" }, int = 2, bond = { kessa = -1 }, to = "a21", after = 1 },
		},
	},
	{
		id = "a21", age = 36, art = "skyc_office", special = "story",
		title = "The Other Glove",
		back = {
			{ "rift", "A parcel arrives with no name and a single yellow glove." },
		},
		text = "Kessa writes one line. Will you tell the riders what you did? The green glove is still in your desk.",
		choices = {
			{ "Tell the whole hall", "Your voice shakes. Kessa reads about it on a farm far away.", set = "k_back", cha = 3, bond = { kessa = 4 }, to = "a22", after = 1 },
			{ "Say the record is closed", "She sends your last letter back unopened.", set = "k_left", hp = -1, bond = { kessa = -4 }, to = "a22", after = 1 },
		},
	},
	{
		id = "a22", age = 37, art = "skyc_snow",
		title = "The Quiet Strip",
		back = {
			{ "far_bell", "Your far bell becomes a storm signal." },
			{ "cover", "Cart covers become the first rescue sails." },
			{ "k_school", "Kessa brings a class of riders to the snow line." },
		},
		text = "A strip of dark snow stays still behind a fir. Snowquill's blades turn toward the noise.",
		choices = {
			{ "Mark the strip with thread", "You can follow the line in a white storm.", set = "thread", agi = 2, bond = { nel = 2 }, to = "a23", after = 1 },
			{ "Count the silent beats", "You learn when the wind will stop.", set = "counted", int = 3, bond = { nel = 2 }, to = "a23", after = 1 },
		},
	},
	{
		id = "a23", age = 38, art = "skyc_snow", special = "story",
		title = "Under The Wing",
		back = {
			{ "n_ground", "Nel's students draw a map of the quiet snow." },
			{ "n_flight", "Nel's relay marks the strip of still air." },
			{ "@sky_met_snowquill", "Snowquill knows your boots." },
		},
		text = "One blade sticks in the bank. The wind pin hangs just above your head. The low wing has a torn strap.",
		choices = {
			{ "Mend the strap first", "Snowquill holds still while you work, then lowers the pin.", set = "mend", agi = 3, bond = { nel = 2 }, to = "a24", after = 1 },
			{ "Pull the clip", "The pin drops into your glove. The keeper limps into shelter.", set = "clip", str = 2, bond = { nel = -2 }, to = "a24", after = 1 },
		},
	},
	{
		id = "a24", age = 39, art = "skyc_stones",
		title = "A Long Climb",
		back = {
			{ "m_clinic", "The clinic brings trained hands to the high road." },
			{ "m_road", "The moving clinic brings help to both ends of the road." },
			{ "k_back", "Kessa walks in wearing yellow and asks for green." },
			{ "k_left", "Kessa's saddle is sold. No one saves her place." },
		},
		text = "Two pins fit the frame. The last road leads to Index Wharf.",
		choices = {
			{ "Climb the clerk steps", "You copy each ward name cut into the stone.", set = "stairs", str = 2, bond = { rusk = 1 }, to = "a25", after = 1 },
			{ "Wait for the ferry", "You hear how pilots share the five-minute run.", set = "roster", hp = 2, bond = { nel = 1 }, to = "a25", after = 1 },
		},
	},
	{
		id = "a25", age = 40, art = "skyc_office", special = "story",
		title = "Two Dates",
		back = {
			{ "weave", "A grain sack matches the plug under the court." },
			{ "draft", "You know which crack feeds the hidden pipe." },
		},
		text = "The chest opens for a slip with two dates. Inside is the lost order. Rusk hid the copy that says who sealed the vent.",
		choices = {
			{ "Have Rusk read it in public", "He names his own office. They must open the books.", set = "r_open", cha = 3, bond = { rusk = 3 }, to = "a26", after = 1 },
			{ "Take the book to court", "The court removes Rusk. A new clerk reads the order.", set = "r_out", int = 2, bond = { rusk = -5 }, to = "a26", after = 1 },
		},
	},
	{
		id = "a26", age = 41, art = "skyc_court",
		title = "Keep Every Roof Dry",
		back = {
			{ "runners", "The runners bring witnesses from the low wards." },
			{ "post", "Every stop sends a written vote." },
			{ "first_letter", "A copy of your apology reaches the board." },
			{ "work_letter", "The old stable sends a list of sealed orders." },
		},
		text = "The old crew sealed the vent to save grain. Pressure split the plain into sixty pieces. The pump has worked ever since.",
		choices = {
			{ "Cut a small test vent", "A soft wind finds its way down to the first field.", set = "pilot_vent", agi = 2, bond = { nel = 1 }, to = "a27", after = 2 },
			{ "Brace the old pipe", "New bands hold the full weight of the return wind.", set = "brace", str = 3, bond = { miri = 1 }, to = "a27", after = 2 },
		},
	},
	{
		id = "a27", age = 43, art = "skyc_court", special = "story",
		title = "The Loadbearer",
		back = {
			{ "shadow", "One cloth roof moves the great needle on command." },
			{ "soil", "A bowl of dust makes the pump call a flood." },
			{ "mend", "A white wing keeps the first blast off you." },
			{ "clip", "The keeper stays away. You meet the blast alone." },
			{ "@sky_told", "You told it to stop once. Somebody has to tell it again." },
		},
		text = "The great pump stands up. A stone hand is over the first ring. You have two pins and a tool roll.",
		choices = {
			{ "Seat the dry pin first", "The hand lowers. You set the wind pin before it lifts again.", set = "dry_first", agi = 3, bond = { nel = 1 }, to = "a28", after = 1 },
			{ "Seat the wind pin first", "The fingers open. You reach through and fit the dry pin.", set = "wind_first", str = 2, int = 1, bond = { miri = 1 }, to = "a28", after = 1 },
		},
	},
	{
		id = "a28", age = 44, art = "skyc_court",
		title = "Four Red Steps",
		back = {
			{ "thread", "Your thread guides the crew through the last gust." },
			{ "counted", "Your count gives the crew time to breathe." },
			{ "r_open", "Rusk holds the order where every worker can see." },
			{ "r_out", "A new clerk calls the count from the open book." },
		},
		text = "Four sails open. Four pads come up. The crew has one chance to set them together.",
		choices = {
			{ "Share the count", "You each take a pad. All four click at once.", set = "shared", cha = 3, bond = { nel = 2 }, to = "a29", after = 1 },
			{ "Take a running lap", "You pin each pad down and sprint to the next. The crew keeps watch.", set = "lap", agi = 3, hp = -1, bond = { miri = 1 }, to = "a29", after = 1 },
		},
	},
	{
		id = "a29", age = 45, art = "skyc_court", special = "story",
		title = "One Common Tool",
		back = {
			{ "stairs", "You can name every ward that must vote." },
			{ "roster", "You have a crew ready to take turns." },
			{ "pilot_vent", "One small pipe can keep the catch field alive." },
			{ "brace", "The return pipe is strong enough for a second job." },
		},
		text = "In the quiet beat you turn the latch. The islands stop climbing. Where should the spare wind go?",
		choices = {
			{ "Back into the land", "You mark the old levels. The low field keeps its gentle wind.", set = "land_plan", int = 2, bond = { miri = 1 }, to = "l01", after = 1 },
			{ "Into the roads", "The pilots offer the spare current to anyone who needs a crossing.", set = "road_plan", cha = 2, bond = { nel = 1 }, to = "l02", after = 2 },
			{ "Ask the whale to pick a path", "The old bend, the silent count and the test vent fit together. The whale turns upstream.", set = "river_plan", needs = { "river", "counted", "pilot_vent", "shared" }, int = 3, bond = { nel = 2 }, to = "l03", after = 3 },
		},
	},
	{
		id = "l01", age = 46, art = "skyc_office", special = "story",
		title = "The Height Of Home",
		back = {
			{ "dry_first", "The dry pin leaves you a clear mark for a safe height." },
			{ "wind_first", "The wind pin shows a clear path below the homes." },
			{ "land_plan", "The wards offer two plans." },
			{ "shared", "Four crews still share the count." },
			{ "lap", "The marked lap is now a path." },
		},
		text = "A vote can lower the wards together or hold them apart.",
		choices = {
			{ "Lower the fields", "Families draw a common edge on their maps. The descent takes years.", set = "plain", str = 1, int = 2, bond = { miri = 2 }, to = "l04", after = 6 },
			{ "Keep the heights", "The high farms need snow. Each ward sets its own safe height.", set = "heights", cha = 2, bond = { nel = 1 }, to = "l05", after = 7 },
		},
	},
	{
		id = "l02", age = 47, art = "skyc_stones", special = "story",
		title = "A Public Way",
		back = {
			{ "shared", "Each ward remembers the sound of a shared decision." },
			{ "lap", "Your lap leaves a marked path anyone can follow." },
			{ "road_plan", "The first public test road opens at dawn." },
			{ "dry_first", "Your dry reading sets the new floor." },
			{ "wind_first", "Your wind reading keeps the homes clear." },
		},
		text = "The road can carry a moving platform or a line of great wind stones.",
		choices = {
			{ "Build a traveling floor", "The first passenger takes a chair and a pot of flowers.", set = { "floor", "via_public" }, int = 3, bond = { miri = 1 }, to = "l06", after = 7 },
			{ "Build a chain of stones", "Each home gets a stone close enough to reach on foot.", set = "stones", str = 2, bond = { nel = 2 }, to = "l07", after = 8 },
		},
	},
	{
		id = "l03", age = 48, art = "skyc_whale", special = "story",
		title = "A River Of Air",
		back = {
			{ "river_plan", "The whale returns each year to the very same bend." },
			{ "dry_first", "Your dry reading sets the new floor." },
			{ "wind_first", "Your wind reading keeps the homes clear." },
			{ "shared", "Four crews still share the count." },
		},
		text = "Tidehome waits. The old river could flow again, high above the ground.",
		choices = {
			{ "Open the test vent wide", "The whale swims into a bright stream. Its call comes back from beyond the sky.", set = "river_free", int = 3, bond = { nel = 3 }, to = "l08", after = 8 },
			{ "Lay a floor on the current", "Tidehome nudges the first platform into place. Work begins.", set = { "floor", "via_whale" }, str = 2, bond = { miri = 1 }, to = "l06", after = 6 },
		},
	},
	{
		id = "l04", age = 52, art = "skyc_field", special = "story", ending = "seam",
		title = "The Seam",
		back = {
			{ "plain", "The last two edges touch in the rain." },
		},
		text = "The sixty wards rest side by side. A child walks from the old snow line to your front door with a bag of wet grass. No one has done that in centuries.",
		choices = {
			{ "Plant along the seam", "You sow a hedge where two cliffs used to meet.", set = "hedge", hp = 2, bond = { miri = 1 } },
			{ "Mark the old edge", "You set the first brass pin in a path of stone.", set = "path", int = 2, bond = { nel = 1 } },
		},
	},
	{
		id = "l05", age = 53, art = "skyc_quay", special = "story", ending = "weather",
		title = "Different Weather",
		back = {
			{ "heights", "No roof has moved in seven years." },
		},
		text = "The wards float at their chosen heights. A snow grower sends ice down to the fruit farms. A basket of warm plums comes up.",
		choices = {
			{ "Keep a weather book", "Every stop gets a page, even the smallest farm.", set = "weather", int = 2, bond = { nel = 1 } },
			{ "Retire to the catch field", "You return to the place where you first sorted ropes.", set = "soft", hp = 3, bond = { miri = 1 } },
		},
	},
	{
		id = "l06", age = 54, art = "skyc_whale", special = "story", ending = "street",
		title = "A Street That Moves",
		back = {
			{ "via_public", "Flowers grow wild along the rail of the moving floor." },
			{ "via_whale", "The first floor still has the mark of a whale's nose." },
		},
		text = "The floor crosses the whole sky. Anyone can ride. At noon a small crowd carries your old rope bench onto the deck.",
		choices = {
			{ "Take the first shift", "You sit beside a new worker and help count the rails.", set = "first_shift", cha = 2, bond = { miri = 1 } },
			{ "Give the bench away", "You ask for it to go to the stop with the longest wait.", set = "gave_bench", hp = 1, bond = { nel = 1 } },
		},
	},
	{
		id = "l07", age = 55, art = "skyc_stones", special = "story", ending = "walk",
		title = "The Long Walk",
		back = {
			{ "stones", "The last stepping stone settles outside a lonely door." },
		},
		text = "The floating paths hold still under ordinary shoes. A retired rider asks you to walk to the high court together. It will take all summer.",
		choices = {
			{ "Pack two bags", "You go slowly enough to hear every bell on the way.", set = "journey", str = 2, bond = { nel = 1 } },
			{ "Host the first stop", "You open your yard to walkers with sore feet.", set = "rest_yard", cha = 2, bond = { miri = 2 } },
		},
	},
	{
		id = "l08", age = 56, art = "skyc_herd", special = "story", ending = "herd_home",
		title = "Beyond The Bend",
		back = {
			{ "river_free", "One day the stream brings a reply." },
		},
		text = "A young sky whale answers Tidehome. Then another. The river of air is a road home for a whole lost herd. Your little office window fills with fins.",
		choices = {
			{ "Turn down the lamps", "The herd passes in peace. Tidehome comes back for the morning run.", set = "herd", hp = 3, bond = { nel = 2 } },
			{ "Draw the new river", "You mark the quiet places where the young whales sleep.", set = "nursery", int = 3, bond = { miri = 2 } },
		},
	},
}
