--[[
	WHAT THERE IS TO DO IN THE SHATTERED SKY (BitLeveling, shared): every number and every word of play in one place.
	Places are the land's own (Hunter/SkyLand). Money is a share of what a mission pays and XP a share of what an island's
	crossing gives, both at the region's own rank (or the Hunter's, if that is lower); the monsters are as strong as their
	region, never as strong as the Hunter. What pays in full once a day pays AGAIN times as much after that.
]]
local Rules = {}

Rules.AGE = 12 -- (nobody younger, and nobody without a badge)
Rules.AGAIN = 0.35
Rules.XP = { 900, 1250, 1800, 2500, 3500, 5000 } -- (by rank, the same as an island's)

-- the beast somebody without one is lent, and a Mage who cannot fly yet (Hunter/Rides.STABLE)
Rules.LENT = { beast = "longwake", level = 249 }

-- THE LEAP: from a stone to the next one, or off an island onto its road. Only on a beast's back.
-- reach: studs from a stone's middle, or from where a road begins, a leap still counts; time: seconds in the air for each
-- 80 studs; turn: how far off the way you look a stone may lie (the cosine)
Rules.LEAP = { reach = 15, edge = 34, time = 0.98, turn = 0.35, again = 0.25, most = 135 }
-- THE FALL: nobody is hurt. The wind sets you down on the lowest island of the region you fell in
Rules.FALL = { keep = 0.75, safe = 5 }

-- ── who waits there, and what they say when there is nothing to do for them ───
Rules.FOLK = {
	{ name = "Kessa", isle = "I01", at = { -113, 3 }, look = { -96, 10 }, seed = "sky:kessa", female = true, say = {
		"Hold jump. She goes from stone to stone by herself.", "Fell off? Everybody does. The wind brings you back.", "Every island has a chest. Some are well hidden.",
	} },
	{ name = "Varo", isle = "I01", at = { -190, 14 }, look = { -170, 8 }, seed = "sky:varo", say = {
		"One round, five minutes. She's never late.", "Blow the horn at the wharf. If nobody rides her, she hurries.", "From her back you see all six regions.",
	} },
	{ name = "Tovan", isle = "I11", at = { 31, 28 }, look = { 0, 0 }, seed = "sky:tovan", say = {
		"Hot stone, cold wind. That's all a market needs.", "Walk on the dark side of a chimney.", "The far islands? I drew half of them. The other half drew me.",
	} },
}

-- ── the story, one after another ──────────────────────────────────────────────
--[[
	do = "fetch"  ride to a place and pick something up       "talk"  bring it (or the news) to somebody
	     "board"  step on the whale                           "wake"  be on its back where the old river bends
	     "land"   get off at that hub
	secs: it has to be done in that time, or it goes back a step (back)
]]
Rules.QUESTS = {
	{
		id = "Q01", rank = 1, name = "A borrowed harness", giver = "Kessa", ride = true,
		ask = "No beast? Take mine. A bundle lies on Button Field, out east. Bring it to me.",
		steps = {
			{ go = "fetch", isle = "I02", at = { 6, 0 }, what = "bundle", name = "The bundle", line = "Get the bundle on Button Field", got = "Got it. Back to Kessa." },
			{ go = "talk", who = "Kessa", name = "Kessa", line = "Bring the bundle to Kessa" },
		},
		done = "That's a tidy knot. Here: your first route slip, and a blade.",
		pay = 1.4, xp = 0.6, item = "reededge",
	},
	{
		id = "Q02", rank = 2, name = "Read the wake", giver = "Varo",
		ask = "This brass case goes to Tovan at Rivet Market. Take the whale. And look back on the way.",
		steps = {
			{ go = "board", isle = "I01", what = "case", name = "The whale", line = "Step on the whale at the wharf" },
			{ go = "wake", what = "case", name = "The old river", line = "Look back over the clouds", got = "There it is: the old river. It bent right here." },
			{ go = "land", isle = "I11", what = "case", name = "Rivet Market", line = "Ride on to Rivet Market" },
			{ go = "talk", who = "Tovan", what = "case", name = "Tovan", line = "Bring the case to Tovan" },
		},
		done = "The old river runs right under our furnace. So the pump is real. Take this cloak.",
		pay = 1.4, xp = 0.6, item = "wr_leafsplit",
	},
	{
		id = "Q03", rank = 2, name = "The heat ladder", giver = "Tovan",
		ask = "My gauge frame hangs up on Hot Ladder. Bring it back fast, before it gets warm.",
		steps = {
			{ go = "fetch", isle = "I15", at = { -8, 14 }, what = "frame", name = "The gauge frame", line = "Get the frame on Hot Ladder", got = "It's ice cold. Hurry." },
			{ go = "talk", who = "Tovan", what = "frame", name = "Tovan", line = "Bring it back before it gets warm", secs = 60, back = 1, late = "Too warm. Get it again when it has cooled." },
		},
		done = "Still cold! Two sockets, two pins: one for water, one for wind. The Longwake is yours now.",
		pay = 1.8, xp = 0.7, beast = true,
	},
}

-- ── work that is always there: the note board at a hub ────────────────────────
Rules.JOBS = {
	{ id = "post", name = "Sky post", line = "Bring a letter to another island", verb = "Take a letter", pay = 0.7, xp = 0.16 },
	{ id = "hunt", name = "Too many of them", line = "End five of what lives on these islands", verb = "Take the hunt", need = 5, pay = 0.95, xp = 0.2 },
}
Rules.BOARD = { I01 = { -30, -58, 0.35 }, I11 = { 60, 24, 2.3 } } -- (x, z, turn)

-- ── what lives there: a few on every island but the hubs. They come back a while after the last one fell ──
Rules.NEST = {
	kinds = { low = { "burrowbud", "burrowbud", "millseed" }, cinder = { "coalskip", "kilnclaw", "coalskip" } },
	n = { sod80 = 2, basin240 = 3, lagoon480 = 5, mesa900 = 6 },
	near = 230, far = 520, -- (studs from the rim: they stand up, and are put away)
	again = 50, pay = 0.16, xp = 0.05,
}
Rules.CHEST = { pay = 0.5, xp = 0.06, chance = 0.35, stars = 2 } -- (each once a day)
-- THE ISLAND BOOK: the first time on an island; and all ten of a region
Rules.BOOK = { pay = 0.12, xp = 0.05, all = { pay = 2, xp = 0.5, shards = 6, chance = 1, stars = 3 } }

return Rules
