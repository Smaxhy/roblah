--[[
	THE RANK EXAMS (BitLeveling, ORIGINAL GAME CONTENT). When the Association's letter comes (Engine/
	HunterWorld.reassess: the Gates and the stat a rank asks for are there), a Hunter on the way to D, C
	or B can take the exam instead of only standing in front of an orb: a Gate of its own under the exam
	centre, a few halls that each ask one thing, and a person at the end of it.

		D   The Yard          what a blow is for: slip it, then answer. Proctor Ha, who teaches it
		C   Two Names         one place, two names on the list: the rival this life was born to meet
		B   The Whole House   a full floor to look after. Examiner Noh, a B-rank for twenty years

	Passing gives the rank, a weapon of that rank with two stars at least, and a page in your record.
	Nobody has to: the orb still gives the rank to whoever only wants the rank. Falling costs nothing;
	the letter comes again after the next Gate.

	The halls are the class trials' own (server/HunterLive/ClassTrial, TrialHalls), with goals and
	guards every class can meet. The same exam for everyone who walks in: what lives in it is set by
	the rank you are leaving, never by you.

		RankExams.defs[letter]                 one exam, in the class trials' shape
		RankExams.gates                        the doors (Spec.storyDungeons)
		RankExams.pick(id, life, rival?) -> def   the exam behind a door, for this life
		RankExams.cards(letter, form, foe) -> choice   the card's own choice (Events/RankDay)
]]
local HA = "Proctor Ha"
local NOH = "Examiner Noh"

local defs: { [string]: any } = {
	D = {
		theme = "fort",
		way = "guardian", -- (how they come in: client/BossStagings)
		title = "The D-rank exam: The Yard",
		bossName = HA,
		bossTitle = "Has marked nine hundred exams, and winced at most of them",
		hunter = { class = "tanker", sub = "bulwark", tier = 0, rank = 1, name = HA, hp = 0.8, dmg = 0.85 },
		trial = { tier = 1, exam = "D", rank = 1, hp = 1, dmg = 1, lead = 1.2, line = "An exam. Every hall asks one thing of you. Nobody dies in here." },
		stages = {
			{ name = "The Long Yard", goal = "duel", foes = { 1, 1 }, hp = 2.6, dmg = 0.9, rule = "answer", say = "It only opens after it swings. Slip the blow, then strike.", tip = "Wait for its swing. Dodge it, or guard at the last moment, then hit." },
			{ name = "The Chalk Ring", goal = "hold", time = 24, radius = 14, alive = 3, hp = 1, dmg = 0.8, say = "Stay in the ring until the time is up.", tip = "Dodge along the ring, not out of it." },
			{ name = "The Proctor's End" },
		},
		keeper = {
			{ rule = "answer", say = "Ha won't open up until you've slipped a blow. Watch the shield.", tip = "First half: slip a blow, then strike." },
			{ rule = "none", say = "Ha throws the shield away. No more lessons.", tip = "Second half: nothing guards the Proctor now. Keep moving." },
		},
		beats = {
			enter = {
				{ who = HA, line = "Forget the orb. I want to see if you can fight, {you}. Two halls, then me." },
				{ who = HA, line = "Fall and we pull you out. It costs you a bruise and an afternoon." },
			},
			cleared = { [1] = { { who = HA, line = "You waited. Most of them don't wait. Next hall." } }, [2] = { { who = HA, line = "Still in the ring. Good. My turn." } } },
			boss = { { who = "{boss}", line = "*rolls both shoulders, and picks up a shield with four hundred dents in it*", tone = "boss" } },
			won = { { who = HA, line = "Stop. Stop! You've passed. Somebody get me a chair." }, { who = HA, line = "D-rank, {you}. With a mark I've given three times." } },
			lost = { { who = HA, line = "Up you get. You'll have another letter after your next Gate." } },
			fled = { { who = HA, line = "Walking out is allowed. The yard isn't going anywhere." } },
		},
	},
	C = {
		theme = "ridge",
		way = "dark",
		title = "The C-rank exam: Two Names",
		bossName = "Your rival",
		bossTitle = "The other name on the list",
		hunter = { class = "fighter", tier = 0, rank = 2, name = "Your rival", hp = 0.8, dmg = 0.85 },
		trial = { tier = 1, exam = "C", rank = 2, hp = 1, dmg = 1, lead = 1.2, line = "One C-rank place this month, and two names on the list." },
		stages = {
			{ name = "The Race Up", goal = "chain", count = 8, gap = 9, alive = 4, hp = 0.9, dmg = 0.8, say = "Eight in a row, no more than nine seconds apart. Somebody else is counting too.", tip = "Hurt two or three before you finish one." },
			{ name = "The Two Doors", goal = "duel", foes = { 2 }, hp = 2.6, dmg = 0.9, rule = "turn", say = "Two of them, and only the marked one can be hurt.", tip = "Hit the marked one, and keep the other in sight." },
			{ name = "The Shelter", goal = "guard", thing = "shelter", what = "The shelter", time = 40, alive = 4, bite = 2.4, dmg = 0.9, say = "There are people in that shelter. Keep it standing.", tip = "Hit each one once, so that they come for you." },
			{ name = "The Top" },
		},
		keeper = {
			{ rule = "quiet", say = "{rival} is waiting for you to rush in. Don't.", tip = "First: leave them alone for two seconds, then strike." },
			{ rule = "answer", say = "{rival} has stopped smiling. Slip the blow, then answer.", tip = "Second: slip a blow, then strike." },
			{ rule = "none", say = "No tricks left. It's only the two of you now.", tip = "Last: nothing guards them. They hit their hardest." },
		},
		beats = {
			enter = { { who = HA, line = "One place, {you}. The other name on the list is {rival}. I don't write these lists." } },
			cleared = { [2] = { { who = "{rival}", line = "You're slower than they told me. No, wait. You're not." } } },
			boss = { { who = "{boss}", line = "*is already at the top, sitting on a rock, and gets up*", tone = "boss" } },
			won = { { who = "{rival}", line = "All right. All right! Go and be a C-rank, {you}." } },
			lost = { { who = "{rival}", line = "I'll tell them it was close. It was close." } },
			fled = { { who = "{rival}", line = "Come back, then. I don't want it like this." } },
		},
		-- (what the two of you have been through: Events/Life_Rival's turn)
		ally = {
			enter = { { who = HA, line = "One place, {you}. The other name is {rival}. I hear you two are friends. I'm sorry." } },
			boss = { { who = "{boss}", line = "*holds out a hand first, and you shake it, and then you both step back*", tone = "boss" } },
			won = { { who = "{rival}", line = "Ha! Good. If it wasn't me, I wanted it to be you. Dinner. You're paying." } },
			lost = { { who = "{rival}", line = "Get up, get up. I'm giving them my place back. We'll do it again properly." } },
		},
		enemy = {
			enter = { { who = HA, line = "One place, {you}. The other name is {rival}, who asked for this date when they heard it was yours." } },
			boss = { { who = "{boss}", line = "*doesn't say anything at all*", tone = "boss" } },
			won = { { who = "{rival}", line = "Don't help me up." } },
			lost = { { who = "{rival}", line = "Remember this one. I will." } },
		},
	},
	B = {
		theme = "colosseum",
		way = "hunter",
		title = "The B-rank exam: The Whole House",
		bossName = NOH,
		bossTitle = "B-rank for twenty years. Nobody has taken the title off this one",
		hunter = { class = "ranger", tier = 0, rank = 3, name = NOH, hp = 0.85, dmg = 0.9 },
		trial = { tier = 1, exam = "B", rank = 3, hp = 1, dmg = 1, lead = 1.2, line = "A B-rank doesn't clear a room. A B-rank looks after one." },
		stages = {
			{ name = "The Right One First", goal = "marks", count = 5, gap = 14, alive = 5, hp = 1.2, dmg = 0.9, say = "The marked one, then the next. Leave the rest.", tip = "Only bring down the one with the mark. The wrong one sets you back." },
			{ name = "The Second Guard", goal = "duel", foes = { 1, 1, 1 }, hp = 2.8, dmg = 0.95, rule = "mix", rules = { "answer", "quiet", "still" }, each = true, say = "Three of them, and each opens a different way.", tip = "Read the line at the top before you strike." },
			{ name = "The Lit Ring", goal = "seals", count = 7, radius = 10, alive = 4, hp = 1.1, dmg = 0.9, say = "They only count when they fall inside the light.", tip = "Stand in the light and let them come to you." },
			{ name = "The House Watches" },
		},
		keeper = {
			{ rule = "answer", say = "Noh wants to see your feet. Slip the blow, then strike.", tip = "First: slip a blow, then strike." },
			{ rule = "seal", say = "Noh keeps out of the light. Make it come to you.", tip = "Second: Noh can only be hurt inside the lit ring." },
			{ rule = "none", say = "Noh laughs, and stops holding back.", tip = "Last: nothing guards Noh now, and it's the hardest part." },
		},
		beats = {
			enter = { { who = NOH, line = "They've opened the seats for this one, {you}. Don't look up. Everybody looks up." } },
			cleared = { [2] = { { who = NOH, line = "You read them before you hit them. All right. Now I'm interested." } } },
			boss = { { who = "{boss}", line = "*takes off a coat with twenty years of rank pins on it, and folds it*", tone = "boss" } },
			won = { { who = NOH, line = "There it is. Listen to them up there! That's for you, {you}." }, { who = NOH, line = "Take this pin. It was my first. I've been waiting for somebody to give it to." } },
			lost = { { who = NOH, line = "You were winning until you wanted to. Next Gate, next letter. Come back." } },
			fled = { { who = NOH, line = "Out the side door. I've used it myself." } },
		},
	},
}

-- the doors: what is behind them is picked for the life that walks in
local gates: { [string]: any } = {}
for L, d in defs do
	local rooms = {}
	for _, s in d.stages do
		table.insert(rooms, { name = s.name })
	end
	gates["rank_exam_" .. L] = {
		safe = true, theme = d.theme, title = d.title, bossName = d.bossName, bossTitle = d.bossTitle,
		bossKind = "minotaur_champion", bossScale = 1, -- (if their own body can't be made)
		trial = d.trial, rooms = rooms, beats = d.beats,
	}
end

local RankExams = { defs = defs, gates = gates }

-- a class for the rival: never yours, and the same one for the whole life
local CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
function RankExams.rivalClass(life: any, mine: string?): string
	local n = 0
	for c in string.gmatch(tostring(life and life.id or "") .. tostring(life and life.last or ""), ".") do
		n = (n * 31 + string.byte(c)) % 9973
	end
	local open = {}
	for _, id in CLASSES do
		if id ~= mine and id ~= "healer" then
			table.insert(open, id)
		end
	end
	return open[n % #open + 1]
end

local function named(x: any, rival: string): any
	if type(x) == "string" then
		return (string.gsub(x, "{rival}", rival))
	elseif type(x) ~= "table" then
		return x
	end
	local out = {}
	for k, v in x do
		out[k] = named(v, rival)
	end
	return out
end

function RankExams.letter(id: string?): string?
	return if type(id) == "string" then string.match(id, "^rank_exam_(%u)$") else nil
end

-- rival: the first name of the one this life was born to meet (LifeStory's {lsRival})
function RankExams.pick(id: string?, life: any, class: string?, rival: string?): any
	local L = RankExams.letter(id)
	local d = L and defs[L]
	if not d then
		return nil
	end
	local who = rival or "Rowan"
	local out = named(d, who)
	if L == "C" then
		-- (friends or enemies by now: the two of you talk like it)
		local f = life and type(life.flags) == "table" and life.flags or {}
		local turn = if f.ls_rival_ally then "ally" elseif f.ls_rival_enemy then "enemy" else nil
		for k, v in (turn and named(d[turn], who)) or {} do
			out.beats[k] = v
		end
		out.bossName = who
		out.hunter.name = who
		out.hunter.class = RankExams.rivalClass(life, class)
	end
	out.safe, out.rooms, out.class, out.once = true, out.stages, class or "fighter", true
	out.bossKind, out.bossScale = "minotaur_champion", 1
	return out
end

-- the name of the other one: the rival this life was born to meet, or somebody new when they are gone
local STRANGERS = { "Rowan", "Taesu", "Mirae", "Odalys", "Gerrit", "Yulha" }
function RankExams.rivalName(sim: any, life: any): string
	local story = sim and sim.pack and sim.pack.lifeStory
	local rel = story and story.cast and life and life.ls and story.cast(sim, life, "rival")
	if rel then
		if rel.alive and type(rel.first) == "string" then
			return rel.first
		end
	else
		local people = life and life.vary and life.vary.people
		local p = people and people.rival
		if p and type(p.first) == "string" then
			return p.first
		end
	end
	return STRANGERS[#tostring(life and life.first or "") % #STRANGERS + 1]
end

local FOE = { D = { 8, 2, 4 }, C = { 13, 3, 5 }, B = { 19, 3, 6 } }
local BATTLE = { D = "goblin_chief", C = "brood_mother", B = "orc_warlord" }
local FROM = { D = "e", C = "d", B = "c" }
local RANK = { D = 2, C = 3, B = 4 }
local HINT = {
	D = "Two halls, then Proctor Ha. Pass and you get the rank and a two-star weapon. Nobody dies in there.",
	C = "Three halls, then the other name on the list. Pass and you get the rank and a two-star weapon. Nobody dies in there.",
	B = "Three halls, then Examiner Noh. Pass and you get the rank and a two-star weapon. Nobody dies in there.",
}
local WON = {
	D = "You passed the exam in the yard. Proctor Ha needed a chair. Your new card says D, and it has a small gold line that the orb doesn't give.",
	C = "One place, and it's yours. The other name on the list walked down with you, talking the whole way. Your new card says C, and it has a small gold line that the orb doesn't give.",
	B = "The whole house stood up. Examiner Noh pinned an old B-rank pin on you with both hands. Your new card has a small gold line that the orb doesn't give.",
}
-- the choice on the letter's card
function RankExams.choice(L: string, form: string): any
	local halls = {}
	for _ = 1, #defs[L].stages - 1 do
		table.insert(halls, "halls_" .. FROM[L])
	end
	local clear = { "hw_on_aw_reassess_" .. L, "hw_reassess_waiting" }
	return {
		label = "Take the exam",
		hint = HINT[L],
		go = true,
		story = "rank_exam_" .. L,
		halls = halls,
		stageName = "the exam's halls",
		battle = BATTLE[L],
		clash = { stat = "strength", foe = "The exam", enemy = "gate_" .. FROM[L], coins = FOE[L][2], base = FOE[L][1], coinPower = FOE[L][3], fight = true, fixed = true, boss = true },
		win = { form = form, strength = { 1, 2 }, agility = { 1, 2 }, setFlags = { "reassessed", "exam_" .. L }, clearFlags = clear, loot = { rank = RANK[L], chance = 1, minStars = 2 }, codex = { "lore_reassessment" }, log = WON[L] },
		lose = { strength = { 0, 1 }, clearFlags = clear, log = "You didn't pass this time. Nothing is lost: another letter comes after your next Gate." },
		fled = { clearFlags = clear, log = "You walked out of the exam. Another letter comes after your next Gate." },
	}
end

return RankExams
