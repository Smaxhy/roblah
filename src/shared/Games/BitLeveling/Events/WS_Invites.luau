--[[
	THE WORLD'S STORY: PEOPLE WHO ASK YOU ALONG (BitLeveling, ORIGINAL GAME CONTENT). A licensed
	Hunter gets asked on raids by the people in their life. WorldStory.luau picks who asks (a
	friend or partner, family, a mentor or a rival who is a Hunter; a guildmate; or a stranger who
	found your name on the board) and queues ws_inv_<who>_<rank>.

	GO IN takes the one who asked into the fight beside you (choice.with: pack.allyOf): in the
	life screens' raid they fight next to you, and in the walked Gate they come in with you as an
	NPC Hunter. They can go down in there, and not get up (Engine/Party.afterBattle). Saying yes
	brings you closer; saying no costs a little (WorldStory.afterChoice).

	{inviter} is their first name, {inviterWho} "your friend Mina" and so on.
]]

local C = require(script.Parent:WaitForChild("Chapter_Kit"))

local NOT = { "world_rewritten" }
local BOSSES = {
	{ "goblin_chief", "bat_matriarch", "kobold_tunnel_boss" },
	{ "brood_mother", "hob_captain", "bone_captain" },
	{ "orc_warlord", "naga_matriarch", "elf_huntmaster" },
	{ "frost_bear", "wraith_lord", "forge_lord" },
	{ "golem_lord", "wyvern_queen", "hive_matron" },
	{ "dragonkin_tyrant", "hollow_king", "lich_archivist" },
}

-- who, title, text, the yes, its hint, the win, the no, the no's log, the ally key, extra when
local WHO = {
	{ "friend", "{inviter} Asks You Along{nc}",
		"Your friend {inviter} has a Gate booked for Saturday, a short drive out of town. \"I don't trust the team I've got,\" they say. \"I trust you. Come with me?\"",
		"Go in with {inviter}", "{inviter} fights beside you, in the raid and in the walked Gate.",
		"You and {inviter} came out laughing, covered in dust, splitting the loot on the bonnet of their car.",
		"Not this time", "{inviter} said it was fine. It sounded a bit less than fine.", "inviter" },
	{ "family", "Two knocks from inside{nc}",
        "{inviterWho} sends a recording from a Gate. Knock knock. A pause. Knock. You used that code as kids. ‘I knocked back,’ says {inviter}. ‘Now something in there knows my name.’",
        "Take the lead with {inviter}", "Fight through the Gate together. You could lose them in battle.",
        "The knocking stopped when the boss fell. On the way home, {inviter} tapped the code on your sleeve. You tapped back.",
        "Stay out of the Gate", "You waited by the phone. At dawn, {inviter} sent three words. ‘Safe. Coming home.’", "inviter" },
    { "mentor", "Your Mentor's Raid{nc}",
		"{inviterWho} calls, which never happens. \"I've a Gate that needs two,\" they say. \"You've learned enough. Show me.\"",
		"Go in with your mentor", "Show them what they taught you.",
		"At the end, {inviter} looked at you for a long time and said, \"Good.\" Just that. It was enough.",
		"Not yet", "\"Not yet,\" you said. \"Then when?\" they said, and hung up.", "inviter" },
	{ "rival", "A Rival's Offer{nc}",
		"{inviterWho} turns up at your door, looking like it costs them something to be there. \"My team pulled out. I need someone good. You're... fine.\"",
		"Go in with your rival", "You'll be keeping an eye on each other the whole way.",
		"You both pretended the other one hadn't saved them in the boss room. You both knew.",
		"Close the door", "You heard them swear all the way down the stairs.", "inviter" },
	{ "guild", "The Guild Needs a Hand{nc}",
		"{gdMaster} sends round a list: a Gate on the guild's books needs one more. A guildmate you don't know well has put your name down next to theirs.",
		"Go with your guildmate", "Someone from the guild you've never really talked to.",
		"You came out knowing each other a lot better. The guild noticed.",
		"Cross your name off", "Someone else went. The guild noticed that too.", "guild" },
	{ "stranger", "A Stranger's Invitation{nc}",
		"A Hunter called {inviter} found your name on the Association's board. \"I've a Gate and no team,\" says the message. \"Our ranks match. Half each on the loot?\"",
		"Meet {inviter} at the Gate", "You don't know them. Yet.",
		"{inviter} turned out to be all right. More than all right. You swapped numbers.",
		"Ignore the message", "You never found out who they were.", "stranger" },
}

local events = {}
for r = 1, 6 do
	local l = C.LETTER[r]
	for _, w in WHO do
		local when: any = { form = "hunter_" .. l, flags = { "licensed" }, minAge = 16, minYear = 3, notFlags = NOT }
		if w[1] == "guild" then
			when.flags = { "licensed", "gd_member" }
		end
		table.insert(events, {
			id = "ws_inv_" .. w[1] .. "_" .. l, title = "Side raid  •  "..w[2], weight = 0, takesSlot = true, cooldown = 2,
			tags = { "people", "gate" }, art = if w[1] == "family" then "home" else "hunter_plaza",
			text = w[3].."\n\n"..l.."-rank Gate. You can pass and keep following the main story.",
			when = when,
			choices = {
				{ label = w[4], hint = w[5],
					go = true, with = w[9], halls = { "halls_" .. l }, battle = BOSSES[r], stageName = "The Gate's monsters",
					clash = C.monster(r, 0.95),
					win = { money = C.share(r, 0.7), loot = { rank = r, chance = 0.6 }, setFlags = { "ws_inv_went" }, log = w[6] },
					lose = { vitality = C.HURT(r, 0.6), setFlags = { "ws_inv_went" }, log = "It went wrong in the boss room. You both got out, just.", cause = "Killed in a Gate with a Hunter who asked them along" },
					fled = { setFlags = { "ws_inv_went" }, log = "You pulled out together when it turned. Nobody said a word on the drive home." } },
				{ label = w[7], result = { log = w[8] } },
			},
		})
	end
end

return events
