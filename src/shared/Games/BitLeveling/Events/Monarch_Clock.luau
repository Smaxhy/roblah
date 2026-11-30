--[[
	THE REIGN'S CLOCK (NON-CANON). Once a year after a dead Monarch's crown is taken
	(Saga_Monarch.luau: fate_monarch_<key>, sgm_crowned), one quiet line of the reign's chronicle,
	and the year it is: mr_y1 in the first year after the crown, mr_y2 the next, up to mr_y24.

	The authorities (MonarchSkills.luau) are learned by these years: a Monarch's eighteen come
	one path at a time over sixteen years. The clock stops when the power is given back
	(mr_reign_over, Monarch_Reign.luau's last card).

	Each is a milestone (`always`, `once`): it comes in its year whatever else the year brings,
	and only once. No choices; nothing in it but the year and the line.
]]

local YEARS = 24

-- what each year of each reign is like, one line a year (the first twelve are the Monarch's
-- own; after that the late years, with the Monarch's name in them)
local LINES = {
	rakan = {
		"The first winter. You can hear heartbeats through walls now, and you've learned not to listen.",
		"A dire wolf sleeps across your doorway every night. The postman has learned to whistle first.",
		"You ran from one end of the country to the other on a Sunday, for no reason. You weren't tired.",
		"No beast Gate within a day's run of you has broken this year. The Association doesn't know why. You do.",
		"You caught yourself sniffing the air at a job interview. You got the job.",
		"Children in your street have started leaving out bowls of water for the wolves. The wolves drink politely.",
		"The packs in the mountain Gates wait at the entrances for you now, every full moon.",
		"You can't remember the last time you were afraid of anything. You're trying to decide if that's good.",
		"A great cat from an S-rank Gate brought you a mana crystal the size of a fist, and laid it at your feet.",
		"Ten years. The hunger and you have an understanding, most days.",
		"You've stopped flinching at your own reflection's eyes. They're gold now, all the time.",
		"The packs howl on your birthday, in every forest Gate in the world. Nobody else knows what it means.",
	},
	sillad = {
		"The first winter. Snow falls on your balcony and nowhere else on the street.",
		"You haven't needed a coat in a year. You wear one anyway, so people don't stare.",
		"Every frozen Gate in the region has gone silent. Not empty: waiting.",
		"Your breath doesn't fog. You've learned to breathe out through a scarf.",
		"An ice elf left a carved snowflake on your windowsill. It hasn't melted. It won't.",
		"You stopped having nightmares. You stopped having dreams. The nights are very calm.",
		"The Snow Folk sing at the mouths of their Gates on the longest night of the year. You go and listen.",
		"Your tea goes cold the moment you pick it up. You've learned to drink it fast.",
		"A heatwave stopped at the edge of your district, as if it had hit a wall.",
		"Ten years. The cold is very patient, and so, you're learning, are you.",
		"You laughed at a joke today and meant it. You wrote down the date.",
		"Frost forms in the shape of your name on every frozen Gate in the world, once a year. Nobody else can read it.",
	},
	querehsha = {
		"The first winter. Moths gather on your window every night, and leave at dawn, in order.",
		"The hum never really stops now. You've learned to think around it, like music in a café.",
		"Every nest Gate in the region has gone quiet. Their swarms wait for you at the edges.",
		"A beetle has lived in your coat pocket all year. You've named it. It seems to approve.",
		"You knew a gas leak was coming two streets away before anyone smelled it. The ants told you.",
		"You haven't felt lonely in three years. You've started to wonder what that costs.",
		"The swarms in the deep nests build something new every spring, in your honour, out of mana. It's beautiful.",
		"You can count every insect in a room without looking. You do it without meaning to.",
		"Your garden is the only one in the city with no pests at all. The neighbours want your secret.",
		"Ten years. The hive and you agree about most things now. You check, every so often, that you're still allowed to disagree.",
		"You sat alone in silence for a whole hour today. It was strange and lovely.",
		"Every swarm behind every Gate in the world goes still for one minute on the day you took the crown.",
	},
	legia = {
		"The first winter. You've grown a hand's width. Your doctor has stopped asking questions.",
		"The ground hums under your feet when you walk barefoot. It feels like being recognised.",
		"Every deep Gate in the region has gone still. The giants behind them wait.",
		"You bought a bigger bed. Then a bigger door. Then a ground-floor flat.",
		"A seismograph two cities away twitches every time you sit down hard. Somebody has noticed the pattern.",
		"A giant from an S-rank Gate left a stone at your door, smooth and warm, the size of a car.",
		"You can hear how old a stone is by touching it. Most of them are very old and very bored.",
		"You forgot a friend's birthday. Then their name. Then you remembered both, and called them, and stayed on the phone for an hour.",
		"The ground in your district hasn't shaken in years, even when the rest of the city does.",
		"Ten years. The power is very old and very large, and some days you still feel the right size.",
		"You held a newborn today, very carefully, and it fell asleep on you. You didn't move for two hours.",
		"Every giant behind every Gate in the world stands up at once on the day you took the crown, and sits down again.",
	},
	tarnak = {
		"The first winter. You don't feel the cold. You don't feel much. You've started noticing that.",
		"You go through a chair a month. The furniture shop gives you a discount now.",
		"Every war band Gate in the region has gone quiet. Their hordes wait in ranks.",
		"A high orc chief brought you its axe, broken over its own knee, and knelt. You didn't know what to do, so you thanked it.",
		"Your skin has been grey at the wrists for years. You wear long sleeves in summer.",
		"The horde marches in step in its quarry every morning. You can hear the drums from your kitchen.",
		"A hug reached you today, all the way through. You stood there a long time afterwards.",
		"Bullets, claws, falling masonry: you've stopped counting what's bounced off you.",
		"The orcs in the deep Gates have started carving your face on their shields. It's not a good likeness.",
		"Ten years. The iron and you have an understanding: it keeps you safe, and you keep the parts of you it can't reach.",
		"You held a soap bubble without popping it. You're getting better at soft things.",
		"Every horde behind every Gate in the world beats its drums once on the day you took the crown.",
	},
}
local LATE = {
	"Year after year, the reign of %s goes on, and most of the world never knows it's there.",
	"Another year as %s. The Gates near you stay shut. People don't know why they sleep so well.",
	"The power of %s is quieter than it used to be, or you're louder. Hard to tell.",
	"You've been %s longer than some of your neighbours have been alive.",
	"The far side of every Gate still calls you home, every night, very politely. You still say no.",
	"Another year. You've outlived most of what the crown promised and most of what it threatened.",
	"Some mornings you forget, for a minute, that you're %s. Those are good mornings.",
	"The reign of %s, year after year: no war, no throne, just a long life with something enormous inside it.",
	"Your kind still kneel when you pass their Gates. You still tell them to get up.",
	"You've stopped counting the years of the reign. The power hasn't.",
	"The world has changed around you a great deal. %s hasn't. You have, a little.",
	"Another year as %s, and the people who matter still know your name, and you still know theirs.",
}
local NAMES = {
	rakan = "the Monarch of Fangs",
	sillad = "the Frost Monarch",
	querehsha = "the Monarch of Plagues",
	legia = "the Monarch of the Beginning",
	tarnak = "the Monarch of Iron Body",
}
local TITLES = {
	rakan = "the Reign of Fangs",
	sillad = "the Reign of Frost",
	querehsha = "the Reign of the Hive",
	legia = "the Reign of the Beginning",
	tarnak = "the Reign of Iron",
}
local ORDINAL = { "First", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh", "Eighth", "Ninth", "Tenth", "Eleventh", "Twelfth" }

local cards = {}
for _, key in { "rakan", "sillad", "querehsha", "legia", "tarnak" } do
	for n = 1, YEARS do
		local line = LINES[key][n]
		if not line then
			line = string.format(LATE[(n - #LINES[key] - 1) % #LATE + 1], NAMES[key])
		end
		local need = { "fate_monarch_" .. key, "sgm_crowned" }
		if n > 1 then
			table.insert(need, "mr_y" .. (n - 1))
		end
		table.insert(cards, {
			id = string.format("mr_clock_%s_%02d", key, n),
			title = if ORDINAL[n] then string.format("%s Year of %s", ORDINAL[n], TITLES[key]) else string.format("Year %d of %s", n, TITLES[key]),
			text = line .. " (non-canon)",
			always = true,
			once = true,
			weight = 1,
			tags = { "strange" },
			when = { minAge = 18, flags = need, notFlags = { "mr_y" .. n, "mr_reign_over", "world_rewritten" } },
			result = { setFlags = { "mr_y" .. n }, log = string.format("(non-canon) %d %s since you took the crown.", n, if n == 1 then "year" else "years") },
		})
	end
end

return cards
