--[[
	THE DUNGEON BENEATH (BitLeveling, ORIGINAL GAME CONTENT; docs/DUNGEON_BENEATH.md): the Gate that is on no map, and
	THE SYSTEM at the end of it. Nothing in a life ever speaks of it and no card opens it: the way in is behind the
	boss of a Gate that should have been over (server/HunterLive/Beneath/Way).

	It is a story Gate like the Measure's (MeasureArc.gates has it, as act 6), with a place of its own
	(server/HunterLive/Beneath/Place), halls of its own (goal "beneath") and a boss that runs itself (own = "system").
	`trial.lead` is fixed: the same for everybody (tests/scale_fixed_check).
]]
local M: any = {}
M.LIVE = true
M.ID = "beneath_1"
M.BOSS = "the_system"
M.BOSS_TIPS = {
	"The guardians come one after another, then two at once. Watch which slab lights up, and stand on another.",
	"It learns. Use the same move three times and it is ready for it. Change what you do.",
	"Break the core before the sphere is done. Everybody on the core, nothing else counts.",
}
-- what it leaves (server/HunterLive/Beneath/Prize): a weapon for each class (Hunter/Measure/Arms, act 6), a star more on
-- it every time; the ring it lost (Hunter/WearablesGate); shards of its core for the Forge (Hunter/Forge ADMIN)
M.ARM = {
	fighter = "bn_last_rule", tanker = "bn_shut_door", assassin = "bn_no_face", ranger = "bn_broken_orbit", mage = "bn_bare_core", healer = "bn_undo",
}
M.STARS, M.BEST = 4, 5
M.RING = "wr_bn_ring"
M.SHARDS = { first = 5, again = 2 }
M.PRIZE = { title = "title_uncorrected", wins = "bn_wins" }
-- (nobody's choice on a morning counts in there)
function M.pick(_life: any): string?
	return nil
end
local STAGES = {
	{
		name = "The Hall Nobody Built", goal = "beneath", way = "hall", kind = "sys_vigil", foes = 4, hp = 1.15, dmg = 1,
		say = "No map has this. The stones in the air don't move.",
		tip = "The statues step down behind you. Turn round when you hear stone.",
	},
	{
		name = "The Well", goal = "beneath", way = "well", kind = "sys_shard", foes = 3, hp = 0.8, dmg = 1,
		say = "You weigh almost nothing here. Jump, and keep going.",
		tip = "Jumps are long and slow in there. Aim for the stone with the pale light on it.",
	},
	{
		name = "The Turned Gallery", goal = "beneath", way = "gallery", kind = "sys_vigil", foes = 3, hp = 1.25, dmg = 1.05,
		say = "The stairs hang from the ceiling. The dust falls up.",
		tip = "Step into the rising dust and it lifts you. The pale light is the way.",
	},
	{ name = "Beneath" },
}
M.gates = {
	beneath_1 = {
		id = "beneath_1", measure = true, beneath = true, safe = true, own = "system", act = 6, theme = "beneath", title = "No Record",
		bossName = "THE SYSTEM", bossTitle = "World Administrator", bossKind = "the_system", bossScale = 1,
		-- (its films: client/Films. `most` is how long a computer may take to its first picture: from there on it has all the
		-- time it needs, HunterLive/Beneath. `again`: where its end begins, for who has Cutscenes on short)
		film = { id = "system", secs = 47, again = 37.6, most = 72 },
		filmEnd = { id = "systemend", secs = 13.6, again = 0, most = 38 },
		trial = { tier = 3, hp = 5.2, dmg = 2, lead = 7.8, name = "Unregistered", line = "Nobody has ever measured this place." },
		stages = STAGES, rooms = STAGES,
		-- (nobody talks to you down there)
		beats = {},
	},
}
-- what the raid of it is made of (Engine/Battle.begin): three halls and THE SYSTEM
function M.stages(): { any }
	local out = {}
	for i = 1, #STAGES - 1 do
		out[i] = { boss = "halls_s", kind = "halls", name = STAGES[i].name }
	end
	table.insert(out, { boss = M.BOSS, kind = "boss" })
	return out
end

return M
