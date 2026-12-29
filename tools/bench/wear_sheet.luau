-- what's worn from the Gates (Hunter/WearablesGate) on a body: from the front, the side, the back, and running
--   lune run tools/bench/wear_sheet.luau <out.json> <look,look+look,...> [a list of looks as JSON]
--   PLAIN=1: as it looks where Roblox builds no meshes (Hunter/GarbWedges); PLAIN=180: somebody else's, with so many parts
--   ONLY=front  WRAP=8: one picture of each, eight side by side
-- then: node tools/gui_render/shoot.js --dump <folder> --png <folder>/png --bg dark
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
local R6Rig = Loader.require(shared.Hunter.R6Rig)
Lib.Anim.useGrips(Lib.Grips)
Lib.Anim.useFeel(Lib.Feel)
local args = {}
for _, a in process.args do if a ~= "--" then table.insert(args, a) end end
local outName = args[1]
local ids = {}
for id in string.gmatch(args[2], "[^,]+") do table.insert(ids, id) end
local BASE = { skin = "light", hair = 0, hairDye = "jet", top = "tee", topColor = "charcoal", bottom = "jeans", bottomColor = "navy", shoes = "sneakers", face = "calm", eyes = "brown" }
-- (the picture for the owner: real models, a column a weapon)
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

local Garb = Loader.require(shared.Hunter.Garb)
local K = Loader.require(shared.Hunter.KitCodec)
local meshes = {}
local function garbShape(key)
	if meshes[key] == nil then
		meshes[key] = false
		pcall(function()
			local s = Garb.shape(key)
			if not s then return end
			local p, n, c, t = {}, {}, {}, {}
			for i = 1, s.nv do
				local a, b, k = s.pos[i], s.nrm[i], s.col[i]
				for _, x in { a.X, a.Y, a.Z } do table.insert(p, math.floor(x * 1000 + 0.5) / 1000) end
				for _, x in { b.X, b.Y, b.Z } do table.insert(n, math.floor(x * 100 + 0.5) / 100) end
				for _, x in { k.R, k.G, k.B } do table.insert(c, math.floor(x * 100 + 0.5) / 100) end
			end
			for i = 0, s.nt - 1 do
				local a, b, k = buffer.readu32(s.tri, i * 12), buffer.readu32(s.tri, i * 12 + 4), buffer.readu32(s.tri, i * 12 + 8)
				if s.mirror then b, k = k, b end
				table.insert(t, a) table.insert(t, b) table.insert(t, k)
			end
			meshes[key] = { p = p, n = n, c = c, t = t }
		end)
	end
	return meshes[key] or nil
end
local function armShape(role)
	if meshes[role] == nil then
		meshes[role] = false
		pcall(function()
			local row = K.arms()[role]
			if not row then return end
			local mesh = K.load(row)
			local tb = K.triangles(mesh)
			local tones, which = K.paint(mesh)
			local p, n, c, t = {}, {}, {}, {}
			for k = 0, mesh.nt - 1 do
				local tone = tones and which and tones[buffer.readu8(which, k) + 1] or { 255, 255, 255 }
				for q = 0, 2 do
					local x, y, z = K.position(mesh, buffer.readu32(tb, k * 12 + q * 4))
					for _, v in { x, y, z } do table.insert(p, math.floor(v * 10000 + 0.5) / 10000) table.insert(n, 0) end
					for i = 1, 3 do table.insert(c, math.floor((tone[i] / 255) ^ 2.2 * 100 + 0.5) / 100) end
					table.insert(t, k * 3 + q)
				end
			end
			meshes[role] = { p = p, n = n, c = c, t = t }
		end)
	end
	return meshes[role] or nil
end
local ROWS = { { "front", "stand", 18, -28 }, { "back", "stand", 18, 148 }, { "running", "run", 24, -72 }, { "sprinting", "sprint", 32, 118 } }
local PLAIN, WRAP = tonumber(process.env.PLAIN), tonumber(process.env.WRAP) or 1000
if PLAIN == 1 then PLAIN = 450 end
local GarbWedges = Loader.require(shared.Hunter.GarbWedges)
if process.env.ONLY then
	for i = #ROWS, 1, -1 do if ROWS[i][1] ~= process.env.ONLY then table.remove(ROWS, i) end end
end
local HAIR = { "messy", "long", "bob", "curls", "ponytail", "spiky" }
do
	local all = Loader.require(shared.Hunter.Looks).HAIR
	for i = 1, 6 do HAIR[i] = all[math.clamp(i * 7, 1, #all)].id end
end
local LOOKS = serde.decode("json", args[3] or "[]")
local cw, chh = 226, 262
local gui = {}
for r, id in ids do
	local worn = {}
	for name in string.gmatch(id, "[^+]+") do table.insert(worn, "acc_" .. name) end
	for k, pick in ROWS do
		local x0, y0 = 8 + (r - 1) % WRAP * (cw + 4), 8 + (k - 1 + (r - 1) // WRAP * #ROWS) * (chh + 20)
		local look = table.clone(BASE)
		look.hair = HAIR[(r - 1) % #HAIR + 1]
		for a, b in LOOKS[(r - 1) % math.max(1, #LOOKS) + 1] or {} do look[a] = b end
		local ok, model = pcall(R6Rig.build, look, { name = "Pose", weapon = false, accessories = worn, class = look.class, rank = look.rank })
		if not ok then print("FAILED", id, tostring(model)) continue end
		local act
		for _, a in Lib.acts("sword") do if a.name == pick[2] then act = a break end end
		local saved, ms = {}, {}
		for _, d in model:GetDescendants() do if d:IsA("Motor6D") then ms[d.Name] = d end end
		Lib.play(model, act, function(i) if i <= pick[3] then for n, m in ms do saved[n] = m.C0 end end end)
		for n, m in ms do if saved[n] then m.C0 = saved[n] end end
		settle(model)
		table.insert(gui, { class = "TextLabel", name = "Label", props = {
			Position = udim2(roblox.UDim2.fromOffset(x0, y0)), Size = udim2(roblox.UDim2.fromOffset(cw, 16)), BackgroundTransparency = 1,
			Text = id .. ", " .. pick[1], TextSize = 12, TextColor3 = { 225, 225, 235 }, TextXAlignment = "Left",
			FontFace = { family = "rbxasset://fonts/families/GothamSSm.json", weight = "Medium", style = "Normal" },
		} })
		local parts, modelled, under = {}, {}, {}
		local turn = CF.Angles(0, math.rad(pick[4]), 0) * model.HumanoidRootPart.CFrame:Inverse()
		if PLAIN then
			local still = GarbWedges.still(model, PLAIN)
			local head = model:FindFirstChild("Head") -- (it stays: only the square limbs go unseen)
			head.Transparency = 0
			head.Parent = still
			model:Destroy()
			model = still
		end
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				if d:GetAttribute("KitWeapon") and d:GetAttribute("MeshRole") and armShape(d:GetAttribute("MeshRole")) then modelled[d:GetAttribute("MeshId") or 0] = true end
				if d:GetAttribute("GarbBody") and d:GetAttribute("GarbMesh") and garbShape(d:GetAttribute("GarbMesh")) then
					local fit = d:FindFirstChild("Fit")
					if fit and fit.Part0 then under[fit.Part0.Name] = true end
				end
			end
		end
		for _, d in model:GetDescendants() do
			if not d:IsA("BasePart") or modelled[d:GetAttribute("MeshCover") or ""] then continue end
			local arm, garb = d:GetAttribute("KitWeapon") and d:GetAttribute("MeshRole"), d:GetAttribute("GarbMesh")
			local key = if type(arm) == "string" and armShape(arm) then arm elseif type(garb) == "string" and garbShape(garb) then garb else nil
			if key then
				table.insert(parts, { class = "Garb", garb = key, size = v3(d.Size), cframe = cf(turn * d.CFrame), color = col(d.Color), material = d.Material.Name, transparency = num(d:GetAttribute("GarbClear") or 0) })
			elseif d.Transparency < 1 and not under[d.Name] and type(garb) ~= "string" then
				local sm = d:FindFirstChildOfClass("SpecialMesh")
				table.insert(parts, { class = d.ClassName, shape = if d:IsA("Part") then d.Shape.Name else "Block",
					mesh = if sm then { type = sm.MeshType.Name, scale = v3(sm.Scale), offset = v3(sm.Offset) } else nil,
					size = v3(d.Size), cframe = cf(turn * d.CFrame), color = col(d.Color), material = d.Material.Name, transparency = num(d.Transparency) })
			end
		end
		local cam = CF.new(V3.new(0, 0.3, -13.8)) * CF.Angles(0, math.pi, 0)
		table.insert(gui, { class = "ViewportFrame", name = "View", props = { Position = udim2(roblox.UDim2.fromOffset(x0, y0 + 16)), Size = udim2(roblox.UDim2.fromOffset(cw, chh)),
			BackgroundColor3 = { 38, 58, 104 }, BackgroundTransparency = 0, Ambient = { 165, 162, 168 }, LightColor = { 255, 240, 222 }, LightDirection = { 0.45, -0.9, 0.85 } },
			viewport = { camera = { cframe = cf(cam), fov = 30 }, parts = parts } })
		model:Destroy()
	end
end
for k, v in meshes do if not v then meshes[k] = nil end end
local W, H = 12 + math.min(#ids, WRAP) * (cw + 4), 12 + #ROWS * math.ceil(#ids / WRAP) * (chh + 20)
fs.writeFile(outName, serde.encode("json", { format = "gui-snapshot/1", state = "hold", note = "", device = "sheet", screen = { W, H }, inset = 0, defaults = {}, meshes = meshes,
	guis = { { class = "ScreenGui", name = "Sheet", props = {}, children = { { class = "Frame", name = "Back", props = { Size = { 1, 0, 1, 0 }, BackgroundColor3 = { 10, 16, 32 } }, children = gui } } } } }))
print("wrote", outName, W, H)
