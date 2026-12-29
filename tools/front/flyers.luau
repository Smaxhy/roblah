--[[
	A MAGE IN FLIGHT (client/Movement, Locomotion's fly poses), for tools/blender/front_shots.py:
		lune run tools/front/flyers -- <outdir>
	One frame, left to right: hanging there, on the way, at full speed, in a bend, stopping.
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
local Anim = env.load("PlayerAnim")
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
local WEAPON = { mage = "frostspire_staff", fighter = "ogre_greatsword", assassin = "shadowglass", tanker = "assoc_longsword", ranger = "emberhorn_recurve", healer = "moonwell_staff" }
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
	local t = Anim.attach(model)
	t.sim = { fwd = 0, side = 0, vy = 0, yaw = 0, grounded = false }
	return { model = model, root = root, t = t, rest = at }
end
local function shoot(name: string, list: { any })
	local folk = {}
	for _, x in list do
		table.insert(folk, { model = x.model, root = x.root, rig = { joints = {} } })
	end
	env.settle(folk)
	local f = Dump.write(env, string.format("%s/%s.json", OUT, name), { w = 960, h = 440 })
	print(name, #f.parts, #f.rigs)
end
-- (as client/Movement tips the whole body: hanging, on the way, at full speed, in a bend, stopping)
local WAYS = {
	{ "hover", { k = 0 }, 0, 0 }, { "cruise", { k = 1 }, -43, 0 }, { "soar", { k = 1, boost = true }, -59, 0 }, { "bend", { k = 1, bank = 0.8 }, -43, 34 }, { "halt", { k = 0.3, halt = true }, 0, 0 },
}
local TURN = 1.15
local all = {}
for i, w in WAYS do
	local x = rider("mage", i, "", CF.new((i - 3) * 6.4, 5, 0) * CF.Angles(0, TURN, 0) * CF.Angles(math.rad(w[3]), 0, math.rad(w[4])))
	x.t.sim.fly = w[2]
	x.t.sim.fwd = if w[2].k > 0.5 then 46 else 0
	table.insert(all, x)
end
for _ = 1, 40 do
	env.step(DT)
	Anim.step(DT)
end
cam.CFrame = CF.lookAt(V(0, 5.4, -30), V(0, 4.8, 0))
shoot("flyers", all)
