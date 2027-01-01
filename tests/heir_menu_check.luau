--[[
	THE MOD MENU'S WAY TO THE LEVELER AND THE HEIR (AdminTools/Latest ops.levelerWay and ops.heir; the rows "newLeveler" and
	"newHeir"): every button, on the live server.
	  1. nobody but an admin gets through; the heir made here stays on the account, and is taken away without a trace
	  2. a record that was really earned comes back as it was
	  3. the five steps, a roll that is sure, a roll that never wins, a trial's Gate, a mission's Gate
	  4. the Leveler: today's tasks, one of them done, the week's, a wall reached and broken
	Run: lune run tests/heir_menu_check
]]
local Rig = require("./work_rig")
Rig.run("heir_menu_check", { maxSeconds = 60000, hunters = { { "Kai", 971, 6, "fighter" }, { "Mina", 972, 1, "healer" } } }, function(t)
	local check, S = t.check, t.S
	local HL = S.HunterLive
	local D = HL.dungeons
	local kai, mina = t.who[1], t.who[2]
	local P = t.h.require(t.h.sharedRoot.Hunter.Progression)
	local Data = t.h.require(t.h.sharedRoot.Hunter.Authority)
	local A = HL.authority.Authority
	S.Config.admin = S.Config.admin or {}
	S.Config.admin.users = S.Config.admin.users or {}
	t.walk(kai)
	t.walk(mina)
	local function press(w: any, payload: any): (string?, string?)
		t.wait(1.5)
		local r = w.call("admin", payload)
		return if r and r.ok then nil else tostring(r and r.error), r and (r.toast or r.words or r.said)
	end
	local data = S.sessions[kai.p].profile.Data
	local function life(): any
		return data.life
	end
	print("1. made, and taken away")
	local studio, owner = S.Config.admin.studio, S.Config.admin.owner
	S.Config.admin.studio, S.Config.admin.owner = false, false -- (as in the real game: in Studio everybody is one)
	local err = press(mina, { op = "heir", to = "make" })
	S.Config.admin.studio, S.Config.admin.owner = studio, owner
	check(err ~= nil and S.sessions[mina.p].profile.Data.authority == nil, "nobody but an admin gets through", err)
	table.insert(S.Config.admin.users, kai.p.UserId)
	local lev0 = life().flags.leveler
	err = press(kai, { op = "heir", to = "make" })
	check(err == nil and data.authority ~= nil and data.authority.step == 0 and data.authority.by == "test", "MAKE ME THE HEIR: on the account, no step walked", err)
	check(life().flags.sys_heir == true and life().flags.leveler == true, "  and this life is the Leveler's")
	check(data.authorityWas ~= nil and data.authorityWas.rec == false, "  what was there before is kept beside it: nothing")
	-- (they leave and come back with a preset worn: the life goes back, the heir stays)
	err = press(kai, { op = "heir", to = "step", n = 3 })
	check(err == nil and data.authority.step == 3 and data.authority.pick == 3, "3 HUSH: three abilities", err)
	t.wait(1)
	check(#t.pushesTo(kai.p, 0) > 0, "  and their screen hears of it")
	err = press(kai, { op = "heir", to = "away" })
	check(err == nil and data.authority == nil and data.authorityWas == nil, "TAKE IT AWAY AGAIN: nothing on the account", err)
	check(not life().flags.sys_heir and life().flags.leveler == lev0 and not life().flags.sys_lev and (data.hlProg or {}).lev == nil, "  nor in this life")
	err = press(kai, { op = "heir", to = "away" })
	check(err ~= nil, "  and a second time there is nothing to take", err)

	print("2. one that was earned")
	A.grant(kai.p, S.sessions[kai.p], "system")
	data.authority.step, data.authority.form, data.authority.use.read = 2, { read = 2, lift = 1 }, 77
	press(kai, { op = "heir", to = "step", n = 5 })
	check(data.authority.step == 5, "the menu opens all five")
	press(kai, { op = "heir", to = "away" })
	local r = data.authority
	check(r and r.by == "system" and r.step == 2 and r.form.read == 2 and r.form.order == nil and r.use.read == 77, "the real one is back, as it was", r and r.step)
	check(life().flags.sys_heir == true, "and this life still walks it")
	press(kai, { op = "heir", to = "step", n = 4 })
	press(kai, { op = "restore" })
	check(data.authority and data.authority.by == "system" and data.authority.step == 2, "\"Put my life back\" leaves the real one alone", data.authority and data.authority.step)
	data.authority, life().flags.sys_heir, life().flags.leveler, life().flags.sys_lev = nil, nil, nil, nil

	print("3. a roll, a trial, a mission")
	err = press(kai, { op = "heir", to = "roll", chance = 0 })
	check(err == nil and data.authority == nil and data.authorityWas == nil, "a roll that can't win leaves nothing", err)
	err = press(kai, { op = "heir", to = "roll", chance = 1 })
	check(err == nil and data.authority ~= nil and data.authority.step == 0, "a roll that must win", err)
	err = press(kai, { op = "heir", to = "roll", chance = 1 })
	check(err ~= nil, "  and who has it doesn't roll", err)
	err = press(kai, { op = "heir", to = "trial" })
	local inst = D.of(kai.p)
	check(err == nil and inst and inst.story == "heir_1", "OPEN A TRIAL: behind the first door", err, inst and inst.story)
	check((P.levelOf(data.hlProg.xp)) >= Data.TRIALS[1].level, "  strong enough for it", P.levelOf(data.hlProg.xp))
	press(kai, { op = "heir", to = "step", n = 4 })
	err = press(kai, { op = "heir", to = "trial" })
	inst = D.of(kai.p)
	check(err == nil and inst and inst.story == "heir_5", "after four steps: the fifth", err, inst and inst.story)
	D.leave(kai.p)
	t.wait(3)
	local seen = {}
	for i = 1, #Data.MISSIONS do
		err = press(kai, { op = "heir", to = "mission" })
		inst = D.of(kai.p)
		local m = Data.MISSIONS[i]
		local rec = data.authority
		local left = m.need - (rec.done[m.id] or 0)
		local ok = err == nil and inst ~= nil and left == 1 and rec.form[m.ability] == m.form - 1
		if (m.what == "lastOrder" or m.what == "backAbove") and ok then
			ok = (tonumber(inst.plus) or 0) >= 1
		end
		if not ok then
			table.insert(seen, string.format("%s: %s, left %s, form %s, plus %s", m.id, tostring(err), tostring(left), tostring(rec.form[m.ability]), tostring(inst and inst.plus)))
		end
	end
	check(#seen == 0, "OPEN A MISSION, ten times: each of the ten, one short of done, in a Gate where it can be", table.concat(seen, "; "))
	-- (the last of them done for real: the form comes)
	HL.authority.arts.did(kai.p, S.sessions[kai.p], "lastOrder")
	check(data.authority.form.order == 3, "  the last time done: the form is there", data.authority.form.order)
	D.leave(kai.p)
	t.wait(3)
	press(kai, { op = "heir", to = "away" })
	check(data.authority == nil, "and away again")

	print("4. the Leveler's own rules")
	err = press(kai, { op = "levelerWay", to = "on" })
	local lev = data.hlProg.lev
	check(err == nil and life().flags.leveler == true and lev and lev.tasks and #lev.tasks.list == 3, "BE THE LEVELER: three tasks today", err)
	local before = lev.tasks.list[1].id .. lev.tasks.list[2].id .. lev.tasks.list[3].id
	err = press(kai, { op = "levelerWay", to = "tasks" })
	lev = data.hlProg.lev
	check(err == nil and before ~= lev.tasks.list[1].id .. lev.tasks.list[2].id .. lev.tasks.list[3].id, "TODAY'S TASKS: three others", err)
	for i = 1, 3 do
		err = press(kai, { op = "levelerWay", to = "day" })
		check(err == nil and lev.tasks.list[i].done == true, "FINISH A TASK: " .. i .. " of 3", err)
	end
	err = press(kai, { op = "levelerWay", to = "day" })
	check(err ~= nil, "  a fourth there isn't", err)
	err = press(kai, { op = "levelerWay", to = "week" })
	check(err == nil and lev.week.done == true, "FINISH THE WEEK'S", err)
	err = press(kai, { op = "levelerWay", to = "wallTo" })
	local walls = lev.walls
	local lv = P.levelOf(data.hlProg.xp)
	check(err == nil and HL.leveler.view(S.sessions[kai.p]).wall ~= nil, "GO TO A WALL: level " .. tostring(lv), err)
	err = press(kai, { op = "levelerWay", to = "wall" })
	check(err == nil and lev.walls == walls + 1, "BREAK A WALL", err, lev.walls)
	err = press(kai, { op = "levelerWay", to = "off" })
	check(err == nil and not life().flags.leveler, "NOT THE LEVELER", err)
	press(kai, { op = "restore" })
	check(life().flags.leveler == lev0, "and \"Put my life back\" puts it back")
end)
