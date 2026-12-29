--[[
	HUNTER WORK, ON THE LIFE SCREEN (BitLeveling, ORIGINAL GAME CONTENT). What the walked city's
	Hunter work leaves behind in a life: each card needs a flag the live city sets when the
	thing really happened there (server/HunterLive/Missions, Hunts, WorldTravel, Arcs), so none
	of these is ever drawn for a life that didn't do it. Each comes once.

		work_first        the first job finished at the Association's missions board
		work_tier_3       reputation reached Trusted
		work_grade_1      the Field Licence exam passed
		work_sponsored    a sponsor signed
		hunt_joined       fought in a Big Hunt          hunt_top     came first in one
		red_cleared       walked out of a Red Gate
		travel_abroad     travelled to another country
		saltwind_won      was on Saltwind Island the day the queen fell
		invasion_won      held a district against the Old Crowns
		wb_scar           fought a world boss that left its mark on the city

	Nobody under 13 is in any danger here; every name is the game's own.
]]

local function card(id: string, flag: string, title: string, text: string, choices: { any }): any
	return { id = id, title = title, weight = 9, once = true, tags = { "work" }, when = { flags = { flag }, minAge = 13 }, text = text, choices = choices }
end

return {
	card("wk_first_job", "work_first", "The First Pay Slip",
		"A thin envelope from the Association: a pay slip for your first job off the missions board, and a note in pen. \"Good work. There's more where that came from.\"",
		{
			{ label = "Pin it to the wall", result = { charisma = 1, log = "The pay slip is on your wall. Small, but it's the first one." } },
			{ label = "Save every won of it", result = { money = { 1, 2 }, log = "You saved the lot. The next job will add to it." } },
		}),
	card("wk_trusted", "work_tier_3", "People Know Your Name",
		"The clerk at the missions board looks up before you say anything. \"Oh, it's you. I kept two good jobs back.\" Being trusted is a strange new feeling.",
		{
			{ label = "Thank them and take both", result = { money = { 3, 6 }, strength = 1, log = "Two good jobs in one week. The clerk was right about both." } },
			{ label = "Ask them to give one to a new Hunter", result = { charisma = 2, log = "A nervous E-rank got the second job. They found you later to say thanks." } },
		}),
	card("wk_field_licence", "work_grade_1", "The Field Licence",
		"Your new card came in the post: FIELD LICENCE, under your name. Escort crews and mining teams can ask for you now.",
		{
			{ label = "Show your family", result = { charisma = 1, log = "Your family passed the card round the table twice." } },
			{ label = "Go straight back to work", result = { strength = 1, intelligence = 1, log = "You were at the board before it opened the next morning." } },
		}),
	card("wk_sponsor_shoot", "work_sponsored", "The Sponsor's Photo Day",
		"Your sponsor wants photos: you, in your gear, holding their product and smiling. The photographer says \"More heroic!\" for the ninth time.",
		{
			{ label = "Give them the big smile", result = { charisma = 2, money = { 2, 4 }, log = "Your face is on a poster at the station now. Your friends won't let you forget it." } },
			{ label = "Keep it short and get back out", result = { strength = 1, log = "Three photos, one handshake, and back to the streets." } },
		}),
	card("wk_hunt_story", "hunt_joined", "After the Big Hunt",
		"Everyone is still talking about the Big Hunt. A kid on your street acts out the boss coming out of the last Gate, and then acts out you.",
		{
			{ label = "Show them how it really went", result = { charisma = 2, log = "You showed the whole street. The kid plays you better than you do." } },
			{ label = "Say the squads did the hard part", result = { charisma = 1, intelligence = 1, log = "You told them about the squads. The kid wants to join one now." } },
		}),
	card("wk_hunt_top", "hunt_top", "First Pick",
		"The Association gave you first pick of the Big Hunt's finds. A reporter asks how it feels to be at the top of the ranking.",
		{
			{ label = "\"I had a good team.\"", result = { charisma = 2, log = "It was on the evening news. Your old teammates called to tease you." } },
			{ label = "\"Ask me after the next one.\"", result = { strength = 1, charisma = 1, log = "The reporter laughed. So did the people watching at home." } },
		}),
	card("wk_red_out", "red_cleared", "The Gate That Turned Red",
		"You still think about it: the exit closing behind you, the light going red. You walked out anyway. The Association wants your report for new Hunters.",
		{
			{ label = "Write it all down", result = { intelligence = 2, log = "Your report on the Red Gate is handed to every new Hunter now." } },
			{ label = "Tell them in person", result = { charisma = 2, log = "You spoke to a hall of new Hunters. Nobody made a sound." } },
		}),
	card("wk_abroad", "travel_abroad", "Postcards Home",
		"You've seen another country's Gates now, and its food, and its trains. Your family wants to hear everything.",
		{
			{ label = "Send postcards from every city", result = { charisma = 1, log = "The postcards are on your family's fridge, in the order you sent them." } },
			{ label = "Bring back gifts", result = { money = { -2, -1 }, charisma = 2, log = "The gifts cost more than the ticket. Worth it." } },
		}),
	card("wk_saltwind", "saltwind_won", "The Day Saltwind Was Freed",
		"The ferries to Saltwind Island run again. The islanders sent a box to everyone who was there the day the queen fell: dried seaweed, a shell, and a letter from a school.",
		{
			{ label = "Write back to the school", result = { charisma = 2, log = "The school on Saltwind put your letter on its wall." } },
			{ label = "Visit when the ferries run", result = { charisma = 1, strength = 1, log = "You walked the beach again. It's just a beach now. That's the best part." } },
		}),
	card("wk_crowns", "invasion_won", "The District That Held",
		"The district you held against the Old Crowns put up a small sign where the defend point stood. It has the date and the words HELD HERE.",
		{
			{ label = "Go and see it", result = { charisma = 1, strength = 1, log = "Someone had left flowers at the sign. You stood there a while." } },
			{ label = "Let the others have the day", result = { charisma = 2, log = "The squads and the guilds got the cheers. They earned them too." } },
		}),
	card("wk_scar", "wb_scar", "The Mark It Left",
		"Where the world boss fell there's a marker now, and the shops round it have new glass. People touch the marker when they walk past.",
		{
			{ label = "Help with the repairs", result = { strength = 1, charisma = 1, log = "You carried glass and swept for a day. Nobody asked your rank." } },
			{ label = "Give to the repair fund", result = { money = { -3, -1 }, charisma = 2, log = "The fund's board lists your name with a hundred others." } },
		}),
}
