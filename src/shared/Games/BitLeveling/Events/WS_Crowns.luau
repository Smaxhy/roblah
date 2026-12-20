--[[
	THE WORLD'S STORY: THE OLD CROWNS (BitLeveling, ORIGINAL GAME CONTENT). An arc of this game's
	own, over four years: three crowned kings and queens from a world beyond the Gates come to
	take this one. Canon's own war is only ever on the news; the Old Crowns are not canon's, and
	nothing here is a canon place, monster or person.

		Ismaer, the Drowned Queen     brings the sea up the streets of the harbour cities
		Dolgrim, the Stone King       digs the mountain towns out from under themselves
		Ysolde, the Thorn Mother      turns whole towns into forest

	WorldStory.luau deals it (about half of lives) and queues each stage a year after the last:
		ws_crown_omen_h / _c       three crowns of light in the sky: report in, or get ready
		ws_crown_herald_<rank>     the herald's camp in the park (a walked Gate: ws_crown_vanguard)
		ws_crown_war_<rank>        a front of your choice, and the Crown at the end of it (a walked
		                           Gate each: ws_crown_tide, _stone, _thorn). A Crown's spoils are
		                           the arc's rare loot: an arm a rank up, three stars, the top grade, and a
		                           Shard of an Old Crown (a relic). Or hold a shelter at home.
		ws_crown_war_all           the war for everyone else
		ws_crown_after_won / ws_crown_after   when the lights in the sky went out
	{nc} says "(non-canon)" on the kept world line after the war year.
]]

local C = require(script.Parent:WaitForChild("Chapter_Kit"))
local K = require(script.Parent:WaitForChild("Npc_Kit"))

local NOT = { "world_rewritten" }
local OMEN = "Your phone rings. The caller is you. ‘Look up. When the light over the sea goes out, run.’ Three crowns burn above Seoul. The harbour goes dark.\n\n{network} The Association is evacuating the coast."

local events = {
	{
		id = "ws_crown_omen_h", title = "Crowns in the Sky{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "strange", "gate" }, art = "night", text = OMEN,
		when = { form = K.HUNTERS, flags = { "licensed" }, minAge = 16, notFlags = { "ws_crown_on", "world_rewritten" } },
		choices = {
			{ label = "Report to the Association", hint = "Whatever is coming, they'll want every Hunter.",
				result = { setFlags = { "ws_crown_on", "ws_crown_in" }, willpower = 2, log = "The queue at the Association went round the block. Everyone had heard the voice. Nobody said so out loud." } },
			{ label = "Get your family ready", result = { setFlags = { "ws_crown_on", "ws_crown_ready" }, intelligence = 1, log = "Water, rice, batteries, and the way to the nearest shelter, written on the fridge." } },
			{ label = "It's only lights", result = { setFlags = { "ws_crown_on" }, log = "You told yourself that. You didn't sleep much." } },
		},
	},
	{
		id = "ws_crown_omen_c", title = "Crowns in the Sky{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "strange" }, art = "night",
		text = "One night three crowns of light hang in the sky: one over the sea, one over the mountains, one over the forest. On the news, Hunters look scared for the first time anyone can remember. They all heard a voice, they say. The Old Crowns are coming.",
		when = { minAge = 8, notFlags = { "ws_crown_on", "world_rewritten" } },
		choices = {
			{ label = "Get the family ready", result = { setFlags = { "ws_crown_on", "ws_crown_ready" }, intelligence = 1, log = "You packed a bag for everyone and put it by the door." } },
			{ label = "Ask a Hunter what it means", clash = C.talk("charisma", 5, "a tired Hunter at the bus stop"),
				win = { setFlags = { "ws_crown_on" }, intelligence = 2, log = "\"Kings and queens from the other side,\" she said. \"Old ones. We'll be ready.\" She didn't look ready." },
				lose = { setFlags = { "ws_crown_on" }, log = "Nobody would say. That was an answer too." } },
			{ label = "Go back to sleep", result = { setFlags = { "ws_crown_on" }, sanity = -2, log = "The light came through the curtains all night." } },
		},
	},
	{
		id = "ws_crown_war_all", title = "The War of the Old Crowns{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "danger" }, art = "street",
		text = "They come through on three fronts in one week. The sea comes up the harbour streets, the mountain towns start sinking, and the forests start walking into the suburbs. The Hunters are at the fronts. You're one of the millions in between, and the shelters are filling up.",
		when = { minAge = 8, flags = { "ws_crown_on" }, notFlags = NOT },
		choices = {
			{ label = "Keep the shelter going", clash = C.talk("charisma", 6, "a week of a crowded shelter"),
				win = { setFlags = { "ws_crown_shelter" }, charisma = 3, log = "You ran the soup line, the bed list and the bedtime stories. Nobody in your shelter went hungry, or to sleep scared." },
				lose = { sanity = -4, log = "It was hard, and loud, and people argued. You kept at it anyway." } },
			{ label = "Carry the hurt to the clinics", clash = C.talk("vitality", 6, "the long road to the clinic"),
				win = { vitality = 2, willpower = 2, log = "You pushed a cart of hurt people to the clinic and back all week." },
				lose = { vitality = { -8, -3 }, log = "You fell and hurt your leg on the third day. Then you were the one on the cart.", cause = "Killed in the war of the Old Crowns" } },
			{ label = "Keep your family together", result = { willpower = 2, sanity = 2, log = "You held hands in the dark of the shelter and told each other it would be all right. It was." } },
		},
	},
	{
		id = "ws_crown_after_won", title = "When the Crowns Fell{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "people" }, art = "hunter_plaza",
		text = "The last of the Old Crowns goes back through its Gate, and the three lights in the sky go out one by one. The Association holds a ceremony in the rain. When your name is read out, the whole square stands up.",
		when = { flags = { "ws_crown_on" }, notFlags = NOT },
		choices = {
			{ label = "Take the medal", result = { charisma = 4, money = { 10, 40 }, log = "It's heavy. Heavier than it looks. You keep it in a drawer, and take it out sometimes." } },
			{ label = "Give your medal to a family who lost someone", result = { willpower = 4, charisma = 2, log = "Their daughter didn't come home from the Drowned Front. They hung your medal next to her picture." } },
			{ label = "Go home and sleep for a week", result = { vitality = 6, sanity = 6, log = "You slept for a week. Your phone filled up with messages. They could wait." } },
		},
	},
	{
		id = "ws_crown_after", title = "After the Crowns{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "people" }, art = "street",
		text = "The war of the Old Crowns is over. The last Crown went back through its Gate, and the lights in the sky went out. The harbour streets are drying, the mountain roads are open, the forests have let the towns go. On the day it ended, every window in the city has a candle in it.",
		when = { flags = { "ws_crown_on" }, notFlags = NOT },
		choices = {
			{ label = "Light a candle", result = { willpower = 1, sanity = 4, log = "You put it in the window and watched the street light up one window at a time." } },
			{ label = "Help rebuild", result = { strength = 2, charisma = 1, log = "You carried bricks for a month. The new houses have a little crown painted over every door." } },
		},
	},
}

local FRONTS = {
	{ "tide", "The Drowned Front", "Ismaer, the Drowned Queen", "The Drowned Queen's guard", "A walked Gate: the flooded square, the sunken station and the Tide Throne.", "The Drowned Queen went back into the sea she came from, and the water followed her out of the streets." },
	{ "stone", "The Stone Front", "Dolgrim, the Stone King", "The Stone King's diggers", "A walked Gate: the broken road, the King's Cut and the Stone Throne.", "The Stone King cracked from his crown to his feet and was only rock again." },
	{ "thorn", "The Thorn Front", "Ysolde, the Thorn Mother", "The Thorn Mother's children", "A walked Gate: the overgrown park, the briar gate and the Thorn Throne.", "The Thorn Mother wilted like a cut flower, and every vine in the town let go at once." },
}

for r = 1, 6 do
	local l = C.LETTER[r]
	local when = { form = "hunter_" .. l, flags = { "licensed", "ws_crown_in" }, notFlags = NOT }
	table.insert(events, {
		id = "ws_crown_herald_" .. l, title = "The Herald's Camp{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "danger", "gate" }, art = "park",
		text = "At dawn a black-armoured herald walks out of a Gate in the park. It kneels to set down a tiny pair of shoes. ‘The voice on your line promised our people a way home.’ Behind it stand thousands of empty tents. ‘Give back our cities, or we take yours.’",
		when = when,
		choices = {
			{ label = "Take the camp", hint = "A walked Gate: the black banners, then the herald's tent.",
				go = true, halls = { "halls_" .. l }, battle = "ws_herald_" .. l, stageName = "The herald's guards", story = "ws_crown_vanguard",
				clash = C.monster(r, 1.0, "The Crowned Herald"),
				win = { money = C.share(r, 0.7), setFlags = { "ws_crown_herald_down" }, loot = { rank = r, chance = 0.75 }, log = "The herald's horn broke under your blow. Whatever was listening on the other side heard it break." },
				lose = { vitality = C.HURT(r, 0.75), log = "The herald's guards threw you out of the camp. The A-ranks went in after.", cause = "Killed by the Old Crowns' herald" },
				fled = { log = "You pulled back to the road. What you saw in there helped the teams who went in next." } },
			{ label = "Guard the people leaving the park", clash = C.check("vitality", r, r * 3, "the herald's guards"),
				win = { money = C.share(r, 0.3), charisma = 2, log = "A whole school's worth of children walked out of the park behind you, holding hands in a line." },
				lose = { vitality = C.HURT(r, 0.45), log = "The guards came at the line. You stood in the way.", cause = "Killed by the Old Crowns' herald" } },
			{ label = "Leave it to the high ranks", result = { log = "You watched the camp burn from across the river." } },
		},
	})
	local choices = {}
	for _, f in FRONTS do
		table.insert(choices, {
			label = f[2], hint = f[5] .. " At the end of it: " .. f[3] .. ".",
			go = true, halls = { "halls_" .. l, "halls_" .. l }, battle = "ws_" .. f[1] .. "_" .. l, stageName = f[4], story = "ws_crown_" .. f[1],
			clash = C.monster(r, 1.15, f[3]),
			win = { money = C.share(r, 1.5), setFlags = { "ws_crown_beat_" .. f[1], "ws_crown_slayer" }, addTrait = "relic_ws_crown_shard", loot = { rank = math.min(6, r + 1), chance = 1, minStars = 3, shinyBoost = 12 }, chronicle = "ws_crown_fell", log = f[6] .. " A piece of the crown was left on the ground. You picked it up. It was warm." },
			lose = { vitality = C.HURT(r, 1.05), setFlags = { "ws_crown_fought" }, log = "The Crown was too much for you that day. Others finished it, and carried you home.", cause = "Killed by " .. f[3] },
			fled = { setFlags = { "ws_crown_fought" }, log = "You pulled your team out when the throne room turned. Every one of them came home." },
		})
	end
	table.insert(choices, {
		label = "Hold a shelter at home", hint = "Someone has to keep the city safe while the fronts are fought.",
		clash = C.check("willpower", r, r * 3, "a week of siege"),
		win = { setFlags = { "ws_crown_shelter" }, charisma = 3, money = C.share(r, 0.3), log = "A week without sleep. Nothing got through your door. Not one thing." },
		lose = { vitality = C.HURT(r, 0.5), log = "Something got in on the fourth night. You got it out again.", cause = "Killed holding a shelter in the war of the Old Crowns" },
	})
	table.insert(events, {
		id = "ws_crown_war_" .. l, title = "The War of the Old Crowns{nc}", weight = 0, once = true, takesSlot = true,
		tags = { "danger", "gate" }, art = "gate_street",
		text = "Ismaer floods the harbour to refloat her lost fleet. Dolgrim digs for his buried city under the station. Ysolde tears up the suburbs, looking for the roots of her forest. Each Crown hears its people calling from the other side of a Gate. Choose where to hold the line.",
		when = when,
		choices = choices,
	})
end

-- Resolve the emergency through a fight or a clue. Both routes work without a party.
do
    local function scene(id,title,text,choices,form)
        table.insert(events,{
            id="ws_crown_"..id,title=title.."{nc}",text=text,weight=0,once=true,takesSlot=true,
            tags={"danger"},art="night",
            when={flags={"ws_crown_on"},notFlags=NOT,form=form},choices=choices,
        })
    end
    for n,clue in {"The school radio crackles. ‘Ask for our channel.’ The caller says thirty. The visitor says thirteen. You remember the thirty children on the ferry.","You broke a crown in half in your dream. You wake up holding one half. Through the peephole you see the visitor holding the other. The caller insists it never broke."} do
        local answers={}
        for i,label in {"Trust the caller. Bolt the door.","Trust the visitor. Cut the line."} do
            local correct=n==i
            table.insert(answers,{label=label,result={
                setFlags={if correct then "ws_crown_lock" else "ws_crown_trap"},
                log=if correct then "The impostor slips up. It keeps talking after you take the battery out. You trace it to the old exchange." else "The lock clicks open by itself. Every phone in the shelter starts counting down from ten.",
            }})
        end
        scene("signal"..n,"The last call","{shelterClue} Every phone rings. Your own voice says, ‘Let me in.’ A second you is pounding on the other side. One of them called to warn you.\n\n"..clue,answers)
    end
    for r=0,6 do
        local l=if r==0 then "aid" else C.LETTER[r]
        for _,safe in {true,false} do
            local actions={}
            if r>0 then
                table.insert(actions,{
                    label="Fight the Borrowed Voice",hint="Enter the final Gate. Win for guaranteed gear and a relic.",
                    go=true,battle="ws_echo_"..l,halls={"halls_"..l},stageName="The switchboard",story="ws_echo",
                    clash=C.monster(r,if safe then 1.05 else 1.19,"The Borrowed Voice"),
                    win={setFlags={"ws_crown_sealed","ws_crown_champion"},money=C.share(r,1.25),loot={rank=math.min(6,r+1),chance=1,minStars=3,shinyBoost=12},addTrait="relic_ws_echo",log="The last dial breaks. For one minute you can call the past. Your younger self picks up. ‘Look up,’ you say. Three lights blink out."},
                    lose={setFlags={"ws_crown_blackout"},vitality=C.HURT(r,.65),log="You pull the main fuse. The district falls silent and dark. Someone in the next street still has a dial tone.",cause="Lost fighting The Borrowed Voice"},
                    fled={setFlags={"ws_crown_blackout"},log="You pull the main fuse. The district falls silent and dark. Someone in the next street still has a dial tone."}
                })
            end
            if safe then
                table.insert(actions,{label="Put the two voices on the same line",hint="Your clue unlocked a safe way to stop it.",result={
                    setFlags={"ws_crown_sealed"},charisma=4,log="The echo hears itself. A thousand voices collapse into one. You have sixty seconds to warn your younger self."
                }})
            else
                table.insert(actions,{label="Race down to the main fuse",hint="Risk a rescue before time runs out.",
                    clash=C.talk("agility",7,"the last ten seconds"),
                    win={setFlags={"ws_crown_sealed"},willpower=4,log="The switch sparks. You steal a minute on the emergency line and warn your younger self."},
                    lose={setFlags={"ws_crown_blackout"},sanity=-4,log="You pull the main fuse. The district falls silent and dark. Someone in the next street still has a dial tone."}})
            end
            if safe then
                table.insert(actions,{label="Let the lost families speak",hint="Use the last minute to send their names home. The bells will fall silent.",result={
                    setFlags={"ws_crown_sealed","ws_rollcall"},willpower=3,charisma=2,
                    log="You read the first name. A woman in the drowned fleet answers. Soon a thousand parents are calling across the line. A little boy asks for his shoes. You have just enough time to whisper a warning to yourself."
                }})
            end
            table.insert(actions,{label="Cut power to the whole district",hint="Escape now. The damage will stay.",result={setFlags={"ws_crown_blackout"},log="You pull the main fuse. The district falls silent and dark. Someone in the next street still has a dial tone."}})
            scene((if safe then "hunt_" else "risk_")..l,"The Borrowed Voice",(if safe then "The impostor slips up. It keeps talking after you take the battery out. You trace it to the old exchange." else "The lock clicks open by itself. Every phone in the shelter starts counting down from ten.").."\n\nA rescue operator’s notebook lies open. “We put a mana stone in every bell so a lost voice could always get home.” The fourth Crown has been playing those voices back to the other three. Now you know why they came.",actions,if r>0 then "hunter_"..l else nil)
        end
    end
    scene("reward","The first call","Your younger self hangs up and runs. You were the warning on the phone. Then a red light comes on beside a map of the streets. {lastBell}\n\nChoose one keepsake for this life.",{
        {label="Storm dial",hint="Live attacks gain 7% power.",result={setFlags={"ws_crown_end","ws_dial"},log="Storm dial equipped. Live attacks gain 7% power."}},
        {label="Second hand",hint="Live critical chance rises by 5 percentage points.",result={setFlags={"ws_crown_end","ws_second"},log="Second hand equipped. Live critical chance rises by 5 percentage points."}},
    })
    scene("aftermath","The dark district","The phones stay dead. You spend the night knocking on every shelter door. At dawn one person finally answers in their own voice.",{
        {label="Start a bicycle message service",result={setFlags={"ws_crown_end","ws_crown_rebuilt"},charisma=3,log="A hand-drawn map replaces the phone book. Your route reaches every family."}},
        {label="Keep watch through the night",result={setFlags={"ws_crown_end"},willpower=3,log="At sunrise you can pick out every familiar voice by ear."}},
    })
end

return events
