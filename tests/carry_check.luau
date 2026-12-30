--!nocheck
--[[
	A MOVE THAT CARRIES YOU LEAVES YOU IN THE FIGHT. Every move of every path (and of the forms), once, on the live
	server, at a foe seven studs away: how far past them you end up. A dash's length grows with tier, form, mastery
	and runes as an area does, so sixteen studs had become seventy-eight, and a Fighter stood a street away from
	whoever they had just hit. (server/HunterLive/Plays, P.through)
	Run: lune run tests/carry_check [class]
]]
local process = require("@lune/process")
local R = require("./sub_rig").new()
local ONE = process.args[1]
local MOST = 16 -- (studs past the middle of an ordinary foe, wherever it was pushed)
-- (a road is walked, a charge takes them along: what these leave behind them is the move)
local ROADS = { grove = true, march = true }
local env, A, player, PW, session = R.env, R.A, R.player, R.PW, R.session
local F = PW.reigns.forms
local fails, tried, forms, carried = 0, 0, 0, {}
local function check(ok: boolean, what: string)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what)
end
-- one press at a foe seven studs away -> how far past them at the end of it, and whether it struck
local function press(slot: string, id: string?): (number, boolean, string?)
	if id then
		-- (what they can't have is no move of theirs)
		local r = env.S.handlers.hwSkillBar(player, session, { slot = slot, id = id })
		if not (r and r.ok) or player.Character:GetAttribute("AbilityId" .. slot) ~= id then
			return 0, false, nil
		end
	end
	R.clear()
	if not F.of(session) then
		PW.reigns.clear(player) -- (no blade of the move before is left standing to step to)
	end
	player.Character:PivotTo(R.CF.new(R.HOME))
	R.tick(0.3)
	R.hum.Health = R.hum.MaxHealth
	local m = R.foe(R.V3.new(0, 0, -7))
	local from = #env.serverLog.all + 1
	local at = R.V3.new(R.HOME.X, R.HOME.Y, R.HOME.Z - 7)
	R.press(slot, nil, at)
	local got = player.Character:GetAttribute("AbilityId" .. slot)
	local asked = 0
	for k = 1, 26 do
		R.tick(0.1)
		-- (a move that waits for its key gets it once: who presses again has aimed again)
		if k == 8 and asked < 1 and PW.plays.waiting(player, slot) then
			asked += 1
		end
	end
	local struck = false
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		struck = struck or (e.fx == "dmg" and e.kind == "monster")
	end
	local mr, me = m.model.PrimaryPart, R.root.Position
	if not mr then
		return 0, struck, got
	end
	-- (past where they stood and past where they are: one pulled behind you, or knocked off, is no dash of yours)
	local past = math.min(mr.Position.Z - me.Z, R.HOME.Z - 7 - me.Z)
	return past, struck, got
end
local function note(ab: any, slot: string, past: number, struck: boolean, where: string)
	tried += 1
	if past > MOST and struck and not ROADS[ab.play or ""] then
		table.insert(carried, { id = ab.id, past = past, where = where, play = tostring(ab.play) .. " " .. tostring(ab.form), slot = slot, range = ab.range })
	end
end
local SEEN: { [string]: boolean } = {}
for _, s in R.Subs.list do
	if ONE == nil or s.class == ONE then
		R.be(s.id, 3, 6, "best")
		for _, ab in A.list do
			if not SEEN[ab.id] and not ab.inForm and ab.slot and (ab.class == s.class or ab.class == "any" or ab.subclass == s.id) then
				local past, struck, got = press(ab.slot, ab.id)
				if got then
					SEEN[ab.id] = true
					note(ab, ab.slot, past, struck, s.id)
				end
			end
		end
		-- the forms: a crown's, the step before it, and the Arch Monarch's
		for _, tier in { 2, 3, 4 } do
			if tier == 2 then
				R.be(s.id, 2, 6, "best")
			elseif tier == 3 then
				R.be(s.id, 3, 6, "best")
			end
			local life = session.life or session.profile and session.profile.Data and session.profile.Data.life or R.rig.life
			F.wake(session)
			life.hlArch = if tier == 4 then { open = true, seen = true } else nil
			local rounds = if tier == 4 then 3 else 1
			for _ = 1, rounds do
				for _, slot in { "Q", "E", "R", "T", "G" } do
					if not F.of(session) then
						F.gauge(session, 100)
						env.S.handlers.hwForm(player, session)
						R.tick(1.5)
					end
					local id = player.Character:GetAttribute("AbilityId" .. slot)
					local ab = id and A.byId[id]
					if ab and ab.inForm or ab and string.sub(id, 1, 5) == "arch_" then
						local past, struck, got = press(slot, nil)
						if got and not SEEN[got] then
							SEEN[got] = true
							forms += 1
							note(A.byId[got] or ab, slot, past, struck, s.id .. " form " .. tier)
						end
					end
				end
			end
			if F.of(session) then
				F.stop(player, session, "over")
			end
		end
	end
end
table.sort(carried, function(a, b)
	return a.past > b.past
end)
for _, c in carried do
	print(string.format("          %-30s %-14s %s  %3.0f studs past them (its range %s, %s)", c.id, c.play, c.slot, c.past, tostring(c.range), c.where))
end
check(tried > 60, tried .. " moves pressed")
check(forms >= 5, forms .. " of them a form's own")
check(#carried == 0, string.format("no move leaves you more than %d studs past whom it struck (%d do)", MOST, #carried))
if fails > 0 then
	print(fails .. " FAILED")
	process.exit(1)
end
print("all ok")
