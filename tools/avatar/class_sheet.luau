--[[
	CLASS SETS: each class's gear at a few ranks, front, side and back, on the real R6 rig
	(Hunter/R6Rig with the class and the rank, as the city builds a Hunter), as parts (no kit).
	For judging the outfits' shapes, layers and colours before Studio.
		lune run tools/avatar/class_sheet.luau -- [ranks e.g. 1,4,6] [out.json] [styles e.g. 1,2,3] [classes e.g. fighter,mage] [dist]
		node tools/gui_render/shoot.js --dump out.json --png out.png --bg none --no-topbar
	Each class has a few sets at each rank (Looks.gearSets): styles picks which (a row each);
	dist is how far the camera stands (20 shows the whole figure small; 14 a closer look).
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local I = roblox.Instance

Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, Vector2 = roblox.Vector2, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Looks = Loader.require(shared.Hunter.Looks)

local function num(x: number): number
	if x ~= x or x == math.huge or x == -math.huge then
		return 0
	end
	return math.floor(x * 1000 + 0.5) / 1000
end
local function v3(v)
	return { num(v.X), num(v.Y), num(v.Z) }
end
local function cf(c)
	local out = {}
	for _, v in { c:GetComponents() } do
		table.insert(out, math.floor(v * 100000 + 0.5) / 100000)
	end
	return out
end
local function col(c)
	return { math.clamp(math.floor(c.R * 255 + 0.5), 0, 255), math.clamp(math.floor(c.G * 255 + 0.5), 0, 255), math.clamp(math.floor(c.B * 255 + 0.5), 0, 255) }
end
local function udim2(v)
	return { num(v.X.Scale), num(v.X.Offset), num(v.Y.Scale), num(v.Y.Offset) }
end

local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local ranks = {}
for _, r in string.split(args[1] or "1,4,6", ",") do
	table.insert(ranks, tonumber(r) or 1)
end
local outName = args[2] or "class_sheet.json"
local styles = {}
for _, st in string.split(args[3] or "1", ",") do
	table.insert(styles, tonumber(st) or 1)
end
local onlyClass: { [string]: boolean }? = nil
if args[4] and args[4] ~= "all" then
	onlyClass = {}
	for _, c in string.split(args[4], ",") do
		(onlyClass :: any)[c] = true
	end
end
local DIST = tonumber(args[5]) or 20
local LETTER = { "E", "D", "C", "B", "A", "S" }
local BASE = { skin = "light", hair = 0, hairDye = "jet", face = "calm", eyes = "brown" }

local VIEWS = { { "front", 0 }, { "side", -90 }, { "back", 180 } }
local cw, chh = 150, 230
local cells = {}
for _, cls in Looks.CLASSES do
	if onlyClass and not onlyClass[cls.id] then
		continue
	end
	for _, st in styles do
		for _, r in ranks do
			local g = if Looks.gearSet then Looks.gearSet(cls.id, r, st) else nil
			local name = if g and #styles > 1 then " · " .. g.name else ""
			table.insert(cells, { label = cls.id .. " · " .. (LETTER[r] or tostring(r)) .. name, class = cls.id, rank = r, set = g })
		end
	end
end
local perRow = #ranks
local W = perRow * (cw * #VIEWS + 10) + 10
local rows = math.ceil(#cells / perRow)
local H = rows * (chh + 20) + 10
local guiNodes = {}
for i, c in cells do
	local r, k = (i - 1) // perRow, (i - 1) % perRow
	local x0, y0 = 10 + k * (cw * #VIEWS + 10), 10 + r * (chh + 20)
	table.insert(guiNodes, { class = "TextLabel", name = "Label", props = {
		Position = udim2(roblox.UDim2.fromOffset(x0, y0)), Size = udim2(roblox.UDim2.fromOffset(cw * #VIEWS, 16)), BackgroundTransparency = 1,
		Text = c.label, TextSize = 11, TextColor3 = { 210, 210, 220 }, TextXAlignment = "Left",
		FontFace = { family = "rbxasset://fonts/families/GothamSSm.json", weight = "Medium", style = "Normal" },
	} })
	local look = table.clone(BASE)
	look.gear = "rank"
	if c.set then
		look = Looks.wearSet(look, c.set)
	end
	local ok, model = pcall(R6Rig.build, look, { name = "Class", class = c.class, rank = c.rank, weapon = false, npc = true })
	if not ok then
		print("FAILED " .. c.label .. ": " .. tostring(model))
		continue
	end
	for v, view in VIEWS do
		local parts = {}
		local turn = roblox.CFrame.Angles(0, math.rad(view[2]), 0)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				local sm = d:FindFirstChildOfClass("SpecialMesh")
				table.insert(parts, {
					class = d.ClassName, shape = if d:IsA("Part") then d.Shape.Name else "Block",
					mesh = if sm then { type = sm.MeshType.Name, scale = v3(sm.Scale), offset = v3(sm.Offset) } else nil,
					size = v3(d.Size), cframe = cf(turn * d.CFrame), color = col(d.Color), material = d.Material.Name, transparency = num(d.Transparency),
				})
			end
		end
		local target = roblox.Vector3.new(0, 3.0, 0)
		local camCF = roblox.CFrame.new(target + roblox.Vector3.new(0, 0.8, -DIST)) * roblox.CFrame.Angles(0, math.pi, 0)
		table.insert(guiNodes, { class = "ViewportFrame", name = "View", props = {
			Position = udim2(roblox.UDim2.fromOffset(x0 + (v - 1) * cw, y0 + 18)), Size = udim2(roblox.UDim2.fromOffset(cw - 4, chh)),
			BackgroundColor3 = { 24, 28, 42 }, BackgroundTransparency = 0, Ambient = { 150, 146, 152 }, LightColor = { 255, 240, 222 }, LightDirection = { 0.45, -0.9, 0.85 },
		}, viewport = { camera = { cframe = cf(camCF), fov = 30 }, parts = parts } })
	end
	model:Destroy()
end
local dump = {
	format = "gui-snapshot/1", state = "class_sheet", note = table.concat(ranks, ","), device = "sheet", screen = { W, H }, inset = 0, defaults = {},
	guis = { { class = "ScreenGui", name = "Sheet", props = {}, children = { { class = "Frame", name = "Back", props = { Size = { 1, 0, 1, 0 }, BackgroundColor3 = { 14, 16, 24 } }, children = guiNodes } } } },
}
fs.writeFile(outName, serde.encode("json", dump, false))
print(string.format("wrote %s: %d cells (%dx%d)", outName, #cells, W, H))
