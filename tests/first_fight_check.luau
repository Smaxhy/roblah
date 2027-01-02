--[[
	FROM THE TITLE TO A FIGHT, on the real server and client: a Hunter who comes back presses PLAY,
	taps NEXT GOAL and goes in. How many presses, and how long (this rig loads nothing, so a phone's
	loading comes on top).
		lune run tests/first_fight_check
]]
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
States.pack = "BitLeveling"
local h = Rig.boot("pc", { pack = "BitLeveling" })
local fails, finished = 0, false
local function check(ok: any, what: string, detail: any?)
	fails += if ok then 0 else 1
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "  (" .. tostring(detail) .. ")"))
end
local MOST_PRESSES, MOST_SECONDS = 3, 20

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
	local me = next(S.sessions)
	local HL = h.require(h.clientRoot.HunterLive)
	h.vtask.spawn(function()
		pcall(HL.start)
	end)
	h.wait(1.5)
	-- (the title, with this life in its slot)
	h.actions.showMenu()
	h.wait(1)
	local t0, presses = h.now(), 0
	local function press(what: any, name: string)
		presses += 1
		check(h.press(what), name)
	end
	press("Tile_CONTINUE", "1. CONTINUE")
	h.waitFor(function()
		return not h.has("BitLevelingTitle") and h.has("NextGoal")
	end, 10, "the life screen never came")
	h.settle()
	local life = S.sessions[me].profile.Data.life
	life.pending, life.queue = nil, {}
	h.clearPending()
	h.closeSheets()
	h.wait(0.3)
	local goal = h.state.life and h.state.life.nextGoal
	check(goal and goal.action == "nextGate", "the goal is a Gate: " .. tostring(goal and goal.text), goal and goal.id)
	press("NextGoal", "2. NEXT GOAL")
	h.waitFor(function()
		return HL.walking == true and me.Character ~= nil
	end, 20, "never got into the city")
	h.wait(0.5)
	local root = me.Character:FindFirstChild("HumanoidRootPart")
	local inc, gap = nil, math.huge
	for _, i in S.HunterLive.incidents do
		local d = (i.pos - root.CFrame.Position).Magnitude
		if d < gap then
			inc, gap = i, d
		end
	end
	check(inc and gap < 47, "you stand in front of one", gap)
	if inc then
		-- (the few steps to it, at a run)
		h.wait(math.max(0, gap - 14) / 24)
		-- (a Gate that has just opened gets its door at the city's next look at it: within a second)
		local door = nil
		pcall(h.waitFor, function()
			for _, d in h.dm:GetService("Workspace"):GetDescendants() do
				if (d.Name == "EnterGate" or d.Name == "EnterGateDoor") and d:IsA("ProximityPrompt") and d.Parent and (d.Parent.CFrame.Position - inc.pos).Magnitude < 30 then
					door = door or d
				end
			end
			return door ~= nil
		end, 1.5, "no door")
		check(door, "its door asks to be opened", inc.id)
		root.CFrame = root.CFrame - root.CFrame.Position + inc.pos + h.roblox.Vector3.new(10, 3, 0)
		presses += 1
		if door then
			h.wrap(door).Triggered:Fire(me)
		end
		local D = S.HunterLive.dungeons
		local inst = nil
		h.waitFor(function()
			inst = D.of(me)
			return inst ~= nil and inst.rooms[1] and inst.rooms[1].state == "active"
		end, 30, "nothing ever woke")
		check(inst, "3. in, with something awake")
	end
	local took = h.now() - t0
	print(string.format("  from the title to the first monster: %d presses, %.1f s", presses, took))
	check(presses <= MOST_PRESSES, string.format("%d presses at most", MOST_PRESSES), presses)
	check(took <= MOST_SECONDS, string.format("%d seconds at most, with nothing to load", MOST_SECONDS), took)
	finished = true
end, nil, 600)
check(finished, "the walk ran to its end")
print(if fails == 0 then "\nfirst_fight_check: all ok" else "\nfirst_fight_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
