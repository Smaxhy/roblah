--[[
	WHAT A MOVE IS FOR (BitLeveling). The rules that make a bar of five moves worth playing as a
	whole, over the two thousand moves of Hunter/Abilities. Plain data and pure functions: the
	server applies them (server/HunterLive/init.luau castAbility), the client says them.

	JOBS     every move has one, read from what it does:
	           open     gets you to the fight, or marks what is in it (dashes, blinks, curses)
	           build    quick and cheap; each foe it hits gives a point of FOCUS
	           spend    heavy; uses all your FOCUS, harder for each point, and hits its best
	                    on a foe that is set up
	           control  holds, slows, throws or calls them
	           guard    keeps you and yours standing (guards, heals, auras)
	           finish   the ultimate
	FOCUS    0 to 4 (5 from Hunter Level 60, Hunter/Milestones). A build move or a chain's last blow that lands: +1.
	         A spend move takes it all: +8% for each, and a full bar also brings its MP back.
	COMBOS   a move leaves a foe in a state; another move, the right one, pays it off. STATES and
	         COMBOS below. Each once, then the state is gone.
	TWISTS   at mastery III a move learns something its kind lacked (TWISTS): a different way to
	         behave, not a bigger number. At mastery VIII a move that pays off a combo comes back
	         a third sooner. (At V it awakens, at X it is unbound: Progression, Ladder.)
	FOLDS    where two moves a Hunter can use on one key play alike (Hunter/MovePlay), the lesser is
	         an EARLIER FORM of the better: once the better can be used the lesser leaves the lists,
	         unless it is on the bar already.
]]
local SkillKit = {}

-- ── jobs ──
SkillKit.JOBS = {
	open = { name = "OPEN", line = "Gets you in, or marks them." },
	build = { name = "BUILD", line = "Quick. Each hit gives a point of Focus." },
	spend = { name = "SPEND", line = "Heavy. Uses all your Focus: harder for each point." },
	control = { name = "CONTROL", line = "Holds them, slows them, or turns them to you." },
	guard = { name = "GUARD", line = "Keeps you and your side standing." },
	finish = { name = "FINISH", line = "Your ultimate. Save it for an opening." },
}
-- (plays that do one job whatever key they're on: Hunter/MovePlay)
SkillKit.PLAY_JOB = { hush = "control", tether = "control", trap = "control", decoy = "control", seize = "control", riposte = "guard", shell = "guard", lives = "guard", banner = "guard", lend = "guard", vow = "guard" } :: { [string]: string }
function SkillKit.jobOf(ab: any): string
	if ab.slot == "G" then
		return "finish"
	end
	-- (written on the move itself: a slam that also seizes is still what a string is built with)
	if ab.job and SkillKit.JOBS[ab.job] then
		return ab.job
	end
	if ab.play then
		-- (what it does to a foe first, then what its key is for)
		if (ab.stun or 0) >= 0.5 or ab.pull or ab.taunt or (ab.slow or 1) <= 0.35 or SkillKit.PLAY_JOB[ab.play] == "control" then
			return "control"
		end
		return SkillKit.PLAY_JOB[ab.play] or ({ Q = "build", E = "open", R = "spend", T = "guard" })[ab.slot]
	end
	local hurts = (ab.mult or 0) > 0
	if ab.kind == "taunt" or (ab.stun and ab.stun >= 1) or ab.shape == "bind" or ab.pull then
		return "control"
	end
	if ab.expose or ab.weaken or ab.kind == "blink" or (ab.kind == "dash" and ab.slot == "E") then
		return "open"
	end
	if ab.kind == "shield" or ab.kind == "heal" or ab.kind == "buff" or (not hurts and (ab.heal or ab.guard)) then
		return "guard"
	end
	if ab.slot == "Q" then
		return "build"
	end
	if ab.slot == "T" then
		return if hurts and not ab.guard then "control" else "guard"
	end
	if ab.slow and ab.slow <= 0.35 then
		return "control"
	end
	return if ab.slot == "E" then "open" else "spend"
end

-- which job each slot is for, by class: the bar a Hunter is dealt (Abilities.resolveBar) prefers a
-- move that does the slot's job, when there is one within a tier of the best
SkillKit.WANT = {
	Q = { build = 3 }, E = { open = 3, control = 1 }, R = { spend = 3, control = 2 }, T = { guard = 3 }, G = { finish = 3 },
}
-- how well a move fits a slot for a class (0..3; a Healer's bar keeps one move that hurts)
function SkillKit.fit(ab: any, class: string?): number
	local job = SkillKit.jobOf(ab)
	local n = ((SkillKit.WANT :: any)[ab.slot] or {})[job] or 0
	if class == "healer" and ab.slot == "R" then
		-- (their Power slot is where the big heal lives; the quick one is the light that burns)
		n = if ab.heal then 3 else 1
	end
	if ab.slot == "R" and ab.kind == "taunt" then
		-- (calling them all to you is a Tanker's job, and nobody else's first choice)
		n = if class == "tanker" then 3 else -2
	end
	if ab.slot == "R" and ab.kind == "shield" and class ~= "tanker" and class ~= "healer" then
		-- (the dear key is where the big hit lives: a ward there is a Tanker's first choice, and nobody else's)
		n = math.min(n, 1)
	end
	-- an ultimate should hurt or save: never only a buff, when there is a choice
	if ab.slot == "G" and (ab.mult or 0) <= 0 and not ab.heal and not ab.guard then
		n -= 2
	end
	return n
end

-- YOUR PATH FIRST: whoever chose a subclass finds its own moves on the bar, not their class's (a class's own
-- move takes the key only where it is more than a tier above). LEAD: the few a path is about.
SkillKit.PATH = 2
SkillKit.LEAD = {
	-- (a Gravecaller's bar works with whom they raised: Hunter/PlaysGrave)
	sc_gravecaller_point_the_way = 5, sc_gravecaller_open_graves = 7, sc_gravecaller_nobody_stays_down = 1,
	-- (a storm's bar is all storm, a phantom's all veil)
	sc_tempest_weaver_thunder_dash = 2, sc_tempest_weaver_rain_of_sparks = 2, sc_phantom_veil_knives = 2,
} :: { [string]: number }
function SkillKit.path(ab: any, _class: string?): number
	return if ab.subclass then SkillKit.PATH + (SkillKit.LEAD[ab.id] or 0) else 0
end

-- BUT NEVER FOR LESS (Abilities.resolveBar asks this of every move of a path before it takes a key from their
-- class): on Q, R and G what strikes a boss that stands gives way only to what strikes one too, an ultimate
-- strikes, a Healer's R heals, whoever can bring the fallen back still can, and a bar with a heal on it keeps
-- one. (E is for getting there and away, T for staying up.) tests/bar_worth_check measures it on the live server.
-- STAND: how far off a class fights (studs); everybody else stands next to it
SkillKit.STAND = { ranger = 22, mage = 14, healer = 14 } :: { [string]: number }
-- what leaves a foe alone that stands where it is: a trail is for whoever walks over it, lights and plates
-- answer who strikes you, a banner strikes nobody
SkillKit.PASSES = { ["trail fire"] = true, ["lives answer"] = true, ["lives plates"] = true, ["banner might"] = true, ["banner mercy"] = true, ["banner shelter"] = true } :: { [string]: boolean }
-- (and what goes there by itself, whatever is written on it as its reach)
SkillKit.WALKS = { pack = true, shatter = true } :: { [string]: boolean }
function SkillKit.strikes(ab: any, class: string?): boolean
	if (ab.mult or 0) <= 0 or SkillKit.PASSES[tostring(ab.play) .. " " .. tostring(ab.form)] then
		return false
	end
	local far = ab.range or ab.radius
	return far == nil or SkillKit.WALKS[ab.play] or far >= (SkillKit.STAND[class or ""] or 0)
end
function SkillKit.mends(ab: any): boolean
	return ab.heal ~= nil or ab.healing ~= nil
end
-- own: a move of their path; ours: the best of their class's for the same key. Why `ours` keeps it, or nil
-- (what only a crown can do stays: its rule feeds on it)
function SkillKit.keeps(ours: any, own: any, class: string?): string?
	if string.sub(tostring(own.play), 1, 6) == "reign_" then
		return nil
	end
	-- (an upgrade's own ultimate is what the upgrade was for)
	if ours.revive and not own.revive and not own.upTier then
		return "revive"
	elseif class == "healer" and own.slot == "R" and SkillKit.mends(ours) and not SkillKit.mends(own) then
		return "heal"
	elseif own.upTier ~= 3 and (own.slot == "Q" or own.slot == "R" or own.slot == "G") and SkillKit.strikes(ours, class) and not SkillKit.strikes(own, class) then
		return "strike"
	end
	return nil
end

-- ── focus ──
SkillKit.FOCUS = { most = 4, more = 5, each = 0.08, holds = 12 }
function SkillKit.focusMost(full: boolean?): number
	return if full then SkillKit.FOCUS.more else SkillKit.FOCUS.most
end

-- ── states and combos ──
-- what leaves a foe in each state (for the words under a move, SkillKit.setsUp)
SkillKit.STATES = {
	marked = { name = "Marked", line = "takes more from everyone" },
	frozen = { name = "Frozen", line = "slowed by frost" },
	burning = { name = "Burning", line = "on fire" },
	venomed = { name = "Poisoned", line = "venom in the wound" },
	soaked = { name = "Soaked", line = "wet through" },
	aloft = { name = "In the air", line = "thrown off its feet" },
	held = { name = "Held", line = "stunned or bound" },
	broken = { name = "Guard broken", line = "wide open" },
}
-- needs: the state; by: what pays it off { element?, job?, kind?, strike? (a blow or a strike) };
-- more: added to that hit; then: what also happens:
--   burst n    n of a unit to everything within 9 studs       chain n  jumps to n others near
--   spread n   the fire goes to n others near                 stun s   it is held s seconds
--   heal x     x of the caster's Health                       pop      the poison's rest at once
SkillKit.COMBOS = {
	{ id = "shatter", name = "SHATTER", needs = "frozen", by = { element = "lightning" }, more = 0.35, burst = 0.6, line = "Lightning on a frozen foe shatters the ice over everything near." },
	{ id = "crack", name = "CRACK", needs = "frozen", by = { heavy = true }, more = 0.3, line = "A heavy blow or a strike cracks a frozen foe." },
	{ id = "spread", name = "WILDFIRE", needs = "burning", by = { element = "wind" }, more = 0, spread = 3, line = "Wind on a burning foe carries the fire to three more." },
	{ id = "steam", name = "STEAM", needs = "burning", by = { element = "frost" }, more = 0.15, stun = 0.8, line = "Frost on a burning foe bursts into steam and stops it cold." },
	{ id = "conduct", name = "CONDUCT", needs = "soaked", by = { element = "lightning" }, more = 0.2, chain = 2, line = "Lightning runs from a soaked foe to two more." },
	{ id = "bloom", name = "BLOOM", needs = "venomed", by = { element = "fire" }, more = 0.1, pop = true, line = "Fire sets off all the venom at once." },
	{ id = "fester", name = "FESTER", needs = "venomed", by = { heavy = true }, more = 0.25, line = "A heavy blow drives the venom deeper." },
	{ id = "judge", name = "JUDGMENT", needs = "marked", by = { job = "spend" }, more = 0.3, line = "A spend move on a marked foe lands its best." },
	{ id = "sever", name = "SEVER", needs = "held", by = { job = "spend" }, more = 0.2, line = "A held foe can't turn a heavy move." },
	{ id = "ruin", name = "RUIN", needs = "broken", by = { job = "finish" }, more = 0.4, line = "An ultimate on a broken guard." },
	{ id = "mercy", name = "MERCY", needs = "marked", by = { element = "holy" }, more = 0.1, heal = 0.04, line = "Light on a marked foe gives a little Health back." },
	{ id = "aerial", name = "AERIAL", needs = "aloft", by = { aerial = true }, more = 0.5, line = "A finisher in the air." },
}
-- the combo a hit pays off, or nil. has: { [state] = true }; hit: { element, job, heavy, aerial }
function SkillKit.payoff(has: any, hit: any): any
	local best = nil
	for _, c in SkillKit.COMBOS do
		local by = c.by
		if has[c.needs]
			and (by.element == nil or by.element == hit.element)
			and (by.job == nil or by.job == hit.job)
			and (not by.heavy or hit.heavy)
			and (not by.aerial or hit.aerial)
		then
			if not best or c.more > best.more then
				best = c
			end
		end
	end
	return best
end
-- the state a move leaves, and the combos it can pay off, for the words beside it
function SkillKit.setsUp(ab: any): string?
	if ab.expose then
		return "marked"
	elseif ab.launch then
		return "aloft"
	elseif ab.element == "frost" and (ab.slow or ab.stun) then
		return "frozen"
	elseif ab.element == "venom" and (ab.mult or 0) > 0 then
		return "venomed"
	elseif ab.burn then
		return "burning"
	elseif ab.element == "water" and (ab.mult or 0) > 0 then
		return "soaked"
	elseif ab.stun and ab.stun >= 0.8 then
		return "held"
	end
	return nil
end
function SkillKit.hitOf(ab: any): any
	return { element = ab.element, job = SkillKit.jobOf(ab), heavy = ab.kind == "strike" or ab.shape == "slash" or ab.shape == "leap" or nil, aerial = ab.aerial or ab.shape == "leap" or nil }
end
function SkillKit.paysOff(ab: any): { any }
	local out = {}
	if (ab.mult or 0) <= 0 then
		return out
	end
	local hit = SkillKit.hitOf(ab)
	for _, c in SkillKit.COMBOS do
		if SkillKit.payoff({ [c.needs] = true }, hit) == c then
			table.insert(out, c)
		end
	end
	return out
end
-- one or two short sentences for a move's card
function SkillKit.words(ab: any): string
	local job = SkillKit.jobOf(ab)
	local out = SkillKit.JOBS[job].name .. ". " .. SkillKit.JOBS[job].line
	local up = SkillKit.setsUp(ab)
	if up then
		out ..= " Leaves a foe " .. string.lower(SkillKit.STATES[up].name) .. "."
	end
	local pays = SkillKit.paysOff(ab)
	if #pays > 0 then
		local seen, names = {}, {}
		for _, c in pays do
			local n = string.lower(SkillKit.STATES[c.needs].name)
			if not seen[n] then
				seen[n] = true
				table.insert(names, n)
			end
		end
		out ..= " Best on a foe that is " .. table.concat(names, " or ") .. "."
	end
	return out
end

-- ── twists: what a move learns at mastery III ──
SkillKit.TWIST_AT = 3
SkillKit.ENCORE_AT = 8
SkillKit.ENCORE = 0.33
SkillKit.TWISTS = {
	projectile = { set = { splash = 5 }, else_ = { splash = 1.25 }, line = "It bursts where it lands." },
	beam = { mul = { width = 1.4 }, line = "It cuts a wider line." },
	aoe = { mul = { radius = 1.18, range = 1.12 }, line = "It reaches further." },
	strike = { set = { slow = 0.65, slowFor = 2 }, line = "What it cuts limps for a while." },
	chain = { add = { chains = 1 }, line = "It jumps once more." },
	dash = { set = { guard = 0.55, duration = 1.4 }, line = "You are hard to hurt as you land." },
	blink = { set = { radius = 7 }, else_ = { radius = 1.3 }, burst = 0.35, line = "It bursts where you land." },
	zone = { set = { slow = 0.7, slowFor = 1 }, line = "What stands in it is slowed." },
	heal = { set = { guard = 0.82, duration = 3 }, only = "motes", line = "It leaves a thin guard behind." },
	shield = { mul = { duration = 1.25 }, line = "It holds longer." },
	buff = { mul = { duration = 1.2 }, line = "It lasts longer." },
	taunt = { set = { weaken = 0.85 }, line = "What it calls hits softer." },
	construct = { mul = { duration = 1.2 }, line = "It stands longer." },
}
-- (a move with a play: by when its damage happens)
local PLAY_TWIST = {
	hold = { mul = { hold = 0.72 }, line = "It charges faster." },
	again = { add = { presses = 1, bounces = 1 }, mul = { window = 1.25, fuse = 1.25, duration = 1.2 }, line = "One more press, and longer to make it." },
	wait = { mul = { radius = 1.2, duration = 1.1 }, line = "It catches more of them." },
	lasts = { mul = { duration = 1.2 }, add = { uses = 1, bounces = 1 }, line = "It lasts longer." },
	press = { mul = { range = 1.2, radius = 1.15 }, line = "It reaches further." },
}
local MovePlay: any = nil
function SkillKit.playTwist(v: any): any
	MovePlay = MovePlay or require(script.Parent:WaitForChild("MovePlay"))
	return PLAY_TWIST[MovePlay.sig(v).timing]
end
-- the twist a move has at a mastery rank, put on a copy (v) of it. Returns its line.
function SkillKit.twist(v: any, rank: number, slotMult: number?): string?
	local t = if v.play then SkillKit.playTwist(v) else SkillKit.TWISTS[v.kind]
	if not t or rank < SkillKit.TWIST_AT or (t.only and v.shape ~= t.only) then
		return nil
	end
	for k, x in t.set or {} do
		if v[k] == nil then
			v[k] = x
		elseif t.else_ and t.else_[k] and type(v[k]) == "number" then
			v[k] = math.floor(v[k] * t.else_[k] * 10 + 0.5) / 10
		end
	end
	for k, x in t.mul or {} do
		if type(v[k]) == "number" then
			v[k] = math.floor(v[k] * x * 10 + 0.5) / 10
		end
	end
	for k, x in t.add or {} do
		if type(v[k]) == "number" then
			v[k] += x
		end
	end
	if t.burst and (v.mult or 0) <= 0 then
		v.mult = math.floor((slotMult or 1) * t.burst * 100 + 0.5) / 100
	end
	v.twist = t.line
	return t.line
end

-- ── folds: earlier forms ──
-- of the moves a Hunter can use now, those that play like a better one on the same key (Hunter/
-- MovePlay.alike): { [lesser id] = the better's id }. The higher tier stands; between two of a tier,
-- the later one
function SkillKit.earlier(moves: { any }): { [string]: string }
	MovePlay = MovePlay or require(script.Parent:WaitForChild("MovePlay"))
	local order = table.clone(moves)
	-- (of two as strong as each other a path's own move stays, never the weapon's: Thousand Arrows is what a
	-- Marksman is there for)
	table.sort(order, function(a, b)
		if a.tier ~= b.tier then
			return a.tier > b.tier
		end
		local x, y = a.subclass ~= nil, b.subclass ~= nil
		if x ~= y then
			return x
		end
		return (a.order or 0) > (b.order or 0)
	end)
	local out: { [string]: string } = {}
	-- (by key and behaviour, so only those that could be alike are held together)
	local stands: { [string]: { any } } = {}
	for _, ab in order do
		local key = ab.slot .. "|" .. MovePlay.sigOf(ab).b
		local list = stands[key]
		if not list then
			list = {}
			stands[key] = list
		end
		local better = nil
		for _, o in list do
			if MovePlay.alike(ab, o) then
				better = o
				break
			end
		end
		if better then
			out[ab.id] = better.id
		else
			table.insert(list, ab)
		end
	end
	return out
end

function SkillKit.problems(list: { any }): { string }
	local out = {}
	local states = SkillKit.STATES
	for _, c in SkillKit.COMBOS do
		if not states[c.needs] then
			table.insert(out, c.id .. ": no such state")
		end
	end
	local jobs: { [string]: number } = {}
	for _, ab in list do
		local j = SkillKit.jobOf(ab)
		if not SkillKit.JOBS[j] then
			table.insert(out, ab.id .. ": no job")
		end
		jobs[j] = (jobs[j] or 0) + 1
	end
	for j in SkillKit.JOBS do
		if not jobs[j] then
			table.insert(out, "nothing does the job " .. j)
		end
	end
	return out
end

return SkillKit
