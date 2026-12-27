--[[
	PICTURES OF RANK DAY as a player sees it (client/UI/RankDay over client/ExamHall), without Studio and
	without Blender: the scene is played on the stage bench, and at the seconds asked for the hall is put into
	a ViewportFrame under the words. Everybody wears their simple clothes (Hunter/GarbWedges).
		lune run tools/front/rank.luau OUTDIR aw_rankday_S [t,t,...] [pc|phone|laptop|tall]
		node tools/gui_render/shoot.js --dump OUTDIR --png OUTDIR/png --bg dark --scale 1
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
process.env.LIFESIM_PACK = "BitLeveling"
local Stage = require("../../tests/stage_env")
local Dump = require("../../tests/stage_dump")
local Loader = require("../../tests/loader")
local roblox = Stage.roblox
local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local OUT, id, device = args[1] or "out", args[2] or "aw_rankday_S", args[4] or "pc"
local env = Stage.new({ device = device })
local Theme = env.load("UI", "Theme")
Theme.apply({ style = "hunter" })
local RankDay, ExamHall = env.load("UI", "RankDay"), env.load("ExamHall")
local Looks, Wedges = Loader.require(env.shared.Hunter.Looks), Loader.require(env.shared.Hunter.GarbWedges)
local function num(x: number): number
	return if x ~= x or math.abs(x) == math.huge then 0 else math.floor(x * 100000 + 0.5) / 100000
end
local function col(c: any): any
	return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
end
local function v3(v: any): any
	return { num(v.X), num(v.Y), num(v.Z) }
end
local function cf(c: any): any
	local out = {}
	for _, v in { c:GetComponents() } do
		table.insert(out, num(v))
	end
	return out
end
local hall: any = nil
local new = ExamHall.new
ExamHall.new = function(o)
	hall = new(o)
	-- (no mesh can be made here)
	for i, a in if hall then hall.cast else {} do
		local box = Wedges.build(a.model, if i == 1 then 450 else 180)
		if box then
			box.Parent = a.model
			for _, limb in { "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
				local p = a.model:FindFirstChild(limb)
				if p then
					p.Transparency = 1
				end
			end
		end
	end
	return hall
end
local gui = roblox.Instance.new("ScreenGui")
gui.Parent = env.playerGui
local function person(who: string, gender: string?): any
	return { r6 = (Looks.forPerson(who, nil, { civilian = true, mixed = true, gender = gender })) }
end
local grown = string.find(id, "reassess", 1, true) ~= nil
local ctx = { sfx = function() end, state = { meta = { settings = {} }, life = {
	age = if grown then 27 else 12, appearance = person("you_test", "female"),
	relations = {
		{ kind = "mother", alive = true, age = 41, appearance = person("mum_test", "female") }, { kind = "father", alive = true, age = 43, appearance = person("dad_test", "male") },
	},
} } }
local over = false
env.task.spawn(function()
	RankDay.play(ctx, gui, { id = id })
	over = true
end)
local times: { number } = {}
for t in string.gmatch(args[3] or "", "[^,]+") do
	table.insert(times, tonumber(t) :: number)
end
local k = 1
while not over and env.now < 40 do
	env.step(1 / 30)
	if hall and hall.t and hall.t > 0 and #times == 0 then
		local p = hall.plan
		times = { 0.8, p.touch + 0.3, p.reveal - 0.5, p.reveal + 1.2, p.react - 0.2, p.out - 0.2 }
	end
	if hall and hall.t and not hall.gone and times[k] and hall.t >= times[k] then
		env.settle(hall.cast)
		local eye, fov = hall:lens(hall.t)
		local parts = {}
		for _, d in hall.folder:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 and d.Name ~= "StageFx" then
				local mesh = d:FindFirstChildOfClass("SpecialMesh")
				table.insert(parts, { class = d.ClassName, shape = if d:IsA("Part") then d.Shape.Name else "Block",
					mesh = if mesh then { type = mesh.MeshType.Name, scale = v3(mesh.Scale), offset = v3(mesh.Offset) } else nil,
					size = v3(d.Size), cframe = cf(d.CFrame), color = col(d.Color), material = d.Material.Name, transparency = num(d.Transparency) })
			end
		end
		local name = string.format("%s_%s_%d", device, id, k)
		local path = OUT .. "/" .. name .. ".json"
		Dump.gui(env, path, name)
		local doc = serde.decode("json", fs.readFile(path))
		local light = 92 + math.floor(36 * hall.dim) + math.floor(24 * hall.level)
		table.insert(doc.guis, 1, { class = "ScreenGui", name = "World", props = { DisplayOrder = -5 }, children = { {
			class = "ViewportFrame", name = "Hall", props = {
				Position = { 0, 0, 0, 0 }, Size = { 1, 0, 1, 0 }, BorderSizePixel = 0, BackgroundColor3 = { 8, 11, 20 }, BackgroundTransparency = 0,
				Ambient = { light - 8, light - 2, light + 12 }, LightColor = col(hall.hue:Lerp(roblox.Color3.new(1, 1, 1), 0.72)), LightDirection = { -0.25, -0.75, if hall.t > hall.plan.react then -0.6 else 0.6 },
			}, viewport = { camera = { cframe = cf(eye), fov = fov }, parts = parts },
		} } })
		fs.writeFile(path, serde.encode("json", doc))
		print(path, string.format("t %.2f, %d parts", hall.t, #parts))
		k += 1
	end
end
for _, e in env.errors do
	print("ERROR", e)
end
