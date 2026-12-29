--[[
	ACT 4 OF THE MONARCHS AGAINST THE MEASURE: THE CLIMB (BitLeveling, ORIGINAL GAME CONTENT; docs/ENDGAME_ARCS.md).
	The sky over the plaza has come open like a lid, and a stair comes down out of it. Whoever has a crown can
	set foot on it. Whoever hasn't may come along and carry the lamp.

		FLOORS      five of them, each a Gate of its own (measure_4_1 to measure_4_5): one flight of the stair,
		            and whoever stands on the landing. The next one opens when this one is won, and every
		            one that is won can be reached again by itself
		rule        what a risen boss has on top of its own fight (server/HunterLive/Measure/Rules)
		crowned     who may start it: SSS and up, or a Monarch's upgrade

	MeasureArc merges `gates` into its own. What is kept is the life's own flags (tc_*).
	The numbers are the same for everybody (tests/scale_fixed_check).
]]
local M: any = {}

M.LIVE = false -- (its cards, its button and its films aren't there yet: nobody is sent up)
M.PLACE = "stairhall"

local function trial(hp: number, dmg: number, lead: number): any
	return { tier = 2, hp = hp, dmg = dmg, lead = lead, line = "There is no roof up here. There's only the next step, and what is standing on it." }
end

-- (`own`: which of server/HunterLive/Measure runs it)
M.FLOORS = {
	{
		id = "measure_4_1", own = "weigher", kind = "measure_weigher", scale = 2.3, rule = "swapped",
		name = "The Weigher, Risen", line = "It has changed the pans over", trial = trial(1.55, 1.55, 5.6),
		hall = {
			name = "The First Flight", goal = "order", foes = 8, hp = 1.1, kind = "measure_clerk",
			say = "They're numbered again. The smallest first, all the way up.",
			tip = "Look at the numbers over their heads and take the smallest one next. The wrong one calls another.",
		},
		landing = "The First Landing",
		enter = { { who = "Warden Seo", line = "I'll be on the bottom step with a flask, {you}. Don't look down. I did." } },
		phase = { [2] = { { who = "Warden Seo", line = "It's grabbing for you again! Keep out of the pans!" } } },
		won = { { who = "Warden Seo", line = "That's one floor of the sky. You can stop here, or you can go on." } },
	},
	{
		id = "measure_4_2", own = "auditor", kind = "measure_auditor", scale = 2.2, rule = "last",
		name = "The Auditor, Risen", line = "It only reads the last line", trial = trial(1.6, 1.6, 5.8),
		hall = {
			name = "The Second Flight", goal = "names", foes = 8, alive = 4, hp = 1.1, kind = "measure_clerk",
			say = "Four books, open on the stair. Stand by the lit one until its name is back.",
			tip = "Go to the book with the light over it and stay close. It counts even while you fight.",
		},
		landing = "The Second Landing",
		enter = { { who = "Warden Seo", line = "I can hear pages, {you}. It's reading from the back this time." } },
		phase = { [2] = { { who = "Warden Seo", line = "Two pens again! Finish what you start, every string of it!" } } },
		won = { { who = "Warden Seo", line = "There's a light on the next landing. A small one. Somebody's camped up there." } },
	},
	{
		id = "measure_4_3", own = "twins", kind = "measure_long", scale = 2.2,
		name = "Long and Short", line = "One rule, broken in two", trial = trial(1.65, 1.6, 6.0),
		hall = {
			name = "The Third Flight", goal = "lines", foes = 9, alive = 4, hp = 1, kind = "measure_rod",
			say = "The steps are ruled. There's a gap in every line.",
			tip = "The lines come down the stair one after another. Stand in the gap and let them pass.",
		},
		landing = "The Third Landing",
		enter = { { who = "Warden Seo", line = "Two of them on the next one. Don't let them stand together. I don't know why. I just know." } },
		phase = { [2] = { { who = "Warden Seo", line = "They've swapped! The small one's got the reach now!" } } },
		won = { { who = "Warden Seo", line = "You broke it back in two. Good. Keep the halves apart." } },
	},
	{
		id = "measure_4_4", own = "crown", kind = "measure_crown", scale = 2.2,
		name = "The Empty Crown", line = "There's nobody in it, and it looks like you", trial = trial(1.7, 1.65, 6.2),
		hall = {
			name = "The Fourth Flight", goal = "interest", foes = 6, alive = 5, hp = 1, kind = "measure_weight",
			say = "Every step up here costs. Everything you bring down pays some of it back.",
			tip = "Bring them down with something different each time: a new move pays double.",
		},
		landing = "The Dark Landing",
		enter = { { who = "Warden Seo", line = "Your lamp's the only light I can see from down here. Don't lose it." } },
		phase = { [2] = { { who = "Warden Seo", line = "Your light's gone out! No, there it is. It's moved!" } } },
		won = { { who = "Warden Seo", line = "It put the crown down for you? Leave it there. You've got one." } },
	},
	{
		id = "measure_4_5", own = "gatewright", kind = "measure_gatewright", scale = 2.2,
		name = "The Gatewright", line = "It built every Gate you ever walked into", trial = trial(1.75, 1.7, 6.4),
		hall = {
			name = "The Last Flight", goal = "ruler", foes = 11, alive = 5, hp = 1, kind = "measure_rod",
			say = "It's still building this one. Whatever it crosses out isn't there any more.",
			tip = "White crosses come up on a stretch before it goes. Step over the next long line and fight there.",
		},
		landing = "The Unfinished Room",
		enter = { { who = "Warden Seo", line = "I can hear hammering, {you}. All my life I wondered who made them." } },
		phase = { [2] = { { who = "Warden Seo", line = "They're going up faster! Use them! They're doors, they don't care who built them!" } } },
		won = { { who = "Warden Seo", line = "It stopped. Listen. It stopped. There isn't one more Gate being built anywhere." } },
	},
}

-- the camp half way: one job done there, and what it is worth (`pick`)
M.HELP = {
	tc_oil = "The lamp is full: its light reaches further.",
	tc_chalk = "There's chalk on your boots: whatever opens under you is felt sooner.",
	tc_watched = "You watched them all night: Short is slower to come after you.",
}
M.PICKS = { "tc_oil", "tc_chalk", "tc_watched" }

M.gates = {}
M.TIPS = {
	weigher = {
		"One half of the floor is turned over: what hits you there comes off ITS bar. But your own blows from there do little.",
		"Hit it from both sides of the white line. When the beam hangs level it can't strike you, and it stands open.",
		"When its pans come off, only one half of the floor is safe. The beam points at the other one.",
	},
	auditor = {
		"Up here only the last blow of a weapon string counts, and it counts for all of them. Finish every string.",
		"It writes down the last three moves you used. Use one of those again and it answers with your own move.",
		"At the end it reads your own fight back to you. Where you struck, wait. Where you waited, strike.",
	},
	twins = {
		"Hurt either one and both feel it, but only while they're apart. Short follows you: lead him away.",
		"Long can't reach his own feet, and Short can't reach any further than his. At half they trade.",
		"LONG means get in. SHORT means get out. They call it in the same order every time.",
	},
	crown = {
		"It can only be hurt in the lamp's light. Walk up to the lamp to carry it.",
		"When it raises your Ultimate, three good blows from in the light make it drop it.",
		"Which of these are you? The warm one.",
	},
	gatewright = {
		"Its apron is solid stone. Get round behind it, or walk into one of its Gates and come out there.",
		"When it strikes into a Gate it comes out of all of them. Don't stand in front of one.",
		"When the floor goes, what stands in a Gate stays standing.",
	},
}
for n, f in M.FLOORS do
	local stages = { table.clone(f.hall), { name = f.landing } }
	M.gates[f.id] = {
		id = f.id, measure = true, safe = true, own = f.own, act = 4, floor = n, rule = f.rule, theme = M.PLACE, title = "The Climb: floor " .. n,
		bossName = f.name, bossTitle = f.line, bossKind = f.kind, bossScale = f.scale,
		trial = f.trial, stages = stages, rooms = stages,
		beats = {
			enter = f.enter, phase = f.phase, won = f.won,
			lost = { { who = "Warden Seo", line = "Got you. It's a long stair, {you}. That floor will still be there." } },
			fled = { { who = "Warden Seo", line = "Down you come. Sit. Drink something. Then we'll see." } },
		},
	}
end

local function flags(life: any): any
	return if type(life) == "table" and type(life.flags) == "table" then life.flags else {}
end
-- whoever has a crown: the third upgrade of a class (Hunter/Ladder), or a Monarch's
function M.crowned(life: any): boolean
	local f = flags(life)
	return f.up_monarch == true or f.upgraded_3 == true
end
function M.pick(life: any): string?
	local f = flags(life)
	for _, id in M.PICKS do
		if f[id] then
			return id
		end
	end
	return nil
end
-- how many floors are won, one after another; 0: none
function M.won(life: any): number
	local f, n = flags(life), 0
	while n < #M.FLOORS and f["tc_floor_" .. (n + 1)] do
		n += 1
	end
	return n
end

return M
