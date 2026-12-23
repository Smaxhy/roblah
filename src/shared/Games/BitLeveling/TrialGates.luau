--!strict
--[[
	THE CLASS TRIALS (BitLeveling, ORIGINAL GAME CONTENT): the Gates behind a class upgrade
	(Hunter/Ladder). A Hunter who has charted every star of their constellation, chosen a
	subclass and reached the Hunter Level the next step needs is shown the UPGRADE prompt; the
	Association's Trial Hall then opens one of three sealed Gates for them:

		trial_1   the S+ trial: the first upgrade    (B-rank and up)
		trial_2   the SS+ trial: the second          (A-rank and up)
		trial_3   the SSS+ trial: a Monarch's        (S-rank, or re-awakened, only)

	Each is a story Gate walked for real (server/HunterLive/Dungeon: storyDungeons; Spec merges
	these in), and far harder than its rank: `trial` multiplies what lives in it (hp, dmg) on top
	of an S-rank Gate's numbers, said on the way in. It is SAFE like the practice Gate: fall and
	the wardens pull you out; the trial can be tried again the next year.

	Clearing the boss room upgrades the class (server/HunterLive/Upgrades: profile.Data.hlProg.up).
	Nothing here is a canon place, monster or person.
]]

local gates: { [string]: any } = {
	trial_1 = {
		safe = true,
		theme = "ruin",
		title = "The First Sealed Gate (S+ trial)",
		bossName = "The Doorwarden",
		bossTitle = "It has stood at the first door for a hundred years",
		bossKind = "rune_sentinel",
		bossScale = 2.6,
		trial = { tier = 1, hp = 1.5, dmg = 1.12, line = "Everything in here was put here to stop you. It is stronger than an S-rank Gate's monsters." },
		rooms = {
			{ name = "The Hall of First Steps" },
			{ name = "The Long Corridor" },
			{ name = "The Gallery of Broken Weapons" },
			{ name = "The First Door" },
		},
		beats = {
			enter = {
				{ who = "Warden Seo", line = "Three sealed Gates, {you}. This is the first. Clear it and your class won't be what it was." },
				{ who = "Warden Seo", line = "Fall and we pull you out. Fail and you try again next year. Go." },
			},
			cleared = { [3] = { { who = "Warden Seo", line = "The door is ahead. It knows you're coming. It always does." } } },
			boss = { { who = "{boss}", line = "*the runes on its chest turn, one by one, toward you*", tone = "boss" } },
			phase = { [2] = { { who = "Warden Seo", line = "It's reading you. Change how you fight, or it will have you." } } },
			won = { { who = "Warden Seo", line = "The first door is open. Feel that? That's the S+ in you, {you}." } },
			lost = { { who = "Warden Seo", line = "We've got you. Up. The door will still be there next year." } },
			fled = { { who = "Warden Seo", line = "Walking out of a trial is no shame. Walking back in is the point." } },
		},
	},
	trial_2 = {
		safe = true,
		theme = "ice",
		title = "The Second Sealed Gate (SS+ trial)",
		bossName = "The Mirror Judge",
		bossTitle = "It fights with everything you brought in",
		bossKind = "crystal_golem",
		bossScale = 2.8,
		trial = { tier = 2, hp = 1.65, dmg = 1.15, line = "The second Gate is harder than the first. Every monster here has been waiting years for someone like you." },
		rooms = {
			{ name = "The Frozen Stair" },
			{ name = "The Hall of Reflections" },
			{ name = "The Glass Garden" },
			{ name = "The Silent Bridge" },
			{ name = "The Judge's Seat" },
		},
		beats = {
			enter = {
				{ who = "Warden Seo", line = "The second Gate. Most S-ranks never ask to come in here. You asked." },
			},
			cleared = { [4] = { { who = "Warden Seo", line = "The Judge is beyond the bridge. It will show you your own mistakes. Don't make them twice." } } },
			boss = { { who = "{boss}", line = "*a face of glass, and in it, your face*", tone = "boss" } },
			phase = { [2] = { { who = "Warden Seo", line = "It's learned your moves. Use the ones it hasn't seen." } } },
			won = { { who = "Warden Seo", line = "SS+. There are not many of you in the whole world, {you}." } },
			lost = { { who = "Warden Seo", line = "We've got you. The Judge will wait. It has nothing else to do." } },
			fled = { { who = "Warden Seo", line = "Out. Good. Come back when you're ready to finish it." } },
		},
	},
	trial_3 = {
		safe = true,
		theme = "throne",
		title = "The Last Sealed Gate (SSS+ trial)",
		bossName = "The Crownless One",
		bossTitle = "It waited for a Monarch, and never got one",
		bossKind = "colossus",
		bossScale = 2.2,
		trial = { tier = 3, hp = 1.8, dmg = 1.18, line = "The last Gate. Nothing in the world is stronger than what lives in here. Clear it and you are a Monarch." },
		rooms = {
			{ name = "The Road of Kings" },
			{ name = "The Hall of Empty Thrones" },
			{ name = "The Burning Courtyard" },
			{ name = "The Last Stair" },
			{ name = "The Gate Behind the Gate" },
			{ name = "The Throne Without a Crown" },
		},
		beats = {
			enter = {
				{ who = "Warden Seo", line = "Nobody has cleared this one in my lifetime, {you}. Show me something new." },
			},
			cleared = { [5] = { { who = "Warden Seo", line = "The throne room. Whatever's on that throne has been waiting a very long time." } } },
			boss = { { who = "{boss}", line = "*it stands, and the whole hall stands with it*", tone = "boss" } },
			phase = { [2] = { { who = "Warden Seo", line = "It's using the room against you. Use it back." } }, [3] = { { who = "Warden Seo", line = "Last phase. Everything you have, {you}. Everything." } } },
			won = { { who = "Warden Seo", line = "A Monarch. The first one I've ever seen walk out of here. Go and be one, {you}." } },
			lost = { { who = "Warden Seo", line = "We've got you. Even falling in there makes you one of a handful." } },
			fled = { { who = "Warden Seo", line = "The throne isn't going anywhere. Neither are you." } },
		},
	},
}

return gates
