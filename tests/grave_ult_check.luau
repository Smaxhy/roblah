--!nocheck
--[[
	THE RESTLESS GRAVE'S ULTIMATES, on the live server (the owner: "restless grave ult alos breaks"): the crown's
	(The Field Stands Up, server/HunterLive/Reigns/Grave) and the form's (Nobody Rests), with an army and alone, with
	foes that are dead before it goes off, the caster beaten or gone in the middle of it, and the key pressed again.
	Whatever happens it does its work, says how it ended, holds nobody and breaks nothing.
	Run: lune run tests/grave_ult_check
]]
local process = require("@lune/process")
local R = require("./sub_rig").new()
local env, V3, player, PW = R.env, R.V3, R.player, R.PW
local tick, foe, kill = R.tick, R.foe, R.kill
local U = PW.risen
local failed = 0
local function check(ok, name, extra)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	failed += if ok then 0 else 1
end
local FIELD, AWAKE = "mo_grave_field_stands_up", "form_grave"
local function army(n)
	for i = 1, n do
		local a = i / n * math.pi * 2
		kill(foe(V3.new(math.cos(a) * 9, 0, math.sin(a) * 9), { kind = "grave_knight", hp = 1000 }))
	end
	tick(0.3)
	R.clear()
	U.raise(player, { reach = 90 })
	tick(1)
	return #U.list(player)
end
local function said(from, id)
	local out, dealt = {}, 0
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.ability == id and e.ev then
			out[e.ev] = (out[e.ev] or 0) + 1
			table.insert(out, e.ev)
		elseif e.fx == "dmg" and e.kind == "monster" then
			dealt += e.amount
		end
	end
	return out, dealt
end
local function cast(id)
	local ab = R.A.byId[id]
	if id == AWAKE then
		local F = PW.reigns.forms
		F.wake(R.session)
		F.gauge(R.session, 100)
		local got = F.press(player, R.session)
		check(got and got.ok, "the form is on", got and got.error)
		tick(1.5)
	end
	R.press("G", id, R.root.Position + V3.new(0, 0, -14))
	return ab
end
for _, id in { FIELD, AWAKE } do
	local last = if id == FIELD then "strike" else "clap"
	print(R.A.byId[id] and R.A.byId[id].name or id)
	for _, case in { "alone", "an army", "every foe dead first", "a second press", "beaten in the middle", "gone in the middle" } do
		R.be("gravecaller", 3, 6)
		local stood = if case == "alone" then 0 else army(5)
		for i = 1, 5 do
			foe(V3.new(i * 4 - 12, 0, -14), { kind = "orc" })
		end
		tick(0.3)
		local from, warned = #env.serverLog.all + 1, #(env.serverLog.warns or {})
		local ok, err = pcall(function()
			cast(id)
			tick(0.9)
			if case == "every foe dead first" then
				for _, m in table.clone(R.Npcs.monsters) do
					kill(m)
				end
			elseif case == "a second press" then
				for _ = 1, 4 do
					env.serverLog.onServer(player, "skill", { slot = "G", aim = { 3000, 4, 2986 } })
					tick(0.2)
				end
			elseif case == "beaten in the middle" then
				R.hum.Health = 0
			elseif case == "gone in the middle" then
				player.Character:PivotTo(R.CF.new(R.HOME + V3.new(900, 0, 0)))
			end
			tick(9)
		end)
		local ev, dealt = said(from, id)
		local warns = env.serverLog.warns or {}
		check(ok and #warns == warned, case .. ": nothing breaks", err or warns[#warns])
		print("          " .. stood .. " stood with you; said: " .. table.concat(ev, " ") .. "; dealt " .. math.floor(dealt))
		if case ~= "beaten in the middle" then
			check((ev[last] or 0) >= 1, case .. ": it goes through to its last blow")
			check(case == "every foe dead first" or dealt > 0, case .. ": and it lands")
			check(R.hum.WalkSpeed > 4 and not R.root.Anchored, case .. ": you are free again", R.hum.WalkSpeed)
		end
		if case == "beaten in the middle" and id == AWAKE then
			check(ev.sink == 1 and not ev.clap, case .. ": the hands go down, and never clap")
		end
		if case == "an army" then
			check(#U.list(player) >= stood, "your dead still stand", #U.list(player) .. " of " .. stood)
		end
		R.clear()
	end
end
print(if failed == 0 then "grave_ult_check: all held" else "grave_ult_check: " .. failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
