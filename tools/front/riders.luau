--[[
	EVERY CLASS'S OWN BEASTS WITH A RIDER ON THEM (Hunter/Rides.CLASS, client/RideModels), for
	tools/blender/front_shots.py:
		lune run tools/front/riders -- <outdir> [stand|gallop|leap] [class,class,...] [behind]
	(behind: a friend rides along on each: server/HunterLive/Saddle)
	One frame a class: its first beast (Level 20) and its great one (Level 250), the rider with the class's weapon.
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
local OUT, WHAT = args[1], args[2] or "gallop"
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
local Looks, R6Rig, Weapons = env.hunter("Looks"), env.hunter("R6Rig"), env.hunter("Weapons")
local Rides, Kit = env.hunter("Rides"), env.hunter("MonsterKit")
local RideModels, Anim = env.load("RideModels"), env.load("PlayerAnim")
RideModels.use(Rides, Kit)
Anim.saddleOf = RideModels.saddleOf
Anim.useRides(Rides)
local place = roblox.Instance.new("Folder")
place.Name = "Place"
place.Parent = env.workspace
local function slab(size: any, at: any, color: any, mat: string)
	local p = roblox.Instance.new("Part")
	p.Anchored, p.CanCollide, p.Transparency = true, true, 0
	p.Size, p.CFrame, p.Color, p.Material = size, CF.new(at), color, roblox.Enum.Material[mat]
	p.Parent = place
end
slab(V(160, 1, 90), V(0, -0.5, 0), C3(112, 116, 108), "Slate")
slab(V(160, 40, 2), V(0, 20, 16), C3(120, 142, 176), "Concrete")
local mood = env.lighting
mood.ClockTime, mood.Brightness, mood.Ambient, mood.OutdoorAmbient = 13, 3, C3(176, 178, 190), C3(186, 190, 204)
local cam = env.camera
cam.FieldOfView = 40
local WEAPON = { fighter = "ogre_greatsword", assassin = "shadowglass", tanker = "assoc_longsword", ranger = "emberhorn_recurve", healer = "moonwell_staff" }
local DT = 1 / 30
local function rider(class: string, k: number, id: string, at: any): any
	local look = Looks.forPerson("rider:" .. class .. k, nil, { class = class, civilian = false })
	local base = if Weapons.byId[WEAPON[class]] then WEAPON[class] else nil
	if not base then
		for _, w in Weapons.list do
			if w.class == class and not w.unique then
				base = w.id
				break
			end
		end
	end
	local model = R6Rig.build(look, { name = "Rider", npc = true, weapon = { base = base, stars = 2 }, class = class, rank = 3 })
	R6Rig.pose(model, at)
	model:SetAttribute("Class", class)
	model.Parent = place
	local root = model:FindFirstChild("HumanoidRootPart")
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == root
		end
	end
	local design = Rides.BEASTS[id]
	local lift = (Rides.SEAT[design].lift or 0)
	local r = RideModels.on(model, design, true)
	assert(r, design .. " doesn't build")
	-- (nothing lifts a Humanoid here)
	root.CFrame += V(0, lift, 0)
	r.model:SetAttribute("Actor", true)
	r.model:SetAttribute("MonsterDesign", design)
	local own = r.model.PrimaryPart
	own.Anchored = true
	local t = Anim.attach(model)
	t.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = true }
	return { model = model, root = root, r = r, t = t, own = own, rel = own:FindFirstChild("RideWeld").C0, id = id }
end
-- a friend behind one of them
local front: { [any]: any } = {}
RideModels.frontOf = function(ch: any): any
	return front[ch]
end
local function guest(x: any, class: string, k: number): any
	local look = Looks.forPerson("friend:" .. class .. k, nil, { class = "mage", civilian = false })
	local model = R6Rig.build(look, { name = "Friend", npc = true, class = "mage", rank = 3 })
	model:SetAttribute("Behind", 1)
	model:SetAttribute("Riding", x.r.design)
	front[model] = x.model
	model.Parent = place
	local root = model:FindFirstChild("HumanoidRootPart")
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == root
		end
	end
	root.CFrame = x.root.CFrame * CF.new(0, Rides.BEHIND.up, Rides.BEHIND.back)
	local t = Anim.attach(model)
	t.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = true }
	return { model = model, root = root, t = t }
end
local function shoot(name: string, list: { any })
	local folk = {}
	for _, x in list do
		if x.guest then
			table.insert(folk, { model = x.guest.model, root = x.guest.root, rig = { joints = {} } })
		end
		x.own.CFrame = x.root.CFrame * x.rel
		table.insert(folk, { model = x.model, root = x.root, rig = { joints = {} } })
		table.insert(folk, { model = x.r.model, root = x.own, rig = { joints = x.r.joints } })
	end
	env.settle(folk)
	local f = Dump.write(env, string.format("%s/%s.json", OUT, name), { w = 960, h = 440 })
	print(name, #f.parts, #f.rigs)
end
local TURN = 0.9 -- (three quarters on: the head to the left, toward us)
for _, class in string.split(args[3] or "fighter,assassin,tanker,ranger,healer", ",") do
	local two = {}
	for k, b in Rides.CLASS[class] do
		local at = CF.new((k - 1.5) * 11, 3, 0) * CF.Angles(0, TURN, 0)
		local x = rider(class, k, b.id, at)
		if args[4] == "behind" then
			x.guest = guest(x, class, k)
		end
		table.insert(two, x)
	end
	local v = if WHAT == "stand" then 0 else 26
	for i = 1, (if WHAT == "stand" then 12 else 41) do
		env.step(DT)
		for _, x in two do
			x.t.sim.fwd = v
			if x.guest then
				x.guest.t.sim.fwd = v
			end
			x.root.AssemblyLinearVelocity = x.root.CFrame.LookVector * v + V(0, if WHAT == "leap" and i > 30 then 30 else 0, 0)
			pcall(RideModels.step, x.r, DT)
		end
		Anim.step(DT)
	end
	cam.CFrame = CF.lookAt(V(0, 5.6, -21), V(0, 3.4, 0))
	shoot(class, two)
	for _, x in two do
		pcall(Anim.release, x.model)
		if x.guest then
			pcall(Anim.release, x.guest.model)
			x.guest.model:Destroy()
		end
		x.r.model:Destroy()
		x.model:Destroy()
	end
end
