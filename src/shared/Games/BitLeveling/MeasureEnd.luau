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
	The boss, its four stages and its hall: MeasureEndGate and server/HunterLive/Measure/End*.
]]
local M: any = {}

M.LIVE = true -- (false: no card, no button, no year of it)
-- the Gate itself, its numbers and what each stage of the boss asks: MeasureEndGate. What is SAID in there: SAID
local Fight = require(script.Parent:WaitForChild("MeasureEndGate")) :: any
M.PLACE, M.BOSS, M.BOSS_TIPS, M.gates = Fight.PLACE, Fight.BOSS, Fight.BOSS_TIPS, Fight.gates
M.SAID = {
	measure_5 = {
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
	},
	measure_5r = {
		enter = { { who = "Warden Seo", line = "There's always somebody who wants to be told what they're worth, {you}. So there's always a bit of it left." } },
		boss = { { who = "{boss}", line = "*it tries on your face, and then your friend's, and can't choose*", tone = "boss" } },
		won = { { who = "Warden Seo", line = "Down again. Come and have your tea before it gets cold." } },
		lost = { { who = "Warden Seo", line = "Got you. It had a good look at you this time. Have a good look at it." } },
		fled = { { who = "Warden Seo", line = "It'll keep. It's only a number." } },
	},
}
for id, beats in M.SAID do
	M.gates[id].beats = beats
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
-- THE STONE IN THE PLAZA (server/HunterLive/LifeMarks puts it there, client/EndWall builds it, for its own player only):
-- this life's ending, or the last one's for the lives after it. { how, text, by } or nil
function M.wall(life: any): any?
	local how, by = M.ended(life), nil
	if how then
		by = tostring(life.first) .. " " .. tostring(life.last)
	elseif type(life) == "table" and type(life.endBy) == "string" then
		for _, id in M.ENDINGS do
			how = if flags(life)[M.ENDS[id].next] then id else how
		end
		by = life.endBy
	end
	if not how or not by then
		return nil
	end
	local name = string.upper(string.match(by, "^%S+") or by)
	return { how = how, by = by, text = (string.gsub(M.ENDS[how].wall, "{first}", function()
		return name
	end)) }
end
-- (the four Monarchs don't come as enemies to whoever let them go: HunterLive/Invasion asks)
function M.friends(life: any): boolean
	return flags(life).te_free == true
end
-- what each of them says first, in an invasion, to whoever let it go
M.GREETS = {
	corrow = "You? I heard no bell for you. Stand aside, friend. I'm only here for the noise.",
	isaura = "It rains at home again. I came to say so. I'm sorry about the roof.",
	marrowen = "You left my door open. I haven't forgotten. Keep behind me, and nothing here will cut you.",
	saverne = "The tide's in, back home. You did that. I'll go when you ask me to.",
}
-- ONE OF THEM COMES WHEN YOU CALL (server/HunterLive/Measure/KingCall): once a UTC day, for whoever let everybody go.
-- boss, crowd: the share of a boss's full Health its blow takes (crowd: one the whole street fights); elite: of an
-- elite's; circle: whatever else stands in it goes; leave: what it never takes of a boss; least: under this much it
-- isn't needed; near, seen: how far the boss may be, and who sees it; after, stay: when the blow lands, and how long
-- it stands there afterwards; waits: half seconds it waits for a boss that can't be hurt just now
M.CALL = { boss = 0.12, crowd = 0.04, elite = 0.5, circle = 26, leave = 0.02, least = 0.06, near = 110, seen = 260, after = 1.4, stay = 1.2, waits = 20 }
M.CALLS = {
	corrow = "One toll. That's what I have today. Cover your ears, {you}.",
	isaura = "I brought some rain. Only a little. Stand under me.",
	marrowen = "You whistled? Good. The wheat at home behaves too well. Duck.",
	saverne = "High tide, right on time. Hold your breath, {you}.",
}
function M.day(now: number?): number
	return math.floor((now or os.time()) / 86400)
end
function M.mayCall(life: any, now: number?): boolean
	return M.friends(life) and flags(life).te_call_day ~= M.day(now)
end
-- whose turn it is: first the one of the pact, then the others in their order, so that all four come round.
-- not_: the one who is being fought right now steps back, and keeps its turn
function M.caller(life: any, order: { string }, first_: string, not_: string?): (string, boolean)
	local from = (table.find(order, first_) or 1) - 1
	local n = tonumber(flags(life).te_calls) or 0
	local id = order[(from + n) % #order + 1]
	if id == not_ then
		return order[(from + n + 1) % #order + 1], true
	end
	return id, false
end
function M.noteCall(life: any, skipped: boolean?, now: number?)
	life.flags.te_call_day = M.day(now)
	if not skipped then
		life.flags.te_calls = (tonumber(life.flags.te_calls) or 0) + 1
	end
end
-- the mod menu's way in (AdminTools/Latest ops.measure): what has to be remembered for `to`, and its card.
-- to: "call" (a Monarch may be called again today), "card", "boss", "raid", "end" (the empty chair), "break" | "sit" | "free" (a year after that ending),
-- "wall_break" | "wall_sit" | "wall_free" (the next life, at the wall)
function M.menu(life: any, to: string): string
	local f = life.flags
	local function clear(list: any)
		for _, id in list do
			f[id] = nil
		end
	end
	local how = string.match(to, "^wall_(%a+)$")
	if how then
		life.endBy = life.endBy or "Hana Seo"
		return "te_wall_" .. how
	elseif to == "card" then
		clear(M.PICKS)
		clear(M.ENDINGS)
		f.te_beaten = nil
		return "te_morning"
	end
	if not M.pick(life) then
		f.te_all = true
	end
	if to == "call" then
		-- (somebody who let everybody go, and hasn't called today)
		clear(M.ENDINGS)
		f.te_beaten, f.te_free, f.te_call_day = true, true, nil
		return "te_after_free" -- (no card is asked for: ops.measure stops here)
	elseif to == "end" then
		f.te_beaten = true
		clear(M.ENDINGS)
		return "te_end"
	elseif M.ENDS["te_" .. to] then
		clear(M.ENDINGS)
		f.te_beaten, f["te_" .. to] = true, true
		return "te_after_" .. to
	elseif to == "raid" then
		return "te_again"
	end
	-- (the last step is filmed on the way in, client/LastStep: again from the stair, and not on a jump to the boss,
	-- where it would show a hall nobody is standing in)
	f.te_filmed = if to == "halls" then nil else true
	return "te_door"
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
