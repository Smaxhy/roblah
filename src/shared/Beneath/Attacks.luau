--[[
	EVERY ATTACK UNDER THE WORLD (docs/DUNGEON_BENEATH.md): the four guardians', THE SYSTEM's, and its copies'. One
	table, read by the server that lands them (server/HunterLive/Beneath/{Guardians,Powers,Failure}), by the bodies
	that show them (client/Beneath/Anim) and by what is seen of them (client/Beneath/FightFx). A new number is
	written here and nowhere else.

		Attacks.list            every row, in the order below          Attacks.byId[id]
		Attacks.of(who)         a body's own rows                      Attacks.wind(id, fast?) -> seconds
		Attacks.ACTS[id]        what a body does that is no attack: how long it takes, and how it looks

	A ROW:
		id      what the server writes into SysAct on the body (and into the floor's mark as `motion`)
		who     sentinel | judicator | hollow | architect | system | copy
		part    in which part of the fight: 1, 2, 3
		name    what it is called, where it is ever written
		wind    seconds from the first sign until it lands (never under LEAST; part 3: `fast`, never under LEAST_LAST)
		covers  what it takes of the floor, from where it is marked (studs):
		        circle { r }   ring { r, inner }   line { long, wide }   cone { r, angle }   slab (one whole slab)
		        plate (everything but what is shown as safe)   walls (thin lines between stones)
		share   how hard, in blows of its body; `most`: no more than this much of anybody's full Health
		after   seconds the body needs to come back from it (that is when you hit it)
		loud    it may take more than half of your Health: then it is a long one, and it is heard everywhere
		how     the one answer to it, in a few words
		body    what the body does while it winds up, as it lands, and after (for client/Beneath/Anim)
]]
local Attacks: any = {}

Attacks.LEAST, Attacks.LEAST_LAST = 0.9, 0.75

local LIST: { any } = {
	-- ══ THE SENTINEL ══ slow, armored, an execution blade as long as it is tall. Its armor turns most of a blow till
	-- its own blade is stuck in the stone it broke
	{
		id = "sen_cleave", who = "sentinel", part = 1, name = "Verdict", wind = 1.35, after = 2.8,
		covers = { shape = "line", long = 44, wide = 13 }, share = 2.3, most = 0.36,
		how = "Step to its side. The blade sticks: hit it then.",
		body = "both hands lift the blade over its head and hold it there; it falls with the whole weight behind it; then the act `stuck`",
	},
	{
		id = "sen_sweep", who = "sentinel", part = 1, name = "Clear the Floor", wind = 1.2, after = 1.1,
		covers = { shape = "cone", r = 32, angle = 200 }, share = 1.9, most = 0.3,
		how = "Get behind it.",
		body = "turns away from you with the blade low behind it, then the whole body comes round, the edge a hand over the floor",
	},
	{
		id = "sen_charge", who = "sentinel", part = 1, name = "No Way Through", wind = 1.25, after = 1.4,
		covers = { shape = "line", long = 84, wide = 15 }, share = 2.1, most = 0.34,
		how = "Out of its way. It can't turn once it runs.",
		body = "shoulder down, the blade dragged behind it, one foot scrapes; it runs the whole line; it stops hard and leans",
	},
	{
		id = "sen_stamp", who = "sentinel", part = 1, name = "Step Back", wind = 1.0, after = 0.8,
		covers = { shape = "circle", r = 17 }, share = 1.5, most = 0.24,
		how = "Don't stand at its feet all the time.",
		body = "one knee comes up, the foot comes down flat, dust off every plate",
	},
	-- ══ THE JUDICATOR ══ draws lines. What is inside a figure of its is condemned; a figure is only as strong as its
	-- corner stones
	{
		id = "jud_figure", who = "judicator", part = 1, name = "Closed Figure", wind = 1.5, after = 1.2,
		covers = { shape = "walls", corners = 4, r = 30, stays = 7, judge = 4 }, share = 2.2, most = 0.38,
		how = "Get out of the figure, or break one of its corner stones.",
		body = "both hands draw slow straight lines in the air in front of it; a corner stone comes up for each; at the end it closes its hands",
	},
	{
		id = "jud_lances", who = "judicator", part = 1, name = "Three Lines", wind = 1.05, after = 1.0,
		covers = { shape = "line", long = 120, wide = 7 }, share = 1.7, most = 0.26,
		how = "Three thin beams, one after another. Stand between them.",
		body = "one arm out, a finger for each line; the beam leaves it where the finger points",
	},
	{
		id = "jud_grid", who = "judicator", part = 1, name = "Ruled Ground", wind = 1.35, after = 1.3,
		covers = { shape = "line", long = 280, wide = 15 }, share = 1.9, most = 0.3,
		how = "Every other stretch of floor. Then the ones between.",
		body = "arms wide, then crossed: the lines lie down over the floor; it turns its hands over for the second half",
	},
	-- ══ THE HOLLOW ══ nobody in it, fast, goes into long shadows and comes out behind somebody
	{
		id = "hol_behind", who = "hollow", part = 1, name = "Behind You", wind = 0.95, after = 1.7,
		covers = { shape = "cone", r = 18, angle = 150 }, share = 1.8, most = 0.3,
		how = "When your shadow turns long, turn round. It comes out behind you.",
		body = "climbs out of the floor bent over, one long arm already drawn back; the arm goes through the place you stood; then it hangs there, open",
	},
	{
		id = "hol_run", who = "hollow", part = 1, name = "Three Steps", wind = 0.95, after = 1.3,
		covers = { shape = "line", long = 62, wide = 9 }, share = 1.5, most = 0.24,
		how = "It runs in straight lines, three of them. Step aside each time.",
		body = "low, hands on the floor, then flat and very fast; it turns on one hand for the next one",
	},
	{
		id = "hol_hands", who = "hollow", part = 1, name = "Long Shadows", wind = 1.2, after = 1.4,
		covers = { shape = "circle", r = 11 }, share = 1.6, most = 0.26,
		how = "Shadows reach for you from the edge. Step out of where they end.",
		body = "stands dead still with its arms hanging, and its own shadow opens like a hand",
	},
	-- ══ THE ARCHITECT ══ builds. Its walls and pillars stay: cover for you, till it pulls them down
	{
		id = "arc_wall", who = "architect", part = 1, name = "A Wall Here", wind = 1.2, after = 0.8,
		covers = { shape = "line", long = 34, wide = 6, tall = 15, stays = 30 }, share = 1.0, most = 0.14,
		how = "A wall comes up on the line. It stops beams, and you can break it.",
		body = "one palm down, then slowly up, as if it lifted something heavy by a thread",
	},
	{
		id = "arc_pillars", who = "architect", part = 1, name = "Columns", wind = 1.15, after = 1.1,
		covers = { shape = "circle", r = 7, tall = 18, stays = 40 }, share = 1.6, most = 0.26,
		how = "Off the small circles. What comes up is good cover later.",
		body = "both hands thrust up from the hips, once for each row",
	},
	{
		id = "arc_press", who = "architect", part = 1, name = "Put Together", wind = 1.4, after = 1.6,
		covers = { shape = "slab" }, share = 2.1, most = 0.34,
		how = "Two slabs rise and come down on the lit one. Be on another.",
		body = "arms wide, the hands turn toward each other and come together in a clap with no sound",
	},
	{
		id = "arc_sentence", who = "architect", part = 1, name = "Load Test", wind = 2.6, after = 2.4, loud = true,
		covers = { shape = "circle", r = 150, cover = true }, share = 2.9, most = 0.52,
		how = "Get behind something it built, so that it can't see you.",
		body = "goes up on its toes, both fists over its head, the stone round it lifts; then both fists into the floor",
	},
	-- ══ THE SYSTEM ══ what it does between its powers. It never walks: it is simply somewhere else
	{
		id = "sys_hand", who = "system", part = 2, name = "Delete", wind = 1.1, fast = 0.85, after = 0.8,
		covers = { shape = "circle", r = 13 }, share = 1.8, most = 0.28,
		how = "Its hand comes down where you stand. Keep walking.",
		body = "the open hand goes up beside its head and comes down flat, without the rest of it moving",
	},
	{
		id = "sys_flick", who = "system", part = 2, name = "Dismiss", wind = 1.05, fast = 0.8, after = 1.0,
		covers = { shape = "cone", r = 64, angle = 36 }, share = 2.0, most = 0.32,
		how = "Step out of the cone: sideways, not back.",
		body = "two fingers bent against the thumb, the arm slowly straight at you; a flick of the wrist, nothing else",
	},
	{
		id = "sys_ring", who = "system", part = 2, name = "Inner Ring", wind = 1.2, fast = 0.9, after = 1.0,
		covers = { shape = "ring", r = 46, inner = 20 }, share = 1.9, most = 0.3,
		how = "One of its rings drops round it. Right up to it, or far away.",
		body = "a ring leaves its back, lies down flat in the air round it, opens, and falls",
	},
	{
		id = "sys_there", who = "system", part = 2, name = "Already There", wind = 1.0, fast = 0.8, after = 1.3,
		covers = { shape = "circle", r = 24 }, share = 2.0, most = 0.32,
		how = "It is in front of you. Get away from it.",
		body = "it is suddenly there, arms at its sides; the arm comes across once from the shoulder",
	},
	-- ══ ITS SEVEN POWERS ══ (the act goes on with `hold` while one runs)
	{
		id = "authority", who = "system", part = 2, power = true, name = "Authority", wind = 1.8, fast = 1.5, after = 1.6, loud = true,
		covers = { shape = "plate", lift = 2.4, hang = 9 }, share = 2.4, most = 0.5,
		how = "You fall up. Steer onto a slab that hangs there: the floor is struck.",
		body = "one arm straight up, the palm turns over; everything in the air tips with it. At the end the fist comes down",
	},
	{
		id = "nullify", who = "system", part = 2, power = true, name = "Nullification", wind = 1.3, fast = 1.1, after = 1.2,
		covers = { shape = "circle", r = 62, grows = 3, stays = 9 }, share = 0, most = 0,
		how = "In the gray your skills are off. Get out of it, or fight with plain blows.",
		body = "both hands in front of the chest, a small gray thing between them; the hands open slowly",
	},
	{
		id = "execution", who = "system", part = 2, power = true, name = "Execution Protocol", wind = 1.4, fast = 1.1, after = 1.5,
		covers = { shape = "line", long = 290, wide = 17, rows = 3 }, share = 2.3, most = 0.38,
		how = "A blade for every lit line. Stand between two, then look again.",
		body = "a hand raised, the blades turn over it in the air; the hand closes and they come down in a row",
	},
	{
		id = "fracture", who = "system", part = 2, power = true, name = "Spatial Fracture", wind = 1.6, fast = 1.25, after = 1.3,
		covers = { shape = "slab", waves = 3 }, share = 1.2, most = 0.2,
		how = "Cracked slabs fall. Get to one that isn't.",
		body = "a finger writes short straight strokes in the air, and where it points the stone answers",
	},
	{
		id = "replicate", who = "system", part = 2, power = true, name = "Replication", wind = 1.4, fast = 1.2, after = 1.0,
		covers = { shape = "none" }, share = 0, most = 0,
		how = "They miss a move now and then. Strike then.",
		body = "both palms up, and white lines climb out of the floor in front of it",
	},
	{
		id = "correct", who = "system", part = 2, power = true, name = "Correction", wind = 1.3, fast = 1.1, after = 1.4,
		covers = { shape = "echo", threads = 3, pulls = 7.5 }, share = 1.9, most = 0.32,
		how = "It pulls everything back. Cut the threads and it stops.",
		body = "one hand open toward the broken floor, the fingers drawing in, slowly, like somebody who winds thread",
	},
	{
		id = "command", who = "system", part = 2, power = true, name = "Absolute Command", wind = 1.0, fast = 0.8, after = 1.5,
		covers = { shape = "line", long = 120, wide = 8, volleys = 3, hold = 1.6 }, share = 1.8, most = 0.28,
		how = "All of it stops in the air. When it turns to you, it flies.",
		body = "a flat hand, palm out: stop. Everything hangs. The hand turns over and points",
	},
	-- ══ WHAT IT HAS LEARNED OF YOU ══
	{
		id = "adapt_near", who = "system", part = 2, name = "Countermeasure: Near", wind = 1.2, fast = 0.95, after = 1.0,
		covers = { shape = "circle", r = 25 }, share = 2.0, most = 0.32,
		how = "You were always close. Step back for a moment.",
		body = "its rings close round it like ribs, and burst open",
	},
	{
		id = "adapt_far", who = "system", part = 2, name = "Countermeasure: Far", wind = 1.05, fast = 0.8, after = 1.2,
		covers = { shape = "line", long = 190, wide = 10 }, share = 2.0, most = 0.32,
		how = "You were always far away. Aside, and come closer.",
		body = "a finger at you, and a line as straight as a ruler",
	},
	{
		id = "adapt_side", who = "system", part = 2, name = "Countermeasure: Side", wind = 1.0, fast = 0.8, after = 0.9,
		covers = { shape = "circle", r = 11 }, share = 1.8, most = 0.28,
		how = "You always dodge that way. Go the other.",
		body = "the hand comes down beside you, where you would have gone",
	},
	-- ══ THE COPIES ══ as tall as a Hunter; each third blow of theirs comes apart in their hands (the act `misses`)
	{
		id = "copy_cut", who = "copy", part = 2, name = "A Blow You Know", wind = 0.95, after = 0.9,
		covers = { shape = "cone", r = 13, angle = 110 }, share = 0.9, most = 0.14,
		how = "Step back or round it.", body = "a Hunter's own swing, a little too slow at the start and a little too fast at the end",
	},
	{
		id = "copy_bolt", who = "copy", part = 2, name = "A Shot You Know", wind = 1.0, after = 0.9,
		covers = { shape = "line", long = 52, wide = 5 }, share = 0.9, most = 0.14,
		how = "Step aside.", body = "draws and lets go; the line flickers",
	},
	{
		id = "copy_burst", who = "copy", part = 2, name = "A Spell You Know", wind = 1.1, after = 0.9,
		covers = { shape = "circle", r = 10 }, share = 1.0, most = 0.15,
		how = "Off the circle.", body = "both hands up, and what falls down isn't quite round",
	},
	-- ══ SYSTEM FAILURE ══
	{
		id = "fail_gather", who = "system", part = 3, name = "Restored", wind = 1.1, fast = 1.1, after = 1.2,
		covers = { shape = "circle", r = 20 }, share = 1.9, most = 0.3,
		how = "It falls to pieces. Where the pieces gather, it stands again.",
		body = "(after the act `scatter`) the pieces stream in from all sides and become it, feet first",
	},
	{
		id = "fail_rays", who = "system", part = 3, name = "Leak", wind = 0.9, fast = 0.9, after = 0.9,
		covers = { shape = "line", long = 130, wide = 10, rays = 5, turns = 3 }, share = 1.8, most = 0.3,
		how = "Light breaks out of the core in rays. Between them, and turn with them.",
		body = "the chest opens, its head goes back, it holds on to its own ribs",
	},
	{
		id = "fail_hands", who = "system", part = 3, name = "Delete, Delete", wind = 0.95, fast = 0.95, after = 1.0,
		covers = { shape = "circle", r = 10, times = 5 }, share = 1.6, most = 0.26,
		how = "Five in a row, each where you are. Don't stop walking.",
		body = "one hand after the other, each comes off at the wrist as it lands and is back for the next",
	},
	{
		id = "fail_slabs", who = "system", part = 3, name = "The Plate Comes Apart", wind = 1.5, fast = 1.5, after = 0,
		covers = { shape = "slab" }, share = 0, most = 0,
		how = "Look which slab cracks, and be on another.",
		body = "(nothing: the floor does it by itself)",
	},
	{
		id = "sphere", who = "system", part = 3, name = "Delete All", wind = 15, fast = 15, after = 7, loud = true,
		covers = { shape = "plate" }, share = 9, most = 1.2,
		how = "Break the core before it lets go. If you can't: one slab stays dark. Stand on it.",
		body = "both arms up and wide, a sphere grows over the whole plate and pulls its loose pieces up; at the end the arms come down. Broken in time: act `stagger`",
	},
}

Attacks.list = LIST
Attacks.byId = {} :: { [string]: any }
for _, a in LIST do
	Attacks.byId[a.id] = a
end

-- ══ WHAT A BODY DOES THAT IS NO ATTACK ══ secs: how long the act takes (0: it goes on till the next one)
Attacks.ACTS = {
	idle = { secs = 0, body = "stands; its rings turn, it breathes stone dust" },
	watch = { secs = 0, body = "THE SYSTEM on its seat: nothing moves but its head and its eyes, which follow SysAim" },
	walk = { secs = 0, body = "goes where its root goes, heavy" },
	land = { secs = 0.9, body = "has come down from above: knees bend, a fist on the floor, up again" },
	stuck = { secs = 2.8, body = "the Sentinel: its blade stands in the stone, it pulls at it with both hands" },
	sink = { secs = 0.5, body = "the Hollow: goes down into its own shadow, head last" },
	under = { secs = 0, body = "the Hollow: only its shadow is there (the body isn't to be seen)" },
	hold = { secs = 0, body = "THE SYSTEM: goes on holding what it began (a power runs)" },
	there = { secs = 0.15, body = "THE SYSTEM: reality bends for a moment, and it stands somewhere else" },
	catch = { secs = 0.8, body = "THE SYSTEM: two fingers close on your blow (it has learned it)" },
	misses = { secs = 1.8, body = "a copy: flickers in the middle of its move, comes apart into lines, comes back" },
	stagger = { secs = 0, body = "open: down on one knee, its guard gone (till the next act)" },
	rise = { secs = 1, body = "up again" },
	scatter = { secs = 0.9, body = "THE SYSTEM in part 3: falls apart into its own stones, which hang there" },
	down = { secs = 2.2, body = "it is beaten. sentinel: plate after plate falls off, then it kneels on its blade; judicator: falls apart into even pieces; hollow: its own shadow pulls it in; architect: comes down like a wall, from the bottom" },
} :: { [string]: any }

function Attacks.of(who: string): { any }
	local out = {}
	for _, a in LIST do
		if a.who == who then
			table.insert(out, a)
		end
	end
	return out
end
function Attacks.wind(id: string, fast: boolean?): number
	local a = Attacks.byId[id]
	if not a then
		return if fast then Attacks.LEAST_LAST else Attacks.LEAST
	end
	return if fast then a.fast or math.max(Attacks.LEAST_LAST, a.wind * 0.8) else a.wind
end

-- what it says it has seen (Words.LEARNED has the sentence)
Attacks.HABITS = { move = "%s", near = "ALWAYS CLOSE", far = "ALWAYS FAR AWAY", left = "DODGES LEFT", right = "DODGES RIGHT", back = "DODGES BACK", ahead = "DODGES FORWARD" }

return Attacks
