--[[
	THE WORLD'S STORY: SALTWIND ISLAND (BitLeveling, ORIGINAL GAME CONTENT). An arc of this
	game's own, over four years: a Gate breaks open on an island off the coast and a swarm of
	glass-winged wasps cuts it off. Canon's own island raid is only ever on the news; this is not
	it, and nothing here is a canon place, monster or person.

	WorldStory.luau deals it (about half of lives) and queues each stage a year after the last:
		ws_isle_dark_h / _c        the island goes dark: sign up, give, or stay out of it
		ws_isle_land_<rank>        the landing: the beach (a walked Gate: ws_isle_beach), or the
		                           boats, or turning back
		ws_isle_heart_<rank>       the hive: the Glasswing Queen (a walked Gate: ws_isle_hive), or
		                           getting the islanders out. The Queen's spoils are the arc's
		                           rare loot: an arm a rank up, three stars, the top grade, and the Glass
		                           Crown (a relic)
		ws_isle_after_won / _help / _none   the island a year on, by what you did
	{nc} says "(non-canon)" on the kept world line after the war year.
]]

local C = require(script.Parent:WaitForChild("Chapter_Kit"))
local K = require(script.Parent:WaitForChild("Npc_Kit"))

local NOT = { "world_rewritten" }
local DARK = "Word comes in the middle of the night. A Gate broke open on Saltwind Island, an hour out past the harbour, and a swarm of wasps with wings like broken glass poured out of it. The ferries have stopped. The island's phones have stopped. "

local events = {
	{
		id = "ws_isle_dark_h", title = "Saltwind Island Goes Dark{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "danger", "gate" }, art = "hunter_riverside",
		text = DARK .. "The Association is calling every licensed Hunter who will go. The relief force sails in the spring.",
		when = { form = K.HUNTERS, flags = { "licensed" }, minAge = 16, notFlags = { "ws_isle_on", "world_rewritten" } },
		choices = {
			{ label = "Sign up for the relief force", hint = "In the spring you sail, sent where your rank fits.",
				result = { setFlags = { "ws_isle_on", "ws_isle_in" }, willpower = 2, log = "You signed your name on the Association's list. The clerk didn't look up. \"Boats leave in the spring,\" she said. \"Train till then.\"" } },
			{ label = "Give to the relief fund", hint = "Boats, food and blankets for the islanders.",
				result = { setFlags = { "ws_isle_on", "ws_isle_gave" }, money = { -6, -2 }, charisma = 1, log = "You gave what you could. The fund bought a boat and named it after nobody in particular." } },
			{ label = "Stay out of it", result = { setFlags = { "ws_isle_on" }, log = "You turned the news off. You turned it back on an hour later." } },
		},
	},
	{
		id = "ws_isle_dark_c", title = "Saltwind Island Goes Dark{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "danger", "gate" }, art = "home",
		text = DARK .. "On the news, a girl from the island holds up a sign to a helicopter: WE ARE STILL HERE.",
		when = { minAge = 8, notFlags = { "ws_isle_on", "world_rewritten" } },
		choices = {
			{ label = "Collect blankets for the island", result = { setFlags = { "ws_isle_on", "ws_isle_gave" }, charisma = 2, log = "You went door to door with a shopping trolley. It was full by dinner." } },
			{ label = "Help at the harbour", clash = C.talk("vitality", 5, "the long day at the harbour"),
				win = { setFlags = { "ws_isle_on", "ws_isle_gave" }, vitality = 1, willpower = 1, log = "You loaded boxes onto the relief boats until it got dark." },
				lose = { setFlags = { "ws_isle_on" }, sanity = -2, log = "You were sent home after an hour. Too many helpers, the man said. You cried on the bus a bit." } },
			{ label = "Watch the news", result = { setFlags = { "ws_isle_on" }, log = "You watched the sign on the news over and over. WE ARE STILL HERE." } },
		},
	},
	{
		id = "ws_isle_after_won", title = "Saltwind Opens Again{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "people" }, art = "hunter_riverside",
		text = "A year on, the first ferry sails to Saltwind with a band playing on deck. The islanders have painted the lighthouse gold. At the harbour there's a plaque with the names of the Hunters who went into the hive and carried people out of it. Yours is on it.",
		when = { flags = { "ws_isle_on" }, notFlags = NOT },
		choices = {
			{ label = "Ride the first ferry", result = { charisma = 3, sanity = 6, log = "A little boy on the dock held up the same sign: WE ARE STILL HERE. Then he turned it round. THANK YOU." } },
			{ label = "Stay home: the plaque is enough", result = { willpower = 3, log = "You saw it on the news. You touched the screen where your name was." } },
			{ label = "Give the island your share", result = { money = { -20, -6 }, charisma = 4, setFlags = { "ws_isle_gift" }, log = "The new school on Saltwind has a library now. They didn't ask whose money it was. You didn't tell them." } },
		},
	},
	{
		id = "ws_isle_after_help", title = "Saltwind Opens Again{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "people" }, art = "home",
		text = "The strike teams closed the hive on Saltwind in the end. A year on, the ferries are running and the lighthouse is painted gold. A letter comes from the island school: a drawing of a boat, and THANK YOU in big wobbly letters.",
		when = { flags = { "ws_isle_on" }, notFlags = NOT },
		choices = {
			{ label = "Pin it to the wall", result = { sanity = 5, log = "It's still there. The boat is purple. Boats aren't purple. It's perfect." } },
			{ label = "Visit the island", result = { money = { -2, -1 }, charisma = 2, sanity = 3, log = "The islanders made you eat three dinners. The wasp glass glitters in every window like luck." } },
		},
	},
	{
		id = "ws_isle_after_none", title = "Saltwind, Years Later{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "people" }, art = "market",
		text = "The national strike teams closed the hive on Saltwind Island in the end. The island is open again. Every shop sells little charms of wasp glass for luck, and the islanders tell visitors about the Hunters who came.",
		when = { flags = { "ws_isle_on" }, notFlags = NOT },
		choices = {
			{ label = "Buy a glass charm", result = { money = { -1, 0 }, luck = 1, log = "It catches the light in a way glass shouldn't." } },
			{ label = "Wish you'd gone", result = { willpower = 2, log = "Next time, you tell yourself. If there is a next time." } },
		},
	},
}

-- the two raids, at every rank
for r = 1, 6 do
	local l = C.LETTER[r]
	local when = { form = "hunter_" .. l, flags = { "licensed", "ws_isle_in" }, notFlags = NOT }
	table.insert(events, {
		id = "ws_isle_land_" .. l, title = "The Landing on Saltwind{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "danger", "gate" }, art = "hunter_riverside",
		text = "Spring. Forty boats leave the harbour at dawn. The island comes out of the mist: the white lighthouse, the town on the hill, and over all of it a glitter like broken glass. That's them. The Association has split the Hunters by rank, and yours has a part of the beach to take.",
		when = when,
		choices = {
			{ label = "Take the beach", hint = "A walked Gate: the sand, the cliff path, and the Glasswing Knight on the lighthouse steps.",
				go = true, halls = { "halls_" .. l, "halls_" .. l }, battle = "ws_isle_knight_" .. l, stageName = "Glasswing drones", story = "ws_isle_beach",
				clash = C.monster(r, 1.0, "The Glasswing swarm"),
				win = { money = C.share(r, 0.6), setFlags = { "ws_isle_beach" }, loot = { rank = r, chance = 0.75 }, log = "The beach is yours. The lighthouse keeper came down the steps with a kettle and cried into it." },
				lose = { vitality = C.HURT(r, 0.7), setFlags = { "ws_isle_landed" }, log = "You went down on the sand. The second wave carried you back to the boats.", cause = "Killed on the beach of Saltwind Island" },
				fled = { setFlags = { "ws_isle_landed" }, log = "You pulled back to the water when it turned. The second wave took the beach." } },
			{ label = "Hold the boats", hint = "Keep the swarm off the boats while the families get on.",
				clash = C.check("vitality", r, r * 3, "the swarm over the boats"),
				win = { money = C.share(r, 0.3), setFlags = { "ws_isle_boats" }, charisma = 2, log = "Boat after boat filled up and pulled away. Not one of them was touched." },
				lose = { vitality = C.HURT(r, 0.45), setFlags = { "ws_isle_landed" }, log = "The swarm came down on the boats. You held as long as you could.", cause = "Killed holding the boats at Saltwind Island" } },
			{ label = "Turn back", hint = "Not everyone who signs up gets off the boat.", result = { setFlags = { "ws_isle_out" }, log = "You stayed on the boat. Nobody said anything. That was worse." } },
		},
	})
	table.insert(events, {
		id = "ws_isle_heart_" .. l, title = "The Hive Heart{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "danger", "gate" }, art = "gate_cave",
		text = "The beach is held, and the town on the hill is waking up one house at a time. But the island still hums from the old quarry at its top, where the Gate broke. The hive is in there. So is the Queen. The strike teams go in at dawn, and some people from the town are still inside.",
		when = when,
		choices = {
			{ label = "Go into the hive", hint = "A walked Gate: the paper halls, the brood rooms, and the Glasswing Queen. What she leaves is worth a fortune.",
				go = true, halls = { "halls_" .. l, "halls_" .. l }, battle = "ws_isle_queen_" .. l, stageName = "The Glasswing brood", story = "ws_isle_hive",
				clash = C.monster(r, 1.1, "The Glasswing Queen"),
				win = { money = C.share(r, 1.2), setFlags = { "ws_isle_won" }, addTrait = "relic_ws_glass_crown", loot = { rank = math.min(6, r + 1), chance = 1, minStars = 3, shinyBoost = 10 }, chronicle = "ws_isle_freed", log = "The Queen fell, and the humming stopped all over the island at once. In the quiet, you found her crown of glass." },
				lose = { vitality = C.HURT(r, 1.0), setFlags = { "ws_isle_fought" }, log = "The hive nearly kept you. The strike team carried you out and finished it.", cause = "Killed in the hive on Saltwind Island" },
				fled = { setFlags = { "ws_isle_fought" }, log = "You got out with two others when it turned. The strike team finished it." } },
			{ label = "Get the islanders out", hint = "Some of the town are still in the hive's edge. Somebody has to carry them.",
				clash = C.check("willpower", r, r * 3, "the long night at the hive's edge"),
				win = { money = C.share(r, 0.4), setFlags = { "ws_isle_saved" }, charisma = 3, log = "You carried the last of them out at dawn: a grandmother, still holding her handbag." },
				lose = { vitality = C.HURT(r, 0.55), log = "The brood found you at the edge. You got some of them out. Not all.", cause = "Killed at the edge of the hive on Saltwind Island" } },
			{ label = "Leave it to the strike teams", result = { log = "You stayed on the beach with the boats. The strike teams went in without you." } },
		},
	})
end

return events
