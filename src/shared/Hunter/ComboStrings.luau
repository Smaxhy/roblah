--[[
	STRINGS (BitLeveling): what left clicks and right clicks become. One table and one small state
	machine both sides run, so the blow your client starts on the press is the blow the server lands.

	THE TREE is the same for every weapon, so a hand learns it once; what each branch IS depends on
	the weapon (KIND, FAMILY):

	    L   LL   LLL   LLLL     light blows, the family's own chain (client/PlayerAnim.CHAINS)
	    LH                      one light, then heavy
	    LLH                     two lights, then heavy: always the LAUNCHER
	    LLLH                    three lights, then heavy: the big ender
	    H   HH                  the weapon's own heavy attack (Hunter/WeaponFeel), then the GUARD BREAKER
	    ^L ^LL ^H               in the air after a launcher: two blows, or the one that drives it down
	    D                       struck out of a dash; it counts as the first L
	    C  CL  CH               after a perfect dodge or a parry: the counter string

	TIMING. A press from the moment a blow lands (Strings.LEAD before it, to be kind) until GAP after
	the next could start carries the string on: early ones are kept and go off on time. Three presses
	that came before their blow landed, inside MASH seconds, are mashing: what comes out then is the
	first blow over and over ("F"), slower and weaker and never a stagger, until the clicking slows.

	WORTH. An ender's damage is its share (`mult`) times the weapon's tempo; the strings come to
	a little more a second than the plain chain, and mashing to about two thirds of it. The rest of
	the reward is FLOW: each ender that isn't one of your last two adds a step (5 at most, 4% each,
	added into Hunter/Scaling's MOMENT group: no new multiplier); a repeat takes one away.
	The same ender on the same foe staggers less each time (STALE), and what it is used on answers.

		Strings.of(family) -> tree            { [path] = move }; move = { path, id, name, does, mult,
		                                      hit, wind, total, wait, hits, lead, reach, arc, ... } at
		                                      the family's own tempo
		Strings.new() -> st
		Strings.press(st, input, now) -> "go" | "keep" | "early"      (the client: is it mashing?)
		Strings.readyAt(st, family, input, haste, weaponId, o) -> time
		Strings.next(st, family, input, now, haste, weaponId, o) -> move   the blow this press is; st moves on
		                                      o = { air, dash, counter, flail, claim }
		Strings.landed(st, move, now, hit, launched)     Flow; a miss; the air opened
		Strings.flow(st, now) -> 0..5
		Strings.stale(seen, id, now) -> share, times     on one foe
		Strings.cast(st, id, ab, now, o) -> link       a skill came out of the string (SKILLS, below)
		Strings.list(family) -> { { path, name, does, line } }   for a screen
		Strings.options(st, family, now) -> { L = move?, H = move? }   what each button is now
]]
local WeaponFeel = require(script.Parent:WaitForChild("WeaponFeel"))
local WeaponGrips = require(script.Parent:WaitForChild("WeaponGrips"))
local Scaling = require(script.Parent:WaitForChild("Scaling"))

local Strings = {}

Strings.LEAD = 0.09 -- a press this long before the blow lands is already in its window
Strings.COMMIT = 0.1 -- a blow can be left (a dodge, a guard, a move) until this long before it lands; after that it lands first
Strings.GAP = 0.6 -- and this long after the next one could have started, the string still holds
Strings.GRACE = 0.3 -- (the server's, on top: a slow connection)
Strings.FAST = 0.21 -- only presses this close together are fast clicking (about five a second and up)
Strings.ECHO = 0.12 -- a press this soon after a blow began is the last of the same thought: kept, never counted as mashing
Strings.MASH = 0.95 -- seconds three early presses have to fall in to be mashing
Strings.DASH = 0.5 -- a press this soon after a dash strikes out of it
Strings.COUNTER = 1.8 -- how long a perfect dodge or a parry holds the counter string open
Strings.AIR = 1.5 -- how long a launched foe hangs for the air blows
Strings.STALE_FOR = 9
Strings.WHIFF = 0.34 -- (times the tempo) an ender or a heavy that hits nothing stands there this much longer


-- ── WHAT STRINGS ARE WORTH: every damage number of theirs is in this one table (shares of one
-- blow of the weapon, at a medium tempo; tests/combo_check says what they come to) ─────────────
Strings.WORTH = {
	chain = { 1, 1.1, 1.3, 1.8 }, -- L, LL, LLL, LLLL: the plain chain, what everything else is measured by
	ender = 0.92, -- times every LH, LLH, LLLH and HH: turn this one to make strings worth more or less
	flail = { mult = 0.72, wait = 1.35, dur = 1.15 }, -- a mashed blow: its share, and how much slower
	link = { 0, 0.06, 0.1 }, -- a skill that ends a string of 1, 2, 3 or more blows: added into its own MOMENT group
	flow = { most = 5, each = 0.04, hold = 7 }, -- different endings one after another: steps, damage a step, seconds it holds
	stale = { 1, 0.65, 0.4, 0.2 }, -- the stagger of the same ending on the same foe, time after time
	farCounter = 3.1, -- a ranged weapon's CH
	moves = {
		launchCut = 1.75, launchHeave = 1.85, launchFist = 1.75, launchPole = 1.75, closeLunge = 1.95,
		closeSlip = 1.95, closeShoulder = 1.9, gatherHook = 1.9, areaWheel = 2.75, areaQuake = 3.05,
		flurry = 3.0, breakCleave = 2.7, breakCross = 2.6, breakDrill = 2.6, breakKick = 2.5,
		pushShot = 1.9, pinShot = 1.8, pillarShot = 1.75, gatherShot = 1.75, burstShot = 2.75,
		rainShot = 2.85, volleyShot = 2.9, pierceShot = 2.6, mendBloom = 1.5, mendTide = 2.6,
		airCut = 1.25, airCutBack = 1.35, airSlam = 2.6, airShot = 1.2, dashCut = 1.35,
		dashShot = 1.3, counterCut = 1.6, counterShot = 1.5, counterTurn = 1.8, verdict = 3.2,
	},
}
Strings.ENDER, Strings.FLAIL, Strings.FLOW, Strings.STALE = Strings.WORTH.ender, Strings.WORTH.flail, Strings.WORTH.flow, Strings.WORTH.stale

-- what an ender is for, in one word and one line
Strings.DOES = {
	launch = { word = "LAUNCH", line = "Throws the foe up. Keep clicking to follow it." },
	stagger = { word = "STAGGER", line = "Rocks it back and stops its blow." },
	gather = { word = "PULL", line = "Drags everything near into one place." },
	["break"] = { word = "GUARD BREAK", line = "Smashes a guard and armour open." },
	close = { word = "RUSH", line = "Carries you across the gap." },
	area = { word = "AREA", line = "Hits everything around." },
	flurry = { word = "FLURRY", line = "Many cuts on what is in front." },
	push = { word = "PUSH", line = "Blows everything back off you." },
	pin = { word = "PIN", line = "Holds the foe where it stands." },
	mend = { word = "MEND", line = "Heals you and those near you." },
	slam = { word = "SLAM", line = "Drives an airborne foe into the floor." },
	air = { word = "AIR", line = "Keeps it up there." },
	counter = { word = "COUNTER", line = "Only after a perfect dodge or a parry." },
	dash = { word = "DASH", line = "Straight out of a dash." },
	chain = { word = "FINISH", line = "The plain chain's last blow." },
	heavy = { word = "HEAVY", line = "Your weapon's own strong attack." },
}

-- ── the moves: what each does, and when (frames at 30 a second at a medium weapon's tempo:
-- wound up / lands / over). The poses are client/WeaponMoves.STRINGS, the same ids. ─────────
local M: { [string]: any } = {}
local function move(id: string, does: string, wind: number, hit: number, total: number, more: any?)
	local m = more or {}
	m.id, m.does, m.wind, m.hit, m.total, m.mult = id, does, wind / 30, hit / 30, total / 30, Strings.WORTH.moves[id]
	M[id] = m
end
-- (stun: seconds at first; guard: what it is worth on a boss's guard; lead: studs you may be carried)
move("launchCut", "launch", 7, 11, 22, { stun = 0.5, guard = 1, lead = 5, arc = 0.2 })
move("launchHeave", "launch", 9, 14, 27, { stun = 0.6, guard = 2, lead = 4, arc = 0 })
move("launchFist", "launch", 6, 10, 21, { stun = 0.5, guard = 1, lead = 5, arc = 0.3 })
move("launchPole", "launch", 7, 11, 23, { stun = 0.5, guard = 1, lead = 3, arc = 0.2, width = 4 })
move("closeLunge", "close", 6, 11, 23, { stun = 0.35, guard = 1, lead = 15, knock = 14, more = 2 })
move("closeSlip", "close", 5, 9, 20, { stun = 0.35, guard = 1, lead = 15, knock = 6, more = 1 })
move("closeShoulder", "stagger", 7, 12, 25, { stun = 0.95, guard = 2, lead = 11, knock = 24, arc = 0.2 })
move("gatherHook", "gather", 8, 13, 27, { stun = 0.55, guard = 1, reach = 15, arc = -0.1, pull = true })
move("areaWheel", "area", 9, 14, 30, { stun = 0.7, guard = 2, all = true, more = 1.5, knock = 24 })
move("areaQuake", "area", 13, 19, 36, { stun = 0.9, guard = 2, reach = 12, arc = -0.3, knock = 26, floor = true })
move("flurry", "flurry", 6, 9, 32, { stun = 0.7, guard = 2, more = 1, hits = { { 9, 0.14 }, { 12, 0.14 }, { 15, 0.14 }, { 18, 0.16 }, { 23, 0.42 } }, lead = 5 })
move("breakCleave", "break", 10, 15, 31, { stun = 0.7, guard = 5, lead = 5, knock = 18, floor = true })
move("breakCross", "break", 8, 12, 27, { stun = 0.7, guard = 5, lead = 6, knock = 18 })
move("breakDrill", "break", 9, 13, 28, { stun = 0.7, guard = 5, lead = 8, knock = 20, more = 1 })
move("breakKick", "break", 7, 11, 25, { stun = 0.8, guard = 5, lead = 6, knock = 30 })
-- (what is fired: `at`: what happens where the shot lands)
move("pushShot", "push", 7, 11, 24, { stun = 0.45, guard = 1, reach = 15, arc = 0.35, near = true, knock = 44, back = 9 })
move("pinShot", "pin", 7, 11, 23, { stun = 1.3, guard = 1 })
move("pillarShot", "launch", 9, 14, 27, { stun = 0.5, guard = 1, splash = 5 })
move("gatherShot", "gather", 8, 13, 28, { stun = 0.55, guard = 1, splash = 13, pull = true })
move("burstShot", "area", 12, 17, 33, { stun = 0.7, guard = 2, splash = 9, knock = 24 })
move("rainShot", "area", 10, 15, 34, { stun = 0.6, guard = 2, splash = 9, knock = 8, hits = { { 17, 0.22 }, { 21, 0.22 }, { 25, 0.22 }, { 29, 0.34 } } })
move("volleyShot", "flurry", 9, 13, 30, { stun = 0.6, guard = 2, hits = { { 13, 0.3 }, { 17, 0.3 }, { 22, 0.4 } }, splash = 4 })
move("pierceShot", "break", 12, 17, 32, { stun = 0.7, guard = 5, line = 3, knock = 22 })
move("mendBloom", "mend", 9, 14, 28, { stun = 0.4, guard = 1, all = true, more = 3, knock = 10, heal = 2.4 })
move("mendTide", "area", 11, 17, 33, { stun = 0.6, guard = 2, all = true, more = 5, knock = 18, heal = 1.8 })
-- in the air, out of a dash, off a counter
move("airCut", "air", 4, 7, 14, { air = true, guard = 0, more = 3, lead = 8 })
move("airCutBack", "air", 4, 7, 15, { air = true, guard = 0, more = 3, lead = 8 })
move("airSlam", "slam", 8, 12, 25, { air = true, stun = 0.9, guard = 2, more = 4, lead = 6, knock = 20, floor = true, slam = true })
move("airShot", "air", 4, 7, 14, { air = true, guard = 0 })
move("dashCut", "dash", 3, 6, 15, { guard = 1, lead = 12, more = 1.5, knock = 10 })
move("dashShot", "dash", 4, 7, 16, { guard = 1 })
move("counterCut", "counter", 3, 6, 14, { stun = 0.5, guard = 4, lead = 12, more = 1.5 })
move("counterShot", "counter", 4, 7, 16, { stun = 0.5, guard = 4 })
move("counterTurn", "counter", 5, 9, 19, { stun = 0.6, guard = 2, lead = 8, more = 1, all = true })
move("verdict", "counter", 9, 14, 30, { stun = 1.2, guard = 5, lead = 10, knock = 34, more = 2, floor = true })
Strings.MOVES = M

-- ── what each way of holding a weapon does with the branches: { move, its name } ──────────────
local KIND = {
	-- light
	dagger = { LH = { "closeSlip", "Slip Past" }, LLH = { "launchFist", "Rising Knee" }, LLLH = { "flurry", "Thousand Stitches" }, HH = { "breakDrill", "Between the Plates" } },
	knives = { LH = { "closeSlip", "Two Shadows" }, LLH = { "launchCut", "Twin Lift" }, LLLH = { "flurry", "Rain of Edges" }, HH = { "breakCross", "Shear" } },
	fists = { LH = { "closeShoulder", "Drop Step" }, LLH = { "launchFist", "Sky Fist" }, LLLH = { "flurry", "Hundred Knocks" }, HH = { "breakKick", "Gate Kick" } },
	thrown = { LH = { "pinShot", "Nail Down" }, LLH = { "pillarShot", "Skipping Stone" }, LLLH = { "volleyShot", "Handful" }, HH = { "pierceShot", "Straight Through" } },
	wand = { LH = { "pushShot", "Get Back" }, LLH = { "pillarShot", "Updraft" }, LLLH = { "volleyShot", "Falling Stars" }, HH = { "pierceShot", "Needle of Light" } },
	healwand = { LH = { "mendBloom", "Soft Rain" }, LLH = { "launchCut", "Lift the Veil" }, LLLH = { "mendTide", "Spring Tide" }, HH = { "breakDrill", "Rebuke" } },
	-- medium
	blade = { LH = { "closeLunge", "Closing Cut" }, LLH = { "launchCut", "Rising Moon" }, LLLH = { "areaWheel", "Full Wheel" }, HH = { "breakCleave", "Guard Splitter" } },
	pair = { LH = { "closeLunge", "Twin Fang" }, LLH = { "launchCut", "Split Horizon" }, LLLH = { "areaWheel", "Mill Wheel" }, HH = { "breakCross", "Scissor Gate" } },
	spear = { LH = { "closeLunge", "Long Step" }, LLH = { "launchPole", "Vaulting Point" }, LLLH = { "flurry", "Hundred Points" }, HH = { "breakDrill", "Bore Through" } },
	lash = { LH = { "gatherHook", "Reel In" }, LLH = { "launchPole", "Whip Toss" }, LLLH = { "areaWheel", "Cyclone Coil" }, HH = { "breakDrill", "Lock Snapper" } },
	bow = { LH = { "pushShot", "Point Blank" }, LLH = { "pillarShot", "Skyward Shot" }, LLLH = { "rainShot", "Arrow Weather" }, HH = { "pierceShot", "Wall Piercer" } },
	crossbow = { LH = { "pushShot", "Scatter Bolt" }, LLH = { "pillarShot", "Breech Lift" }, LLLH = { "volleyShot", "Empty the Box" }, HH = { "pierceShot", "Siege Bolt" } },
	staff = { LH = { "gatherShot", "Drawing Circle" }, LLH = { "pillarShot", "Geyser Sign" }, LLLH = { "burstShot", "Full Verse" }, HH = { "pierceShot", "Long Word" } },
	focus = { LH = { "gatherShot", "Small Gravity" }, LLH = { "pillarShot", "Column" }, LLLH = { "burstShot", "Open Page" }, HH = { "pierceShot", "Lens" } },
	healstaff = { LH = { "mendBloom", "Open Hands" }, LLH = { "launchPole", "Raise Up" }, LLLH = { "mendTide", "Wide Mercy" }, HH = { "breakCleave", "Stern Word" } },
	healfocus = { LH = { "mendBloom", "Warm Light" }, LLH = { "launchCut", "Carry Away" }, LLLH = { "mendTide", "Vesper" }, HH = { "breakKick", "Not Today" } },
	-- heavy
	chopper = { LH = { "gatherHook", "Beard Hook" }, LLH = { "launchHeave", "Log Splitter" }, LLLH = { "areaWheel", "Timber Wheel" }, HH = { "breakCleave", "Headsman" } },
	mace = { LH = { "closeShoulder", "Shoulder In" }, LLH = { "launchHeave", "Bell Ringer" }, LLLH = { "areaQuake", "Cracked Floor" }, HH = { "breakCleave", "Plate Cracker" } },
	polearm = { LH = { "gatherHook", "Reaper's Pull" }, LLH = { "launchPole", "Pole Vault" }, LLLH = { "areaWheel", "Harvest" }, HH = { "breakCleave", "Falling Gate" } },
	shield = { LH = { "closeShoulder", "Ram" }, LLH = { "launchHeave", "Heave Off" }, LLLH = { "areaQuake", "Drop the Wall" }, HH = { "breakKick", "Boot and Rim" } },
	-- crushing
	greatblade = { LH = { "closeShoulder", "Shoulder Check" }, LLH = { "launchHeave", "Tombstone Heave" }, LLLH = { "areaQuake", "Fault Line" }, HH = { "breakCleave", "Gate Cleaver" } },
	maul = { LH = { "gatherHook", "Drag" }, LLH = { "launchHeave", "Ground Lift" }, LLLH = { "areaQuake", "Earthbreaker" }, HH = { "breakCleave", "Anvil" } },
}
Strings.KIND = KIND
-- (families whose shape asks for something else)
local FAMILY: { [string]: any } = {
	rapier = { LLLH = { "flurry", "Hundred Petals" }, HH = { "breakDrill", "Disengage" } },
	katana = { LH = { "closeSlip", "Passing Cut" } },
	odachi = { LH = { "closeLunge", "Long Draw" }, LLLH = { "areaWheel", "Moon Wheel" } },
	scythe = { LLLH = { "areaWheel", "Last Harvest" } },
	lance = { LH = { "closeLunge", "Charge Home" }, LLLH = { "flurry", "Rail Drive" } },
	greataxe = { LLLH = { "areaWheel", "Felling Wheel" } },
	kusarigama = { LH = { "gatherHook", "Chain Drag" } },
	chainblade = { LH = { "gatherHook", "Hook and Haul" } },
	hookswords = { LH = { "gatherHook", "Double Hook" } },
	spikeshield = { LLLH = { "flurry", "Spike Storm" } },
	buckler = { LLLH = { "areaWheel", "Rim Turn" } },
	katar = { HH = { "breakDrill", "Punch Through" } },
	claws = { LH = { "closeSlip", "Pounce" }, HH = { "breakCross", "Rend" } },
	runegauntlet = { LLLH = { "areaQuake", "Ground Rune" } },
	sling = { LLH = { "pillarShot", "Lob" } },
	bolas = { LH = { "pinShot", "Hobble" } },
	warfan = { LH = { "closeSlip", "Tailwind" }, LLH = { "launchCut", "Updraft" }, LLLH = { "areaWheel", "Whirlwind" }, HH = { "breakKick", "Slammed Door" } },
	javelin = { HH = { "pierceShot", "Long Cast" } },
}
Strings.FAMILY = FAMILY

-- ── a family's tree, at its own tempo ─────────────────────────────────────────────────────
local LIGHTS = { "L", "LL", "LLL", "LLLL" }
local CHAIN_MULT = Strings.WORTH.chain
Strings.CHAIN_MULT = CHAIN_MULT
local built: { [string]: any } = {}
local function ranged(g: any): boolean
	return g.ranged ~= nil
end
local function made(id: string, path: string, name: string, tempo: number): any
	local m = table.clone(M[id])
	m.path, m.name, m.tempo = path, name, tempo
	m.wind *= tempo
	m.hit *= tempo
	m.total *= tempo
	m.mult *= tempo
	local hits = {}
	for i, h in m.hits or {} do
		hits[i] = { h[1] / 30 * tempo, h[2] }
	end
	if #hits == 0 then
		hits[1] = { m.hit, 1 }
	end
	m.hits = hits
	m.last = hits[#hits][1]
	m.wait = math.max(m.total * 0.82, m.last + 0.16) -- (the next string may start a little before the body is home)
	m.fin = not m.air or m.slam == true
	if m.does == "dash" or path == "C" then
		m.fin = false
		m.wait = m.total * 0.78
	elseif m.air and not m.slam then
		m.wait = m.total * 0.86
	end
	return m
end
function Strings.of(family: string?): any
	local key = family or ""
	if built[key] then
		return built[key]
	end
	local g = WeaponGrips.of(family)
	local tempo = WeaponFeel.of(family).tempo
	local tree = {}
	local kind = KIND[g.kind] or KIND.blade
	local own = family and FAMILY[family] or {}
	for i, path in LIGHTS do
		local b = WeaponFeel.blow(family, i, 1)
		tree[path] = { path = path, id = path, name = if i == 4 then "Plain Finish" else nil, does = if i == 4 then "chain" else "light", light = i, step = i, mult = CHAIN_MULT[i] * tempo, hit = b.contact, total = b.dur, wait = b.wait, hits = { { b.contact, 1 } }, last = b.contact,
			fin = i == 4, stun = if i == 4 then 0.5 else nil, guard = if i == 4 then 1 else 0, tempo = tempo, knock = nil }
	end
	do
		local b = WeaponFeel.blow(family, 1, 1)
		local F = Strings.FLAIL
		tree.F = { path = "F", id = "F", does = "flail", light = 1, step = 1, flail = true, mult = F.mult * tempo, hit = b.contact * F.dur, total = b.dur * F.dur, wait = b.wait * F.wait, hits = { { b.contact * F.dur, 1 } }, last = b.contact * F.dur, fin = false, guard = 0, tempo = tempo }
	end
	for _, path in { "LH", "LLH", "LLLH", "HH" } do
		local e = own[path] or kind[path]
		tree[path] = made(e[1], path, e[2], tempo)
		tree[path].mult *= Strings.ENDER
	end
	local far = ranged(g)
	-- (the short ones keep a quick hand whatever the weapon: half its tempo)
	local quick = 1 + (tempo - 1) * 0.55
	tree["^L"] = made(if far then "airShot" else "airCut", "^L", "Air Chain", quick)
	tree["^LL"] = made(if far then "airShot" else "airCutBack", "^LL", "Air Chain", quick)
	tree["^H"] = made("airSlam", "^H", "Meteor Drop", quick)
	tree.D = made(if far then "dashShot" else "dashCut", "D", "Dash Attack", quick)
	tree.C = made(if far then "counterShot" else "counterCut", "C", "Answer", quick)
	tree.CL = made(if far then "counterShot" else "counterTurn", "CL", "Second Answer", quick)
	tree.CH = made(if far then "pierceShot" else "verdict", "CH", "Verdict", quick)
	if far then
		tree.CH.does, tree.CH.stun, tree.CH.mult = "counter", 1.2, Strings.WORTH.farCounter * quick
	end
	for path, m in tree do
		if (path == "^L" or path == "^LL" or path == "^H" or path == "D" or string.sub(path, 1, 1) == "C") then
			-- (as hard for the time they take whatever the weapon: a slow one no better, no worse)
			m.quick = true
		end
	end
	built[key] = tree
	return tree
end
-- the weapon's own heavy attack as a move of the tree
function Strings.heavy(family: string?, weaponId: string?, haste: number?): any
	local h = WeaponFeel.heavy(family, weaponId, haste)
	return { path = "H", id = "H", sig = h.id, does = "heavy", heavy = true, mult = Scaling.heavyBlow(WeaponFeel.heavy(family, weaponId, 1).recover), wind = h.wind, hit = h.hit, total = h.total, wait = h.recover, hits = h.hits, last = h.hits[#h.hits][1], fin = true, stun = 1, guard = 2, rest = h.wait, tempo = WeaponFeel.of(family).tempo }
end

-- one blow at this Hunter's speed (haste: what Swiftness and the rest come to; under 1 is quicker)
local function paced(m: any, haste: number?, flail: boolean?): any
	local k = math.clamp(haste or 1, 0.7, 1.3)
	if k == 1 then
		return m
	end
	local q = table.clone(m)
	for _, f in { "wind", "hit", "total", "wait", "last" } do
		if q[f] then
			q[f] *= k
		end
	end
	q.hits = {}
	for i, h in m.hits do
		q.hits[i] = { h[1] * k, h[2] }
	end
	return q
end

-- ── the state machine ─────────────────────────────────────────────────────────────────────
function Strings.new(): any
	return { path = "", last = -10, ready = -10, open = -10, close = -10, heavy = -10, air = -10, early = {}, flow = 0, flowAt = -10, recent = {} }
end
function Strings.reset(st: any)
	st.path, st.close = "", -10
end

-- where a press takes a path: the longer one, or nil (a new string)
function Strings.follow(tree: any, path: string, input: string): string?
	if path == "" or path == "F" then
		return nil
	end
	if path == "D" then
		path = "L"
	end
	local to = path .. input
	if path == "C" then
		return to
	elseif path == "CL" then
		return if input == "H" then "CH" else "LLL"
	end
	return if tree[to] then to else nil
end

-- (the client) is this press in its blow's window, waiting for it, or too soon
function Strings.press(st: any, input: string, now: number): string
	for i = #st.early, 1, -1 do
		if now - st.early[i] > Strings.MASH then
			table.remove(st.early, i)
		end
	end
	if now >= st.ready - 0.001 then
		st.kept = nil
		return "go"
	end
	local fast = now - (st.pressed or -10) < Strings.FAST
	st.pressed = now
	if now - st.last < Strings.ECHO and st.kept == nil then
		st.kept = input
		return "keep"
	end
	if now < st.open or st.kept == input then
		-- (before the last blow landed, or a second click for the same one)
		if fast then
			table.insert(st.early, now)
		end
		st.kept = input
		return "early"
	end
	st.kept = input
	return "keep"
end
function Strings.mashing(st: any, now: number): boolean
	local n = 0
	for _, t in st.early do
		if now - t <= Strings.MASH then
			n += 1
		end
	end
	return n >= 3
end

-- the path a press makes now (without moving on)
local function pathOf(st: any, tree: any, input: string, now: number, o: any): string
	o = o or {}
	local alive = now <= st.close + (o.grace or 0)
	if o.flail and input == "L" then
		return "F"
	end
	if o.counter then
		return "C"
	end
	if (o.air or now <= st.air) and st.air > now - (o.grace or 0) then
		local p = st.path
		if input == "H" then
			return "^H"
		elseif p == "^L" then
			return "^LL"
		elseif p ~= "^LL" then
			return "^L"
		end
	end
	-- (out of a dash: its own blow, unless a string of two or more is still open)
	if o.dash and input == "L" and not (alive and #st.path >= 2) then
		return "D"
	end
	if alive then
		local to = Strings.follow(tree, st.path, input)
		if to then
			return to
		end
	end
	return input
end
Strings.pathOf = function(st: any, family: string?, input: string, now: number, o: any?): string
	return pathOf(st, Strings.of(family), input, now, o)
end
function Strings.readyAt(st: any, family: string?, input: string, haste: number?, weaponId: string?, o: any?): number
	local ready = st.ready
	if input == "H" then
		-- (a heavy attack of its own waits for its rest; one that ends a string doesn't)
		local at = math.max(ready, st.last)
		if pathOf(st, Strings.of(family), input, at, o) == "H" then
			ready = math.max(ready, st.heavy + WeaponFeel.heavy(family, weaponId, haste).wait)
		end
	end
	return ready
end
-- the move at a path
function Strings.at(family: string?, path: string, haste: number?, weaponId: string?): any
	if path == "H" then
		return Strings.heavy(family, weaponId, haste)
	end
	local tree = Strings.of(family)
	return paced(tree[path] or tree.L, haste)
end
-- the blow this press is, and the state moved on to it. claim: the path the client drew (the
-- server takes it when it could be true: a slow line must not break a string that looked whole)
function Strings.next(st: any, family: string?, input: string, now: number, haste: number?, weaponId: string?, o: any?): any
	o = o or {}
	local tree = Strings.of(family)
	local path = pathOf(st, tree, input, now, o)
	if o.claim and o.claim ~= path and (o.claim == "F" or o.claim == input or o.claim == pathOf(st, tree, input, now, { grace = o.grace, air = o.air })) then
		path = o.claim
	end
	local m = Strings.at(family, path, haste, weaponId)
	st.path, st.last, st.kept = path, now, nil
	if #path <= 1 then
		st.struck = false -- (a new string: nothing of it has landed)
	end
	st.ready = now + m.wait
	st.open = now + m.last - Strings.LEAD
	st.close = now + m.wait + Strings.GAP
	if path == "H" or path == "HH" then
		st.heavy = now
	end
	if m.slam or not (m.air or path == "LLH") then
		st.air = -10
	end
	return m
end
-- a roll keeps the string: it can go on from where it was
function Strings.rolled(st: any, now: number)
	if now <= st.close then
		st.close = math.max(st.close, now + 1.1)
		st.ready = math.min(st.ready, now + 0.26)
		st.open = math.min(st.open, now)
	end
end
-- a skill or a dash out of a blow that has landed: free at once (`keep`: seconds until a blow may follow)
function Strings.freed(st: any, now: number, keep: number?)
	st.ready = math.min(st.ready, now + (keep or 0.2))
	st.open = math.min(st.open, now)
end

function Strings.flow(st: any, now: number): number
	return if now - st.flowAt <= Strings.FLOW.hold then st.flow else 0
end
-- another way of finishing (a string's end, a skill after one: `id` its own name)
function Strings.varied(st: any, id: string, now: number): number
	local n = Strings.flow(st, now)
	if n == 0 and now - st.flowAt > Strings.FLOW.hold then
		table.clear(st.recent)
	end
	if table.find(st.recent, id) then
		n = math.max(0, n - 1)
	else
		n = math.min(Strings.FLOW.most, n + 1)
	end
	table.insert(st.recent, id)
	if #st.recent > 2 then
		table.remove(st.recent, 1)
	end
	st.flow, st.flowAt = n, now
	return n
end
-- the blow came down: on something, or on nothing
function Strings.landed(st: any, m: any, now: number, hit: boolean, launched: boolean?)
	if hit then
		st.struck = true
		if now - st.flowAt <= Strings.FLOW.hold then
			st.flowAt = now
		end
		if launched then
			st.air = now + Strings.AIR
			st.close = math.max(st.close, st.air)
		elseif m.air and not m.slam then
			st.air = math.max(st.air, now + 0.75)
		end
	elseif m.fin then
		local extra = Strings.WHIFF * m.tempo
		st.ready += extra
		st.close += extra
		st.path = ""
		return extra
	end
	return 0
end

-- ── SKILLS IN A STRING. A move cast while a string is open does one of two things (a move says which
-- with `string = "end"` or `string = "carry"`; one that doesn't goes by its kind):
--   end    two blows or more, then the move: it is that string's ending. It counts for Flow as an
--          ender does, under its own name, and hits a little harder (WORTH.link)
--   carry  a dash, a blink, a buff: the string goes on from where it was (L, L, dash, H is still L L H)
-- link = { how = "end" | "carry" | nil, n = blows before it, path, air = a foe is hanging up there,
--          flow = 0..5 after it, edge = its share for the MOMENT group }; always a table
Strings.CARRY = 1.2 -- seconds a string stays open after a move that carries it
Strings.CARRIES = { dash = true, blink = true, buff = true, shield = true, taunt = true }
function Strings.linkOf(st: any, ab: any, now: number, o: any?): any
	local grace = (o and o.grace) or 0
	local p = st and st.path or ""
	local link: any = { n = 0, path = p, flow = if st then Strings.flow(st, now) else 0, edge = 0, air = st ~= nil and now <= st.air + grace }
	-- (o.guess: the client's own, before it has heard whether anything was hit)
	if p == "" or p == "F" or now > st.close + grace or not (st.struck or (o and o.guess)) then
		return link
	end
	link.n = #(string.gsub(p, "[^LHDC]", ""))
	local how = ab and ab.string or (if ab and Strings.CARRIES[ab.kind] then "carry" else "end")
	if how == "carry" then
		link.how = "carry"
	elseif link.n >= 2 then
		link.how = "end"
		link.edge = Strings.WORTH.link[math.min(#Strings.WORTH.link, link.n)]
	end
	return link
end
function Strings.cast(st: any, id: string, ab: any, now: number, o: any?): any
	local link = Strings.linkOf(st, ab, now, o)
	if not st then
		return link
	end
	local cast = (ab and tonumber(ab.cast)) or 0
	Strings.freed(st, now, cast + 0.2)
	if link.how == "carry" then
		st.close = math.max(st.close, now + cast + Strings.CARRY)
		if st.air > now then
			st.air = math.max(st.air, now + cast + 0.5)
		end
	else
		if link.how == "end" then
			link.flow = Strings.varied(st, id, now)
		end
		Strings.reset(st)
	end
	return link
end

-- the same ender on the same foe: { [id] = { times, at } }
function Strings.stale(seen: any, id: string, now: number): (number, number)
	local e = seen[id]
	if not e or now - e[2] > Strings.STALE_FOR then
		e = { 0, now }
		seen[id] = e
	end
	e[1] += 1
	e[2] = now
	-- (a different one lets the others be forgotten a little)
	for k, other in seen do
		if k ~= id and other[1] > 0 then
			other[1] -= 1
		end
	end
	return Strings.STALE[math.min(#Strings.STALE, e[1])], e[1]
end

-- ── for a screen ─────────────────────────────────────────────────────────────────────────
Strings.SHOWN = { "LH", "LLH", "LLLH", "HH", "LLLL", "D", "C" }
function Strings.list(family: string?): { any }
	local tree = Strings.of(family)
	local out = {}
	for _, path in Strings.SHOWN do
		local m = tree[path]
		local d = Strings.DOES[m.does] or Strings.DOES.chain
		table.insert(out, { path = path, name = m.name or d.word, does = m.does, word = d.word, line = d.line })
	end
	return out
end
function Strings.options(st: any, family: string?, now: number): any
	local tree = Strings.of(family)
	local out = {}
	for _, i in { "L", "H" } do
		local p = pathOf(st, tree, i, math.max(now, st.ready), nil)
		if p ~= i or st.path == "" then
			out[i] = tree[p] or (if p == "H" then { path = "H", does = "heavy" } else nil)
		end
	end
	return out
end

return Strings
