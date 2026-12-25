--[[
	THE LEGS MOVE FROM THE FIRST STEP, on the real server and client. The owner, twice: "running animation
	doesn't work until I swing". No blow is ever struck here: the player walks after spawning, with the
	body's joints arriving late (as they do over a network), after MY LIFE and back, and inside a Gate.
		lune run tests/walk_anim_check
]]
local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local States = require("../tools/ui/states")
local Loader = require("./loader")
States.pack = "BitLeveling"
-- (lune run tests/my_life_check phone: the same walk at a phone's size)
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
	local function walking(): boolean
		local ch = me.Character
		return HL.walking == true and ch ~= nil and ch:GetAttribute("HunterLive") == true
	end
	local function took(want: boolean): number
		local t = 0
		while walking() ~= want and t < 20 do
			h.wait(0.05)
			t += 0.05
		end
		return t
	end
	local function at(): Vector3
		return me.Character.PrimaryPart.Position
	end
	local function stand(pos: Vector3)
		me.Character:PivotTo(CF.new(pos))
		h.wait(0.2)
	end
	local function says(needle: string): boolean
		for _, d in h.realPlayerGui:GetDescendants() do
			if d:IsA("TextLabel") and h.visible(d) and string.find(d.Text, needle, 1, true) then
				return true
			end
		end
		return false
	end

	local PA = h.require(h.clientRoot.PlayerAnim)
	local Enum = h.roblox.Enum
	-- (the joints come a second and a half after the body, as over a network)
	local late, last = 0, nil
	h.vtask.spawn(function()
		while true do
			local ch = me.Character
			if ch and ch ~= last then
				last = ch
				local held = {}
				for _, d in ch:GetDescendants() do
					if d:IsA("Motor6D") and d.Name ~= "RootJoint" then
						table.insert(held, { d, d.Parent })
						d.Parent = nil
					end
				end
				late = #held
				h.vtask.wait(1.5)
				for _, x in held do
					x[1].Parent = x[2]
				end
			end
			h.vtask.wait(0.02)
		end
	end)
	-- how far the hips and shoulders swing in a second and a half of holding the key
	local function strides(where: string, speed: number)
		local ch = me.Character
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local built = {}
		for _, d in ch:GetDescendants() do
			if d:IsA("Motor6D") then
				built[d] = d.C0
			end
		end
		hum.WalkSpeed = speed
		hum.FloorMaterial = Enum.Material.Concrete
		hum.MoveDirection = ch.PrimaryPart.CFrame.LookVector
		local least = {}
		for _ = 1, 30 do
			h.wait(0.05)
			hum.FloorMaterial = Enum.Material.Concrete
			for d in built do
				if d.Name == "Left Hip" or d.Name == "Right Hip" or d.Name == "Left Shoulder" or d.Name == "Right Shoulder" then
					local rest = PA.restOf(ch, d.Name) or built[d]
					local _, turned = (rest:Inverse() * d.C0):ToAxisAngle()
					least[d.Name] = math.max(least[d.Name] or 0, math.deg(math.abs(turned)))
				end
			end
		end
		hum.MoveDirection = V3.zero
		local l, r = least["Left Hip"] or 0, least["Right Hip"] or 0
		check(l > 15 and r > 15, string.format("%s: both legs stride (%.0f and %.0f degrees), no blow struck", where, l, r))
		local t = PA.tracked[ch]
		check(t and t.swing == nil and (t.combatUntil or 0) == 0, "and nothing was swung to get there", t and t.combatUntil)
	end

	print("1. into the city")
	h.actions.walkCity()
	took(true)
	h.wait(2.2)
	check(late >= 5, "the joints came late", late)
	h.call("hwGuildHome", { op = "return" })
	h.wait(0.5)
	strides("walking", 16)
	strides("running", 26)
	print("2. to your life and back")
	h.press("Corner_life")
	took(false)
	h.actions.walkCity()
	took(true)
	h.wait(2.2)
	strides("back in the city", 22)
	print("3. in a Gate")
	h.wait(3)
	local inc = S.HunterLive.spawn({ rank = 1 })
	h.wait(0.5)
	stand(inc.pos + V3.new(6, 3, 6))
	h.call("hwRespond", { id = inc.id })
	h.wait(0.6)
	h.call("raidChoice", { mode = "solo" })
	h.wait(2)
	check(me.Character:GetAttribute("Dungeon") ~= nil, "inside a Gate")
	strides("in a Gate", 22)
	check(PA.health.errors == 0, "no pose failed on the way", PA.health.last)
	finished = true
end)
check(finished, "the check ran to its end")
print(if fails > 0 then string.format("\nwalk_anim_check: %d FAILED", fails) else "\nwalk_anim_check: every check passed")
process.exit(if fails > 0 then 1 else 0)
