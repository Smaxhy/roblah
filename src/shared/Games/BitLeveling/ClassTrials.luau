--[[
	A CLASS'S OWN THREE TRIALS (BitLeveling, ORIGINAL GAME CONTENT). TrialGates.luau's three sealed
	Gates are the doors; what is behind them depends on the class of the Hunter who walks in. A class
	with nothing here gets TrialGates' own.

	Each is built round what that class is good at. A STAGE (a hall) asks one thing of you, and the
	keeper at the end asks for all of it again, one phase at a time.

		ClassTrials[class][tier] = {
		    title, theme, bossName, bossTitle, bossKind, bossScale, trial = { tier, hp, dmg, lead, most, line }, beats,
		    stages = { { name, goal, rule?, say, tip, ... } },   one a hall, in order
		    keeper = { { rule, say, tip } },                     one a phase
		    crown = "one line, said at the crowning",
		}
	  lead    how far past a typical Hunter of the rank it expects you to be (server/HunterLive/
	          HunterPressure): a weaker build finds the same trial, not an easier one
	  most    and how far at most: a better build than that is simply stronger than its trial
	  hp, dmg a hall's foes', on top of the trial's
	  goal    clear   everything in the hall falls
	          duel    `foes` = how many stand up at a time, in turn
	          hold    stand in the ring for `time` seconds; step out and it runs back
	          chain   `count` kills, each within `gap` seconds of the last
	          seals, lamps, marks, guard, tend   see server/HunterLive/TrialHalls
	  rule    what makes them open to you; until then a blow does a fifth of its worth
	          answer  slip or parry its blow, then strike
	          string  the end of a string of three or more
	          heavy   a heavy blow, or a string that ends on one
	          dash    a blow struck out of a dash
	          turn    of those standing, one is open at a time, and it changes
	          hand    while its other half stands, the keeper can't be hurt
	          mix     `rules`, changing every `every` seconds (said each time)
	          cast    a move, not a basic blow          far    from 20 studs off or more
	          seal    while it stands in the lit ring   back   from behind
	          quiet   not struck for two seconds        block  its blow taken on a guard, then strike
	          still   after a second of standing still  gift   after healing somebody
	  say     told as it begins (one line); tip: told if you fall there: what to do about it

	server/HunterLive/ClassTrial runs them. Nothing here is a canon place, monster or person.
]]
local SEO = "Warden Seo"
local out: { [string]: { any } } = {}

-- ══ FIGHTER: one blade, one foe, every blow meant ════════════════════════════
out.fighter = {
	{
		theme = "ruin",
		title = "The Ladder of Names (S+ trial)",
		bossName = "The Namekeeper",
		bossTitle = "Every Fighter who failed here is cut into its arm",
		bossKind = "rune_sentinel",
		bossScale = 2.6,
		trial = { tier = 1, hp = 0.95, dmg = 2.68, lead = 2.45, most = 4.3, line = "No crowds in here. One foe at a time, and each one knows how to fight." },
		stages = {
			{ name = "The First Rung", goal = "duel", foes = { 1, 1 }, hp = 4.4, dmg = 2.8, kind = "dragonkin_knight", rule = "answer", say = "It only opens after it swings. Slip the blow, then answer.", tip = "Don't trade. Wait for its swing, dodge or parry it, then strike: for three seconds everything lands in full." },
			{ name = "The Second Rung", goal = "duel", foes = { 1, 1 }, hp = 4.4, dmg = 2.8, kind = "minotaur_champion", rule = "string", say = "Loose blows slide off. Only the end of a string gets through.", tip = "Three blows or more, then the last one counts. Don't stop halfway, and don't start one while it's swinging." },
			{ name = "The Third Rung", goal = "duel", foes = { 2 }, hp = 4.8, dmg = 2.8, kind = "dragonkin_knight", rule = "turn", say = "Two of them, and only one is open at a time. The marked one.", tip = "Hit the marked one, and keep the other in front of you. When the mark moves, move with it." },
			{ name = "The Top of the Ladder" },
		},
		keeper = {
			{ rule = "answer", say = "It waits for you to come to it. Let it swing first.", tip = "First half: slip its blow, then answer." },
			{ rule = "string", say = "It has set its feet. Only the end of a string moves it now.", tip = "Second half: finish your strings. Loose blows do nothing." },
		},
		beats = {
			enter = {
				{ who = SEO, line = "Every name on that ladder is a Fighter who stopped there, {you}. Climb past them." },
				{ who = SEO, line = "Fall and we pull you out. You keep the rungs you've climbed." },
			},
			boss = { { who = "{boss}", line = "*it finds an empty place on its arm, and points at you*", tone = "boss" } },
			won = { { who = SEO, line = "It didn't cut your name. It scratched one out. Go on, {you}." } },
			lost = { { who = SEO, line = "Up. You still have the rungs you climbed." } },
			fled = { { who = SEO, line = "Walk it off. The rungs you climbed are still yours." } },
		},
		crown = "The name you climbed past was your own.",
	},
	{
		theme = "ice",
		title = "The Two-Handed House (SS+ trial)",
		bossName = "The Left Hand",
		bossTitle = "It has never once fought alone",
		bossKind = "crystal_golem",
		bossScale = 2.7,
		trial = { tier = 2, hp = 1.44, dmg = 3.26, lead = 2.8, most = 5.5, line = "A house built for one kind of guest: somebody who doesn't step back." },
		stages = {
			{ name = "The Doorway", goal = "hold", time = 34, radius = 13, alive = 4, dmg = 2.4, say = "Hold the doorway. Step out of the ring and it runs back.", tip = "Stay in the ring. Dodge along its edge, not out of it, and hit whoever steps in first." },
			{ name = "The Anvil Room", goal = "duel", foes = { 1, 1 }, hp = 5.4, dmg = 2.8, kind = "minotaur_champion", rule = "heavy", say = "Light blows ring off it. Hit it like you mean it.", tip = "Heavy blows, or a string that ends on one. They're slow, so start them right after it has swung." },
			{ name = "The Full Table", goal = "chain", count = 14, gap = 7, alive = 5, hp = 1.5, dmg = 2.4, say = "Fourteen in a row, no more than seven seconds apart. Miss one and you start again.", tip = "Hurt two or three before you finish one, so the next kill is always close." },
			{ name = "The Narrow Stair", goal = "duel", foes = { 1, 1, 1 }, hp = 4.1, dmg = 2.8, kind = "dragonkin_knight", rule = "mix", rules = { "answer", "string", "heavy" }, each = true, say = "Three guards, one after another, and each one guards differently.", tip = "Watch the line at the top: it says what opens this one." },
			{ name = "The Two Chairs" },
		},
		keeper = {
			{ rule = "hand", say = "The Right Hand holds it up. Put that one down first.", tip = "The keeper can't be hurt while its other half stands. Drop the Right Hand, then you have twelve seconds." },
			{ rule = "heavy", say = "It fights alone for the first time in its life. Hit it hard.", tip = "Heavy blows only. Save your big moves for right after it swings." },
			{ rule = "mix", rules = { "answer", "heavy" }, every = 12, say = "It has started to change its guard. Watch the line.", tip = "Its guard changes every twelve seconds. Read the line before you commit." },
		},
		beats = {
			enter = { { who = SEO, line = "Two of them live here. They'll want you to run from one to the other. Don't." } },
			boss = { { who = "{boss}", line = "*two chairs scrape back from one table*", tone = "boss" } },
			won = { { who = SEO, line = "SS+. I knew a Fighter who spent eleven years on that doorway, {you}." } },
			lost = { { who = SEO, line = "We've got you. The rooms you took are still open." } },
			fled = { { who = SEO, line = "Out. Good. The rooms you took will wait." } },
		},
		crown = "They laid a place for you at the table.",
	},
	{
		theme = "throne",
		title = "The Last Name (SSS+ trial)",
		bossName = "The Last Name",
		bossTitle = "The best Fighter who ever failed here",
		bossKind = "colossus",
		bossScale = 2,
		trial = { tier = 3, hp = 1.17, dmg = 3.13, lead = 3.65, most = 6.9, line = "Somebody nearly wore this crown once. It has had a long time to think about what went wrong." },
		stages = {
			{ name = "Names You Know", goal = "duel", foes = { 1, 1, 1 }, hp = 4.4, dmg = 2.8, kind = "dragonkin_knight", rule = "mix", rules = { "answer", "string", "heavy" }, each = true, say = "Three duels. Everything the first two doors taught you.", tip = "Read the line at the top before you move: it says what opens this one." },
			{ name = "The Long Swing", goal = "duel", foes = { 1, 1 }, hp = 4.8, dmg = 2.8, kind = "minotaur_champion", rule = "dash", say = "It won't let you walk up to it. Come in out of a dash.", tip = "Dash, and strike as you arrive. That blow opens it for three seconds; spend them well." },
			{ name = "The Square", goal = "hold", time = 40, radius = 12, alive = 5, dmg = 2.4, say = "Hold the square. A minute is a long time.", tip = "Kill what's already in the ring first. The ones outside have to come to you." },
			{ name = "No Rest", goal = "chain", count = 20, gap = 6, alive = 6, hp = 1.5, dmg = 2.4, say = "Twenty in a row, six seconds apart.", tip = "Never finish the last one standing near you until the next is hurt." },
			{ name = "Two of You", goal = "duel", foes = { 2 }, hp = 5.4, dmg = 2.8, kind = "dragonkin_knight", rule = "turn", say = "They fight the way you do, and take turns.", tip = "Only the marked one can be hurt. Use the other one's swing as your dodge." },
			{ name = "The Place Where It Stopped" },
		},
		keeper = {
			{ rule = "answer", say = "It moves the way you move. Let it make the first mistake.", tip = "First: slip its blow, then answer." },
			{ rule = "string", say = "It finishes what it starts. So must you.", tip = "Second: only the ends of strings count." },
			{ rule = "mix", rules = { "heavy", "dash", "answer" }, every = 11, say = "It is trying everything it ever learned.", tip = "Third: its guard changes every eleven seconds. Read the line." },
			{ rule = "none", say = "It has let go of its guard. So have you. Finish it.", tip = "Last: nothing guards it, and it hits its hardest. Don't get greedy." },
		},
		beats = {
			enter = { { who = SEO, line = "I put the last one through this door myself. I'd like to see somebody walk back out, {you}." } },
			boss = { { who = "{boss}", line = "*it holds its blade exactly the way you hold yours*", tone = "boss" } },
			won = { { who = SEO, line = "It bowed. In all my years, {you}, I've never seen it bow." } },
			lost = { { who = SEO, line = "We've got you. It stopped, too, when you fell. It's waiting for you to come back." } },
			fled = { { who = SEO, line = "It isn't going anywhere. Neither is what you've won so far." } },
		},
		crown = "The last name on the ladder is yours, and nobody stands above it.",
	},
}

-- the other five: Games/BitLeveling/ClassTrialsMore
for class, set in require(script.Parent:WaitForChild("ClassTrialsMore")) :: any do
	out[class] = set
end

return out
