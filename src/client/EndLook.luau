--[[
	THE LAST FIGHT ON YOUR OWN SCREEN (BitLeveling, client; act 5 of the Measure). What server/HunterLive/Measure/End
	says on the boss's model, turned into two things that only your own client can do well:

		THE SLIDE    "It weighs": the floor tips and the lower half slides. The server says from when to when, which way
		             and how fast; this moves your own Hunter by it, every frame, before the frame's physics. So it is as
		             even as walking is, and walking against it, a dash and a wall all work as they always do.
		THE SHOUT    "It can't count you": how full the shout is, for the fight's own screen (UI/CombatHud setUncounted),
		             and no numbers in this fight while that stage lasts (CombatWorld.nameless).

		EndLook.start()                       once
		EndLook.step(dt, inGate) -> view?     every frame: { share 0..1, ready, down }, nil outside that stage
		EndLook.slide(dt, who?, now?) -> n    one frame of the slide, in studs (start's own; the checks)
		EndLook.boss(who?) -> model?, body?   the Measure of the Gate that `who` is in, while it stands; and its body
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Tags = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")
local Slide = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("EndSlide")) :: any

local EndLook = {}
local V = Vector3.new
EndLook.BODY = 1.5 -- (studs from your middle to what you'd bump into)

function EndLook.tagged(): { any }
	local ok, list = pcall(function()
		return Tags:GetTagged("MeasureEnd")
	end)
	return if ok then list else {}
end
-- the boss of the Gate you are in, while it stands (and its body, once it has fallen)
function EndLook.boss(who: any?): (any, any)
	who = who or Players.LocalPlayer
	local ch = who and who.Character
	local gate = ch and ch:GetAttribute("Dungeon")
	if gate == nil then
		return nil, nil
	end
	for _, m in EndLook.tagged() do
		if m.Parent and m:GetAttribute("EndGate") == gate then
			local hum = m:FindFirstChildOfClass("Humanoid")
			return if hum and hum.Health > 0 then m else nil, m
		end
	end
	return nil, nil
end
local function standing(who: any): (any, any)
	local ch = who and who.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 and not ch:GetAttribute("Down") then
		return ch, root
	end
	return nil, nil
end

-- how far it is free that way, from the middle of you and from your shins
local params: any = nil
function EndLook.free(ch: any, root: any, dir: Vector3, far: number): number
	local best = far
	pcall(function()
		if not params then
			params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.RespectCanCollide = true
		end
		params.FilterDescendantsInstances = { ch }
		for _, up in { 0, -1.8 } do
			local hit = Workspace:Raycast(root.CFrame.Position + V(0, up, 0), dir * (far + EndLook.BODY), params)
			if hit then
				best = math.min(best, math.max(0, (hit.Position - root.CFrame.Position):Dot(dir) - EndLook.BODY))
			end
		end
	end)
	return best
end

function EndLook.slide(dt: number, who: any?, now: number?): number
	who = who or Players.LocalPlayer
	local m = EndLook.boss(who)
	local dir = m and m:GetAttribute("EndTip")
	if typeof(dir) ~= "Vector3" then
		return 0
	end
	local at, from, untilT = m:GetAttribute("EndTipAt"), m:GetAttribute("EndTipFrom"), m:GetAttribute("EndTipUntil")
	local speed, half = m:GetAttribute("EndTipSpeed"), m:GetAttribute("EndTipHalf")
	if typeof(at) ~= "Vector3" or not (from and untilT and speed and half) then
		return 0
	end
	local ch, root = standing(who)
	if not ch or root.Anchored then
		return 0
	end
	-- (a dash has you: it goes exactly where it would have gone)
	if root:FindFirstChild("Dodge") then
		return 0
	end
	local p = root.CFrame.Position
	local way = Slide.step({ from = from, untilT = untilT, speed = speed, half = half }, V(p.X - at.X, 0, p.Z - at.Z):Dot(dir), now or Workspace:GetServerTimeNow(), dt)
	if way <= 0 then
		return 0
	end
	way = EndLook.free(ch, root, dir, way)
	if way > 0 then
		root.CFrame += dir * way
	end
	return way
end

-- the last stage, for the screen: nil when there is nothing to show
local shown: number? = nil
function EndLook.step(dt: number, inGate: boolean?, who: any?): any
	who = who or Players.LocalPlayer
	local m, body = nil, nil
	if inGate ~= false then
		m, body = EndLook.boss(who)
	end
	local view = nil
	if m and m:GetAttribute("EndStage") == 4 then
		local want = math.clamp((tonumber(m:GetAttribute("EndShout")) or 0) / 100, 0, 1)
		local ready = m:GetAttribute("EndReady") == true
		if ready then
			want = 1
		end
		-- (told in whole hundredths, some ten times a second: it glides between them, and never backwards)
		local s = shown or want
		s = math.max(s, s + (want - s) * (1 - math.exp(-dt * 7)))
		shown = if want - s < 0.002 then math.max(s, want) else s
		view = { share = shown, ready = ready, down = standing(who) == nil }
	else
		shown = nil
	end
	local World = (require(script.Parent:WaitForChild("CombatWorld")) :: any)
	World.nameless = body ~= nil and body:GetAttribute("EndStage") == 4 -- (the last blow has no number either)
	local Marks = (require(script.Parent:WaitForChild("FriendMarks")) :: any)
	Marks.gray = view ~= nil
	return view
end

local started = false
function EndLook.start()
	if started then
		return
	end
	started = true
	local function each(dt: number)
		local ok, why = pcall(EndLook.slide, dt)
		if not ok and not EndLook.told then
			EndLook.told = true
			warn("[EndLook] the slide: " .. tostring(why))
		end
	end
	local ok = pcall(function()
		(RunService :: any).PreSimulation:Connect(each)
	end)
	if not ok then
		RunService.Heartbeat:Connect(each)
	end
end

return EndLook
