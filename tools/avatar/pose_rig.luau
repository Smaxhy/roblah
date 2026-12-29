--[[
	Puts a built rig in a moment of a blow, so the clothes can be looked at while they fight
	(tools/avatar/garb_scene: a look's `pose` = { blow = "LLH" | "1" | "ready" | "run" | "roll", at? }).
	at: 0 the start .. 1 where it lands (default) .. 2 the end.
]]
local roblox = require("@lune/roblox")
local Loader = require("../../tests/loader")
local LIMBS = { "HumanoidRootPart", "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local ORDER = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip", "Right Wrist", "Left Wrist", "Right Carry", "Left Carry" }

local mods: any = nil
local function load(shared: any): any
	if not mods then
		local client = Loader.preload(Loader.node("src/client", "Client", nil))
		local PA = Loader.require(client.PlayerAnim)
		local H = shared.Hunter
		PA.useGrips(Loader.require(H.WeaponGrips))
		PA.useFeel(Loader.require(H.WeaponFeel))
		PA.useStrings(Loader.require(H.ComboStrings))
		mods = { PA = PA }
	end
	return mods
end

-- every part where its joints and welds put it
local function placer(model: any): () -> ()
	local limbs, rides, motors = {}, {}, {}
	for _, n in LIMBS do
		limbs[n] = model:FindFirstChild(n)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("WeldConstraint") or d:IsA("Weld") then
			local a, b = d.Part0, d.Part1
			if a and b then
				if limbs[b.Name] == b and limbs[a.Name] ~= a then
					a, b = b, a
				end
				if limbs[b.Name] ~= b then
					table.insert(rides, { child = b, host = a, rel = a.CFrame:Inverse() * b.CFrame })
				end
			end
		elseif d:IsA("Motor6D") then
			motors[d.Name] = motors[d.Name] or {}
			table.insert(motors[d.Name], d)
		end
	end
	return function()
		for _, n in ORDER do
			for _, m in motors[n] or {} do
				if m.Part0 and m.Part1 and m.Enabled ~= false then
					m.Part1.CFrame = m.Part0.CFrame * m.C0 * m.C1:Inverse()
				end
			end
		end
		for _ = 1, 3 do
			for _, r in rides do
				r.child.CFrame = r.host.CFrame * r.rel
			end
		end
	end
end

return function(rig: any, pose: any, shared: any)
	local m = load(shared)
	local PA = m.PA
	if not rig.Parent then
		rig.Parent = roblox.Instance.new("Folder") -- (a body that is nowhere isn't posed)
	end
	local t = PA.attach(rig)
	if not t then
		return
	end
	local place = placer(rig)
	local blow = pose.blow or "ready"
	t.sim = { fwd = if blow == "run" then 24 else 0, side = 0, vy = 0, yaw = 0, grounded = true }
	local function run(seconds: number, fighting: boolean?)
		for _ = 1, math.max(1, math.floor(seconds * 60 + 0.5)) do
			if fighting then
				t.combatUntil = PA.clock() + 5
			end
			PA.step(1 / 60)
		end
	end
	run(0.8, blow ~= "run")
	if blow == "roll" then
		PA.dodge(rig, nil, "roll")
		run(0.2, true)
	elseif blow == "run" then
		run(0.13 + (pose.at or 0) * 0.2)
	elseif blow ~= "ready" then
		local step = tonumber(blow)
		local node = if step or blow == "H" then nil else blow
		PA.swing(rig, { node = node, combo = step, heavy = blow == "H", element = "none" })
		local clip = t.swing.clip
		local at = pose.at or 1
		run(if at <= 1 then clip.hit * at else clip.hit + (clip.total - clip.hit) * (at - 1), true)
	end
	place()
	PA.release(rig) -- (the joints go back; the parts stay where they were put)
end
