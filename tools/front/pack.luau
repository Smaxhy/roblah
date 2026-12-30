--[[
	THE ORDINARY MONSTERS WHEN THEY AREN'T STRIKING (client/MonsterAnim with client/PackMoves), for
	tools/front/film.py:
		lune run tools/front/pack -- <outdir> acts <kind:act,kind:act,...> [seconds...]   a row, each at one
		lune run tools/front/pack -- <outdir> play <file.json> [seconds...]               what a pack did round
		                                       you, written down by PACK=<file> lune run tests/npc_audit gate …
	act: sleep heap sit eat scrap guard still shout start beat jeer sign limp cower bolt, "feint", "none";
	kind:act:lead is the one with the crown, a head taller than its kind; kind:act:risen one a Gravecaller
	raised (Hunter/MonsterKit's dye)
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Stage = require("../../tests/stage_env")
local Dump = require("../../tests/stage_dump")
local V, CF = roblox.Vector3.new, roblox.CFrame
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
Dump.kit(env)
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function()
	return env.now
end)
local Actors = env.load("Actors")
local C3 = roblox.Color3.fromRGB
local place = roblox.Instance.new("Folder")
place.Name = "Place"
place.Parent = env.workspace
local function slab(size: any, at: any, color: any, mat: string?): any
	local p = roblox.Instance.new("Part")
	p.Anchored, p.CanCollide, p.Transparency = true, true, 0
	p.Size, p.CFrame, p.Color, p.Material = size, if typeof(at) == "CFrame" then at else CF.new(at), color, roblox.Enum.Material[mat or "Slate"]
	p.Parent = place
	return p
end
local mood = env.lighting
mood.ClockTime, mood.Brightness, mood.Ambient, mood.OutdoorAmbient = 13, 2.6, C3(150, 150, 168), C3(160, 164, 184)
local ASPECT = tonumber(process.env.ASPECT) or 2.6
local cam = env.camera
cam.FieldOfView = 50
local cast = {}
local function monster(kind: string, at: any): any
	local a = Actors.monster(env.workspace, kind)
	assert(a, "no such monster: " .. kind)
	a:place(at)
	a.model:SetAttribute("Gait", a.model:GetAttribute("Gait"))
	table.insert(cast, a)
	return a
end
local function step(dt: number)
	env.step(dt)
	for _, a in cast do
		if a.move then
			a:move()
		end
		a:step(dt)
	end
end
local n = 0
local function shoot(name: string)
	env.settle(cast)
	n += 1
	local f = Dump.write(env, string.format("%s/%02d_%s.json", OUT, n, name), { w = 640, h = 360 })
	print(name, #f.parts, #f.rigs)
end
local moments = {}
for i = 4, #args do
	table.insert(moments, tonumber(args[i]))
end
if WHAT == "acts" then
	slab(V(160, 1, 80), V(0, -0.5, 0), C3(88, 86, 92))
	slab(V(160, 30, 2), V(0, 15, 12), C3(104, 98, 108), "Brick")
	local list = string.split(args[3], ",")
	local wide = tonumber(process.env.WIDE) or 7
	for k, w in list do
		local kind, act, lead = table.unpack(string.split(w, ":"))
		local x = (k - (#list + 1) / 2) * wide
		local a = monster(kind, CF.new(x, 0, 0) * CF.Angles(0, (if k % 2 == 0 then 0.5 else -0.5), 0))
		a.act = act
		if lead == "risen" then
			a.model:SetAttribute("MonsterTint", "risen")
		elseif lead then
			pcall(a.model.ScaleTo, a.model, 1.16)
			a.model:SetAttribute("PackLead", true)
		end
	end
	local dist = #list * wide / 2 / math.tan(math.rad(25)) / ASPECT + 3
	cam.CFrame = Stage.CF.lookAt(V(0, 5.2, -dist), V(0, 2.3, 0))
	for _ = 1, 20 do
		step(1 / 30)
	end
	local from = env.now
	for _, a in cast do
		if a.act == "feint" then
			a.model:SetAttribute("Feint", 1)
		elseif a.act and a.act ~= "none" then
			a.model:SetAttribute("PackAct", a.act)
			a.model:SetAttribute("PackAt", from)
		end
	end
	local t = 0
	for _, m in if #moments > 0 then moments else { 0.25, 0.7, 1.6 } do
		while t < m do
			step(1 / 30)
			t += 1 / 30
		end
		shoot(string.format("%.2f s", m))
	end
else
	require("./pack_play")({ film = serde.decode("json", fs.readFile(args[3])), env = env, slab = slab, monster = monster, step = step, shoot = shoot, cam = cam, CF = CF, LCF = Stage.CF, V = V, C3 = C3, place = place, roblox = roblox, moments = moments, Actors = Actors, cast = cast })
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
