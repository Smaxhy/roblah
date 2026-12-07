--[[
	THE BOSSES' OWN LOOKS, LAID OUT FOR BLENDER (Hunter/BossLooks over Hunter/Monsters): every model
	built by the game's own code on @lune/roblox instances and written as parts (name, size, CFrame
	in the root's space, colour, material, shape, transparency), for tools/blender/boss_sheet.py to
	render as parts (what players see without the mesh kit).
		lune run tools/vfx/boss_sheet.luau kinds [out.json]            every monster kind, plain
		lune run tools/vfx/boss_sheet.luau bosses [out.json] [--plain] every boss with its look
		                                                               (--plain: the kind it stands on)
		lune run tools/vfx/boss_sheet.luau ids=a,b,c [out.json] [--plain]
	Output: tools/vfx/shots/<what>.json (gitignored).
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local I = roblox.Instance
local noop = function() end
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	task = { delay = noop, spawn = noop, wait = function() return 0 end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function() return shared end, FindFirstChild = function() return nil end }
		end
		return {}
	end },
}
local Monsters = Loader.require(shared.Hunter.Monsters)
local okLooks, BossLooks = pcall(function()
	return Loader.require(shared.Hunter.BossLooks)
end)
if not okLooks then
	BossLooks = nil
end

local args = process.args
local what = args[1] or "kinds"
local plain = table.find(args, "--plain") ~= nil
local outPath = nil
for i = 2, #args do
	if string.sub(args[i], 1, 2) ~= "--" then
		outPath = args[i]
	end
end

local function shapeOf(p): string
	if p:IsA("WedgePart") then
		return "Wedge"
	end
	if p:IsA("Part") then
		return tostring(p.Shape.Name)
	end
	return "Block"
end
local function partsOf(model)
	local origin = model.PrimaryPart.CFrame
	local out = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.99 then
			local rel = origin:Inverse() * p.CFrame
			table.insert(out, {
				name = p.Name,
				size = { p.Size.X, p.Size.Y, p.Size.Z },
				cf = { rel:GetComponents() },
				color = { math.floor(p.Color.R * 255 + 0.5), math.floor(p.Color.G * 255 + 0.5), math.floor(p.Color.B * 255 + 0.5) },
				material = p.Material.Name,
				shape = shapeOf(p),
				transparency = p.Transparency,
			})
		end
	end
	return out
end

local models = {}
local function addKind(kind: string, label: string?, extra: any?)
	local model = Monsters.build(kind)
	local d = Monsters.DEFS[kind]
	local row = { id = kind, kind = kind, name = label or d.name, family = d.family, rank = d.rank, gait = d.gait, parts = partsOf(model) }
	for k, v in extra or {} do
		row[k] = v
	end
	table.insert(models, row)
end

if what == "kinds" then
	for _, kind in Monsters.ORDER do
		addKind(kind)
	end
elseif BossLooks and (what == "bosses" or string.sub(what, 1, 4) == "ids=") then
	local ids = if what == "bosses" then BossLooks.ids() else string.split(string.sub(what, 5), ",")
	for _, id in ids do
		local info = BossLooks.info(id)
		if info then
			local model = Monsters.build(info.kind)
			local added = 0
			if not plain then
				added = BossLooks.apply(model, id, { rank = info.rank, force = true })
			end
			table.insert(models, { id = id, kind = info.kind, name = info.name, group = info.group, rank = info.rank, gait = Monsters.DEFS[info.kind].gait, added = added, parts = partsOf(model) })
		end
	end
else
	error("what? kinds | bosses | ids=a,b (BossLooks loaded: " .. tostring(okLooks) .. ")")
end

if not fs.isDir("tools/vfx/shots") then
	fs.writeDir("tools/vfx/shots")
end
local path = outPath or ("tools/vfx/shots/" .. (if string.sub(what, 1, 4) == "ids=" then "ids" else what) .. (if plain then "_plain" else "") .. ".json")
fs.writeFile(path, serde.encode("json", { models = models }, false))
print(string.format("wrote %s: %d models", path, #models))
