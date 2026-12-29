--[[
	NOBODY'S NUMBER, ITS CARDS AND ITS THREE ENDINGS (Games/BitLeveling/MeasureEnd, Events/Measure_Act5): act 5 of the
	Monarchs against the Measure, on the real pack, without its fight (the boss and its hall have a check of their own).
	  1. who gets it, and when: all five floors won, and the year after the top of the stair
	  2. the last morning, the door, the end: every choice of every card plays, and the act knows where it is
	  3. each of the three endings: what it leaves on the wall, with the profile, and in the next life
	Run: lune run tests/measure_act5_cards_check
]]
local Rig = require("./work_rig")
Rig.run("measure_act5_cards_check", { maxSeconds = 4000, hunters = { { "Kai", 731, 6, "fighter" } } }, function(t)
	local check, sim = t.check, t.sim
	local Arc = t.h.require(t.h.sharedRoot.Games.BitLeveling.MeasureArc)
	local E = Arc.last
	local kai = t.who[1]
	local life = kai.life
	local was = E.LIVE
	print("1. who gets it")
	print(if was then "  (the act is switched on)" else "  (the act is still off: played here all the same)")
	check(E.LIVE or not Arc.mayEnd(life), "switched off, nobody gets it")
	E.LIVE = true
	life.flags.licensed, life.alive = true, true
	life.history, life.scheduled = life.history or {}, {}
	check(not Arc.mayEnd(life), "not before the stair is climbed")
	for n = 1, #Arc.climb.FLOORS do
		life.flags["tc_floor_" .. n] = true
	end
	check(Arc.mayEnd(life), "with all five floors won, it may come")
	local function due(): { string }
		local out = {}
		for _, s in life.scheduled do
			if string.sub(s.event, 1, 3) == "te_" then
				table.insert(out, s.event)
			end
		end
		life.scheduled = {}
		return out
	end
	life.history.tc_top = life.age
	E.year(life)
	check(#due() == 0, "not in the same year as the top of the stair")
	life.history.tc_top = life.age - 1
	E.year(life)
	E.year(life)
	local list = due()
	check(#list == 1 and list[1] == "te_morning", "the last morning comes the year after, once", table.concat(list, " "))

	print("2. the cards")
	local function result(id: string, n: number): any
		local ev = sim.eventsById[id]
		return ev and ev.choices[n] and (ev.choices[n].result or ev.choices[n].win)
	end
	for _, id in { "te_morning", "te_door", "te_end", "te_after_break", "te_after_sit", "te_after_free", "te_again", "te_wall_break", "te_wall_sit", "te_wall_free" } do
		check(sim.eventsById[id] ~= nil and (sim.eventsById[id].weight or 0) == 0, id .. " is there, and never comes by itself")
	end
	check(E.at(life) == "morning" and E.view(life).button ~= nil, "first there is the morning")
	for n, pick in E.PICKS do
		local r = result("te_morning", n)
		check(r and r.setFlags and r.setFlags[1] == pick and E.HELP[pick] ~= nil, "the morning's choice " .. n .. " is kept (" .. pick .. ") and is worth something in there")
	end
	sim:applyResult(life, result("te_morning", 1), { entries = {} })
	check(E.pick(life) == "te_all" and E.at(life) == "door", "somebody comes with you, and the door is next")
	life.history.te_door = nil
	E.year(life)
	list = due()
	check(list[1] == "te_door", "the door's card comes", table.concat(list, " "))
	sim:applyResult(life, result("te_door", 1), { entries = {} })
	check(E.at(life) == "door", "the card alone doesn't end it: a guest is given its words too")
	life.flags[E.PRIZE.done] = true -- (Measure/Prize, for whoever could have started it: tests/measure_end_after_check plays that)
	check(life.flags.te_beaten and E.at(life) == "ending" and not E.ended(life), "it is down, and nothing is decided")
	E.year(life)
	list = due()
	check(list[1] == "te_end", "the end asks", table.concat(list, " "))

	print("3. the three endings, and the lives after them")
	local HW = t.h.require(t.h.sharedRoot.Engine.HunterWorld)
	check(HW ~= nil, "the engine reads the city")
	for n, how in E.ENDINGS do
		for _, x in E.ENDINGS do
			life.flags[x] = nil
		end
		life.marks = nil
		local r = result("te_end", n)
		check(r and r.setFlags[1] == how, how .. ": the card's choice " .. n)
		local report = { entries = {} }
		sim:applyResult(life, r, report)
		-- (a stone of its own, no painted mark: a life has three of those, and a fourth takes the oldest one's place)
		local wall = E.wall(life)
		check(wall and wall.how == how and string.find(wall.text, string.upper(life.first), 1, true) ~= nil and wall.by == life.first .. " " .. life.last and not string.find(wall.text, "{", 1, true) and r.mark == nil, how .. ": your name is on the plaza's stone", wall and wall.text)
		check(E.at(life) == "again" and E.ended(life) == how and string.find(E.view(life).text, E.ENDS[how].now, 1, true) ~= nil, how .. ": the act is over, the raid stays, and it says how it ended")
		check(E.friends(life) == (how == "te_free"), how .. ": the four Monarchs are " .. (if how == "te_free" then "no enemies any more" else "what they were"))
		life.history.te_end = life.age - 1
		life.history["te_after_" .. string.sub(how, 4)] = nil
		E.year(life)
		list = due()
		check(list[1] == "te_after_" .. string.sub(how, 4), how .. ": a year later there's a card about it", table.concat(list, " "))
		-- (the next life)
		local data: any = {}
		E.keep(life, data)
		check(data.measureEnd and data.measureEnd.how == how and data.measureEnd.by == life.first .. " " .. life.last, how .. ": it stays with the profile")
		local child: any = { age = 0, first = "Ari", last = "Kai", flags = {}, stats = { strength = 5, agility = 5, intelligence = 5, willpower = 5 }, scheduled = {} }
		check(E.begin(child, data) == E.ENDS[how].later and child.flags[E.ENDS[how].next] == true and child.endBy == data.measureEnd.by, how .. ": the next life is told what it has from it")
		if how == "te_break" then
			check(E.reading(child, 1) == 2 and E.reading(child, 3) == 4 and E.reading(child, 4) == 4 and E.reading(child, 6) == 6, "read by people: one step up, never past B")
			check(E.reading({ flags = {} }, 1) == 1, "and nobody else is")
		elseif how == "te_sit" then
			local PR = t.h.require(t.h.sharedRoot.Hunter.Progression)
			check(child.flags.title_known_above == true and PR.titleById.known_above ~= nil and PR.titleById.known_above.points == 1, "born with a title, and one star to chart")
		else
			check(child.stats.strength == 7 and child.stats.willpower == 7, "a little of what each of the four is good at")
		end
	end
	local older: any = { age = 0, flags = {}, stats = {}, scheduled = {} }
	check(E.begin(older, {}) == nil and next(older.flags) == nil, "and with no ending behind you, nothing")
	check(Arc.actOf(E.gates.measure_5) == E and #E.BOSS_TIPS >= 3 and E.gates.measure_5r.raidOf == "measure_5", "its Gates know which act they are from")
	E.LIVE = was
end)
