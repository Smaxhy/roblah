--[[
	PEOPLE WHO LIVE, FILMED (client/StreetMotion with client/NpcPoses on the game's own bodies), for
	tools/front/film.py:
		lune run tools/front/npcs -- <outdir> acts <id,id,...> [seconds...]     a row, each doing one
		lune run tools/front/npcs -- <outdir> once <id> [class]                 one of them, moment by moment
		lune run tools/front/npcs -- <outdir> down [class] [front|back|side]    goes down and is helped up, moment by moment
		lune run tools/front/npcs -- <outdir> casts <id:class,...> [shares...]  a row, each in the middle of one
		lune run tools/front/npcs -- <outdir> play <file.json>                  what tests/npc_rig wrote down
		                                                                       (tests/npc_film): where everybody
		                                                                       was, what they did, what they said
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Stage = require("../../tests/stage_env")
local Dump = require("../../tests/stage_dump")
local Loader = require("../../tests/loader")
local V, CF = roblox.Vector3.new, Stage.CF or roblox.CFrame
local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local OUT, WHAT = args[1], args[2] or "acts"
fs.writeDir(OUT)
for _, f in fs.readDir(OUT) do
	if string.find(f, "%.json$") then
		fs.removeFile(OUT .. "/" .. f)
	end
end
Dump.meshes = OUT .. "/mesh"
local env = Stage.new({ device = "laptop", loud = true })
Loader.globals.RaycastParams = Loader.globals.RaycastParams or { new = function()
	return { AddToFilter = function() end }
end }
Dump.kit(env)
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now
end)
local Looks, R6Rig, Weapons, WeaponModels = env.hunter("Looks"), env.hunter("R6Rig"), env.hunter("Weapons"), env.hunter("WeaponModels")
local street = env.load("StreetMotion")
local place = roblox.Instance.new("Folder")
place.Name = "Place"
place.Parent = env.workspace
local C3 = roblox.Color3.fromRGB
local function slab(size: any, at: any, color: any, mat: string?, shape: string?): any
	local p = roblox.Instance.new("Part")
	p.Anchored, p.CanCollide, p.Transparency = true, true, 0
	p.Size, p.CFrame, p.Color, p.Material = size, if typeof(at) == "CFrame" then at else CF.new(at), color, roblox.Enum.Material[mat or "Concrete"]
	if shape then
		p.Shape = roblox.Enum.PartType[shape]
	end
	p.Parent = place
	return p
end
local mood = env.lighting
mood.ClockTime, mood.Brightness, mood.Ambient, mood.OutdoorAmbient = 13, 3, C3(176, 178, 190), C3(186, 190, 204)
local ASPECT = tonumber(process.env.ASPECT) or 2.6

local folk = {}
local function arm(class: string, k: number): any
	local list = {}
	for _, w in Weapons.list do
		if w.class == class and not w.unique then
			table.insert(list, w)
		end
	end
	return #list > 0 and { base = list[(k * 7) % #list + 1].id, stars = 2 } or false
end
local function person(o: any): any
	local class = o.class
	local look = Looks.forPerson(string.format("%s:%s", if class then "hunter" else "civ", tostring(o.seed or o.name)), nil, { class = class, civilian = class == nil, crowd = true, mixed = true })
	local model = R6Rig.build(look, { name = o.name or "Citizen", npc = true, civilian = class == nil, weapon = if class then arm(class, o.k or 1) else false, rank = o.rank })
	R6Rig.pose(model, o.at)
	model:SetAttribute("StreetRig", true)
	if class then
		model:SetAttribute("Class", class)
	end
	model.Parent = place
	local root = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:Destroy() -- (nothing here falls or dies; its floor can't be asked for)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == root
		end
	end
	local joints = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			joints[(string.gsub(d.Name, "Joint$", ""))] = d
		end
	end
	local p = { model = model, root = root, rig = { joints = joints } }
	table.insert(folk, p)
	return p
end
local cam = env.camera
cam.FieldOfView = 50
local function step(dt: number)
	env.step(dt)
	for _, p in folk do
		if p.model.Parent then
			street(p.model, cam.CFrame.Position, dt, env.now)
		end
	end
end
local n = 0
local function shoot(name: string)
	env.settle(folk)
	n += 1
	local f = Dump.write(env, string.format("%s/%02d_%s.json", OUT, n, name), { w = 640, h = 360 })
	print(name, #f.parts, #f.rigs)
end

if WHAT == "acts" then
	slab(V(120, 1, 60), V(0, -0.5, 0), C3(112, 108, 104), "Slate")
	slab(V(120, 30, 2), V(0, 15, 9), C3(150, 142, 150), "Brick")
	local ids = string.split(args[3] or "look,drink,wipe,stretch,kneel,talk,sit,lean", ",")
	local CLASS = { "fighter", "ranger", "tanker", "mage", "assassin", "healer" }
	local wide = 5.2
	for k, id in ids do
		local x = (k - (#ids + 1) / 2) * wide
		local civil = string.find("phone,film,shade,clap,read,eat,bench,queue,hide,umbrella,sweep,guard", id) ~= nil
		local p = person({ name = "Someone" .. k, class = if civil then nil else CLASS[(k - 1) % #CLASS + 1], k = k, rank = 3, at = CF.new(x, 3, 0) * CF.Angles(0, 0.35 * (if k % 2 == 0 then 1 else -1), 0) })
		if not civil and id ~= "wipe" then
			WeaponModels.sheathe(p.model, true)
		end
		if id == "bench" then
			slab(V(3.4, 0.35, 1.6), V(x, 1.75, 0.2), C3(126, 88, 58), "Wood")
			slab(V(0.4, 1.6, 1.4), V(x - 1.4, 0.8, 0.2), C3(60, 60, 66), "Metal")
			slab(V(0.4, 1.6, 1.4), V(x + 1.4, 0.8, 0.2), C3(60, 60, 66), "Metal")
		end
		p.model:SetAttribute("DoingK", k % 2 + 1)
		p.model:SetAttribute("Doing", id)
		p.model:SetAttribute("DoingAt", env.now)
	end
	local across = #ids * wide
	local dist = across / 2 / math.tan(math.rad(25)) / ASPECT + 1.5
	cam.CFrame = CF.lookAt(V(0, 4.6, -dist), V(0, 2.9, 0))
	local t = 0
	local moments = {}
	for i = 4, #args do
		table.insert(moments, tonumber(args[i]))
	end
	for _, m in if #moments > 0 then moments else { 0.9, 1.8, 2.9 } do
		while t < m do
			step(1 / 30)
			t += 1 / 30
		end
		shoot(string.format("%.1f s", m))
	end
elseif WHAT == "once" then
	slab(V(120, 1, 60), V(0, -0.5, 0), C3(112, 108, 104), "Slate")
	slab(V(120, 30, 2), V(0, 15, 9), C3(150, 142, 150), "Brick")
	local id, class = args[3] or "roll", args[4] or "fighter"
	local once = env.load("NpcPoses").ONCE[id]
	local p = person({ name = "Rho", class = class, k = 2, rank = 3, at = CF.new(0, 3, 0) * CF.Angles(0, -math.pi * 0.36, 0) })
	cam.CFrame = CF.lookAt(V(0, 4.6, -13), V(0, 2.6, 0))
	for _ = 1, 20 do
		step(1 / 30)
	end
	p.model:SetAttribute("ActionPose", id)
	p.model:SetAttribute("ActionAt", env.now)
	local t, i = 0, 0
	local count = 8
	while i < count do
		i += 1
		local m = once.dur * (i - 0.5) / count
		while t < m do
			step(1 / 60)
			t += 1 / 60
		end
		shoot(string.format("%s %.2f", id, m))
	end
elseif WHAT == "down" then
	-- SOMEBODY GOES DOWN AND IS HELPED UP (client/Ragdoll): thrown by a blow, another one kneels, and they get up
	slab(V(120, 1, 60), V(0, -0.5, 0), C3(112, 108, 104), "Slate")
	slab(V(120, 30, 2), V(0, 15, 12), C3(150, 142, 150), "Brick")
	pcall(roblox.implementMethod, "Workspace", "Raycast", function(_, from, way)
		if way.Y < -1 and from.Y > 0 and from.Y + way.Y <= 0 then
			return { Position = V(from.X, 0, from.Z), Normal = V(0, 1, 0), Instance = place }
		end
		return nil
	end)
	local class, how = args[3] or "fighter", args[4] or "front"
	local turn = CF.Angles(0, math.pi * 0.62, 0)
	local p = person({ name = "Rho", class = class, k = 2, rank = 3, at = CF.new(-2.4, 3, 0) * turn })
	local q = person({ name = "Mina", class = "healer", k = 3, rank = 3, at = CF.new(6.4, 3, 1.2) * CF.Angles(0, math.pi * 0.5, 0) })
	cam.CFrame = CF.lookAt(V(1.6, 5.4, -12), V(1.6, 1.7, 0))
	local t = 0
	local function to(m: number)
		while t < m - 1e-6 do
			step(1 / 60)
			t += 1 / 60
		end
	end
	to(0.5)
	shoot("standing")
	local WAY = { front = V(1, 0, 0.1), back = V(1, 0, 0), side = V(0.5, 0, 0.8) }
	if how == "back" then
		p.root.CFrame = CF.new(p.root.CFrame.Position) * CF.Angles(0, -math.pi * 0.42, 0)
	end
	p.model:SetAttribute("DownFrom", p.root.CFrame.Position)
	p.model:SetAttribute("DownPush", WAY[how] * 20 + V(0, 7, 0))
	p.model:SetAttribute("DownAt", env.now)
	p.root.CFrame = p.root.CFrame + WAY[how] * 4
	p.model:SetAttribute("Down", true)
	for _, m in { 0.62, 0.78, 0.95, 1.2, 2.2 } do
		to(m)
		shoot(string.format("%.2f s after", m - 0.5))
	end
	q.root.CFrame = CF.new(p.root.CFrame.Position + V(2.6, 0, 0.6)) * CF.Angles(0, math.pi * 0.5, 0)
	q.model:SetAttribute("Doing", "help")
	q.model:SetAttribute("DoingAt", env.now)
	to(3.4)
	shoot("somebody helps")
	p.model:SetAttribute("RiseAt", env.now)
	p.model:SetAttribute("Down", nil)
	q.model:SetAttribute("Doing", nil)
	for _, m in { 3.7, 3.95, 4.2, 4.45, 5 } do
		to(m)
		shoot(string.format("up, %.2f s", m - 3.4))
	end
elseif WHAT == "casts" then
	slab(V(120, 1, 60), V(0, -0.5, 0), C3(112, 108, 104), "Slate")
	slab(V(120, 30, 2), V(0, 15, 9), C3(150, 142, 150), "Brick")
	local list = string.split(args[3], ",")
	local wide = 6.4
	local once = env.load("NpcPoses").ONCE
	for k, w in list do
		local id, class = table.unpack(string.split(w, ":"))
		local x = (k - (#list + 1) / 2) * wide
		local p = person({ name = "Someone" .. k, class = class or "fighter", k = k, rank = 4, at = CF.new(x, 3, 0) * CF.Angles(0, -0.62, 0) })
		folk[#folk].pose, folk[#folk].dur = id, once[id].dur
		local _ = p
	end
	local dist = #list * wide / 2 / math.tan(math.rad(25)) / ASPECT + 1.5
	cam.CFrame = CF.lookAt(V(0, 4.8, -dist), V(0, 3.1, 0))
	for _ = 1, 12 do
		step(1 / 30)
	end
	local shares = {}
	for i = 4, #args do
		table.insert(shares, tonumber(args[i]))
	end
	for _, share in if #shares > 0 then shares else { 0.2, 0.55 } do
		-- (each of them that far into its own, however long it is)
		for _ = 1, 16 do
			for _, p in folk do
				p.model:SetAttribute("ActionPose", p.pose)
				p.model:SetAttribute("ActionAt", env.now - share * p.dur)
			end
			step(1 / 60)
		end
		shoot(string.format("%.2f", share))
	end
elseif WHAT == "play" then
	local film = serde.decode("json", fs.readFile(args[3]))
	require("./npcs_play")({ film = film, env = env, slab = slab, person = person, folk = folk, step = step, shoot = shoot, cam = cam, CF = CF, V = V, C3 = C3, place = place, roblox = roblox, Loader = Loader, WeaponModels = WeaponModels, mood = mood, args = args })
end
for i, e in env.errors or {} do
	if i < 8 then
		print("ERR", e)
	end
end
for i, e in env.warnings do
	if i < 8 then
		print("WARN", e)
	end
end
