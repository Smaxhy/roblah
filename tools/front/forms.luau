--[[
	THE Z MODES ON REAL HUNTERS (client/FormSuit), for tools/blender/front_shots.py: a Hunter with their
	Monarch's own outfit (or an S-rank's), the armor closed round them, as the client puts it on.
		lune run tools/front/forms -- <outdir> [stand|run|air|coming] edges:3,fighter:0,... [front|back|both]
	One frame for each four of them.
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
process.env.LIFESIM_PACK = "BitLeveling"
local Stage = require("../../tests/stage_env")
local Dump = require("../../tests/stage_dump")
local Loader = require("../../tests/loader")
local V, CF = roblox.Vector3.new, Stage.CF or roblox.CFrame
local C3 = roblox.Color3.fromRGB
local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local OUT, WHAT, WHO, SIDE = args[1], args[2] or "stand", string.split(args[3] or "edges:3", ","), args[4] or "both"
fs.writeDir(OUT)
Dump.meshes = OUT .. "/mesh"
local env = Stage.new({ device = "laptop", loud = true })
Loader.globals.RaycastParams = Loader.globals.RaycastParams or { new = function()
	return { AddToFilter = function() end }
end }
Dump.kit(env)
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now
end)
local Looks, R6Rig, Weapons, Subs = env.hunter("Looks"), env.hunter("R6Rig"), env.hunter("Weapons"), env.hunter("Subclasses")
local Suit, Anim = env.load("FormSuit"), env.load("PlayerAnim")
Suit.use(env.hunter("MonsterKit"))
local place = roblox.Instance.new("Folder")
place.Name = "Place"
place.Parent = env.workspace
local function slab(size: any, at: any, color: any, mat: string)
	local p = roblox.Instance.new("Part")
	p.Anchored, p.CanCollide, p.Transparency = true, true, 0
	p.Size, p.CFrame, p.Color, p.Material = size, CF.new(at), color, roblox.Enum.Material[mat]
	p.Parent = place
end
slab(V(160, 1, 90), V(0, -0.5, 0), C3(92, 96, 110), "Slate")
slab(V(160, 60, 2), V(0, 30, 16), C3(74, 88, 124), "Concrete")
local mood = env.lighting
mood.ClockTime, mood.Brightness, mood.Ambient, mood.OutdoorAmbient = 10, 4, C3(196, 200, 214), C3(206, 210, 224)
local cam = env.camera
cam.FieldOfView = 40
local WEAPON = { fighter = "ogre_greatsword", assassin = "shadowglass", tanker = "assoc_longsword", ranger = "emberhorn_recurve", healer = "moonwell_staff" }
local DT = 1 / 30
local function hunter(who: string, tier: number, at: any): any
	local sub, class = nil, who
	for id, x in Subs.byId do
		if x.monarch and x.monarch.id == who then
			sub, class = id, x.class
		end
	end
	local base = WEAPON[class]
	if not (base and Weapons.byId[base]) then
		for _, w in Weapons.list do
			if w.class == class and not w.unique then
				base = w.id
				break
			end
		end
	end
	local look = Looks.forPerson("form:" .. who, nil, { class = class, civilian = false })
	local model = R6Rig.build(look, { name = "Hunter", npc = true, weapon = { base = base, stars = 2 }, class = class, rank = 7, crown = if Looks.crownSet(who) then who elseif Looks.crownSet(sub) then sub else nil })
	R6Rig.pose(model, at)
	model:SetAttribute("Class", class)
	model.Parent = place
	local root = model:FindFirstChild("HumanoidRootPart")
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == root
		end
	end
	local id = Suit.idFor(if sub then who else nil, class)
	local s = Suit.on(model, id, { rank = if tier == 0 then 3 else tier, arrive = if WHAT == "coming" then 0.8 else nil })
	assert(s, tostring(id) .. " doesn't build")
	if WHAT ~= "coming" then
		Suit.open(model)
	end
	s.model:SetAttribute("Actor", true)
	local t = Anim.attach(model)
	t.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = WHAT ~= "air" }
	return { model = model, root = root, s = s, t = t }
end
-- (each joint of the armor, from the limb it hangs on)
local function fit(s: any)
	local at = { HumanoidRootPart = s.weld.Part0.CFrame * s.weld.C0 }
	local function solve(name: string): any
		if not at[name] then
			local j = s.joints[name]
			local T = CF.new()
			pcall(function()
				T = j.Transform
			end)
			local from = if j.Part0.Parent == s.model then solve(j.Part0.Name) else j.Part0.CFrame
			at[name] = from * j.C0 * T * j.C1:Inverse()
		end
		return at[name]
	end
	for name, j in s.joints do
		j.Part1.CFrame = solve(name)
	end
	s.model.PrimaryPart.CFrame = at.HumanoidRootPart
	-- (its meshes are drawn: the shapes that stand in for them until they are made would be over them)
	for _, d in s.model:GetDescendants() do
		if d.Name == "Shape" then
			d.Parent = nil
		end
	end
end
local n = 0
for i = 1, #WHO, 3 do
	local list = {}
	for k = 0, 2 do
		local who, tier = string.match(WHO[i + k] or "", "^(%w+):?(%d?)")
		if who then
			for _, side in if SIDE == "both" then { "front", "back" } else { SIDE } do
				local at = CF.new((k - 1) * 8.4, 3, if side == "back" then 0 else 0) * CF.Angles(0, if side == "back" then math.pi - 0.5 else 0.45, 0)
				table.insert(list, { side = side, h = nil, who = who, tier = tonumber(tier) or 3, at = at })
			end
		end
	end
	for _, side in if SIDE == "both" then { "front", "back" } else { SIDE } do
		local all = {}
		for _, x in list do
			if x.side == side then
				table.insert(all, hunter(x.who, x.tier, x.at))
			end
		end
		local v = if WHAT == "run" then 26 else 0
		for f = 1, (if WHAT == "coming" then 17 else 46) do
			env.step(DT)
			for _, x in all do
				x.t.sim.fwd = v
				x.root.AssemblyLinearVelocity = x.root.CFrame.LookVector * v
				-- (it is told how fast they go: nobody moves here)
				x.s.last = x.root.CFrame.Position - x.root.CFrame.LookVector * v * DT + V(0, if WHAT == "air" then 14 * DT else 0, 0)
			end
			Suit.step(DT)
			Anim.step(DT)
		end
		cam.CFrame = CF.lookAt(V(0, 5.4, -22), V(0, 3.7, 0))
		local folk = {}
		for _, x in all do
			table.insert(folk, { model = x.model, root = x.root, rig = { joints = {} } })
		end
		env.settle(folk)
		for _, x in all do
			fit(x.s)
		end
		n += 1
		local f = Dump.write(env, string.format("%s/%s_%d_%s.json", OUT, WHAT, n, side), { w = 1280, h = 420 })
		print(WHAT, n, side, #f.parts, #f.rigs)
		for _, x in all do
			pcall(Anim.release, x.model)
			Suit.off(x.model, true)
			x.model:Destroy()
		end
	end
end
