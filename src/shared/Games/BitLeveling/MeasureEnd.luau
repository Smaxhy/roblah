--[[
	ACT 5 OF THE MONARCHS AGAINST THE MEASURE: NOBODY'S NUMBER (BitLeveling, ORIGINAL GAME CONTENT;
	docs/ENDGAME_ARCS.md). At the top of the stair there is a door with no handle, and something behind it is
	counting down. This is the last act: what is behind the door, and what comes instead of it.

		the last morning  te_morning   once, a year after the top of the stair: the numbers are back over every
		                  head, and they are going down. Who comes with you: te_all, te_few or te_alone (HELP)
		the door          te_door      go in. measure_5: the last hall, and THE MEASURE
		THE END           te_end       it is down, and its chair is empty. One of three, and it stays (ENDS):
		                  te_break     break it                  people read the children from now on
		                  te_sit       sit down in its place     you keep count from now on
		                  te_free      let everybody go          the four worlds come back, and their Monarchs with them
		a year later      te_after_*   what that looks like in the street, and your name on the plaza's wall
		the raid          te_again     measure_5r, as often as you like: the hardest in the game
		THE NEXT LIVES    te_wall_*    a child of nine reads your name on the wall, and has what you left them (next)

	What a life keeps is its own flags (te_*). What the next lives get is data.measureEnd = { how, by, n }, kept
	with the profile like data.lifeMarks (Marks.luau): the last ending any of your lives chose.
	The boss, its four stages and its hall: server/HunterLive/Measure/End*. `BUILT` says whether they are there:
	MeasureArc takes the Gates in only then.
]]
local M: any = {}

M.LIVE = false -- (false: no card, no button, no year of it)
M.BUILT = false -- (true once the Gate can be walked: boss, body and hall)
M.PLACE = "measureroom"
M.BOSS = "measure_end"

local TRIAL = { tier = 2, hp = 1.9, dmg = 1.8, lead = 6.8, line = "It has no face. It has yours, and then everybody's. It has counted all of them." }
local RAID = { tier = 2, hp = 2.1, dmg = 1.95, lead = 7.4, line = "Somebody has to sit in the chair, it says. It says it with your voice." }
local STAGES = {
	{
		name = "The Last Step", goal = "order", foes = 9, hp = 1.1, kind = "measure_clerk",
		say = "They're numbered backwards. The biggest first, all the way down.",
		tip = "The count goes down in here. Look for the biggest number left, and take that one next.",
	},
	{ name = "The Room With One Chair" },
}
-- what each of its four stages asks, in the order they come (server/HunterLive/Measure/End)
M.BOSS_TIPS = {
	"It calls a number. Be that many, standing together, or strike it that many times. Then it has to listen.",
	"Your moves go gray one at a time. What your Reign is made of brings them back.",
	"The floor tips. Whatever stands on the low side slides. Get to the high side and stay there.",
}

local function gate(id: string, title: string, trial: any, beats: any): any
	return {
		id = id, measure = true, safe = true, own = "end", act = 5, theme = M.PLACE, title = title,
		bossName = "The Measure", bossTitle = "It has never been counted", bossKind = M.BOSS, bossScale = 2.4,
		trial = trial, stages = STAGES, rooms = STAGES, beats = beats,
	}
end
M.gates = {
	measure_5 = gate("measure_5", "Nobody's Number", TRIAL, {
		enter = {
			{ who = "Warden Seo", line = "They're all on the stair behind you, {you}. Every step. I can't see the bottom." },
			{ who = "Warden Seo", line = "I'm not catching you this time. You won't need it. Go on." },
		},
		cleared = { [1] = { { who = "Warden Seo", line = "It's stopped counting. I think it's looking at you." } } },
		boss = { { who = "{boss}", line = "*it has your face on, and it isn't wearing it quite right*", tone = "boss" } },
		phase = {
			[2] = { { who = "Warden Seo", line = "It's taking your moves! Do what only you do, {you}!" } },
			[3] = { { who = "Warden Seo", line = "The whole room's tipping! Up! Get up the high side!" } },
			[4] = { { who = "Warden Seo", line = "It can't read you. It can't! Everybody, NOW! Shout!" } },
		},
		won = { { who = "Warden Seo", line = "Is that it? It's so quiet. {you}? There's a chair in there, isn't there? What are you going to do?" } },
		lost = { { who = "Warden Seo", line = "I said I wouldn't catch you. I lied. Get your breath. We're all still here." } },
		fled = { { who = "Warden Seo", line = "Come and sit on the step. Nobody's going home." } },
	}),
	measure_5r = gate("measure_5r", "The Measure, Again", RAID, {
		enter = { { who = "Warden Seo", line = "There's always somebody who wants to be told what they're worth, {you}. So there's always a bit of it left." } },
		boss = { { who = "{boss}", line = "*it tries on your face, and then your friend's, and can't choose*", tone = "boss" } },
		won = { { who = "Warden Seo", line = "Down again. Come and have your tea before it gets cold." } },
		lost = { { who = "Warden Seo", line = "Got you. It had a good look at you this time. Have a good look at it." } },
		fled = { { who = "Warden Seo", line = "It'll keep. It's only a number." } },
	}),
}
do
	local again = { table.clone(STAGES[1]), STAGES[2] }
	again[1].foes = 12
	M.gates.measure_5r.stages, M.gates.measure_5r.rooms, M.gates.measure_5r.raidOf = again, again, "measure_5"
end

-- who came along that morning, and what it does in there
M.HELP = {
	te_all = "Everybody is on the stair. In its last stage they fill your Reign twice as fast.",
	te_few = "The ones who have been in there with you. A gray move comes back sooner.",
	te_alone = "You went before anybody was up. It calls smaller numbers: it only knows about you.",
}
M.PICKS = { "te_all", "te_few", "te_alone" }

-- THE THREE ENDINGS. `now` what it does in this life, `later` what every later life of yours has from it
M.ENDS = {
	te_break = {
		name = "Broken", button = "Break it", next = "te_next_break",
		wall = "NOBODY'S NUMBER. {first} BROKE IT.",
		now = "Every orb in the country went dark. Nobody is read by it any more.",
		later = "People read the children now, and people are kinder: your reading on Rank Day comes out one step higher, up to B.",
		fate = { "fate_te_break", "Nobody's Number", "You went up a stair in the sky, and through a door with no handle, and broke the thing that counts. The orbs went dark. The next morning a woman with a notebook sat down opposite a twelve-year-old and asked her what she liked doing.", "{first} broke the scale, and then asked everybody how they were.", "Climb to the end of the stair, and break what is behind the door." },
	},
	te_sit = {
		name = "Seated", button = "Sit down in its place", next = "te_next_sit",
		wall = "SOMEBODY KEEPS COUNT. IT'S {first}. IT'S ALL RIGHT NOW.",
		now = "You keep count now. You see the number over every head, and you never say one out loud.",
		later = "Somebody up there knows you. You are born with a title, and it brings one star to chart before you have done a thing.",
		fate = { "fate_te_sit", "The One Who Keeps Count", "Somebody has to know how many there are, you said, and it had better be somebody who has been one of them. You sat down. It was a very ordinary chair. You counted everybody, every evening, and left nobody out.", "{first} counted everybody, and left nobody out.", "Climb to the end of the stair, and sit down in the chair behind the door." },
	},
	te_free = {
		name = "Opened", button = "Let everybody go", next = "te_next_free",
		wall = "THE DOOR IS OPEN. {first} LEFT IT THAT WAY.",
		now = "The four worlds have their colors back, and their Monarchs went home. They don't come here as enemies any more.",
		later = "Four Monarchs remember what you did: you start with a little of what each of them is good at.",
		fate = { "fate_te_free", "Left The Door Open", "You didn't break it, and you didn't sit down. You opened every drawer it had. Bells, rain, wheat and a whole sea went past you down the stair, and four Monarchs after them, and not one of them looked back until the bottom step. Then all of them did.", "{first} opened every drawer.", "Climb to the end of the stair, and let out everything behind the door." },
	},
}
M.ENDINGS = { "te_break", "te_sit", "te_free" }
M.READ = { 9, 13 } -- how old the next life is when it stops at the wall

M.PRIZE = {
	title = "title_nobodys_number", named = " And a title: Nobody's Number.", wins = "te_wins", done = "te_beaten", who = "The Measure", found = "On the arm of the chair: ",
	none = "There was nothing on the chair but a cushion.", first = "It has stopped counting. The chair is empty, and everybody on the stair is waiting to hear what you do.",
}
M.VIEW = {
	morning = { "Nobody's Number", "The numbers are back over everybody's heads, and this time they're going down. Whatever is behind the door at the top of the stair is nearly at nought.", "GO AND LOOK" },
	door = { "Nobody's Number", "The door at the top of the stair is open by the width of a finger. Everybody you know is on the steps.", "GO UP" },
	ending = { "The Empty Chair", "The Measure is down, and its chair is empty. Break it, sit in it, or let everybody go. It can only be done once.", "DECIDE" },
	again = { "The Measure", "It fell %s. There's always a bit of it left. The hardest raid there is, alone or with your party.", "FACE THE MEASURE AGAIN" },
}

local function flags(life: any): any
	return if type(life) == "table" and type(life.flags) == "table" then life.flags else {}
end
local function first(life: any, list: any): string?
	local f = flags(life)
	for _, id in list do
		if f[id] then
			return id
		end
	end
	return nil
end
-- who came along, and how it ended; nil: not yet
function M.pick(life: any): string?
	return first(life, M.PICKS)
end
function M.ended(life: any): string?
	return first(life, M.ENDINGS)
end
-- (the four Monarchs don't come as enemies to whoever let them go: HunterLive/Invasion asks)
function M.friends(life: any): boolean
	return flags(life).te_free == true
end
-- where a life is in it: "morning", "door", "ending" (it is down, and nothing is decided), "again"
function M.at(life: any): string
	if flags(life).te_beaten then
		return if M.ended(life) then "again" else "ending"
	end
	return if M.pick(life) then "door" else "morning"
end
M.CARD = { morning = "te_morning", door = "te_door", ending = "te_end", again = "te_again" }
function M.card(life: any): string
	return M.CARD[M.at(life)]
end
function M.view(life: any): any
	local at, wins = M.at(life), tonumber(flags(life).te_wins) or 0
	local v, how = M.VIEW[at], M.ended(life)
	return {
		at = at, act = 5, title = v[1], wins = wins, button = v[3], how = how,
		text = (string.gsub(v[2], "%%s", if wins <= 1 then "once" else wins .. " times")) .. (if how then " " .. M.ENDS[how].now else ""),
	}
end

local function waiting(life: any, id: string): boolean
	if life.pending == id then
		return true
	end
	for _, s in life.scheduled or {} do
		if s.event == id then
			return true
		end
	end
	return false
end
-- the year turns (MeasureArc.year calls it, for whoever may)
function M.year(life: any)
	life.scheduled, life.history = life.scheduled or {}, life.history or {}
	local h, at = life.history, M.at(life)
	local id = M.CARD[at]
	if at == "again" then
		-- (what it looks like a year later, once)
		id = "te_after_" .. string.sub(M.ended(life) :: string, 4)
		if h[id] or life.age <= (tonumber(h.te_end) or -1) then
			return
		end
	elseif at == "door" and life.age - (tonumber(h[id]) or -10) < 3 then
		return
	elseif at == "morning" and life.age <= (tonumber(h.tc_top) or -1) then
		return
	end
	if not waiting(life, id) then
		table.insert(life.scheduled, { event = id, age = life.age })
	end
end

-- ── from one life to the next ──
-- a life is over: how it ended stays with the profile, and whose name is on the wall
function M.keep(life: any, data: any)
	local how = M.ended(life)
	if how and type(data) == "table" then
		local old = if type(data.measureEnd) == "table" then data.measureEnd else {}
		data.measureEnd = { how = how, by = tostring(life.first) .. " " .. tostring(life.last), n = (tonumber(old.n) or 0) + 1 }
	end
end
-- a life begins: what the last ending left it
function M.begin(life: any, data: any): string?
	local left = type(data) == "table" and data.measureEnd or nil
	local e = type(left) == "table" and M.ENDS[left.how] or nil
	if not e or type(life.flags) ~= "table" or (life.age or 0) ~= 0 then
		return nil
	end
	life.flags[e.next] = true
	life.endBy = tostring(left.by)
	if left.how == "te_sit" then
		life.flags.title_known_above = true
	elseif left.how == "te_free" and type(life.stats) == "table" then
		-- (a bell, the rain, the harvest, the sea)
		for _, stat in { "strength", "intelligence", "agility", "willpower" } do
			if type(life.stats[stat]) == "number" then
				life.stats[stat] += 2
			end
		end
	end
	return e.later
end
-- the reading on Rank Day, when people do it (Engine/HunterWorld): one step up, never past B
function M.reading(life: any, rank: number): number
	return if flags(life).te_next_break and rank < 4 then rank + 1 else rank
end

function M.install(pack: any)
	local variety = pack.variety
	if variety then
		local merged = table.clone(variety.TOKENS or {})
		merged.teBy = 1
		variety.TOKENS = merged
	end
	if not M.LIVE then
		return
	end
	pack.kindReading = M.reading
	local world = pack.hunterWorld
	if world and type(world.fates) == "table" then
		-- (above everything else a life was: there is only one of these)
		for _, id in M.ENDINGS do
			local f = M.ENDS[id].fate
			table.insert(world.fates, 1, { id = f[1], name = f[2], canon = true, rarity = 6, priority = 90, desc = f[3], epitaph = f[4], hint = f[5], when = { flags = { id } } })
		end
	end
	local story = pack.lifeStory
	if story then
		local year = story.year
		story.year = function(sim: any, life: any, report: any, ...)
			year(sim, life, report, ...)
			if life.endBy and not flags(life).te_read and life.age >= M.READ[1] and life.age <= M.READ[2] then
				local how = if flags(life).te_next_sit then "sit" elseif flags(life).te_next_free then "free" else "break"
				life.flags.te_read = true
				table.insert(life.scheduled, { event = "te_wall_" .. how, age = life.age })
			end
		end
		local fill = story.fillTokens
		story.fillTokens = function(sim: any, life: any, ctx: any, ...)
			fill(sim, life, ctx, ...)
			ctx.teBy = life.endBy or "somebody"
		end
	end
	local legacy = pack.legacy
	if legacy then
		local onStart, onEnd = legacy.onLifeStart, legacy.onLifeEnd
		local wrapped = setmetatable({}, { __index = legacy })
		function wrapped.onLifeStart(sim: any, life: any, data: any, report: any): { string }
			local lines = onStart(sim, life, data, report)
			local said = M.begin(life, data)
			if said and type(lines) == "table" then
				table.insert(lines, said)
			end
			return lines
		end
		function wrapped.onLifeEnd(sim: any, life: any, data: any): { string }
			local lines = onEnd(sim, life, data)
			M.keep(life, data)
			return lines
		end
		pack.legacy = wrapped
	end
end

return M
