--[[
	THE DREAM (Games/BitLeveling/Dream) on the real server and client: a child of five gets a year older,
	the card asks what is in their hands, one press puts them in a walked Gate as a Hunter with every
	slot filled, and when it's over they are back at their life with nothing in their hands.
		lune run tests/dream_check
	(how long it takes and how it fights, every class: tests/play_pace_check dream)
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
	local S = h.S
	local me = next(S.sessions)
	local HL = h.require(h.clientRoot.HunterLive)
	h.vtask.spawn(function()
		pcall(HL.start)
	end)
	h.wait(1.5)
	h.clearPending()
	h.closeSheets()
	local life = S.sessions[me].profile.Data.life
	life.age, life.pending, life.queue = 5, nil, {}
	h.actions.ageUp()
	h.settle()
	-- (the day the Gates opened can be the same year: its card comes first)
	for _ = 1, 20 do
		if life.pending == nil or life.pending == "kid_dream" then
			break
		end
		if h.has("SkipDialogue") then
			h.press("SkipDialogue")
			h.wait(0.2)
		end
		if not h.pickChoice() then
			h.wait(0.3)
		end
		h.settle()
	end
	check(life.pending == "kid_dream", "six years old: the dream", life.pending)
	local gear0 = life.gear and life.gear.weapon
	local took = false
	for _ = 1, 20 do
		if h.has("SkipDialogue") then
			h.press("SkipDialogue")
			h.wait(0.2)
		end
		took = h.choice("sword")
		if took then
			break
		end
		h.wait(0.3)
	end
	if not took then
		local seen = {}
		for _, b in h.findAll("Choice") do
			table.insert(seen, b.Name)
		end
		print("  (on the screen: " .. #seen .. " choices, pending " .. tostring(life.pending) .. ", shown " .. tostring(h.state.life and h.state.life.pending) .. ", walking " .. tostring(HL.walking) .. ")")
	end
	check(took, "one press: a sword")
	local D = S.HunterLive.dungeons
	h.waitFor(function()
		local inst = D.of(me)
		return inst ~= nil and inst.rooms[1] and inst.rooms[1].state == "active"
	end, 25, "nothing ever woke")
	local inst = D.of(me)
	check(inst and inst.dream, "in the dream's Gate, with something awake")
	h.wait(1)
	check(HL.walking == true, "walking in it")
	local ch, n = me.Character, 0
	for _, slot in { "Q", "E", "R", "T", "G" } do
		n += if ch and ch:GetAttribute("AbilityId" .. slot) then 1 else 0
	end
	check(n >= 4, "their move slots are filled", n)
	check(ch and ch:GetAttribute("WeaponBase"), "and there's a blade in their hands", life.gear and life.gear.weapon)
	for _ = 1, 400 do
		if inst.done then
			break
		end
		local room = inst.rooms[inst.at]
		local c = room.layout.center
		local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if root then
			root.CFrame = h.roblox.CFrame.new(c.X, (room.layout.floorY or c.Y) + 3, c.Z)
		end
		if room.state == "active" and not room.holdUntil then
			for _, m in table.clone(room.monsters) do
				m.hum.Health = 0
			end
		end
		h.wait(0.3)
	end
	check(inst.done and inst.state == "won", "played to its end", inst.state)
	h.wait(12)
	check(D.of(me) == nil and HL.walking ~= true, "awake, by itself")
	check(h.has("NextGoal"), "back at their life's own screen")
	check(life.alive and life.battle == nil and (life.gear and life.gear.weapon) == gear0, "with nothing in their hands", life.gear and life.gear.weapon)
	h.clearPending()
	h.actions.ageUp()
	h.settle()
	check(life.age == 7, "and seven the year after", life.age)
	finished = true
end, nil, 600)
check(finished, "it ran to its end")
print(if fails == 0 then "\ndream_check: all ok" else "\ndream_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
