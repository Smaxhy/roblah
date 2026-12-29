--[[
	THE WORLD'S STORY: SALTWIND ISLAND (BitLeveling, ORIGINAL GAME CONTENT). An arc of this
	game's own, over four years: a Gate breaks open on an island off the coast and a swarm of
	glass-winged wasps cuts it off. Canon's own island raid is only ever on the news; this is not
	it, and nothing here is a canon place, monster or person.

	WorldStory.luau deals it RARELY (about one life in four: islands are for one special event, never at
	random) and queues each stage. A life it doesn't come to only hears of it on the news.
		ws_salt_1 / _2 / _3        the three signs, a year apart: a rumour, the news, someone you know goes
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
local DARK = "At 3 a.m. a girl whispers over the radio. ‘I’m Min. Our teacher’s gone to get help. I’ve counted thirty of us on the school roof. Does anybody see my torch?’\n\n{firstSignal} Glasswing wasps have grounded the boats. "

local events = {
	{
		id = "ws_isle_dark_h", title = "Saltwind Island Goes Dark{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "danger", "gate" }, art = "hunter_riverside",
		text = DARK .. "The dispatcher hands you the radio. ‘Tell them who’s coming.’",
		when = { form = K.HUNTERS, flags = { "licensed" }, minAge = 16, notFlags = { "ws_isle_on", "world_rewritten" } },
		choices = {
			{ label = "“Keep the light on. I’m coming.”", hint = "Join the rescue. Sail now and fight at your rank.",
				result = { setFlags = { "ws_isle_on", "ws_isle_in" }, willpower = 2, log = "The dispatcher gives you the last seat. A small voice on the radio asks, ‘Can you see us yet?’" } },
			{ label = "Give to the relief fund", hint = "Boats, food and blankets for the islanders.",
				result = { setFlags = { "ws_isle_on", "ws_isle_gave" }, money = { -6, -2 }, charisma = 1, log = "You gave what you could. The fund bought a boat and named it after nobody in particular." } },
			{ label = "Stay on shore and monitor the radio", result = { setFlags = { "ws_isle_on" }, log = "The rescue teams sailed. At the harbour, you heard two captains using the same call sign." } },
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
			{ label = "Watch the news", result = { setFlags = { "ws_isle_on" }, log = "You went to meet the ferry. The arrivals board listed it twice." } },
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

-- THE SIGNS, a year apart, before the island goes dark: a rumour, the news, and someone you know.
-- (never drawn at random: WorldStory queues them, only in a life the arc is coming to)
local function sign(n: number, art: string, title: string, text: string, choices: { any })
	table.insert(events, {
		id = "ws_salt_" .. n, title = title .. "{nc}", text = text, weight = 0, once = true, takesSlot = true,
		tags = { "strange" }, art = art, when = { minAge = 13, minYear = 1, notFlags = { "ws_isle_on", "world_rewritten" } }, choices = choices,
	})
end
sign(1, "market", "Glass in the Net", "The fish stall has a sign up: NO CRAB. 'It's the boats from Saltwind,' says the fishwife. 'They pull the nets up, and they're full of this.' She puts something in your hand. It's a wing, as long as your arm. It's made of glass.", {
	{ label = "Buy it", result = { setFlags = { "ws_salt_1", "ws_salt_wing" }, luck = 1, page = "You bought a glass wing at the fish stall. It came from Saltwind.", log = "It hums on the shelf when the wind's from the sea. You turned it to face the wall." } },
	{ label = "Ask the fishwife what it is", result = { setFlags = { "ws_salt_1" }, intelligence = 1, page = "Somebody showed you a glass wing out of a Saltwind net.", log = "'My cousin says there's a nest,' she said. 'My cousin says a lot of things.' She wrapped it in newspaper, twice." } },
})
sign(2, "home", "And Now the Weather", "It's at the very end of the news, after the football. The lighthouse on Saltwind has been switching itself on in the daytime. An engineer has been sent. The newsreader smiles. Behind her, in the picture, the light is going: three, and then nothing. Three, and then nothing.", {
	{ label = "Write the pattern down", result = { setFlags = { "ws_salt_2", "ws_salt_code" }, intelligence = 1, page = "You wrote down how the lighthouse on Saltwind was flashing.", log = "Three, and nothing. Three, zero. You didn't know what it meant. You kept the bit of paper." } },
	{ label = "Turn it off", result = { setFlags = { "ws_salt_2" }, sanity = 1, page = "The lighthouse on Saltwind was in the news. You turned it off.", log = "The room was dark, and very quiet. You counted, without meaning to. Three, and then nothing." } },
})
sign(3, "bus", "Three Months' Work", "{lsPal} has got a job on the Saltwind ferry. Tickets and ropes, till the end of the season. They've bought a hat for it. 'It's only three months,' they say, on the coach step. 'What could happen? It's an ISLAND.'", {
	{ label = "Give them your whistle", result = { setFlags = { "ws_salt_3", "ws_salt_whistle" }, charisma = 1, person = { role = "pal", bond = 8 }, page = "{lsPal} went to work on the Saltwind ferry. You gave them a whistle.", log = "'You're so odd,' said {lsPal}, and hung it round their neck. You watched the hat all the way to the corner." } },
	{ label = "'Don't go. I've a bad feeling.'", result = { setFlags = { "ws_salt_3" }, willpower = 1, sanity = -2, person = { role = "pal", bond = 2 }, page = "You asked {lsPal} not to go to Saltwind. They went.", log = "'You had one of those about the soup,' said {lsPal}. They hugged you, though. They held on for a bit longer than usual." } },
})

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
			{ label = "Turn back", hint = "Not everyone who signs up gets off the boat.", result = { setFlags = { "ws_isle_out" }, log = "Back at the harbour, a second boat arrives. Its hull has your boat’s number." } },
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

-- Resolve the emergency through a fight or a clue. Both routes work without a party.
do
    local function scene(id,title,text,choices,form)
        table.insert(events,{
            id="ws_isle_"..id,title=title.."{nc}",text=text,weight=0,once=true,takesSlot=true,
            tags={"danger"},art="hunter_riverside",
            when={flags={"ws_isle_on"},notFlags=NOT,form=form},choices=choices,
        })
    end
    for n,clue in {"The real captain lost her bell. Only the copy can ring.","The captain broke her horn in the storm. Only the copy can blow it."} do
        local answers={}
        for i,label in {"Board the ferry blowing its horn","Board the ferry ringing its bell"} do
            local correct=n==i
            table.insert(answers,{label=label,result={
                setFlags={if correct then "ws_isle_lock" else "ws_isle_trap"},
                log=if correct then "You catch the rope. Thirty kids pile onto the quay. The other ship opens its mouth." else "Your boot sinks into the deck. Teeth snap shut around the pier. The real ferry is still out there.",
            }})
        end
        scene("signal"..n,"Undertow","Min is counting heads. ‘Twenty-nine. Wait. I’m thirty!’ Two ferries emerge from the fog, both carrying the same children. The captain says, ‘It copies a sound once it hears it. Listen for something that can’t be there.’\n\n"..clue,answers)
    end
    for r=0,6 do
        local l=if r==0 then "aid" else C.LETTER[r]
        for _,safe in {true,false} do
            local actions={}
            if r>0 then
                table.insert(actions,{
                    label="Fight the Bell Eater",hint="Enter the final Gate. Win for guaranteed gear and a relic.",
                    go=true,battle="ws_breaker_"..l,halls={"halls_"..l},stageName="Ticket hall at low tide",story="ws_breaker",
                    clash=C.monster(r,if safe then 1.05 else 1.19,"The Bell Eater"),
                    win={setFlags={"ws_isle_sealed","ws_isle_champion"},money=C.share(r,1.25),loot={rank=math.min(6,r+1),chance=1,minStars=3,shinyBoost=12},addTrait="relic_ws_breaker",log="You cut the second ferry open. A phone falls out. The screen shows a call from you, dated years from today."},
                    lose={setFlags={"ws_isle_blackout"},vitality=C.HURT(r,.65),log="The creature swallows the pier. You drag a life raft ashore. A phone inside rings with your own voice.",cause="Lost fighting The Bell Eater"},
                    fled={setFlags={"ws_isle_blackout"},log="The creature swallows the pier. You drag a life raft ashore. A phone inside rings with your own voice."}
                })
            end
            if safe then
                table.insert(actions,{label="Signal the tugboats to tow the copy out",hint="Your clue unlocked a safe way to stop it.",result={
                    setFlags={"ws_isle_sealed"},charisma=4,log="The empty ship follows the tug. The captain cuts the rope over the reef. Glass shatters."
                }})
            else
                table.insert(actions,{label="Swim a rope to the real ferry",hint="Risk a rescue before time runs out.",
                    clash=C.talk("vitality",7,"the last ten seconds"),
                    win={setFlags={"ws_isle_sealed"},willpower=4,log="The rope holds. The final passenger climbs into your arms."},
                    lose={setFlags={"ws_isle_blackout"},sanity=-4,log="The creature swallows the pier. You drag a life raft ashore. A phone inside rings with your own voice."}})
            end
            table.insert(actions,{label="Launch the rafts and abandon the pier",hint="Escape now. The damage will stay.",result={setFlags={"ws_isle_blackout"},log="The creature swallows the pier. You drag a life raft ashore. A phone inside rings with your own voice."}})
            scene((if safe then "hunt_" else "risk_")..l,"The Bell Eater",(if safe then "You catch the rope. Thirty kids pile onto the quay. The other ship opens its mouth." else "Your boot sinks into the deck. Teeth snap shut around the pier. The real ferry is still out there.").."\n\nThe Bell Eater has swallowed the brass bells from the old rescue line. Each held a message in mana stone. Now the monster can make anything it heard appear on the water. Its next sound is a wave.",actions,if r>0 then "hunter_"..l else nil)
        end
    end
    scene("reward","Channel 30","Min hands you a radio. ‘If you ever hear two of me, ask for our number.’ Thirty children shout it together. The second ferry sinks.\n\nChoose one keepsake for this life.",{
        {label="Pilot’s compass",hint="Live skill cooldowns drop by 6%.",result={setFlags={"ws_isle_end","ws_compass"},log="Pilot’s compass equipped. Live skill cooldowns drop by 6%."}},
        {label="Rescue jacket",hint="Take 6% less damage in live combat.",result={setFlags={"ws_isle_end","ws_jacket"},log="Rescue jacket equipped. Take 6% less damage in live combat."}},
    })
    scene("aftermath","A harbour without a pier","Your raft makes land. Searchlights keep sweeping the water. A voice on the emergency radio whispers, ‘Remember this channel. Thirty.’",{
        {label="Build a rescue station",result={setFlags={"ws_isle_end","ws_isle_rebuilt"},charisma=3,log="The school gives you a spare radio tuned to channel thirty."}},
        {label="Keep watch through the night",result={setFlags={"ws_isle_end"},willpower=3,log="You mark the names on every empty raft."}},
    })
end

return events
