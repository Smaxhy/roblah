-- every weapon family in the hand while its Hunter stands, walks, runs, sprints, jumps, stands ready, strikes
--   lune run tools/bench/hold_sheet.luau <out.json> <ids,comma> [acts...]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Loader = require("../../tests/loader")
local Lib = require("../../tests/pose_lib")
local CF, V3 = roblox.CFrame, roblox.Vector3
local shared: any, client: any = Lib.setup()
local Weapons = Loader.require(shared.Hunter.Weapons)
local WM = Loader.require(shared.Hunter.WeaponModels)
Lib.Anim.useGrips(Lib.Grips)
Lib.Anim.useFeel(Lib.Feel)
local args = {}
for _, a in process.args do if a ~= "--" then table.insert(args, a) end end
local outName = args[1]
local ids = {}
for id in string.gmatch(args[2], "[^,]+") do table.insert(ids, id) end
local BASE = { skin = "light", hair = 0, hairDye = "jet", top = "tee", topColor = "charcoal", bottom = "jeans", bottomColor = "navy", shoes = "sneakers", face = "calm", eyes = "brown" }
-- { label, act, frame, ready? }
local PICK = {
	{ "stand", "stand", 18 }, { "stand (behind)", "stand", 18, 140 }, { "run", "run", 24 }, { "run (behind)", "run", 24, 140 }, { "sprint (behind)", "sprint", 34, 140 }, { "sprint", "sprint", 30, 90 }, { "ready", "ready", 22 },
	{ "blow 1", "blow 1", -1 }, { "blow 2", "blow 2", -1 }, { "heavy", "heavy", -1 },
}
local function num(x) return if x ~= x or math.abs(x) == math.huge then 0 else math.floor(x * 1000 + 0.5) / 1000 end
local function byte(x) return math.clamp(math.floor(x * 255 + 0.5), 0, 255) end
local function v3(v) return { num(v.X), num(v.Y), num(v.Z) } end
local function cf(c) local o = {} for _, v in { c:GetComponents() } do table.insert(o, math.floor(v * 100000 + 0.5) / 100000) end return o end
local function col(c) return { byte(c.R), byte(c.G), byte(c.B) } end
local function udim2(v) return { num(v.X.Scale), num(v.X.Offset), num(v.Y.Scale), num(v.Y.Offset) } end
local LOOSE: any = nil
local JOINTS = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip", "Right Wrist", "Left Wrist", "Right Carry", "Left Carry" }
local LIMBS = { HumanoidRootPart = true, Torso = true, Head = true, ["Right Arm"] = true, ["Left Arm"] = true, ["Right Leg"] = true, ["Left Leg"] = true }
-- where every piece is with the joints as they stand now
local function settle(model)
	local rides = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") and not table.find(JOINTS, d.Name) and d.Part0 and d.Part1 then
			table.insert(rides, { d.Part1, d.Part0, d.C0 * d.C1:Inverse() })
		elseif d:IsA("WeldConstraint") or d:IsA("Weld") then
			local a, b = d.Part0, d.Part1
			if a and b then
				local child, host = b, a
				if LIMBS[b.Name] and not LIMBS[a.Name] then child, host = a, b end
				if not LIMBS[child.Name] then table.insert(rides, { child, host, host.CFrame:Inverse() * child.CFrame }) end
			end
		end
	end
	for _, name in JOINTS do
		for _, m in model:GetDescendants() do
			if m:IsA("Motor6D") and m.Name == name and m.Part0 and m.Part1 and m.Enabled ~= false then
				m.Part1.CFrame = m.Part0.CFrame * m.C0 * m.C1:Inverse()
			end
		end
	end
	-- (each piece from what already stands: the limbs and the wrists first, then what hangs on them)
	local done, set = {}, {}
	local n = 0
	for _, d in model:GetDescendants() do if d:IsA("BasePart") then n += 1 d:SetAttribute("HK", n) end end
	local fixed = setmetatable({}, { __index = function(_, d) return set[d:GetAttribute("HK")] end, __newindex = function(_, d, v) set[d:GetAttribute("HK")] = v end })
	for _, d in model:GetDescendants() do if d:IsA("Motor6D") and table.find(JOINTS, d.Name) then if d.Part0 then fixed[d.Part0] = true end if d.Part1 and d.Enabled ~= false then fixed[d.Part1] = true end end end
	for _ = 1, 12 do
		local any = false
		for i, r in rides do
			if not done[i] then
				if fixed[r[2]] and not fixed[r[1]] then r[1].CFrame = r[2].CFrame * r[3] fixed[r[1]] = true done[i] = true any = true
				elseif fixed[r[1]] and not fixed[r[2]] then r[2].CFrame = r[1].CFrame * r[3]:Inverse() fixed[r[2]] = true done[i] = true any = true
				elseif fixed[r[1]] and fixed[r[2]] then done[i] = true end
			end
		end
		if not any then break end
	end
	local loose = {}
	for _, d in model:GetDescendants() do if d:IsA("BasePart") and not fixed[d] and d.Transparency < 1 then table.insert(loose, d.Name) end end
	if #loose > 0 then LOOSE = loose end
end

local CLASS = { sword = "fighter" }
-- { label, speed, action?, moment, yaw }
local SHOW = { { "stands", 0, nil, 0, -40 }, { "walks", 8, nil, 0, -56 }, { "walks (behind)", 8, nil, 0, 140 }, { "runs", 18, nil, 0, -60 }, { "strike .3", 0, "strike", 0.16, -56 }, { "strike .5", 0, "strike", 0.27, -56 }, { "strike .75", 0, "strike", 0.40, -56 }, { "cast .4", 0, "cast", 0.32, -56 }, { "ultimate .5", 0, "ultimate", 0.56, -56 } }
local cw, chh, per = 178, 210, #SHOW
local gui = {}
for r, id in ids do
	local w = Weapons.byId[id]
	if not w then print("no weapon " .. id) continue end
	local class = (w.classes and w.classes[1]) or w.class or "fighter"
	for k, pick in SHOW do
		local x0, y0 = 8 + (k - 1) * (cw + 4), 8 + (r - 1) * (chh + 20)
		local model = Lib.R6Rig.build(table.clone(BASE), { name = "Pose", npc = true, weapon = { base = id, stars = 1 } })
		local moved, joints = {}, {}
		local ms = {}
		for _, d in model:GetDescendants() do if d:IsA("Motor6D") then ms[d.Name] = d end end
		local function fake(j) return setmetatable({}, { __index = function(_, k2) if k2 == "Transform" then return moved[j.Name] or CF.new() end return j[k2] end, __newindex = function(_, k2, v) if k2 == "Transform" then moved[j.Name] = v else j[k2] = v end end }) end
		for name, j in ms do joints[name] = fake(j) end
		local root: any = { Position = V3.zero, CFrame = CF.new(), AssemblyLinearVelocity = V3.zero, Parent = true, FindFirstChild = function(_, k2) return joints[k2] end }
		local torso = { FindFirstChild = function(_, k2) return joints[k2] end }
		joints.Neck = setmetatable({ Parent = true }, getmetatable(joints.Neck))
		local startAt = 1
		local stand: any = { PrimaryPart = root, Name = "Somebody" }
		stand.FindFirstChild = function(_, k2) return if k2 == "Torso" then torso elseif k2 == "HumanoidRootPart" then root else model:FindFirstChild(k2) end
		stand.FindFirstChildOfClass = function() return nil end
		stand.GetAttribute = function(_, k2) return if k2 == "Class" then class elseif k2 == "ActionPose" then pick[3] elseif k2 == "ActionAt" then startAt else model:GetAttribute(k2) end
		stand.GetDescendants = function() return model:GetDescendants() end
		local z = 0
		local dt = 1 / 30
		local steps = if pick[3] then 30 + math.floor(pick[4] * 30 + 0.5) else 34
		for i = 1, steps do
			Lib.now = i * dt
			z -= pick[2] * dt
			root.Position = V3.new(0, 0, z)
			root.CFrame = CF.new(root.Position)
			local ok, err = pcall(Lib.Street, stand, V3.new(0, 0, z), dt, Lib.now)
			if not ok then print("street", err) break end
		end
		for name, cfm in moved do if ms[name] then ms[name].C0 = ms[name].C0 * cfm end end
		settle(model)
		table.insert(gui, { class = "TextLabel", name = "Label", props = {
			Position = udim2(roblox.UDim2.fromOffset(x0, y0)), Size = udim2(roblox.UDim2.fromOffset(cw, 16)), BackgroundTransparency = 1,
			Text = (if k == 1 then w.family .. "/" .. class .. ": " else "") .. pick[1], TextSize = 11, TextColor3 = { 225, 225, 235 }, TextXAlignment = "Left",
			FontFace = { family = "rbxasset://fonts/families/GothamSSm.json", weight = "Medium", style = "Normal" },
		} })
		local parts = {}
		local turn = CF.Angles(0, math.rad(pick[5]), 0) * model.HumanoidRootPart.CFrame:Inverse()
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				local sm = d:FindFirstChildOfClass("SpecialMesh")
				table.insert(parts, { class = d.ClassName, shape = if d:IsA("Part") then d.Shape.Name else "Block",
					mesh = if sm then { type = sm.MeshType.Name, scale = v3(sm.Scale), offset = v3(sm.Offset) } else nil,
					size = v3(d.Size), cframe = cf(turn * d.CFrame), color = col(d.Color), material = d.Material.Name, transparency = num(d.Transparency) })
			end
		end
		local cam = CF.new(V3.new(0, 0.9, -21)) * CF.Angles(0, math.pi, 0)
		table.insert(gui, { class = "ViewportFrame", name = "View", props = { Position = udim2(roblox.UDim2.fromOffset(x0, y0 + 16)), Size = udim2(roblox.UDim2.fromOffset(cw, chh)),
			BackgroundColor3 = { 70, 82, 104 }, BackgroundTransparency = 0, Ambient = { 165, 162, 168 }, LightColor = { 255, 240, 222 }, LightDirection = { 0.45, -0.9, 0.85 } },
			viewport = { camera = { cframe = cf(cam), fov = 30 }, parts = parts } })
		model:Destroy()
	end
end
local W, H = 12 + per * (cw + 4), 12 + #ids * (chh + 20)
fs.writeFile(outName, serde.encode("json", { format = "gui-snapshot/1", state = "hold", note = "", device = "sheet", screen = { W, H }, inset = 0, defaults = {},
	guis = { { class = "ScreenGui", name = "Sheet", props = {}, children = { { class = "Frame", name = "Back", props = { Size = { 1, 0, 1, 0 }, BackgroundColor3 = { 14, 16, 24 } }, children = gui } } } } }))
print("wrote", outName, W, H)
