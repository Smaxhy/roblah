--[[
	ACT 3 OF THE MONARCHS AGAINST THE MEASURE: KINGS WITHOUT WORLDS (BitLeveling, ORIGINAL GAME CONTENT;
	docs/ENDGAME_ARCS.md). The four Monarchs of the hourly invasion (Hunter/Invasion/Lords) aren't conquerors:
	their worlds were finished. The one you have beaten most often stands on your roof and asks for a truce.

		the roof        tk_roof_<king>    (Events/Measure_Act3) once, after act 2, for the same ranks as act 2
		                a choice that is remembered: tk_trust, tk_pay or tk_away (HELP), and who it was: tk_with_<king>
		the way in      tk_door           the year after, or from the Hunter record (the same button)
		the Gate        measure_3         three halls in THAT Monarch's finished world (HunterLive/Measure/Kings), then
		                                  THE PLUMB LINE (HunterLive/Measure/Plumb)
		                trusted           it fights beside you from the first hall to the last
		                made to pay       it stands in the last room and fights the Measure for itself: mind its blows
		                sent away         it is what waits for you in the third hall
		afterwards      tk_piece_<king>   a piece of its crown, given or taken
		the raid        tk_again -> measure_3r: each hour another of the four worlds is open

	MeasureArc merges `gates` into its own and asks year() here; shape() makes the Gate for whoever opens it.
	What is kept is the life's own flags (tk_*). The numbers are the same for everybody (tests/scale_fixed_check).
]]
local M: any = {}

M.LIVE = true -- (false: no card, no button, no year of it)
M.RANK = 6 -- (S)
M.BOSS = "measure_plumb"
M.ORDER = { "corrow", "isaura", "marrowen", "saverne" }
M.FIRST = "marrowen" -- (who comes when you have never beaten any of them)

local TRIAL = { tier = 2, hp = 1.5, dmg = 1.5, lead = 4.6, line = "This world is finished. Nothing in it is out of place, and nobody is left to put it back." }
local RAID = { tier = 2, hp = 1.6, dmg = 1.65, lead = 5.2, line = "Another world, just as white. The line across it has been drawn again, a little deeper." }

-- each of the four: how it is spoken of, its world, what is left lying about in there, and what it says
M.KINGS = {
	corrow = {
		he = "he", him = "him", his = "his", world = "The Silent Belfry", theme = "kw_corrow", thing = "bell", things = "bells",
		halls = { "The White Square", "The Hanging Street", "Under The Last Bell" }, last = "Where The Bells Were",
		back = "It rings, once. That's what a morning sounded like here.",
		says = {
			enter = "This was a square. There was a market on it, on Fridays. I rang for it.",
			carry = "Those are mine. Put them back where they hung. Any order. I'll hear if it's right.",
			hang = "They came when I rang. That's why they're hanging there. Cut them down.",
			boss = "It comes straight down. It always came straight down. Don't stand on the line, {you}!",
			pinned = "It has me. Cut the line, or leave me here. I'd understand.",
			free = "You came back. Nobody has ever come back.",
			low = "Hold it there. I still have one toll left in me.",
			won = "Listen. Do you hear that? No. Neither do I. It's the first quiet I ever liked.",
			alone = "I'm not here for you. Keep out from under my bell.",
			kneel = "Enough. You ring true. Go on, then. It's behind that door.",
			later = "You again. I hope you've kept my piece of the crown polished.",
		},
	},
	isaura = {
		he = "she", him = "her", his = "her", world = "The Still Rain", theme = "kw_isaura", thing = "pane", things = "panes of glass",
		halls = { "The White Terrace", "The Hanging Garden", "The Last Window" }, last = "Where The Rain Was",
		back = "The light goes through it, and the floor is blue for a moment.",
		says = {
			enter = "It rained here every evening. People put cups out, to hear it. Look up. Nothing.",
			carry = "Four panes of the great window. I know what order they go in. It doesn't matter any more.",
			hang = "My gardeners. It hung them up to dry, like washing. Cut the lines.",
			boss = "Straight down. Never a curve in it. Stand between the lines, {you}, as you did in my rain.",
			pinned = "I can't move. Cut it, or go. Don't stand there and look at me.",
			free = "You looked back. Hm. I'll remember that.",
			low = "One more rain. The last one. I was saving it.",
			won = "I forgot what a sky does when nobody is measuring it.",
			alone = "I don't fight for you. I fight near you. Mind the glass.",
			kneel = "Stop. You've broken enough. The door's behind me.",
			later = "Oh. You. Shall we pretend we haven't met?",
		},
	},
	marrowen = {
		he = "she", him = "her", his = "her", world = "The Mown Field", theme = "kw_marrowen", thing = "sheaf", things = "sheaves",
		halls = { "The White Acre", "The Hanging Row", "The Last Swath" }, last = "Where The Field Was",
		back = "It takes root. One red blade, and then a whole hand's breadth of field.",
		says = {
			enter = "Red to the edge of the sky, this was. You could hear it grow. Mind your feet. It's only paint now.",
			carry = "Four sheaves it missed. Set them down in the middle. They'll know what to do.",
			hang = "My reapers. They were good. Cut them down and don't let them touch the ground hard.",
			boss = "It only knows down. So keep to the side of it, {you}, and cut when it's stuck!",
			pinned = "Well. Pinned like a scarecrow. Cut me loose, or finish it without me.",
			free = "Ha! You're a bad farmer, going back for one stalk. I like it.",
			low = "One more season. Stand back. This is going to be a harvest.",
			won = "Look down. By your foot. Something's growing.",
			alone = "I cut what stands in front of me. Don't be that.",
			kneel = "Good arm. Good back. Go through. It's in there, sharpening.",
			later = "My favorite weed. Still standing? Good. So am I.",
		},
	},
	saverne = {
		he = "he", him = "him", his = "his", world = "The Drained Sea", theme = "kw_saverne", thing = "shell", things = "shells",
		halls = { "The White Shore", "The Hanging Fleet", "The Lowest Tide" }, last = "Where The Sea Was",
		back = "There's a sea in it. A small one. It's still going in and out.",
		says = {
			enter = "You're standing under eleven fathoms of water. You would have been.",
			carry = "Four shells. Each one has a tide in it. Carry them gently and don't listen too long.",
			hang = "My crew. It hung them where the masts were. Cut the lines. They know how to fall.",
			boss = "It's an anchor with nothing to hold. Straight down. Let it bite the floor, {you}, and then hit it!",
			pinned = "I've been under heavier. Cut it if you can. If you can't, go. Ships do.",
			free = "Nobody ever threw me a line before. Only at me.",
			low = "The sea's coming in. Mine. Hold on to something.",
			won = "Salt. Do you smell that? It's been a very long time.",
			alone = "The water doesn't choose who it lands on. Swim.",
			kneel = "Enough. You float. Very well. It's down there.",
			later = "I know you. Hold your breath anyway.",
		},
	},
}
M.BOSS_TIPS = {
	"It falls on its lines, straight down. Stand between them, and hit it while it's stuck in the floor.",
	"A line holds your ally fast. Stand by it and strike the line three times, or it takes them out of the fight.",
	"Halves, quarters, eighths: the gaps get smaller. Stay near the middle of one and step, don't run.",
}

-- (the halls for everybody; the third is the Monarch's own when it was sent away: shape())
local STAGES = {
	{
		name = "The White Hall", goal = "carry", foes = 9, alive = 4, hp = 1, kind = "measure_clerk",
		say = "Four things are left of this world. Carry them to the ring in the middle.",
		tip = "Walk up to one and it comes with you. Bring it into the ring. If you fall it lies where you fell.",
	},
	{
		name = "The Hanging Hall", goal = "hang", foes = 8, alive = 4, hp = 0.9, kind = "measure_rod",
		say = "People hang here on white lines. Strike each line where it meets the floor.",
		tip = "Go to the foot of a line and strike it four times. When it breaks, whatever is near it falls over.",
	},
	{
		name = "The First Cut", goal = "cut", foes = 8, alive = 4, hp = 0.9, kind = "measure_weight",
		say = "One line cuts this hall in two. No blow gets over it. Fight what stands on your own side.",
		tip = "You can only hurt what is on your side of the line. It moves: watch the floor and step off it.",
	},
	{ name = "The Point" },
}
local ALONE = {
	name = "The Monarch", goal = "king", foes = 1, hp = 1, kind = "demon_noble",
	say = "You sent it away. This is where it went.",
	tip = "Its blows are the ones from the street, and every one has a way out. It yields before it falls.",
}

local function gate(id: string, title: string, trial: any, beats: any): any
	return {
		id = id, measure = true, safe = true, own = "plumb", act = 3, theme = "kw_marrowen", title = title,
		bossName = "The Plumb Line", bossTitle = "It has never leaned", bossKind = "measure_plumb", bossScale = 1.65,
		trial = trial, stages = STAGES, rooms = STAGES, beats = beats,
	}
end
M.gates = {
	measure_3 = gate("measure_3", "Kings Without Worlds", TRIAL, {
		enter = {
			{ who = "Warden Seo", line = "I can hear you, {you}, but I can't see you. It's all white on my side. Is there a floor?" },
			{ who = "Warden Seo", line = "Then follow the line. There's only the one, isn't there? Something drew it." },
		},
		cleared = {
			[1] = { { who = "Warden Seo", line = "I've got color! One corner of it. Whatever you did, do it again." } },
			[2] = { { who = "Warden Seo", line = "People are coming out of your door, {you}. They're asking me what year it is." } },
			[3] = { { who = "Warden Seo", line = "Something is above you. Right above you. Don't stand still!" } },
		},
		boss = { { who = "{boss}", line = "*it hangs in the air, quite still, and its point is over your head*", tone = "boss" } },
		phase = {
			[2] = { { who = "Warden Seo", line = "Quarters now! It's cutting smaller. If it pins somebody, go to the line and strike it!" } },
			[3] = { { who = "Warden Seo", line = "Eighths! It's running out of floor to cut!" } },
		},
		won = { { who = "Warden Seo", line = "The line's gone, {you}. The one across everything. I can see grass on your boots." } },
		lost = { { who = "Warden Seo", line = "Got your sleeve. Up. It drew the line right where you'd been standing." } },
		fled = { { who = "Warden Seo", line = "Out you come. It isn't going anywhere. Nothing in there is." } },
	}),
	measure_3r = gate("measure_3r", "The Plumb Line, Again", RAID, {
		enter = { { who = "Warden Seo", line = "It's hung up again, {you}. Another of the four worlds this time. They were all finished the same way." } },
		boss = { { who = "{boss}", line = "*it finds the spot over your head at once. It has done this before*", tone = "boss" } },
		won = { { who = "Warden Seo", line = "Bent it! I heard it from here. It'll take a while to hang straight." } },
		lost = { { who = "Warden Seo", line = "We've got you. Straight down, every time, and it still works. Mind the lines." } },
		fled = { { who = "Warden Seo", line = "Leave it hanging, then. It's good at that." } },
	}),
}
do
	local again = {}
	for i, s in STAGES do
		again[i] = table.clone(s)
		if s.foes then
			again[i].foes = s.foes + 2
		end
	end
	M.gates.measure_3r.stages, M.gates.measure_3r.rooms, M.gates.measure_3r.raidOf = again, again, "measure_3"
end

M.HELP = {
	tk_trust = "It fights beside you in every hall. The Plumb Line will try to pin it: cut it loose.",
	tk_pay = "It owes you, and it pays with its blade: in the last room it fights the Measure too, and it doesn't look where you stand.",
	tk_away = "It waits for you in the third hall. It doesn't fight at the end, and nothing can be pinned but you.",
}
M.PICKS = { "tk_trust", "tk_pay", "tk_away" }

-- what it leaves behind, one for each class (Hunter/Measure/Arms)
M.ARM = {
	fighter = "mk_dead_weight", tanker = "mk_white_ground", assassin = "mk_two_cuts", ranger = "mk_straight_down", mage = "mk_crown_shard", healer = "mk_cut_loose",
}
M.STARS = 3
-- (what the hall says when it is down: server/HunterLive/Measure/Prize)
M.PRIZE = { title = "title_off_the_line", wins = "tk_wins", done = "tk_plumbed", who = "The Plumb Line", found = "Where its point went in: ", none = "There was nothing under its point you don't have already.", named = " And a title: Off The Line." }
-- the button and the words over it on the Hunter record, by M.at
M.VIEW = {
	roof = { "Kings Without Worlds", "Somebody is standing on your roof. No Gate, no alarm. You know that crown.", "GO UP ON THE ROOF" },
	door = { "Kings Without Worlds", "A door in the air over your roof, and behind it a world that is finished. Three halls, and what hangs over the last one. Alone or with your party.", "GO THROUGH IT" },
	again = { "The Plumb Line", "It fell %s. Another world hangs on it every hour. Every win puts a star on your Plumb Line's piece, up to 5. As often as you like, alone or with your party.", "FACE THE PLUMB LINE AGAIN" },
}
M.BEST = 5

local function flags(life: any): any
	return if type(life) == "table" and type(life.flags) == "table" then life.flags else {}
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
-- which of the four it is: the one who came; before that, the one beaten most often (Invasion/Spoils counts)
function M.king(life: any): string
	local f = flags(life)
	for _, id in M.ORDER do
		if f["tk_with_" .. id] then
			return id
		end
	end
	local best, n = M.FIRST, 0
	for _, id in M.ORDER do
		local x = tonumber(f["beat_" .. id]) or 0
		if x > n then
			best, n = id, x
		end
	end
	return best
end
-- (an invasion was won: whoever took part)
function M.beat(life: any, id: string)
	if type(life) == "table" and type(life.flags) == "table" and M.KINGS[id] then
		life.flags["beat_" .. id] = (tonumber(life.flags["beat_" .. id]) or 0) + 1
	end
end
-- the mod menu's way in (AdminTools/Latest ops.measure): the card for `to`, and what has to be remembered for it
function M.menu(life: any, to: string, king: any, pact: any): string
	local f = life.flags
	local id = if M.KINGS[king] then king else M.king(life)
	if to == "card" or M.KINGS[king] or pact then
		for _, k in M.ORDER do
			f["tk_with_" .. k] = nil
		end
		for _, p in M.PICKS do
			f[p] = nil
		end
	end
	if to == "card" then
		return "tk_roof_" .. id
	end
	if not M.pick(life) then
		f[if table.find(M.PICKS, "tk_" .. tostring(pact)) then "tk_" .. pact else "tk_trust"] = true
	end
	if not f["tk_with_" .. id] then
		f["tk_with_" .. id] = true
	end
	if to == "halls" then
		f.tk_filmed = nil
	end
	return if to == "raid" then "tk_again" else "tk_door"
end
-- what it says first in every invasion after this one is over; nil: what it always says
function M.greets(life: any, id: string): string?
	local f = flags(life)
	return if f.tk_plumbed and f["tk_with_" .. id] and M.KINGS[id] then M.KINGS[id].says.later else nil
end
-- where a life is in it: "roof" (somebody is still to come), "door" (go in), "again" (the raid)
function M.at(life: any): string
	if flags(life).tk_plumbed then
		return "again"
	end
	return if M.pick(life) then "door" else "roof"
end
function M.card(life: any, at: string?): string
	local a = at or M.at(life)
	return if a == "again" then "tk_again" elseif a == "door" then "tk_door" else "tk_roof_" .. M.king(life)
end

-- the Gate for whoever opens it: that Monarch's world, or the hour's in the raid; and its own third hall
-- when it was sent away. `def` is a copy already (HunterLive/ClassTrial pick)
function M.shape(def: any, life: any, now: number?): any
	local mine = M.king(life)
	local world = if def.raidOf then M.ORDER[math.floor((now or os.time()) / 3600) % #M.ORDER + 1] else mine
	local W = M.KINGS[world]
	def.king, def.world, def.theme = mine, world, W.theme
	def.pact = M.pick(life) or "tk_trust"
	local stages = {}
	for i, s in def.stages do
		local x = table.clone(s)
		x.name = W.halls[i] or W.last
		stages[i] = x
	end
	if def.pact == "tk_away" and not def.raidOf then
		local x = table.clone(ALONE)
		x.name = W.halls[3]
		stages[3] = x
	end
	def.stages, def.rooms = stages, stages
	return def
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
-- the year turns (MeasureArc.year calls it, for whoever may): the roof once, a year after the four names at
-- the earliest; the way in the year after; the piece of a crown when it is over
function M.year(life: any)
	life.scheduled = life.scheduled or {}
	life.history = life.history or {}
	local at, h = M.at(life), life.history
	local id = M.card(life, at)
	if at == "roof" and not waiting(life, id) then
		if life.age > (tonumber(h.td_page) or life.age) then
			table.insert(life.scheduled, { event = id, age = life.age })
		end
	elseif at == "again" then
		local piece = "tk_piece_" .. M.king(life)
		if not h[piece] and not waiting(life, piece) then
			table.insert(life.scheduled, { event = piece, age = life.age })
		end
	elseif at == "door" and not waiting(life, "tk_door") and life.age - (tonumber(h.tk_door) or -10) >= 3 then
		table.insert(life.scheduled, { event = "tk_door", age = life.age })
	end
end

return M
