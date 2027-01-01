--[[
	THE AUTHORITY (BitLeveling, ORIGINAL GAME CONTENT; docs/LEVELER.md part B). What opens only for a Hunter whom THE
	SYSTEM chose when it fell: one in ten thousand (shared/Beneath/Config INHERIT). It is the PLAYER's, for ever
	(profile.Data.authority), and every later life can take it up again where it was left.

	It is five things they learn to do, from a small tool to an order over the whole field. Nothing of it is bought
	and no point goes into it:
	  - each STEP is opened by a trial only an heir can walk into (Games/BitLeveling/HeirTrials);
	  - each ability has three FORMS: the next one comes when it was used often enough AND its mission is done.

	Plain data and pure functions: the server applies it (server/HunterLive/Authority), the client shows it
	(client/UI/LevelerPanel, client/HeirFx). Nothing in here can give it to anybody.

		Authority.clean(raw) -> record | nil      a saved record made safe (nil: not an heir)
		Authority.form(rec, n) -> 0..3            the form of step n's ability (0: not opened)
		Authority.of(n, form) -> numbers          what it does at that form
		Authority.ready(rec, n) -> boolean, line  is the next form there? what is missing, in words
		Authority.back(level) -> 0..5             a later life has the first so many of its steps back at this level
		Authority.share(rec, level?) -> own, health    what the path itself adds (Hunter/Scaling "own")
]]
local Authority = {}

Authority.STEPS = 5
Authority.FORMS = 3
-- pale white and dark violet: an heir's own two colours
Authority.PALE = { 236, 240, 255 }
Authority.VIOLET = { 74, 46, 122 }
-- THE SYSTEM's hand, when it writes to an heir (client/Beneath/Panel): the letters, the wrong ones, the two lines
Authority.HAND = { text = { 240, 232, 255 }, wrong = { 214, 222, 255 }, line = { 150, 118, 255 } }

-- cool: seconds; mp: a share of full MP. Each entry of `form` is one form of it, I to III
Authority.ABILITIES = {
	{
		id = "read", name = "The Reading", key = "Read",
		say = "You see where a foe is weak, and what it will do next.",
		cool = { 14, 12, 10 }, mp = { 0.06, 0.06, 0.05 },
		-- time: how long you see it; side: how much harder a blow into the weak side lands; foes: how many at once
		form = { { time = 8, side = 0.10, foes = 1, reach = 60 }, { time = 11, side = 0.15, foes = 3, reach = 75 }, { time = 15, side = 0.20, foes = 8, reach = 90 } },
		grows = { "One foe.", "Three foes, and for longer.", "Every foe near it, and nearly twice as long as at first." },
		uses = { 0, 40, 180 },
	},
	{
		id = "lift", name = "The Lift", key = "Lift",
		say = "What you look at leaves the ground. Press again and it flies where you point.",
		cool = { 20, 18, 16 }, mp = { 0.14, 0.13, 0.12 },
		-- hold: seconds in the air; hit: the throw, x a move's unit; boss: a boss is only held this long
		form = { { hold = 2.4, foes = 2, hit = 2.2, reach = 45, boss = 0 }, { hold = 3.2, foes = 5, hit = 3, reach = 55, boss = 0.5 }, { hold = 4, foes = 9, hit = 3.8, reach = 65, boss = 0.9 } },
		grows = { "Two small foes.", "Five, elites too.", "Nine, and even a boss loses its footing for a moment." },
		uses = { 0, 40, 160 },
	},
	{
		id = "hush", name = "The Hush", key = "Hush",
		say = "For a moment a foe can't do the thing it is known for.",
		cool = { 28, 25, 22 }, mp = { 0.18, 0.17, 0.16 },
		form = { { time = 2.5, boss = 1.2, foes = 1, reach = 50 }, { time = 3.5, boss = 1.8, foes = 4, reach = 60 }, { time = 4.5, boss = 2.4, foes = 12, reach = 70 } },
		grows = { "One foe's special is taken away.", "Four foes.", "Everybody round the one you point at." },
		uses = { 0, 30, 130 },
	},
	{
		id = "back", name = "Four Seconds", key = "Back",
		say = "You stand where you stood four seconds ago, with the Health you had.",
		cool = { 75, 65, 55 }, mp = { 0.22, 0.2, 0.18 },
		-- keep: how much of the Health lost since then comes back; safe: seconds nothing touches you after it
		form = { { keep = 0.5, safe = 0.4, cools = 0 }, { keep = 0.75, safe = 0.7, cools = 0 }, { keep = 1, safe = 1, cools = 4 } },
		grows = { "Half of the Health you lost comes back.", "Three quarters of it.", "All of it, and your moves are four seconds further along." },
		uses = { 0, 25, 100 },
	},
	{
		id = "order", name = "The Order", key = "Order",
		say = "Everything on the field stands still. Then it pays for it.",
		cool = { 150, 135, 120 }, mp = { 0.5, 0.48, 0.45 },
		-- still: seconds the field stands; boss: a boss of it; hit: what falls on each at the end, x a move's unit
		form = { { still = 2.2, boss = 1, hit = 7, reach = 60 }, { still = 3, boss = 1.5, hit = 10, reach = 80 }, { still = 3.8, boss = 2, hit = 13, reach = 110 } },
		grows = { "Two seconds, near you.", "Three seconds, a whole hall.", "Nearly four, as far as you can see." },
		uses = { 0, 15, 50 },
	},
} :: { any }
Authority.byId = {} :: { [string]: any }
for i, a in Authority.ABILITIES do
	a.n = i
	Authority.byId[a.id] = a
end

-- THE TRIALS: step n opens when Gate n is won (Games/BitLeveling/HeirTrials has the Gates themselves)
-- level: the Hunter Level this life needs to walk in, so that the path goes on for a long time
-- rule: what opens the foes in there to a blow (server/HunterLive/ClassTrial asks AuthorityArts.rule)
Authority.TRIALS = {
	{ id = "heir_1", rule = "weak", name = "What Comes Next", level = 130, line = "Something there tells you how it will strike. Believe it." },
	{ id = "heir_2", rule = "thrown", name = "Nothing On the Floor", level = 230, line = "You can't scratch it. What it calls up can." },
	{ id = "heir_3", rule = "hushed", name = "The Loud One", level = 350, line = "It wins by what it says. Make it stop." },
	{ id = "heir_4", rule = "undone", name = "The Same Hour Twice", level = 550, line = "You lose this one. Then you don't." },
	{ id = "heir_5", rule = "ordered", name = "The Empty Seat", level = 800, line = "The last one who sat there wants to see who comes." },
}
-- A LATER LIFE has what was opened, and not at once: an ability is back in its hands from this Hunter Level on (far
-- under the level its trial asks for, so the life that opened it never notices)
Authority.BACK = { 1, 60, 140, 220, 320 }
function Authority.back(level: number): number
	local n = 0
	for i, l in Authority.BACK do
		n = if level >= l then i else n
	end
	return n
end

-- THE MISSIONS, only an heir has them: two for each ability, the second and the third form wait for them
-- need: how often. what: what the server counts (server/HunterLive/Authority `did`)
Authority.MISSIONS = {
	{ id = "read2", ability = "read", form = 2, what = "readBoss", need = 10, name = "Ten Open Books", say = "Bring down 10 bosses you have read." },
	{ id = "read3", ability = "read", form = 3, what = "weakSide", need = 3, name = "Only Where It Is Weak", say = "Bring down 3 bosses with more than half of your damage in their weak side." },
	{ id = "lift2", ability = "lift", form = 2, what = "airFell", need = 15, name = "They Never Land", say = "Bring down 15 foes while they hang in the air." },
	{ id = "lift3", ability = "lift", form = 3, what = "struckWith", need = 40, name = "One Into the Other", say = "Hit 40 foes with what you threw." },
	{ id = "hush2", ability = "hush", form = 2, what = "midWord", need = 5, name = "In the Middle of a Word", say = "Take a boss's special away while it is drawing back, 5 times." },
	{ id = "hush3", ability = "hush", form = 3, what = "quietHall", need = 6, name = "A Quiet Hall", say = "Clear 6 halls where you hushed somebody and nobody hit you." },
	{ id = "back2", ability = "back", form = 2, what = "undone", need = 5, name = "That Did Not Happen", say = "From under a third of your Health back to over half, 5 times." },
	{ id = "back3", ability = "back", form = 3, what = "backAbove", need = 3, name = "By the Same Door", say = "Win 3 Gates above your rank, alone, with Four Seconds used in them." },
	{ id = "order2", ability = "order", form = 2, what = "tenStill", need = 3, name = "All of You", say = "Hold 10 foes still at once, 3 times." },
	{ id = "order3", ability = "order", form = 3, what = "lastOrder", need = 1, name = "The Last Word", say = "End a boss above S with what falls when the Order ends." },
} :: { any }
Authority.missionById = {} :: { [string]: any }
for _, m in Authority.MISSIONS do
	Authority.missionById[m.id] = m
end
function Authority.missionOf(ability: string, form: number): any?
	for _, m in Authority.MISSIONS do
		if m.ability == ability and m.form == form then
			return m
		end
	end
	return nil
end

-- what walking the path itself is worth in a fight, as a share (on top of what any Leveler has): a
-- little for each step opened and for each form reached. All of it: 20%
Authority.STEP_SHARE = 0.02
Authority.FORM_SHARE = 0.01
function Authority.share(rec: any, level: number?): (number, number)
	if type(rec) ~= "table" then
		return 0, 0
	end
	local own = 0
	for n = 1, math.min(Authority.STEPS, tonumber(rec.step) or 0, if level then Authority.back(level) else Authority.STEPS) do
		own += Authority.STEP_SHARE + Authority.FORM_SHARE * (Authority.form(rec, n) - 1)
	end
	return own, own * 0.5
end

local function whole(v: any, hi: number): number
	return if type(v) == "number" and v == v then math.clamp(math.floor(v), 0, hi) else 0
end
-- { v, at, by, step 0..5, form = { [id] = 1..3 }, use = { [id] = n }, done = { [mission] = n }, lives, pick, walls }
function Authority.clean(raw: any): any?
	if type(raw) ~= "table" or type(raw.at) ~= "number" or raw.at ~= raw.at or raw.at <= 0 then
		return nil
	end
	local rec: any = { v = 1, at = raw.at, by = if type(raw.by) == "string" then string.sub(raw.by, 1, 24) else "system", step = whole(raw.step, Authority.STEPS), form = {}, use = {}, done = {}, lives = math.max(1, whole(raw.lives, 1e6)), walls = whole(raw.walls, 9) }
	for n, a in Authority.ABILITIES do
		rec.use[a.id] = whole(type(raw.use) == "table" and raw.use[a.id], 1e7)
		if n <= rec.step then
			rec.form[a.id] = math.max(1, whole(type(raw.form) == "table" and raw.form[a.id], Authority.FORMS))
		end
	end
	for _, m in Authority.MISSIONS do
		local d = whole(type(raw.done) == "table" and raw.done[m.id], m.need)
		rec.done[m.id] = if d > 0 then d else nil
	end
	local pick = whole(raw.pick, Authority.STEPS)
	rec.pick = if pick >= 1 and pick <= rec.step then pick elseif rec.step > 0 then rec.step else nil
	return rec
end
function Authority.form(rec: any, n: number): number
	local a = Authority.ABILITIES[n]
	if not a or type(rec) ~= "table" or (tonumber(rec.step) or 0) < n then
		return 0
	end
	return math.clamp(tonumber(rec.form and rec.form[a.id]) or 1, 1, Authority.FORMS)
end
-- one ability at one form: its numbers in one flat table
function Authority.of(n: number, form: number): any
	local a = Authority.ABILITIES[n]
	local f = math.clamp(form, 1, Authority.FORMS)
	local out = table.clone(a.form[f])
	out.id, out.n, out.name, out.at, out.cool, out.mp = a.id, n, a.name, f, a.cool[f], a.mp[f]
	return out
end
function Authority.ready(rec: any, n: number): (boolean, string?)
	local a, f = Authority.ABILITIES[n], Authority.form(rec, n)
	if f < 1 or f >= Authority.FORMS then
		return false, nil
	end
	local m = Authority.missionOf(a.id, f + 1) :: any
	local uses, need = tonumber(rec.use[a.id]) or 0, a.uses[f + 1]
	local done = tonumber(rec.done[m.id]) or 0
	if uses >= need and done >= m.need then
		return true, nil
	end
	local left = {}
	if uses < need then
		table.insert(left, string.format("used %d of %d times", uses, need))
	end
	if done < m.need then
		table.insert(left, string.format("%s: %d of %d", m.name, done, m.need))
	end
	return false, table.concat(left, ". ")
end

-- WHAT A BOSS DOES NEXT, in a few words: what the Reading says (server/HunterLive/AuthorityArts reads it)
Authority.TOLD = {
	slam = { "A slam", "It lands where you stand. Step away." },
	charge = { "A charge", "Straight at you. Go to the side." },
	sweep = { "A sweep", "All in front of it. Get behind." },
	cross = { "A cross", "Two lines through it. Stand between." },
	ring = { "A wide ring", "Get in close." },
	stones = { "Falling stones", "Watch the circles. Keep moving." },
	summon = { "It calls others", "Save a wide move." },
	chase = { "Slams that follow", "Three of them. Don't stop." },
	light = { "It gets dark", "One lit circle. Get into it." },
	spin = { "Three sweeps round", "Go round with them, or back off." },
	nova = { "Rings going out", "Step into each gap as it passes." },
	lattice = { "Lines both ways", "Stand in a gap. Then again." },
	meteor = { "Something from above", "Big circles. Run early." },
	cover = { "A blow across the room", "Only a pillar stops it." },
	fault = { "The floor splits", "One line, then both sides. Go back to the middle." },
	prism = { "Three beams", "Stand between two of them." },
	eclipse = { "A ring, then its middle", "Stand still, then step out." },
	talons = { "Two cuts across", "One after the other. Step between." },
	overture = { "Its whole song", "Blow after blow. Keep your dodges." },
	redial = { "It calls where you stood", "Leave the small circle, then back in." },
	undertow = { "Two waves", "Stay in the middle, then to the side." },
	own = { "What only it does", "Watch its body, not the floor." },
	string = { "A long string", "Don't trade blows. Keep moving." },
	blow = { "A plain blow", "Be somewhere else." },
} :: { [string]: { string } }

return Authority
