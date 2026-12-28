--[[
	FALLING, BY DIFFICULTY, on the real server and client (tools/ui/rig.luau).
		lune run tests/difficulty_walk_check
	  1. Easy, in the street: back on your feet in the city, one life gone
	  2. Easy, in a Gate: one fall takes one life; you're out on the street, alive, and can walk
	  3. Easy, the second fall: the end (one life on the others: tests/difficulty_check)
]]
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
local Loader = require("./loader")
States.pack = "BitLeveling"
-- (lune run tests/difficulty_walk_check phone: the same walk at a phone's size)
local DEVICE = require("@lune/process").args[1] or "pc"
local h = Rig.boot(DEVICE, { pack = "BitLeveling" })
local fails, finished = 0, false
local function check(ok: any, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end

Rig.run(h, function()
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		pcall(h.dismissDaily)
		pcall(s.run, h)
		h.wait(s.settle or 0.6)
		if s.name == "hud" then
			break
		end
	end
	h.waitFor(function()
		return h.state.life ~= nil and h.state.life.alive
	end, 30, "no life after the birth")
	h.wait(2)
	pcall(h.dismissDaily)
	h.admin({ op = "stat", stat = "age", value = 24 })
	h.admin({ op = "rank", rank = 1 })
	h.clearPending()
	h.closeSheets()
	local S = h.S
	local me = nil
	for p in S.sessions do
		me = p
	end
	local V3, CF = h.roblox.Vector3, h.roblox.CFrame
	local Map = h.require(h.serverRoot.HunterLive.Map)
	-- (the rig has no ground to hit and no remote back to the server: both, here)
	local ground = nil
	Loader.globals.TestRaycast = function(from: any, dir: any)
		if ground and dir.Y < -100 then
			return { Position = V3.new(from.X, ground, from.Z), Normal = V3.new(0, 1, 0), Distance = from.Y - ground, Instance = nil }
		end
		return nil
	end
	local sent = {}
	h.roblox.implementMethod("RemoteEvent", "FireServer", function(_, action: any)
		table.insert(sent, action)
		if action == "leaveDungeon" then
			S.HunterLive.dungeons.leave(me)
		end
	end)
	local HL = h.require(h.clientRoot.HunterLive)
	h.vtask.spawn(function()
		local ok, err = pcall(HL.start)
		if not ok then
			check(false, "client/HunterLive starts", err)
		end
	end)
	h.vtask.spawn(function()
		local ok, err = pcall(h.require(h.clientRoot.Movement).start)
		if not ok then
			check(false, "client/Movement starts", err)
		end
	end)
	h.wait(1.5)
	local Sim = h.require(h.sharedRoot.Engine.Sim)
	local function lifeNow()
		return S.sessions[me].profile.Data.life
	end
	local function human()
		local ch = me.Character
		return ch and ch:FindFirstChildOfClass("Humanoid"), ch
	end
	local function fall()
		local hum = human()
		if not hum then
			return check(false, "a body to fall with")
		end
		-- (a fall no blow caused is a knockout, and costs no life: a foe's blow comes first)
		for _ = 1, 24 do -- (nothing touches somebody who has only just stepped out)
			local okS, took = pcall(S.HunterLive.buffs.strikePlayer, { def = { dmg = 1, name = "a goblin" }, rank = 1 }, me, 4)
			if okS and took > 0 then
				break
			end
			h.wait(0.5)
		end
		hum.Health = 0
		hum.Died:Fire()
		h.wait(1)
	end
	local function city()
		h.actions.walkCity()
		h.waitFor(function()
			return HL.walking == true and me.Character ~= nil
		end, 20, "never got into the city")
		h.wait(1)
		h.call("hwGuildHome", { op = "return" }) -- (out of the flat's door)
		h.wait(0.5)
		me.Character:PivotTo(CF.new((Map.spawns[2] or Map.spawns[1]) + V3.new(14, 3, 6)))
		ground = me.Character.PrimaryPart.Position.Y - 3
	end
	local function fresh(diff: string)
		local l = lifeNow()
		l.alive, l.livesUsed, l.difficulty, l.savedOnce, l.battle, l.pending, l.death = true, nil, diff, true, nil, nil, nil
		l.stats.health = 90
	end

	print("1. Easy, in the street")
	fresh("easy")
	city()
	fall()
	h.wait(9) -- (longer than Sim.SPARE_FOR: the next fall is another one)
	local l = lifeNow()
	local hum, ch = human()
	check(l.alive and l.livesUsed == 1 and HL.walking and hum and hum.Health > 0, "back on your feet in the city, one life gone", tostring(l.livesUsed) .. " " .. tostring(hum and hum.Health))

	print("2. Easy, in a Gate")
	l.livesUsed, l.sparedAt = nil, nil
	local inc = S.HunterLive.spawn({ rank = 1 })
	h.wait(0.5)
	me.Character:PivotTo(CF.new(inc.pos + V3.new(6, 3, 6)))
	h.call("hwRespond", { id = inc.id })
	h.wait(0.6)
	h.call("raidChoice", { mode = "solo" })
	h.wait(1.5)
	check(me.Character:GetAttribute("Dungeon") ~= nil, "inside a Gate")
	fall()
	h.wait(20)
	l = lifeNow()
	check(l.alive and l.livesUsed == 1, "one fall, one life", tostring(l.alive) .. " " .. tostring(l.livesUsed))
	hum, ch = human()
	check(HL.walking and hum and hum.Health > 0, "out on the street, on your feet", tostring(HL.walking) .. " " .. tostring(hum and hum.Health))
	check(ch and ch:GetAttribute("Dungeon") == nil, "and out of the Gate", ch and ch:GetAttribute("Dungeon"))

	print("3. Easy, the second fall")
	Sim.SPARE_FOR = -1
	fall()
	check(lifeNow().alive and me.Character:GetAttribute("Down") == true, "you lie there first")
	h.wait(3) -- (nobody is near who could come: three seconds, server/HunterLive/Downed ALONE)
	check(not lifeNow().alive, "the life is over")
	finished = true
end, nil, 1500)

if not finished then
	check(false, "the check ran to the end")
end
if fails > 0 then
	print(string.format("\ndifficulty_walk_check: %d FAILED", fails))
	process.exit(1)
end
print("\ndifficulty_walk_check: every check passed")
