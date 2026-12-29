--[[
	The opening film's frames (client/OpeningFilm on client/OpeningSet), each written for tools/front/film.py
	(a strip in seconds) and tools/blender/front_shots.py (a real frame):
		lune run tools/front/opening -- <outdir> [full|short] [pc|phone|low] [shot@seconds ...]
	A shot named alone: five moments of it. Nothing named: four a shot. It goes straight to each shot
	(OpeningFilm: every shot sets up all it needs), so a look at one costs no more than that one.
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Stage = require("../../tests/stage_env")
local Dump = require("../../tests/stage_dump")
local V, F, A = roblox.Vector3.new, roblox.CFrame.new, roblox.CFrame.Angles
local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local OUT, PREF, DEVICE = args[1], args[2] or "full", args[3] or "pc"
fs.writeDir(OUT)
Dump.meshes = if process.env.PLAIN then nil else OUT .. "/mesh" -- (PLAIN=1: the giant as it is where no mesh may be built)
local env = Stage.new({ device = if DEVICE == "low" then "pc" else DEVICE, loud = true })
Dump.kit(env)
env.load("UI", "Theme").apply({ style = "hunter" })
local Film, Set = env.load("OpeningFilm"), env.load("OpeningSet")
local lite = DEVICE ~= "pc"

-- which moments
local plan = Film.plan(PREF)
local want: { [string]: { number } } = {}
local function add(id: string, t: number)
	want[id] = want[id] or {}
	table.insert(want[id], t)
end
for _, s in plan.shots do
	local named = false
	for i = 4, #args do
		local id, k = string.match(args[i], "^(%a+)@?([%d%.]*)$")
		if id == s.id then
			named = true
			if k ~= "" then
				add(id, tonumber(k) :: number)
			else
				for _, q in { 0.06, 0.28, 0.5, 0.72, 0.96 } do
					add(id, s.d * q)
				end
			end
		end
	end
	if #args < 4 and not named then
		for _, q in { 0.06, 0.36, 0.66, 0.96 } do
			add(s.id, s.d * q)
		end
	end
end

local made: any = nil
env.task.spawn(function()
	local folder = roblox.Instance.new("Folder")
	folder.Name = "OpeningCutscene"
	folder:SetAttribute("ClientScene", true)
	folder.Parent = env.workspace
	local set = Set.build(folder, { lite = lite, only = if PREF == "short" then "dawn" else nil })
	local cast = {}
	for _, p in Film.people(PREF, nil, lite) do
		local a = p.make(folder)
		if a then
			a:hide()
			a.home = folder
			cast[p.id] = a
		else
			print("NO ACTOR", p.id)
		end
	end
	set:look(if PREF == "short" then "dawn" else "night")
	set:grip()
	made = { set = set, cast = cast, film = Film.new({ pref = PREF, set = set, cast = cast, folder = folder, lite = lite }) }
end)
local guard = 0
while not made and guard < 900 do
	env.step(1 / 30)
	guard += 1
end
for i, e in env.errors or {} do
	if i < 8 then
		print("ERR", e)
	end
end
assert(made, "the film was never ready")
print("ready in", guard, "frames")

-- (Hunter/GarbClient lays no meshes here, so it swings none either: the pictures are given its sums)
local Garb = env.hunter("GarbClient")
local function clothes(a: any)
	local felt = Garb.felt and Garb.felt[a.model]
	if not felt then
		return
	end
	for _, p in a.model:GetDescendants() do
		local sway = p:IsA("BasePart") and p:GetAttribute("GarbSway")
		if sway and sway ~= "hang" then
			local loc = p.CFrame:VectorToObjectSpace(felt.v)
			local front = string.find(p.Name, "front", 1, true) ~= nil
			local k = (if sway == "cape" then 1 else 0.45) * felt.lift
			local pitch = math.clamp(-loc.Z * 0.045 + math.max(0, -felt.v.Y) * 0.02, if front then -0.05 else -0.08, if front then 0.06 else 1.1) * k
			local roll = math.clamp(loc.X * 0.02, -0.25, 0.25) * k
			local top = p.Size.Y / 2
			p.CFrame = p.CFrame * F(0, top, 0) * A(-pitch, 0, roll) * F(0, -top, 0)
		end
	end
end

local n = 0
for _, s in plan.shots do
	local list = want[s.id]
	if not list then
		continue
	end
	table.sort(list)
	made.film:start(s.id)
	local t = 0
	for _, m in list do
		local cf, fov
		repeat
			env.step(1 / 60)
			cf, fov = made.film:step(1 / 60)
			t = made.film.s
		until t >= m - 1e-6 or made.film.id ~= s.id
		env.camera.CFrame, env.camera.FieldOfView = cf, fov
		for _, a in made.cast do
			if not a.hidden then
				Stage.settleModel(a.model)
				clothes(a)
			end
		end
		n += 1
		local f = Dump.write(env, string.format("%s/%02d_%s_%.2f.json", OUT, n, s.id, m), { w = 640, h = if DEVICE == "phone" then 296 else 360 })
		print(s.id, string.format("%.2f", m), #f.parts, #f.rigs, #f.lights)
		if process.env.WHO then
			-- (where each of them is, in the set's studs; and in the picture: across, down, and how much of its height the head takes)
			local base = made.set.base
			local e = base:PointToObjectSpace(cf.Position)
			print(string.format("   lens %.1f %.1f %.1f  fov %.0f", e.X, e.Y, e.Z, fov))
			for id, a in made.cast do
				if not a.hidden and a.person then
					local head = a.model:FindFirstChild("Head").CFrame.Position
					local h, g, v = base:PointToObjectSpace(head), base:PointToObjectSpace(a.ground.Position), cf:PointToObjectSpace(head)
					local k = 2 * math.tan(math.rad(fov / 2)) * -v.Z
					print(string.format("   %-8s head %.1f %.1f %.1f  feet %.1f %.1f %.1f  at %.2f %.2f  size %.2f", id, h.X, h.Y, h.Z, g.X, g.Y, g.Z, 0.5 + v.X / k / (16 / 9), 0.5 - v.Y / k, 1.55 * a.scale / k))
				end
			end
		end
	end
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
