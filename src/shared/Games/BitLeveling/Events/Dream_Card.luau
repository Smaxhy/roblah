-- THE DREAM: once, at six (Engine/Sim queues it), a child dreams of being a Hunter. A card and nothing more:
-- no Gate, no rank and no class before Rank Day (the owner: "you do a dungeon and unlock your rank without
-- being 12, fix that"; it used to be a walked Gate as a B-rank)
local function hand(label: string, stat: string, log: string): any
	return { label = label, result = { [stat] = 1, log = log } }
end

return {
	{
		id = "kid_dream",
		title = "The Dream",
		text = "You dream you are grown up, and strong. Something in the dark is laughing. You look down. What is in your hands?",
		art = "night",
		weight = 0,
		once = true,
		always = true, -- (the year's dealing never puts it off: LifeStory's deal)
		choices = {
			hand("A sword taller than you", "strength", "You woke up standing on the bed with your arms over your head. By breakfast the dream was gone. The feeling wasn't."),
			hand("Fire, and it doesn't hurt", "intelligence", "You woke up with warm hands. You held them up to the window for a long time, just to check."),
			hand("Two quick knives", "agility", "You woke up under the bed, holding two spoons. Nobody has ever found out how."),
			{ label = "Wake up", result = { log = "You woke up before it started. There was a dog barking outside, and it was morning." } },
		},
	},
}
