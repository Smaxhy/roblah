--[[
	THE WORLD'S STORY ON THE SERVER (BitLeveling, ORIGINAL GAME CONTENT). WorldStory.install puts
	these on the pack.

	worldEvents (server/WorldEvents.luau): a timed event for EVERYONE on the server at once. It
	shows a banner to every life it reaches (`when`), jumps its opening card (`startEvent`, in
	Events/WS_World.luau) to the front of every playing life's queue, makes the cards that wait on
	it (when.worldEvent) come up for its minutes, and, with `live`, starts a live event of that
	kind in the walked city for everyone in it (server/HunterLive/Events: break, gateStorm,
	crystalRain, redAlarm, worldBoss, patrol), under the world event's own title.

	chronicle (server/City.luau): a deed one player's life did (a result's `chronicle = "<act>"`),
	told to everyone on the server, and heard about in the other players' lives (the ws_chr_ cards:
	when.chronicle). {name} is the player's life's name.
]]

local W = {}

local GATES = { notFlags = { "world_rewritten" }, minYear = 1 }

W.worldEvents = {
	order = { "ws_we_surge", "ws_we_mana_rain", "ws_we_red_night", "ws_we_colossus", "ws_we_great_break", "ws_we_festival", "ws_we_blackout", "ws_we_patrol" },
	ws_we_surge = {
		name = "Gate Surge", headline = "GATES ARE OPENING ALL OVER THE CITY",
		text = "The readers have gone mad. Gates are opening on every block. Every Hunter on the server is needed.",
		endText = "The surge is over. The readers are quiet again.",
		minutes = 6, weight = 3, tone = "danger", when = GATES, startEvent = "ws_we_surge",
		tagWeights = { gate = 2.5, danger = 1.5 },
		live = { kind = "gateStorm", title = "GATE SURGE", sub = "Gates are opening all over the city" },
	},
	ws_we_mana_rain = {
		name = "Mana Rain", headline = "MANA CRYSTALS ARE FALLING FROM THE SKY",
		text = "A Gate burst high over the city, and crystals are coming down like hail. Pick them up before the monsters do.",
		endText = "The mana rain has stopped. The streets glitter for days.",
		minutes = 5, weight = 3, tone = "strange", when = GATES, startEvent = "ws_we_mana_rain",
		tagWeights = { money = 1.5 },
		live = { kind = "crystalRain", title = "MANA RAIN", sub = "Crystals are falling all over the city" },
	},
	ws_we_red_night = {
		name = "Red Night", headline = "A RED GATE HAS OPENED IN THE CITY",
		text = "The sky has gone red over one block. A Red Gate: nobody goes in without a team, and nobody knows what comes out.",
		endText = "The red is gone from the sky. The Red Gate is closed.",
		minutes = 6, weight = 2, tone = "danger", when = GATES, startEvent = "ws_we_red_night",
		tagWeights = { danger = 2 },
		live = { kind = "redAlarm", title = "RED NIGHT", sub = "A Red Gate has opened" },
	},
	ws_we_colossus = {
		name = "The Colossus Walks", headline = "A GIANT IS WALKING INTO THE CITY",
		text = "Something as tall as an office block came out of a Gate by the river and is walking into town. Every Hunter on the server: to the plaza.",
		endText = "The colossus has fallen. The whole city is cheering.",
		minutes = 8, weight = 2, tone = "danger", when = GATES, startEvent = "ws_we_colossus",
		tagWeights = { danger = 2, gate = 1.5 },
		live = { kind = "worldBoss", title = "THE COLOSSUS WALKS", sub = "Every Hunter to the plaza" },
	},
	ws_we_great_break = {
		name = "The Great Break", headline = "A DUNGEON BREAK IN THE CITY",
		text = "A Gate nobody closed in time has broken. Monsters are in the streets, and the street is coming apart.",
		endText = "The Break is closed. The repair crews are out.",
		minutes = 6, weight = 3, tone = "danger", when = GATES, startEvent = "ws_we_great_break",
		tagWeights = { danger = 2 },
		live = { kind = "break", title = "THE GREAT BREAK", sub = "Monsters are in the streets" },
	},
	ws_we_festival = {
		name = "The Hunters' Festival", headline = "THE HUNTERS' FESTIVAL IS ON",
		text = "Stalls, music and fireworks in every square. Hunters sign autographs, children wear paper masks of their heroes.",
		endText = "The festival is over. Somebody is still singing.",
		minutes = 6, weight = 2, tone = "good", startEvent = "ws_we_festival",
		tagWeights = { people = 1.5, fun = 1.5 },
	},
	ws_we_blackout = {
		name = "The Mana Blackout", headline = "THE LIGHTS HAVE GONE OUT ACROSS THE CITY",
		text = "A mana storm has knocked out the power. Phones are dead, readers are dead, and every Gate is a surprise.",
		endText = "The power is back. The city blinks in the light.",
		minutes = 5, weight = 2, tone = "strange", when = GATES, startEvent = "ws_we_blackout",
		tagWeights = { danger = 1.3 },
		live = { kind = "patrol", title = "THE MANA BLACKOUT", sub = "Walk the dark streets and keep people safe" },
	},
	ws_we_patrol = {
		name = "Open Day", headline = "THE ASSOCIATION'S OPEN DAY",
		text = "The Association has opened its doors. Free reader tests, rookie talks, and a walk with the patrols for anyone who wants one.",
		endText = "Open Day is over. Hundreds of children want to be Hunters now.",
		minutes = 5, weight = 2, tone = "good", when = GATES, startEvent = "ws_we_patrol",
		tagWeights = { people = 1.3 },
		live = { kind = "patrol", title = "OPEN DAY", sub = "Walk the city with the patrols" },
	},
}

W.chronicle = {
	ws_isle_freed = { text = "{name} was in the hive the day Saltwind Island was freed.", announce = true, tone = "good" },
	ws_crown_fell = { text = "{name} brought down one of the Old Crowns.", announce = true, tone = "good" },
	ws_abroad_hero = { text = "{name} came home from a disaster abroad, and the other country is cheering.", announce = true, tone = "good" },
	ws_break_held = { text = "{name} held a street in {district} when a Gate broke.", announce = false, tone = "good" },
	ws_rogue_stopped = { text = "{name} faced the rogue Hunter called the Grey Wind, and lived.", announce = true, tone = "good" },
	ws_guild_war = { text = "{name}'s guild won a guild war.", announce = false, tone = "good" },
}

return W
