--[[
	THE DREAM (BitLeveling, ORIGINAL GAME CONTENT): a new life is five minutes of cards before its first
	Gate, so once, at AGE, the child dreams of being a Hunter, and the dream is played. The card asks
	what is in your hands (a class to try, before Rank Day asks for good); the Gate is short and walked,
	like a practice Gate (safe: falling only wakes you). In it the Hunter is a B-rank one of that class:
	every slot open, moves cost nothing and come back fast, and what's inside is E-rank. Nothing is
	kept from it but the feeling and a point of a stat.

		Dream.card   the event (Events/Dream_Card), queued at AGE by Engine/Sim
		Dream.gate   the walked Gate (PracticeGates.practice_dream; server/HunterLive/Dungeon)
		Dream.of(life) -> class?   the class dreamt of, while life.battle is the dream
		Dream.wake   seconds from the last blow to waking up
		Dream.BOSS   its boss has this many times a practice boss's Health (it fell in one blow)
	tests/dream_check plays it.
]]
local Dream = { AGE = 6, RANK = 4, STORY = "practice_dream", CARD = "kid_dream", COOL = 0.4, BOSS = 4, wake = 5 }

Dream.WEAPONS = { fighter = "jr_licence_blade", mage = "apprentice_wand", assassin = "alley_twins" }
local HANDS = {
	{ "fighter", "A sword taller than you", "strength" },
	{ "mage", "Fire, and it doesn't hurt", "intelligence" },
	{ "assassin", "Two quick knives", "agility" },
}

function Dream.of(life: any): string?
	local b = type(life) == "table" and life.battle
	return if b then b.dream else nil
end

local choices: { any } = {}
for _, h in HANDS do
	table.insert(choices, {
		label = h[2],
		hint = "You are a grown Hunter in the dream. Fight! Nothing in there can hurt you for real.",
		go = true,
		dream = h[1],
		story = Dream.STORY,
		halls = "halls_e",
		stageName = "the dream's monsters",
		battle = "goblin_chief",
		clash = { stat = h[3], foe = "A dream", coins = 2, base = 1, coinPower = 1 },
		win = { [h[3]] = 1, log = "You woke up standing on the bed with your arms over your head. By breakfast the dream was gone. The feeling wasn't." },
		lose = { willpower = 1, log = "You woke up on the floor with the blanket round your feet. You wanted to go back and win." },
		fled = { log = "You woke up by yourself, halfway through. It was still dark. You lay there and planned how it should have ended." },
	})
end
-- (a card has four choices at the most: three hands, and out)
table.insert(choices, { label = "Wake up", result = { log = "You woke up before it started. There was a dog barking outside, and it was morning." } })

Dream.card = {
	id = Dream.CARD,
	title = "The Dream",
	text = "You dream you are grown up, and strong. There is a Gate in front of you, and something in there is laughing. You look down. What is in your hands?",
	art = "night",
	weight = 0,
	once = true,
	always = true, -- (the year's dealing never puts it off: LifeStory's deal)
	tags = { "gate" },
	choices = choices,
}

Dream.gate = {
	safe = true,
	dream = true,
	theme = "cavern",
	title = "The Dream",
	bossName = "The Thing Under the Bed",
	bossTitle = "Every child knows it",
	bossKind = "goblin_warboss",
	bossScale = 2.4,
	rooms = { { name = "A hall that glows", kinds = { "goblin", "giant_rat" }, count = 14 }, { name = "Under the bed" } },
	beats = {
		enter = { { who = "", line = "You are a Hunter in here, and you know every move. Run at them!", tone = "good" } },
		cleared = { [1] = { { who = "", line = "They break like glass. Something big has stopped laughing.", tone = "good" } } },
		boss = { { who = "{boss}", line = "You're not supposed to be able to see me!", tone = "boss" } },
		phase = { [2] = { { who = "{boss}", line = "This is MY dark!", tone = "boss" } } },
		won = { { who = "", line = "Somewhere, an alarm clock is ringing. Remember what this felt like.", tone = "good" } },
		lost = { { who = "", line = "You fall, and fall, and wake up.", tone = "info" } },
		fled = { { who = "", line = "You open your eyes.", tone = "info" } },
	},
}

return Dream
