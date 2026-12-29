local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local I = roblox.Instance
local CF, V3 = roblox.CFrame, roblox.Vector3

local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	local r = self.s / 2147483647
	return (a or 0) + r * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local warnings = {}
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
	task = { spawn = function() end, delay = function() end, wait = function() return 0 end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		elseif name == "Players" then
			return { GetPlayers = function()
				return {}
			end }
		elseif name == "RunService" then
			return { RenderStepped = { Connect = function() end } }
		elseif name == "Workspace" then
			return { GetServerTimeNow = function()
				return os.clock()
			end, GetAttribute = function() end }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Monsters = Loader.require(server.HunterLive.Monsters)
local MonsterAnim = Loader.require(client.MonsterAnim)
--[[ THE BESTIARY AS IT STANDS, for tools/blender/mk_*.py: every kind's numbers, colours, root and
	joints (out/mk_kinds.json); with --shots=<ids|bosses|all>, every part as built, posed (out/mk_shots.json).
	Run from the repo's root: lune run tools/blender/mk_dump.luau [-- --shots=goblin,wolf --pose=blow --boss=<id>] ]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local OUT = "tools/blender/out/"
local function hex(c) return string.format("%02x%02x%02x", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255)) end
local function v3(v) return { v.X, v.Y, v.Z } end
local args = {}
for _, a in process.args do
	local k, v = string.match(a, "^%-%-(%w+)=?(.*)$")
	if k then args[k] = v end
end
local function knobs(b)
	local out = {}
	for k, v in b or {} do
		if typeof(v) == "Color3" then out[k] = "#" .. hex(v) elseif type(v) == "table" then out[k] = knobs(v) else out[k] = v end
	end
	return out
end
local function parts(model)
	local list = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(list, { name = p.Name, size = v3(p.Size), cf = { p.CFrame:GetComponents() }, color = { math.round(p.Color.R * 255), math.round(p.Color.G * 255), math.round(p.Color.B * 255) },
				material = p.Material.Name, transparency = p.Transparency, shape = if p:IsA("WedgePart") then "Wedge" elseif p:IsA("Part") then p.Shape.Name else "Block",
				role = p:GetAttribute("MeshRole"), id = p:GetAttribute("MeshId"), cover = p:GetAttribute("MeshCover"), block = p:GetAttribute("KitBlock"), root = p == model.PrimaryPart })
		end
	end
	return list
end
local function joints(model)
	local list = {}
	for _, j in model:GetDescendants() do
		if j:IsA("Motor6D") then
			local at = (j.Part0.CFrame * j.C0)
			table.insert(list, { name = (string.gsub(j.Name, "Joint$", "")), parent = j.Part0.Name, part = j.Part1.Name, at = v3(at.Position), rot = { at:GetComponents() }, size = v3(j.Part1.Size), mid = v3(j.Part1.CFrame.Position) })
		end
	end
	return list
end
if args.shots then
	local BossLooks = Loader.require(shared.Hunter.BossLooks)
	local MK = shared.Hunter:FindFirstChild("MonsterKit") and Loader.require(shared.Hunter.MonsterKit)
	local shots = {}
	local function shot(id, boss, pose)
		local model = Monsters.build(id, args.body)
		if boss then
			BossLooks.apply(model, boss, { rank = tonumber(args.rank), force = true })
			model:SetAttribute("Boss", true)
		end
		if args.phase then
			model:SetAttribute("Phase", tonumber(args.phase))
		end
		if MK and MK.sockets then
			MK.sockets(model, true)
		end
		-- (a remade monster: how far each joint's part is from where it rests, to pose its meshes by)
		local rest = {}
		if model:GetAttribute("MonsterDesign") then
			for _, j in model:GetDescendants() do
				if j:IsA("Motor6D") then
					rest[(string.gsub(j.Name, "Joint$", ""))] = { j.Part1, j.Part1.CFrame }
				end
			end
		end
		if pose == "rage" then
			model:SetAttribute("Boss", true)
			model:SetAttribute("Enraged", true)
		end
		if pose ~= "rest" then
			local r = MonsterAnim.rig(model)
			r.phase, r.seed = 1, 7
			local t = 0
			local function run(n, speed)
				for _ = 1, n do
					t += 1 / 30
					if speed then model.PrimaryPart.CFrame = model.PrimaryPart.CFrame * CF.new(0, 0, -speed / 30) end
					MonsterAnim.animate(r, 1 / 30, t)
				end
			end
			run(20)
			if pose == "walk" then run(tonumber(args.frames) or 14, Monsters.DEFS[id].speed) end
			if pose == "wind" or pose == "blow" then
				model:SetAttribute("BlowTime", 0.5)
				model:SetAttribute("Charging", "blow")
				run(14)
				if pose == "blow" then
					model:SetAttribute("Charging", nil)
					model:SetAttribute("BlowOut", 1)
					run(tonumber(args.frames) or 3)
				end
			end
			if pose == "cast" then model:SetAttribute("Casting", "x") run(14) end
			if pose == "hurt" then r.hurtT = t run(3) end
			if pose == "rage" then run(30) end
			if pose == "die" then r.deathT = t run(17) end
			-- the joints' Transform carried down the tree (nothing simulates here)
			local kids, order = {}, {}
			for _, j in model:GetDescendants() do
				if j:IsA("Motor6D") then
					table.insert(order, { p0 = j.Part0, p1 = j.Part1, off = function() return j.C0 * j.Transform * j.C1:Inverse() end })
				elseif (j:IsA("WeldConstraint") or j:IsA("Weld")) and j.Part0 and j.Part1 then
					local rel = j.Part0.CFrame:Inverse() * j.Part1.CFrame
					table.insert(order, { p0 = j.Part0, p1 = j.Part1, off = function() return rel end })
				end
			end
			local n = 0
			for _, p in model:GetDescendants() do if p:IsA("BasePart") then n += 1 p:SetAttribute("N9", n) end end
			local done = { [model.PrimaryPart:GetAttribute("N9")] = true }
			local grew = true
			while grew do
				grew = false
				for _, o in order do
					local a, b = o.p0:GetAttribute("N9"), o.p1:GetAttribute("N9")
					if a and b and done[a] and not done[b] then
						o.p1.CFrame = o.p0.CFrame * o.off()
						done[b] = true
						grew = true
					end
				end
			end
			-- back to the middle
			local back = CF.new(-model.PrimaryPart.CFrame.X, 0, -model.PrimaryPart.CFrame.Z)
			for _, p in model:GetDescendants() do if p:IsA("BasePart") then p.CFrame = back * p.CFrame end end
		end
		local jt = {}
		for n, x in rest do
			jt[n] = { (x[1].CFrame * x[2]:Inverse()):GetComponents() }
		end
		local sz = model.PrimaryPart.Size.Y
		table.insert(shots, { id = boss or id, kind = id, pose = pose, size = Monsters.DEFS[id].size, rootH = sz, parts = if args.noparts then {} else parts(model), jt = if next(jt) then jt else nil })
	end
	local list = {}
	if args.shots == "all" then list = Monsters.ORDER else for id in string.gmatch(args.shots, "[^,]+") do table.insert(list, id) end end
	for _, id in list do
		for pose in string.gmatch(args.pose or "rest", "[^,]+") do
			local boss = nil
			local kind = id
			if not Monsters.DEFS[id] then
				boss = id
				kind = (BossLooks.info(id) or { kind = "warlord" }).kind
			end
			local ok, err = pcall(shot, kind, boss, pose)
			if not ok then print("  !! " .. id .. ": " .. tostring(err)) end
		end
	end
	fs.writeFile(OUT .. (args.out or "mk_shots.json"), serde.encode("json", shots))
	print(#shots .. " shots")
else
	local out = {}
	local every = table.clone(Monsters.ORDER)
	table.move(Monsters.STORY, 1, #Monsters.STORY, #every + 1, every)
	for _, id in every do
		local d = Monsters.DEFS[id]
		local model, hum = Monsters.build(id)
		local root = model.PrimaryPart
		table.insert(out, { id = id, name = d.name, fam = d.family, rank = d.rank, role = d.role, beh = d.beh, gait = d.gait, atk = d.atk, s = d.size, c = hex(d.c), a = hex(d.a), eye = hex(d.eye), b = knobs(d.b), sp = d.sp,
			root = v3(root.Size), rootY = root.CFrame.Y, hip = hum.HipHeight, joints = joints(model) })
	end
	fs.writeFile(OUT .. "mk_kinds.json", serde.encode("json", out))
	local BossLooks = Loader.require(shared.Hunter.BossLooks)
	local bosses = {}
	for _, id in BossLooks.ids() do
		local i = BossLooks.info(id)
		local r = BossLooks.recipe(id)
		local keys = {}
		for _, p in ipairs(r.recipe) do table.insert(keys, p) end
		table.insert(bosses, { id = id, kind = i.kind, name = i.name, group = i.group, rank = i.rank, place = i.place, pieces = keys, pal = knobs(r.pal), aura = r.aura, grand = r.recipe.grand })
	end
	fs.writeFile(OUT .. "mk_bosses.json", serde.encode("json", bosses))
	print(#out .. " kinds, " .. #bosses .. " bosses")
end
