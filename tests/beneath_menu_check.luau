--[[
	THE MOD MENU'S WAY TO THE SYSTEM (AdminTools/Latest ops.beneath; the row "newBeneath"): every button, on the live
	server, for somebody who has nothing yet.
	  ready    every star, move and piece of gear of their own class, Level 700
	  down     the first stretch; doors: in front of them, and the film is whole again; boss: into the fight
	  found    a Gate that is won already, and its way down
	Run: lune run tests/beneath_menu_check
]]
local Rig = require("./work_rig")
Rig.run("beneath_menu_check", { maxSeconds = 60000, hunters = { { "Kai", 961, 1, "ranger" }, { "Mina", 962, 1, "healer" } } }, function(t)
	local check, S = t.check, t.S
	local HL = S.HunterLive
	local D = HL.dungeons
	local B = D.beneath
	local kai = t.who[1]
	local P = t.h.require(t.h.sharedRoot.Hunter.Progression)
	S.Config.admin = S.Config.admin or {}
	S.Config.admin.users = S.Config.admin.users or {}
	table.insert(S.Config.admin.users, kai.p.UserId)
	t.walk(kai)
	do
		local mina = t.who[2]
		table.insert(S.Config.admin.users, mina.p.UserId)
		t.walk(mina)
		t.wait(1.5)
		local r = mina.call("admin", { op = "beneath", to = "down" })
		local st = S.sessions[mina.p].profile.Data.hlProg
		check(r and r.ok and D.of(mina.p) ~= nil and (P.levelOf(st.xp)) >= 700, "straight down, without READY: strong enough all the same", r and r.error, P.levelOf(st.xp))
		D.leave(mina.p)
	end
	local function op(to: string, film: boolean?): (string?, string?)
		t.wait(1.5)
		local r = kai.call("admin", { op = "beneath", to = to, film = film })
		return if r and r.ok then nil else tostring(r and r.error), r and (r.words or r.said)
	end
	local err = op("ready")
	local st = S.sessions[kai.p].profile.Data.hlProg
	check(err == nil, "READY", err)
	check((P.levelOf(st.xp)) >= 700, "  Level 700", P.levelOf(st.xp))
	local key = P.classKey("ranger")
	check(st.up[key] == 2 and next(st.alloc[key] or {}) ~= nil, "  every star of their own class", st.up[key])
	err = op("down")
	local inst = D.of(kai.p)
	check(err == nil and inst ~= nil and inst.story == B.Gate.ID and inst.at == 1, "GO DOWN: its first stretch", err, inst and inst.story, inst and inst.at)
	kai.life.flags.bn_saw_system = true
	err = op("doors", true)
	inst = D.of(kai.p)
	check(err == nil and inst ~= nil and inst.at >= 3, "THE DOORS", err, inst and inst.at)
	check(kai.life.flags.bn_saw_system == nil, "  and the film is whole again")
	err = op("boss")
	inst = D.of(kai.p)
	check(err == nil and inst ~= nil and inst.at == #inst.rooms, "THE FIGHT: in the last room", err, inst and inst.at)
	for _ = 1, 40 do
		t.wait(0.5)
		if inst.boss and inst.boss.system and inst.boss.system.seated and not inst.rooms[#inst.rooms].holdUntil then
			break
		end
	end
	check(inst.boss and inst.boss.system and inst.boss.system.seated and not inst.bnFilm, "  at once, and no film first")
	D.leave(kai.p)
	t.wait(3)
	err = op("found")
	inst = D.of(kai.p)
	check(err == nil and inst ~= nil and inst.beneath ~= nil and not inst.portal and not B.way.force, "FIND IT: a Gate that is won, and no way out of it", err or (inst and tostring(inst.beneath) .. ", " .. tostring(inst.portal)))
	t.wait(14)
	check(inst and inst.beneath and inst.beneath.at == "stands" and inst.beneath.part ~= nil, "  and then the gate stands there", inst and inst.beneath and inst.beneath.at)
	D.leave(kai.p)
	t.wait(3)
	-- the later parts, and the films
	for _, x in { { "powers", 2 }, { "breaks", 3 }, { "last", 3 } } do
		err = op(x[1])
		inst = D.of(kai.p)
		local g = nil
		for _ = 1, 240 do
			t.wait(0.5)
			g = inst and inst.boss and inst.boss.system
			if g and g.part == x[2] and not inst.systemSkip and (x[1] ~= "last" or g.S and g.S.sphere) then
				break
			end
		end
		check(err == nil and g ~= nil and g.part == x[2] and not inst.systemSkip, string.upper(x[1]) .. ": straight to part " .. x[2], err, g and g.part, inst and inst.systemSkip)
		if x[1] == "last" then
			check(g and g.S and g.S.sphere ~= nil, "  and its last sphere is there", g and g.S and g.S.spheres)
		end
		D.leave(kai.p)
		t.wait(3)
	end
	do
		local Weapons = t.h.require(t.h.sharedRoot.Hunter.Weapons)
		local life = S.sessions[kai.p].profile.Data.life
		err = op("arm")
		local base, _, _, list = Weapons.parse(life.gear and life.gear.weapon)
		check(err == nil and Weapons.isOver(life.gear.weapon) and Weapons.byId[base].class == "ranger" and #(list or {}) >= 3, "ITS WEAPON: a Ranger's, finished, in the hand", err, life.gear and life.gear.weapon)
		err = op("arm")
		local n = 0
		for _, x in life.stash or {} do
			n += if Weapons.isOver(x) then 1 else 0
		end
		check(err == nil and n == 0, "  and never a second one", err, n)
	end
	local tell, shown = B.tell, {}
	B.tell = function(p: any, cue: string, d: any)
		if cue == "film" then
			shown[d.name] = d
		end
		return tell(p, cue, d)
	end
	err = op("ending")
	check(err == nil and shown.systemend ~= nil and D.of(kai.p) == nil, "WATCH THE ENDING: the film alone, no Gate", err)
	t.wait(1.5)
	shown = {}
	err = op("all")
	local first = shown.system
	check(err == nil and first ~= nil and first.long == 47 and D.of(kai.p) == nil, "WATCH IT ALL: the opening film first, no Gate", err)
	check(first and first.after and first.after.name == "systemend" and first.after.long == 13.6 and first.after.stats ~= nil and first.after.after == nil, "  and the ending right behind it")
	t.wait(1.5)
	local r = kai.call("admin", { op = "heir", to = "film" })
	check(r and r.ok and shown.inherit ~= nil and shown.inherit.stats ~= nil, "WATCH THE FILM: the heir's, with their own numbers", r and r.error)
	check(not HL.authority.Authority.has(S.sessions[kai.p]), "  and nobody is an heir by watching it")
	B.tell = tell
end)
