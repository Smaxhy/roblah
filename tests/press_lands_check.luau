--[[
	EVERY PRESS COUNTS, EVERY BLOW LANDS, NOBODY TRIPS (the owner, Dec 25: "alott of skills still dont
	work", "some bosses are also bugged hitbox wise snd tbey keep healing", "you trip alot"). On the real server:
	  1. a skill pressed while another gathers, or right after it, goes off when the first is done
	  2. a press that can't go off gives its button back: no slot is left counting down for nothing
	  3. standing at a big boss's side, blows and skills reach it, though its middle is far off
	  4. nothing gives a boss or a mid-boss Health back
	  5. what a Hunter bumps into things with is an upright box, not the posed torso
		lune run tests/press_lands_check
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new()
local env, player = rig.env, rig.player
local check = env.check
local V3, CF = env.roblox.Vector3, env.roblox.CFrame
local send = function(...)
	return env.serverLog.onServer(...)
end
local SLOTS = { "Q", "E", "R", "T" }

-- what was told to this player since `from`: slots cast (they cost MP), slots given back
local function told(from: number): ({ [string]: number }, { [string]: number })
	local cast, back = {}, {}
	for i = from, #env.serverLog.one do
		local e = env.serverLog.one[i]
		local d = e.data
		if e.player == player and type(d) == "table" and type(d.cooldown) == "table" then
			if type(d.mana) == "table" and (d.cooldown.left or 0) > 0 then
				cast[d.cooldown.slot] = (cast[d.cooldown.slot] or 0) + 1
			else
				back[d.cooldown.slot] = (back[d.cooldown.slot] or 0) + 1
			end
		end
	end
	return cast, back
end
local function rested()
	for _ = 1, 150 do
		env.tick(1)
	end
	local ch = player.Character
	local h = ch:FindFirstChildOfClass("Humanoid")
	h.Health = h.MaxHealth
	ch:PivotTo(CF.new(3000, 4, 3000))
end
local aim = { 3000, 4, 2991 }

print("1. two skills, one right after the other")
for _, class in Rig.CLASSES do
	rig.dress({ class = class, rank = 4, kind = "typical" })
	for _, gap in { 0.05, 0.3 } do
		local lost = {}
		for i = 1, #SLOTS - 1 do
			rested()
			rig.dummy(4, 7)
			local from = #env.serverLog.one + 1
			send(player, "skill", { slot = SLOTS[i], aim = aim })
			env.tick(gap)
			send(player, "skill", { slot = SLOTS[i + 1], aim = aim })
			for _ = 1, 30 do
				env.tick(0.1)
			end
			local cast, back = told(from)
			for _, slot in { SLOTS[i], SLOTS[i + 1] } do
				if not cast[slot] and not back[slot] then
					table.insert(lost, SLOTS[i] .. " then " .. SLOTS[i + 1] .. ": " .. slot)
				elseif not cast[slot] then
					table.insert(lost, SLOTS[i] .. " then " .. SLOTS[i + 1] .. ": " .. slot .. " given back, not cast")
				end
			end
		end
		check(#lost == 0, string.format("%s, %.2f s apart: both go off, every pair", class, gap), table.concat(lost, "; "))
	end
end

print("2. all of them at once, and the same one again")
do
	rig.dress({ class = "mage", rank = 4, kind = "typical" })
	rested()
	rig.dummy(4, 7)
	local from = #env.serverLog.one + 1
	for _, slot in SLOTS do
		send(player, "skill", { slot = slot, aim = aim })
		env.tick(0.02)
	end
	for _ = 1, 40 do
		env.tick(0.1)
	end
	local cast, back = told(from)
	local silent = {}
	for _, slot in SLOTS do
		if not cast[slot] and not back[slot] then
			table.insert(silent, slot)
		end
	end
	check(cast.Q and cast.T, "the first goes off, and the last one pressed")
	check(#silent == 0, "the ones between give their buttons back", table.concat(silent, " "))
	rested()
	send(player, "skill", { slot = "Q", aim = aim })
	for _ = 1, 8 do
		env.tick(0.1)
	end
	local at = #env.serverLog.one + 1
	send(player, "skill", { slot = "Q", aim = aim })
	env.tick(0.1)
	local c2, b2 = told(at)
	check(not c2.Q and b2.Q, "one still cooling down says how long is really left")
	local n = 0
	for _ = 1, 10 do
		env.tick(0.1)
	end
	c2 = told(at)
	for _, k in c2 do
		n += k
	end
	check(n <= 1, "and doesn't go off by itself over and over", n)
end

print("3. a big boss, from its side")
for _, class in Rig.CLASSES do
	rig.dress({ class = class, rank = 4, kind = "typical" })
	local missed = {}
	for _, slot in { "blow", "Q", "E", "R" } do
		rested()
		local m = rig.dummy(4, 16)
		-- (a body 26 studs across, its middle 13 up: its side is three studs before you)
		local root = m.model.PrimaryPart
		root.Size = V3.new(26, 26, 26)
		m.model:PivotTo(CF.new(3000, 14, 2984))
		local from = #env.serverLog.all + 1
		if slot == "blow" then
			send(player, "attack", { aim = { 3000, 4, 2984 } })
		else
			send(player, "skill", { slot = slot, aim = { 3000, 4, 2992 } })
		end
		for _ = 1, 40 do
			env.tick(0.1)
			m.model:PivotTo(CF.new(3000, 14, 2984))
		end
		local id = player.Character:GetAttribute("Bar" .. slot)
		if rig.sumDmg(from) <= 0 then
			local ab = nil
			for i = from, #env.serverLog.all do
				local e = env.serverLog.all[i]
				ab = ab or (e.ability and rig.Abilities.byId[e.ability])
			end
			-- (a heal, a ward or a stance hurts nobody)
			if slot == "blow" or (ab and (ab.mult or 0) > 0 and ab.kind ~= "buff" and ab.kind ~= "heal" and ab.kind ~= "shield") then
				table.insert(missed, slot .. (if ab then " " .. ab.id .. " (" .. tostring(ab.kind) .. ")" else ""))
			end
		end
		local _ = id
	end
	check(#missed == 0, class .. ": the blow and the skills reach it", table.concat(missed, ", "))
end

print("4. a boss keeps what you took off it")
do
	local AI = env.Loader.require(env.server.HunterLive.MonsterAI)
	for _, what in { "boss", "mid" } do
		local m = rig.dummy(4, 7)
		m[what] = true
		m.hum.Health = m.hum.MaxHealth * 0.5
		AI.mend(m, 0.3)
		AI.mend(m, 0.3, true)
		check(math.abs(m.hum.Health / m.hum.MaxHealth - 0.5) < 1e-6, what .. ": no mend, its own or its kin's, gives it anything", m.hum.Health / m.hum.MaxHealth)
	end
end

print("5. the body that bumps into things")
do
	local ch = player.Character
	local box = ch:FindFirstChild("Solid")
	check(box and box.CanCollide and box.Transparency == 1 and not box.CanQuery, "an upright box of its own on the root, unseen")
	check(ch.Torso.CollisionGroup == "HunterBody" and ch.Head.CollisionGroup == "HunterBody", "the posed torso and head bump into nothing", ch.Torso.CollisionGroup)
end

print(string.format("%d FAILED", env.fails()))
process.exit(if env.fails() > 0 then 1 else 0)
