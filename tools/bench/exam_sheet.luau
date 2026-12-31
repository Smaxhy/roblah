-- THE EXAM HALL, drawn at chosen moments of its film (client/ExamHall), each as a ViewportFrame:
--   lune run tools/bench/exam_sheet.luau OUTDIR kind rank [t,t,...] [w] [h] [lite]
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
process.env.LIFESIM_PACK = "BitLeveling"
local Stage = require("../../tests/stage_env")
local roblox = Stage.roblox
local args = {}
for _, a in process.args do if a ~= "--" then table.insert(args, a) end end
local out, kind, rank = args[1], args[2] or "rankday", tonumber(args[3]) or 1
local W, H = tonumber(args[5]) or 960, tonumber(args[6]) or 540
local lite = args[7] == "lite"
local env = Stage.new({ device = "pc" })
local Theme = env.load("UI", "Theme")
Theme.apply({ style = "hunter" })
local ExamHall = env.load("ExamHall")
local function num(x) return if x ~= x or math.abs(x) == math.huge then 0 else math.floor(x * 1000 + 0.5) / 1000 end
local function byte(x) return math.clamp(math.floor(x * 255 + 0.5), 0, 255) end
local function v3(v) return { num(v.X), num(v.Y), num(v.Z) } end
local function cf(c) local o = {} for _, v in { c:GetComponents() } do table.insert(o, math.floor(v * 100000 + 0.5) / 100000) end return o end
local function col(c) return { byte(c.R), byte(c.G), byte(c.B) } end
local hall: any, err: any = nil, nil
env.task.spawn(function()
	local folder = roblox.Instance.new("Folder")
	folder.Parent = env.workspace
	local Looks = env.load and env.shared and nil
	local L = require("../../tests/loader").require(env.shared.Hunter.Looks)
	local function look(id, g) return (L.forPerson(id, nil, { civilian = true, mixed = true, gender = g })) end
	hall, err = ExamHall.new({
		parent = folder, view = true, kind = kind, rank = rank, lite = lite, aspect = W / H,
		color = function(i) return Theme.rankColors[i] end, gold = Theme.tint.gold,
		you = { look = look("you_test", "female"), scale = if kind == "reassess" then 1 else 0.86 },
		kin = { { look = look("mum_test", "female") }, { look = look("dad_test", "male") } },
		friend = if process.env.ALONE then nil else { look = look("friend_test", "male"), scale = 0.86 },
		guest = if process.env.ALONE then nil else { look = (L.forPerson("Nara Quist", nil, { class = "assassin", mixed = true, gender = "female" })) },
	})
	if not hall then print("NO HALL", err) end
	if hall then
		-- (no mesh can be made here: everybody in their simple clothes, as where meshes are refused)
		local GW = require("../../tests/loader").require(env.shared.Hunter.GarbWedges)
		for i, a in hall.cast do
			local box, limbs = GW.build(a.model, if i == 1 then 450 else 180)
			if box then
				box.Parent = a.model
				for _, l in { "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
					local p = a.model:FindFirstChild(l)
					if p then p.Transparency = 1 for _, f in p:GetChildren() do if f:IsA("Decal") then f:Destroy() end end end
				end
			else
				print("not dressed", a.model.Name)
			end
		end
	end
end)
local guard = 0
while not hall and guard < 3000 do guard += 1 env.step(1 / 30) end
for _, e in env.errors do print("ERROR", e) end
if not hall then process.exit(1) end
local plan = hall.plan
print(string.format("%s %d: touch %.2f lit %s hush %.2f reveal %.2f react %.2f out %.2f; %d parts of its own, %d people", kind, rank, plan.touch, table.concat(plan.lit, " "), plan.hush, plan.reveal, plan.react, plan.out, hall.parts, #hall.cast))
local times = {}
if args[4] and args[4] ~= "" and args[4] ~= "-" then
	for t in string.gmatch(args[4], "[^,]+") do table.insert(times, tonumber(t)) end
else
	times = { 0.8, plan.touch - 0.4, plan.touch + 0.3, plan.reveal - 0.7, plan.reveal - 0.1, plan.reveal + 0.3, plan.crowd - 0.1, plan.react - 0.2, plan.react + 0.6, plan.out - 0.1 }
end
table.sort(times)
local clock, k = 0, 1
while k <= #times do
	local nextT = math.min(times[k], clock + 1 / 30)
	hall:step(nextT, nextT - clock)
	clock = nextT
	if clock >= times[k] - 1e-6 then
		env.settle(hall.cast)
		local eye, fov = hall:lens(clock)
		local parts, seen = {}, 0
		for _, d in hall.folder:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				local sm = d:FindFirstChildOfClass("SpecialMesh")
				seen += 1
				table.insert(parts, { class = d.ClassName, shape = if d:IsA("Part") then d.Shape.Name else "Block",
					mesh = if sm then { type = sm.MeshType.Name, scale = v3(sm.Scale), offset = v3(sm.Offset) } else nil,
					size = v3(d.Size), cframe = cf(d.CFrame), color = col(d.Color), material = d.Material.Name, transparency = num(d.Transparency) })
			end
		end
		local lit = hall.level or 0
		local amb = 96 + math.floor(40 * (hall.dim or 1)) + math.floor(20 * lit)
		local gui = { { class = "ViewportFrame", name = "View", props = { Position = { 0, 0, 0, 0 }, Size = { 0, W, 0, H }, BorderSizePixel = 0,
			BackgroundColor3 = { 8, 11, 20 }, BackgroundTransparency = 0, Ambient = { amb - 10, amb - 4, amb + 10 }, LightColor = col(hall.hue:Lerp(roblox.Color3.new(1, 1, 1), 0.72)), LightDirection = { -0.25, -0.75, 0.6 } },
			viewport = { camera = { cframe = cf(eye), fov = fov }, parts = parts } } }
		local name = string.format("%s/%s_%d_%02d", out, kind, rank, k)
		fs.writeFile(name .. ".json", serde.encode("json", { format = "gui-snapshot/1", state = "exam", note = "", device = "sheet", screen = { W, H }, inset = 0, defaults = {},
			guis = { { class = "ScreenGui", name = "Sheet", props = {}, children = gui } } }))
		print(string.format("%s t %.2f fov %.0f parts %d", name, clock, fov, seen))
		k += 1
	end
end
for _, e in env.errors do print("ERROR", e) end
