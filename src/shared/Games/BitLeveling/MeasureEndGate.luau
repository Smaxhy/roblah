--[[
	THE LAST ROOM (BitLeveling, ORIGINAL GAME CONTENT; docs/ENDGAME_ARCS.md, act 5): the Gate the arc ends in, and
	THE MEASURE in it. Only the fight is here (server/HunterLive/Measure/End runs it); the story of the act, its cards
	and its three endings are in their own files, and nothing opens this Gate but them.

	`trial.lead` is fixed: the same for everybody (tests/scale_fixed_check).
]]
local M: any = {}
M.PLACE = "measureroom"
M.BOSS = "measure_end"
M.BOSS_TIPS = {
	"It calls a number. Do exactly that many, stand that far, or be that many in the ring, and it stands open.",
	"It took a move? Land six blows with anything else. A Monarch's own move brings it back at once.",
	"When the floor tips, run up to the high side. Only the lower half slides.",
	"At the end it has no number for you. Keep hitting it until the shout is full. Then once more.",
}
-- (who came with you changes a little: MeasureEnd.HELP, and MeasureArc.actOf asks MeasureEnd)
function M.pick(_life: any): string?
	return nil
end
local STAGES = {
	{
		name = "The Last Step", goal = "order", foes = 7, hp = 1.2, kind = "measure_clerk",
		say = "Its last clerks. They're numbered, the way everybody was. The smallest first.",
		tip = "Look at the numbers over their heads and take the smallest one next. The wrong one calls another.",
	},
	{ name = "The Last Room" },
}
M.gates = {
	measure_5 = {
		id = "measure_5", measure = true, safe = true, own = "finish", act = 5, theme = M.PLACE, title = "Nobody's Number",
		bossName = "The Measure", bossTitle = "It has counted everybody", bossKind = "measure_end", bossScale = 2.85,
		trial = { tier = 2, hp = 2.9, dmg = 1.75, lead = 7, line = "This is what looks through the orb." },
		stages = STAGES, rooms = STAGES,
		beats = {
			enter = { { who = "Warden Seo", line = "I can't see a face on it, {you}. No. That's yours. It's wearing yours." } },
			boss = { { who = "{boss}", line = "*every number in the world goes quiet, and looks at you*", tone = "boss" } },
			phase = {
				[2] = { { who = "Warden Seo", line = "It's taking what you know! Use whatever it left you!" } },
				[3] = { { who = "Warden Seo", line = "The floor! Get high, get high!" } },
				[4] = { { who = "Warden Seo", line = "It's lost count. Listen to them, {you}. Listen! That's all of us down here!" } },
			},
			won = { { who = "Warden Seo", line = "It stopped. I don't know how old I am, {you}. I don't know what time it is. It's wonderful." } },
			lost = { { who = "Warden Seo", line = "I have you. It didn't win. It only counted to one." } },
			fled = { { who = "Warden Seo", line = "Come down. Sit with us. It has waited this long." } },
		},
	},
}
-- the raid: the same room again, harder, as often as you like
do
	local r = table.clone(M.gates.measure_5)
	local again = { table.clone(STAGES[1]), STAGES[2] }
	again[1].foes = 9
	r.id, r.title, r.raidOf, r.stages, r.rooms = "measure_5r", "The Measure, Again", "measure_5", again, again
	r.trial = table.clone(r.trial)
	r.trial.hp, r.trial.dmg, r.trial.lead = 3.2, 1.9, 7.6
	r.trial.line = "Somebody has to sit in the chair, it says. It says it with your voice."
	M.gates.measure_5r = r
end

return M
