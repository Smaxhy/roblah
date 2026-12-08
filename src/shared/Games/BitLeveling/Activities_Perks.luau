--[[
	PERKS FROM EVERYDAY LIFE (BitLeveling, ORIGINAL GAME CONTENT). Traits a life earns by
	finishing an activity chain (Events/Act_*.luau give them with addTrait). Spec merges them
	into the pack's traits. Small, permanent stat boosts; never a Hunter's power.
]]
local M = {}

local PERKS = {
	{ "ac_perk_kendo", "Kendo Champion", "You won the regional kendo final. Your stance never wavers.", { strength = 3, vitality = 4 } },
	{ "ac_perk_archery", "Archery Champion", "You won the regional archery final. Steady breath, steady hands.", { agility = 3, luck = 1 } },
	{ "ac_perk_robotics", "Robotics Champion", "Your robot won the regional final. You still have its first wheel.", { intelligence = 4 } },
	{ "ac_perk_art", "Prize-Winning Artist", "Your painting won the regional prize and hung in a real gallery.", { intelligence = 2, charisma = 2 } },
	{ "ac_perk_music", "Concert Soloist", "You played the solo at the regional final, and the hall stood up.", { charisma = 3, willpower = 1 } },
	{ "ac_perk_broadcast", "Golden Voice", "Your school broadcast won the regional final. People know your voice.", { charisma = 4 } },
	{ "ac_perk_president", "Former School President", "You ran a whole school's council. Meetings don't scare you.", { charisma = 2, intelligence = 2 } },
	{ "ac_perk_smith", "Forge-Trained Hands", "You finished a Forge apprenticeship. You know a good edge by touch.", { strength = 2, intelligence = 2 } },
	{ "ac_perk_runner", "Marathon Finisher", "You ran forty-two kilometres. Stairs are nothing now.", { vitality = 8, agility = 2 } },
	{ "ac_perk_rescue", "Rescue Certified", "You trained with the evacuation teams. You stay calm in a crowd.", { vitality = 4, willpower = 2 } },
	{ "ac_perk_pet", "Pet Show Winner", "You and your pet won a ribbon. Patience is your secret.", { willpower = 2, luck = 1 } },
	{ "ac_perk_teacher", "Academy Teacher", "You taught at the Hunter academy. Rookies still quote you.", { charisma = 2, willpower = 2 } },
}

M.traits = {}
M.order = {}
for _, p in PERKS do
	M.traits[p[1]] = { name = p[2], desc = p[3], stats = p[4], flags = { "ac_perk" } }
	table.insert(M.order, p[1])
end

return M
