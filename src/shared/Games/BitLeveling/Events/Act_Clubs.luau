--[[
	THE SCHOOL CLUBS' CARDS (BitLeveling, ORIGINAL GAME CONTENT). Opened from the DO tab
	(Activities_School.luau): practice (make the team), the district tournament, the regional
	final. The final's trophy gives the club's perk (Activities_Perks.luau) and the flag the
	Journal's "Club Champion" waits on. Every card here is a follow-up: weight 0.
]]
local MP = "willpower" -- the Mana stat (MP)

local CLUBS = {
	{ key = "kendo", stat = "strength", other = "agility", name = "Kendo",
		practice = { "Kendo Practice", "The captain is picking the tournament team today." },
		cup = { "District Kendo Tournament", "Eight schools, one mat, and a lot of shouting." },
		final = { "Kendo Regional Final", "The best fencers in the region. Your mask feels heavy." },
		team = "Your strike rang off the captain's helmet, and you made the team.",
		cupWin = "You took the district title with a clean final strike.",
		finalWin = "You won the regional final, and your club carried you off the mat." },
	{ key = "archery", stat = "agility", other = "luck", name = "Archery",
		practice = { "Archery Practice", "Three arrows in the gold, and you make the team." },
		cup = { "District Archery Meet", "The wind is up, and every school is watching." },
		final = { "Archery Regional Final", "One last end. Everyone is holding their breath." },
		team = "Three arrows in the gold, and the coach wrote your name down.",
		cupWin = "You shot your best score ever and won the district meet.",
		finalWin = "Your last arrow hit dead centre, and the regional trophy was yours." },
	{ key = "robotics", stat = "intelligence", other = "agility", name = "Robotics",
		practice = { "Robot Build Night", "The team needs a driver for the contest robot." },
		cup = { "District Robotics Contest", "Your robot has to finish the maze in one piece." },
		final = { "Robotics Regional Final", "The region's best robots. Yours has a wobbly wheel." },
		team = "You fixed the robot's arm at midnight, and the team made you its driver.",
		cupWin = "Your robot finished the maze first and did a little spin.",
		finalWin = "Your robot won the regional final, wobbly wheel and all." },
	{ key = "art", stat = "intelligence", other = "charisma", name = "Art",
		practice = { "Art Club Session", "The teacher is choosing pieces for the contest." },
		cup = { "District Art Contest", "Your painting hangs between two very good ones." },
		final = { "Regional Art Prize", "The judges walk slowly past every painting." },
		team = "The teacher picked your painting for the contest wall.",
		cupWin = "Your painting won first prize in the district.",
		finalWin = "Your painting won the regional prize and went to a real gallery." },
	{ key = "music", stat = "charisma", other = "intelligence", name = "Music",
		practice = { "Music Rehearsal", "Auditions for the concert solo are today." },
		cup = { "The School Concert", "The whole school is in the hall. The lights go down." },
		final = { "Regional Music Contest", "A real stage, real judges, and your solo." },
		team = "You nailed the audition and got the concert solo.",
		cupWin = "The hall stood up for your solo, and a judge asked your name.",
		finalWin = "You won the regional contest, and your solo was on local radio." },
	{ key = "broadcast", stat = "charisma", other = "intelligence", name = "Broadcast",
		practice = { "Broadcast Shift", "The club needs a new lead anchor." },
		cup = { "District Broadcast Contest", "Your team has one day to make a news report." },
		final = { "Regional Broadcast Final", "Your report airs on real local radio tonight." },
		team = "You read the morning news without a single stumble, and got the anchor's chair.",
		cupWin = "Your report on the Gate drill won best in the district.",
		finalWin = "Your report won the regional final and played on the evening radio." },
}

local list = {}
for _, c in CLUBS do
	local k, stat, other = c.key, c.stat, c.other
	-- practice: make the team
	table.insert(list, {
		id = "acx_" .. k .. "_practice", title = c.practice[1], text = c.practice[2], weight = 0,
		choices = {
			{ label = "Try out for the team", hint = "Make the tournament team.",
				clash = { stat = stat, foe = "The tryouts", coins = 2, base = 3, coinPower = 2 },
				win = { [stat] = { 1, 2 }, setFlags = { "ac_team_" .. k }, log = c.team },
				lose = { [stat] = 1, log = "Not this time. The coach said to come back next year." } },
			{ label = "Help the new kids", result = { [stat] = 1, charisma = 1, log = "You showed the first-years the basics, and they followed you around all week." } },
			{ label = "Just enjoy it", result = { [MP] = { 1, 2 }, [other] = { 0, 1 }, log = "No pressure, no tryouts, just the club and your friends." } },
		},
	})
	-- the district tournament
	table.insert(list, {
		id = "acx_" .. k .. "_cup", title = c.cup[1], text = c.cup[2], weight = 0,
		choices = {
			{ label = "Go all out", hint = "Win, and the regional final opens.",
				clash = { stat = stat, foe = "The district's best", coins = 2, base = 4, coinPower = 2 },
				win = { [stat] = { 1, 2 }, charisma = 1, setFlags = { "ac_cup_" .. k }, log = c.cupWin },
				lose = { [stat] = 1, log = "You came second, and you know exactly why." } },
			{ label = "Stay calm and steady",
				clash = { stat = MP, foe = "Your nerves", coins = 2, base = 4, coinPower = 2 },
				win = { [MP] = 1, setFlags = { "ac_cup_" .. k }, log = c.cupWin },
				lose = { [MP] = 1, log = "Your nerves won this one. There's always next year." } },
		},
	})
	-- the regional final
	table.insert(list, {
		id = "acx_" .. k .. "_final", title = c.final[1], text = c.final[2], weight = 0,
		choices = {
			{ label = "Give it everything", hint = "Win the trophy and a perk.",
				clash = { stat = stat, foe = "The region's best", coins = 2, base = 5, coinPower = 3 },
				win = { [stat] = 2, charisma = 1, setFlags = { "ac_trophy_" .. k, "ac_trophy" }, addTrait = "ac_perk_" .. k, log = c.finalWin },
				lose = { [stat] = 1, log = "Silver. It still shines, and you'll be back." } },
			{ label = "Trust your team",
				clash = { stat = "charisma", foe = "The region's best", coins = 2, base = 5, coinPower = 3 },
				win = { charisma = 2, setFlags = { "ac_trophy_" .. k, "ac_trophy" }, addTrait = "ac_perk_" .. k, log = c.finalWin },
				lose = { charisma = 1, log = "Your team lost by a hair and hugged anyway." } },
		},
	})
end

return list
