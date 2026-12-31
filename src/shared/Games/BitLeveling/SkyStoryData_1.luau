--[[
	THE SHATTERED SKY, A LIFE'S STORY (fourteen to twenty-seven) (BitLeveling, ORIGINAL GAME CONTENT; SkyStory.luau tells it and says
	what every field means). You sort ropes on the lowest island after school, and find out why the islands never stop climbing.
]]

return {
	{
		id = "t01", age = 14, art = "skyc_quay", special = "story",
		title = "A Glove Comes Back",
		text = "After school you sort ropes on Soft Quay, high up in the Shattered Sky. A glove slips off the edge. The wind lifts it right to your feet. Kessa, the girl who lost it, asks if you'd trust that wind with a person.",
		choices = {
			{ "Ask the catch crew", "They show you the net where the wind sets people down, and the knot that holds it.", set = "net_knot", int = 2, bond = { kessa = 1 }, to = "t02", after = 0 },
			{ "Try a paper boat", "Your boat circles once and comes back full of white dust.", set = "paper_boat", agi = 1, int = 1, bond = { kessa = 2 }, to = "t02", after = 0 },
		},
	},
	{
		id = "t02", age = 14, art = "skyc_whale",
		title = "Ten On Deck",
		text = "The sky whale comes by every five minutes. Varo, its pilot, counts ten places on its back. A cook wants to take a box of buns where a sick worker could stand.",
		choices = {
			{ "Wait with the cook", "The worker boards. You share a warm bun on the next trip.", set = "waited", cha = 1, hp = 1, bond = { varo = 2 }, to = "t03", after = 1 },
			{ "Tie the box under the rail", "Varo checks your loops. Everyone fits.", set = "rail_loop", agi = 2, bond = { varo = 3 }, to = "t03", after = 1 },
		},
	},
	{
		id = "t03", age = 15, art = "skyc_quay",
		title = "Odd Gloves",
		text = "Kessa steps past the pale mark on a practice stone. She asks you to tap the rail, so that she can jump by sound. The other riders want to know why.",
		choices = {
			{ "Keep her secret", "You tap once to start and twice to land.", set = "beat", agi = 2, bond = { kessa = 3 }, to = "t04", after = 0 },
			{ "Ask to change the marks", "She nods. The stable adds a dark edge to every practice stone.", set = "edge", cha = 2, bond = { kessa = 2 }, to = "t04", after = 0 },
		},
	},
	{
		id = "t04", age = 15, art = "skyc_quay",
		title = "First Wages",
		text = "Your pay buys one short course. Tovan has a spare bench at his forge. Miri, who is a medic, needs hands in the hanging groves.",
		choices = {
			{ "Take the forge bench", "You trade a clean shirt for a pair of brass tongs.", set = "forge", str = 2, bond = { tovan = 2 }, to = "t05", after = 1 },
			{ "Study orchard work", "You learn to pack flower dust without losing a grain.", set = "farm", int = 2, bond = { miri = 2 }, to = "t06", after = 1 },
		},
	},
	{
		id = "t05", age = 16, art = "skyc_forge",
		title = "A Pin With Two Dates",
		text = "Tovan drops a thin brass pin into a tray. One date sits on top of another. He says a learner should know when to look away.",
		choices = {
			{ "Take a rubbing", "Both dates show up in charcoal.", set = "rub", int = 2, bond = { tovan = -1 }, to = "t07", after = 0 },
			{ "Ask for a lesson", "He shows you the soft seam under the new mark.", set = "seam", agi = 2, bond = { tovan = 2 }, to = "t07", after = 0 },
		},
	},
	{
		id = "t06", age = 16, art = "skyc_grove",
		title = "Pollen In The Hinge",
		text = "Miri grows flowers behind a fence. Fine dust clings to a pin on the gate. Two dates show through it.",
		choices = {
			{ "Keep some dust", "Miri folds a pinch into wax paper.", set = "dust", int = 2, bond = { miri = 2 }, to = "t07", after = 0 },
			{ "Sketch the gate", "You draw both dates and the maker's small hammer.", set = "sketch", agi = 2, bond = { miri = 1 }, to = "t07", after = 0 },
		},
	},
	{
		id = "t07", age = 16, art = "skyc_quay",
		title = "A Mage On The Roof",
		text = "Nel lands on the roof beside your lunch bench. Her fingers shake. She asks how often a person can rest before people stop calling them brave.",
		choices = {
			{ "Share the bench", "You finish lunch in silence. She leaves her scarf as a promise to return.", set = "bench", hp = 2, bond = { nel = 3 }, to = "t08", after = 1 },
			{ "Offer to time short flights", "She learns how far she can fly without pain.", set = "timer", int = 2, bond = { nel = 2 }, to = "t08", after = 1 },
		},
	},
	{
		id = "t08", age = 17, art = "skyc_quay", special = "story",
		title = "One Place On The Roster",
		text = "Everybody who wants to ride for the quay takes a work test, Hunter or not. You have no famous name. You have mended six miles of rope. Which test?",
		choices = {
			{ "Haul the rescue sled", "You finish last with every strap still tied.", set = "sled", str = 3, bond = { kessa = 1 }, to = "a01", after = 1 },
			{ "Lead a blind crossing", "Your partner lands by listening to your boots.", set = "lead", agi = 2, cha = 1, bond = { kessa = 2 }, to = "a01", after = 1 },
		},
	},
	{
		id = "a01", age = 18, art = "skyc_quay", special = "story",
		title = "A Brass Badge",
		back = {
			{ "sled", "The judges write SAFE LOAD beside your name." },
			{ "lead", "Your partner asks for you by name at the hall." },
			{ "@sky_longwake", "Your own Longwake waits by the rail and won't look at the new saddle." },
		},
		text = "You pass. The quay gives you a brass badge of its own. Your first job is to get a tied bundle back from Button Field. Kessa has a saddle ready.",
		choices = {
			{ "Borrow her Longwake", "The broad rear feet lift you over the first gap.", set = "borrowed", agi = 2, bond = { kessa = 3 }, to = "a02", after = 0 },
			{ "Mend a retired saddle", "You fit it to a steady old mount. Kessa checks the straps.", set = "patched", int = 2, bond = { kessa = 1 }, to = "a02", after = 0 },
		},
	},
	{
		id = "a02", age = 18, art = "skyc_whale",
		title = "The Bend In The Wake",
		text = "From the whale's back you see an old river bend in the clouds. Varo asks you to mark it. Rusk, the ward clerk, wants an exact count of the homes below.",
		choices = {
			{ "Mark the river", "A line in your book runs straight through a furnace. There was a river here.", set = "river", int = 2, bond = { varo = 3 }, to = "a03", after = 1 },
			{ "Count the homes", "You see a roof that has no number.", set = "census", int = 2, bond = { rusk = 2 }, to = "a04", after = 1 },
		},
	},
	{
		id = "a03", age = 19, art = "skyc_whale",
		title = "A Short Detour",
		text = "Varo tells you he once left the route to carry a sick rival. The lost minutes cost him his license. Now he works under another pilot.",
		choices = {
			{ "File his true route", "The office must read the patient's name as well as the lost minutes.", set = "filed", cha = 2, bond = { varo = 3 }, to = "a05", after = 1 },
			{ "Keep it between you", "He gives you a brass whistle with a dent near the end.", set = "whistle", hp = 1, bond = { varo = 2 }, to = "a05", after = 1 },
		},
	},
	{
		id = "a04", age = 19, art = "skyc_office",
		title = "One Unmarked Roof",
		text = "Rusk admits the ward list misses people who moved after the last storm. A roof without a number gets no ferry stop.",
		choices = {
			{ "Give him the address", "He adds the home in pencil.", set = "address", cha = 2, bond = { rusk = 2 }, to = "a05", after = 1 },
			{ "Print a second map", "The pilots add a mark of their own.", set = "chart", int = 2, bond = { rusk = -1, varo = 2 }, to = "a05", after = 1 },
		},
	},
	{
		id = "a05", age = 20, art = "skyc_forge",
		title = "The Empty Frame",
		back = {
			{ "forge", "Tovan recognizes your old stamp." },
			{ "farm", "Your soft packing keeps the gauge glass whole." },
		},
		text = "Tovan needs a gauge frame from the heat ladder. A Kilnclaw sleeps across the last flue. One chimney is dark.",
		choices = {
			{ "Climb the cool side", "Your sleeves smell of soot. The frame hangs just ahead.", set = "cool", str = 2, bond = { tovan = 1 }, to = "a06", after = 1 },
			{ "Wait for the vent", "The beast moves. You take a hot chip in your tongs.", set = "vent", int = 2, bond = { tovan = 2 }, to = "a06", after = 1 },
		},
	},
	{
		id = "a06", age = 21, art = "skyc_stones",
		title = "Past The Last Plank",
		back = {
			{ "borrowed", "A familiar saddle lets you leap the broken road." },
			{ "patched", "The extra strap holds as you clear the broken road." },
		},
		text = "The frame has two sockets. A note says to carry it to the sea. You have never seen a sea.",
		choices = {
			{ "Take the stone chain", "You count every step from Hot Ladder to Reef Door.", set = "stone_count", agi = 2, bond = { kessa = 1 }, to = "a07", after = 1 },
			{ "Ride the whale", "You turn three mirrors so the whale can read the route below.", set = "mirrors", cha = 2, bond = { varo = 1 }, to = "a07", after = 1 },
		},
	},
	{
		id = "a07", age = 22, art = "skyc_reef",
		title = "A Fish With A Pearl",
		back = {
			{ "paper_boat", "The dust from your paper boat matches the old shore." },
			{ "river", "Your river line ends in a dry well." },
			{ "census", "The roof with no number sits below the old shore." },
		},
		text = "A Coilfin takes the glass sight from your frame. Its bubbles lead to a pool at Empty Sound.",
		choices = {
			{ "Offer a polished shell", "It swaps the sight for something brighter.", set = "shell", cha = 2, bond = { miri = 1 }, to = "a08", after = 1 },
			{ "Hold a mirror still", "The fish drops the sight to greet its own face.", set = "still", int = 2, bond = { nel = 1 }, to = "a08", after = 1 },
		},
	},
	{
		id = "a08", age = 23, art = "skyc_quay", special = "story",
		title = "The Slipping Berth",
		back = {
			{ "net_knot", "You still know the knot used by the catch crew." },
			{ "waited", "The cook remembers you and brings a spare rope." },
			{ "rail_loop", "Your loop is still under the rail." },
		},
		text = "A pin snaps. Varo hangs from a broken rail. The wind catches whoever falls, but the dock is swinging toward him. If it's cut, nobody crosses for weeks.",
		choices = {
			{ "Cut the dock cable", "The stage swings clear. The wind carries Varo safely down to Soft Quay.", set = { "v_home", "crutches" }, agi = 2, bond = { varo = 4, rusk = -2 }, to = "a09", after = 1 },
			{ "Hold the dock for the sick", "The crossing stays open. The loose rail swings back, and Varo dies.", set = "v_lost", hp = -3, bond = { varo = -5 }, to = "a09", after = 1 },
			{ "Throw the catch crew's knot", "Your loop takes his weight. He climbs aboard and the dock holds.", set = { "v_home", "knot_save" }, needs = { "net_knot" }, str = 2, agi = 2, bond = { varo = 5 }, to = "a09", after = 1 },
		},
	},
	{
		id = "a09", age = 24, art = "skyc_office",
		title = "The Pilot Hearing",
		back = {
			{ "filed", "Varo's old route clears his name in the record." },
			{ "whistle", "A dented whistle buys you a hearing with the pilots." },
			{ "address", "A family from the new stop speaks for your crew." },
			{ "chart", "The pilots bring your map to the hearing." },
			{ "crutches", "Varo arrives on crutches to speak." },
			{ "v_lost", "His rope belt lies across an empty chair." },
			{ "knot_save", "Varo stands beside you." },
		},
		text = "The board asks who checked the berth pin. Tovan's mark is on it.",
		choices = {
			{ "Name the maker", "The board sends for Tovan. He hears your name before he hears the charge.", set = "named", cha = 2, bond = { tovan = -2 }, to = "a10", after = 1 },
			{ "Request an open test", "Workers from every ward watch the pin come apart.", set = "test", int = 2, bond = { tovan = 1 }, to = "a10", after = 1 },
		},
	},
	{
		id = "a10", age = 25, art = "skyc_forge", special = "story",
		title = "Soft Brass",
		back = {
			{ "rub", "Your rubbing proves someone stamped the pin twice." },
			{ "seam", "The soft seam gives the false pin away." },
			{ "dust", "Your dust brings up a second stamp on the pin." },
			{ "sketch", "The little hammer in your sketch matches the false pin." },
		},
		text = "Tovan made false pins to keep a grain store open. He says a bad choice kept a hundred homes fed. He gives you his hammer.",
		choices = {
			{ "Offer repairs under watch", "He stays at the bench and signs every recall.", set = "t_repairs", cha = 3, bond = { tovan = 4 }, to = "a11", after = 1 },
			{ "Turn over the hammer", "The smiths ban him. The wards send for new workers.", set = "t_ban", int = 1, hp = -1, bond = { tovan = -5 }, to = "a11", after = 1 },
		},
	},
	{
		id = "a11", age = 26, art = "skyc_office",
		title = "The Second Seal",
		back = {
			{ "cool", "Your cold sample shows the forge was idle that day." },
			{ "vent", "The chip proves a second furnace made the seal." },
			{ "named", "Tovan asks why you spoke before asking him." },
			{ "test", "A room of workers backs your test." },
		},
		text = "Under the bad stamp is the mark of the ward office. Rusk asks for the pin.",
		choices = {
			{ "Keep it in public view", "You put the pin in a clear case at the well.", set = "glass_case", cha = 2, bond = { rusk = -1 }, to = "a12", after = 1 },
			{ "Trust Rusk with it", "He wraps the pin in a spare page from his book.", set = "spare_page", int = 2, bond = { rusk = 3 }, to = "a12", after = 1 },
		},
	},
	{
		id = "a12", age = 27, art = "skyc_stones", special = "story",
		title = "Blind Landing",
		back = {
			{ "beat", "Your two taps bring Kessa out of the mist." },
			{ "edge", "Kessa follows the dark edges through the mist." },
		},
		text = "A rider misses a pale stone. Kessa wants to tell the ward how she has always crossed by sound. A clerk says it might cost her job.",
		choices = {
			{ "Stand beside her", "She speaks. The riders ask her to teach them.", set = "k_school", cha = 3, bond = { kessa = 4 }, to = "a13", after = 1 },
			{ "Call her unfit", "She loses the job and leaves both gloves on your desk.", set = "rift", int = 1, hp = -1, bond = { kessa = -5 }, to = "a13", after = 1 },
		},
	},
}
