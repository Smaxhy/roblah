--[[
	The fourth part of tests/r6_safe_check alone, in seconds (that one takes minutes): the street's own
	walkers, fighters and people who do something only ever turn their joints (client/StreetMotion,
	client/NpcPoses).
		lune run tests/npc_pose_check
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local V3 = roblox.Vector3
local Lib = require("./pose_lib")
Lib.setup()
local R6Rig = Lib.R6Rig
local fails = 0
local function check(ok: boolean, what: string, more: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or not more then "" else "\n" .. more))
	fails += if ok then 0 else 1
end
local function list(t: { string }): string
	return table.concat(table.move(t, 1, math.min(12, #t), 1, {}), "\n")
end

do
	local bad, n = {}, 0
	for _, class in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
		-- (and what they do when they neither walk nor swing: client/NpcPoses, every one of them)
		local acts = { "none", "strike", "cast", "ultimate", "down" }
		for id in Lib.Poses.ONCE do
			table.insert(acts, id)
		end
		for id in Lib.Poses.LOOP do
			table.insert(acts, "doing:" .. id)
		end
		for _, action in acts do
			local doing = string.match(action, "^doing:(.+)$")
			local rig = R6Rig.build({}, { npc = true, weapon = false })
			-- (a joint's Transform isn't kept by Lune: stood in for, one table a rig)
			local moved = {}
			local ms = Lib.base(rig)
			local stand: any = { PrimaryPart = nil }
			local function fake(j) return setmetatable({}, { __index = function(_, k) if k == "C0" or k == "C1" then return j[k] end return moved[j.Name] end, __newindex = function(_, k, v) if k == "Transform" then moved[j.Name] = v end end }) end
			local joints = {}
			for name, j in ms do joints[name] = fake(j) end
			local root: any = { Position = V3.zero, CFrame = roblox.CFrame.new(), AssemblyLinearVelocity = V3.zero, Parent = true, FindFirstChild = function(_, k) return joints[k] end }
			local torso = { FindFirstChild = function(_, k) return joints[k] end }
			joints.Neck = setmetatable({ Parent = true }, getmetatable(joints.Neck))
			stand.PrimaryPart = root
			stand.FindFirstChild = function(_, k) return if k == "Torso" then torso elseif k == "HumanoidRootPart" then root else nil end
			stand.FindFirstChildOfClass = function() return nil end
			stand.Name = "Somebody"
			stand.GetAttribute = function(_, k) return if k == "Class" then class elseif k == "ActionPose" then (if doing then nil else action) elseif k == "ActionAt" or k == "DoingAt" then 0 elseif k == "Doing" then doing elseif k == "LookAt" then V3.new(20, 4, -6) elseif k == "Down" then action == "down" else nil end
			for i = 1, 60 do
				Lib.now = i / 30
				-- (somebody busy stands; anybody else walks past)
				root.Position = V3.new(0, 0, if doing then 0 else -i * 0.5)
				root.CFrame = roblox.CFrame.new(root.Position)
				local ok, err = pcall(Lib.Street, stand, V3.zero, 1 / 30, Lib.now)
				if not ok then table.insert(bad, class .. " " .. action .. ": " .. tostring(err)) break end
				n += 1
				for name, cf in moved do
					if name ~= "RootJoint" and cf.Position.Magnitude > 0.3 then table.insert(bad, class .. " " .. action .. ": " .. name .. " by " .. string.format("%.2f", cf.Position.Magnitude)) end
				end
			end
			rig:Destroy()
		end
	end
	check(#bad == 0, n .. " frames of the street's own walkers, fighters and people who do something: their limbs stay in their sockets", list(bad))
end

if fails > 0 then
	process.exit(1)
end
print("npc_pose_check: whatever they do, the body stays whole.")
