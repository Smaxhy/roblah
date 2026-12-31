--[[
	THE FOUR MONARCHS OF THE HOURLY INVASION (BitLeveling, shared, ORIGINAL): who they are, how they
	look, what they say and what each of their attacks is called. Their bodies are Hunter/MonsterPack's
	("inv_" .. id, two forms each); how an attack works is server/HunterLive/Invasion/Monarch.luau.

	They come in turn, by the hour, so every server in the world fights the same one (Lords.at).

	A Monarch:
		id, name, title        "Corrow", "Monarch of the Last Bell"
		second                 { name, line }: what breaks out of it at half its Health
		color, deep, glow      its light, its dark, and the brightest of it (effects only)
		element                the game's own element its effects and sounds come from
		status                 what its blows leave on you, once it is in its second form
		weapon                 what it fights with, in words
		says                   one short line for each moment
		moves                  name -> { name, tip }: what the bar says when it does that, and what you do about it
		first, last            the moves of its first form and of its second, in the order it knows them (rush and
		                       stamp are in neither: they answer what you do, Monarch.luau)
		waves                  the families that drop out of its Gates
]]

local rgb = Color3.fromRGB

local Lords = {}

Lords.LIST = {
	{
		id = "corrow", name = "Corrow", title = "Monarch of the Last Bell", element = "holy", status = "stun",
		second = { name = "CORROW, THE BELL UNBOUND", line = "The bell breaks. What rang inside it is still ringing." },
		color = rgb(255, 206, 110), deep = rgb(40, 40, 52), glow = rgb(255, 244, 204), -- art: his gold
		weapon = "the tongue of a great bell",
		says = {
			warning = "A bell is ringing over the city. There is no bell in the city.",
			arrival = "One toll for every tower that falls.",
			second = "Now you will hear all of it.",
			won = "The last bell is silent.",
			lost = "The bell stops. Corrow walks back into the sky. He will ring again.",
		},
		moves = {
			toll = { name = "THREE TOLLS", tip = "Step into each ring after it has burst." },
			swing = { name = "THE BELL'S TONGUE", tip = "Get behind him." },
			handbells = { name = "FALLING BELLS", tip = "Keep moving. They ring twice." },
			pulse = { name = "DEEP TOLL", tip = "Close to him it is quiet." },
			rush = { name = "THE RUNNING BELL", tip = "Step out of his path." },
			stamp = { name = "THE HEAVY FOOT", tip = "Out from his feet, then back in." },
			lastbell = { name = "THE LAST BELL", tip = "Run into a blue circle!" },
		},
		first = { "swing", "toll", "handbells" },
		last = { "swing", "toll", "pulse", "handbells", "lastbell" },
		waves = { "undead", "constructs", "demons" },
	},
	{
		id = "isaura", name = "Isaura", title = "Monarch of Glass Rain", element = "frost", status = "chill",
		second = { name = "ISAURA, THE MASK FALLEN", line = "Her mask falls. The rain has a face now." },
		color = rgb(150, 218, 255), deep = rgb(48, 66, 116), glow = rgb(244, 252, 255), -- art: her glass
		weapon = "a spear of glass",
		says = {
			warning = "It has started to rain over the city. The rain rings when it lands.",
			arrival = "Stand still. It hurts less.",
			second = "You looked. Nobody looks at me twice.",
			won = "The rain stops. The sky is just a sky.",
			lost = "The glass rises back into the cloud, and Isaura with it.",
		},
		moves = {
			rain = { name = "GLASS RAIN", tip = "Watch the ground. Walk between the drops." },
			lance = { name = "LONG SPEAR", tip = "Step to the side, not back." },
			panes = { name = "WALLS OF GLASS", tip = "Stand in a square between the lines." },
			wheel = { name = "THE WHEEL", tip = "Turn with it. Don't let a blade catch you." },
			rush = { name = "THE SPLINTER", tip = "Step out of her path." },
			stamp = { name = "THE FLOOR BREAKS", tip = "Out from her feet, then back in." },
			shatter = { name = "THE SKY SHATTERS", tip = "Run into a blue circle!" },
		},
		first = { "lance", "rain", "panes" },
		last = { "lance", "rain", "wheel", "panes", "shatter" },
		waves = { "ice_elves", "wolves", "giants" },
	},
	{
		id = "marrowen", name = "Marrowen", title = "Monarch of the Red Harvest", element = "fire", status = "weaken",
		second = { name = "MARROWEN, THE FIELD ITSELF", line = "The coat falls open. The harvest stands up." },
		color = rgb(255, 92, 100), deep = rgb(74, 48, 48), glow = rgb(255, 214, 200), -- art: her red
		weapon = "a scythe as long as a bus",
		says = {
			warning = "Red grass is growing between the stones. Nobody planted it.",
			arrival = "Tall. Good. Easy to cut.",
			second = "Every field is mine in the end.",
			won = "The red grass is gone. The street is a street.",
			lost = "Marrowen shoulders her scythe. There is always another season.",
		},
		moves = {
			reap = { name = "THE REAPING", tip = "Run in close. The blade passes over you." },
			halves = { name = "LEFT, THEN RIGHT", tip = "Stand on the side she cut first." },
			seeds = { name = "RED SEEDS", tip = "They burst in the order they were planted." },
			rows = { name = "ROW BY ROW", tip = "Step into a row she has just cut." },
			rush = { name = "THE LONG CUT", tip = "Step out of her path." },
			stamp = { name = "THE FIELD TRAMPLED", tip = "Out from her feet, then back in." },
			harvest = { name = "THE LAST HARVEST", tip = "Run into a blue circle!" },
		},
		first = { "halves", "seeds", "reap" },
		last = { "halves", "rows", "seeds", "reap", "harvest" },
		waves = { "plants", "spiders", "demons" },
	},
	{
		id = "saverne", name = "Saverne", title = "Monarch of the Drowned Crown", element = "water", status = "poison",
		second = { name = "SAVERNE, THE SEA ABOVE", line = "The bronze splits. There is only water in it." },
		color = rgb(110, 226, 212), deep = rgb(34, 66, 82), glow = rgb(224, 252, 250), -- art: his deep water
		weapon = "the anchor that took him down",
		says = {
			warning = "The drains are running backwards. The air smells of salt.",
			arrival = "Your city is lower than you think.",
			second = "Breathe in.",
			won = "The water goes down the drains. It leaves one bronze coin.",
			lost = "The tide goes out, and Saverne goes with it.",
		},
		moves = {
			anchor = { name = "THE ANCHOR", tip = "Leave the circle, then leave the chain." },
			tide = { name = "THE TIDE", tip = "Run into the wave's gap." },
			whirl = { name = "THE WHIRLPOOL", tip = "First in close to him, then out." },
			geysers = { name = "THE STREET BOILS", tip = "Keep moving. They follow you." },
			rush = { name = "THE BREAKER", tip = "Step out of his path." },
			stamp = { name = "THE DEEP STEP", tip = "Out from his feet, then back in." },
			flood = { name = "THE SEA ABOVE", tip = "Run into a blue circle!" },
		},
		first = { "anchor", "tide", "geysers" },
		last = { "anchor", "whirl", "tide", "geysers", "flood" },
		waves = { "lizardfolk", "hermits", "shellbacks" },
	},
}
Lords.byId = {} :: { [string]: any }
for i, l in Lords.LIST do
	l.index = i
	l.look = "inv_" .. l.id
	Lords.byId[l.id] = l
end

-- whose hour it is (UTC seconds of the start): the same one on every server
function Lords.at(start: number): any
	return Lords.LIST[math.floor(start / 3600) % #Lords.LIST + 1]
end

return Lords
