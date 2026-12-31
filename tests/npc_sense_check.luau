--!nocheck
--[[
	DOES ANYBODY DO SOMETHING DUMB (tests/npc_rig walks them, tests/npc_watch counts). The things that were
	wrong once, each held to a number, so that none of them comes back unseen:
		lune run tests/npc_sense_check            all of it, under two minutes
		lune run tests/npc_sense_check gate|city  one half
	The numbers themselves, with nothing held to them: tests/npc_audit.
]]
local process = require("@lune/process")
local Rig = require("./npc_rig")
local Watch = require("./npc_watch")
local only = process.args[1]
local fails = 0
local function num(v: any): number
	return tonumber(v) or 0
end
-- n[key] stays under (or over) a limit
local function under(n: any, key: string, most: number, what: string)
	local v = num(n[key])
	local ok = v <= most
	fails += if ok then 0 else 1
	print(string.format("  %s  %s: %.1f (at most %g)", if ok then "ok  " else "FAIL", what, v, most))
end
local function over(n: any, key: string, least: number, what: string)
	local v = num(n[key])
	local ok = v >= least
	fails += if ok then 0 else 1
	print(string.format("  %s  %s: %.1f (at least %g)", if ok then "ok  " else "FAIL", what, v, least))
end

if only ~= "city" then
	local R = Rig.new({})
	local n = Watch.gate(R, { rank = 3, team = 3, class = "fighter", kind = "gate", seconds = 110 })
	print("THE THREE WITH YOU")
	under(n, "a_05_far_pct", 20, "more than 45 studs from you, % of the time")
	under(n, "a_05b_left_s", 4.5, "far behind and stuck on one spot, seconds at a time")
	under(n, "a_06_wall_pct", 5, "held up by a wall, %")
	under(n, "a_07_on_each_other_pct", 6, "one inside the other, %")
	under(n, "a_09_rooted_in_fight_pct", 25, "not a foot moved in a fight, %")
	over(n, "a_12_tank_has_big_one_pct", 45, "the shield bearer has the biggest foe, %")
	over(n, "a_14_marks_left_pct", 50, "marked ground left in time, %")
	over(n, "a_22_casts", 14, "moves of their own")
	under(n, "a_19_lines_twice", 0, "a line said twice")
	under(n, "a_20_lines_too_soon", 0, "a line said too soon after the last")
	over(n, "a_29_share_of_damage_pct", 12, "their share of the damage, %")
	under(n, "a_29_share_of_damage_pct", 45, "their share of the damage, %")
	under(n, "cost_ms_allies", 45, "what they cost, ms a second")
	print("THE MONSTERS")
	under(n, "m_01_aware_in_1s_pct", 70, "awake the moment you come in, %")
	under(n, "m_06_most_in_1s", 4, "blows on you in one second, at most")
	under(n, "m_07_more_than_3_pct", 2, "blows that came more than three at once, %")
	under(n, "m_08_from_behind_pct", 30, "blows from behind, %")
	under(n, "m_10_stuck_pct", 5, "stuck, %")
	under(n, "m_15_idle_nothing_pct", 60, "with nobody there, and nothing to do, %")
	under(n, "cost_ms_monsters", 60, "what they cost, ms a second")
	local Pack = R.Npcs.MonsterAI.Pack
	over(Pack.count, "roused", 6, "of a hall that slept, ate or kept the door, woke")
	over(Pack.count, "feints", 2, "came half a step and back, while another struck")
	-- (every family has a habit of its own)
	local none = {}
	for id in R.Npcs.Monsters.FAMILIES or {} do
		if not Pack.HABIT[id] then
			table.insert(none, tostring(id))
		end
	end
	fails += if #none == 0 then 0 else 1
	print(string.format("  %s  every family has a habit you can learn %s", if #none == 0 then "ok  " else "FAIL", table.concat(none, ", ")))
end
if only ~= "gate" then
	-- (a server of its own: the first half's was built into the first half's world, and there is no city in this one)
	require("./loader").clear()
	local R = Rig.new({ civilians = 60 })
	local n = Watch.city(R, { seconds = 260 })
	print("THE CITY")
	do
		-- (nobody trips: every one of them stands on an upright box, their posed body bumps into nothing)
		local all, up = 0, 0
		for _, list in { R.Npcs.civilians, R.Npcs.responders } do
			for _, c in list do
				local box, torso = c.model:FindFirstChild("Solid"), c.model:FindFirstChild("Torso")
				all += 1
				up += if box and box.CanCollide and box.CollisionGroup == "PeopleSolid" and torso and torso.CollisionGroup == "HunterBody" then 1 else 0
			end
		end
		fails += if all > 20 and up == all then 0 else 1
		print(string.format("  %s  everybody in the street stands on their own feet (%d of %d)", if all > 20 and up == all then "ok  " else "FAIL", up, all))
	end
	over(n, "c_11_near_you_by_day", 7, "people near you by day")
	over(n, "c_12_near_you_by_night", 2, "and by night")
	over(n, "c_09_looked_at_you_pct", 40, "of those who pass you close by, looked, %")
	under(n, "c_03_standing_for_nothing_pct", 15, "standing for nothing, %")
	under(n, "c_05_wall_pct", 3, "against a wall, %")
	under(n, "c_06_through_each_other_pct", 5, "through each other, %")
	under(n, "c_07_turned_straight_back_pct", 5, "turned straight back, %")
	under(n, "c_10_rain_in_the_open_pct", 50, "in the open in the rain, with no umbrella, %")
	over(n, "c_16_gate_reacted_pct", 75, "a Gate opens: those near it who did something, %")
	over(n, "c_17c_further_off_after_8s_studs", 20, "and how much further off they are 8 s later")
	over(n, "c_17e_ran_for_s", 20, "who ran, all together, seconds")
	under(n, "c_17d_ran_against_a_wall_pct", 6, "of that against a wall of some house, %")
	under(n, "c_14_lines_twice_in_10min", 0, "a line said twice in ten minutes")
	under(n, "cost_ms_civilians", 20, "what they cost, ms a second")
end
print(if fails == 0 then "npc_sense_check: all ok" else "npc_sense_check: " .. fails .. " failed")
process.exit(if fails == 0 then 0 else 1)
