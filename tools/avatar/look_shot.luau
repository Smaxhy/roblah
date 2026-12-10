--[[
	LOOK SHOT: R6 looks up close, each from the front, three-quarters and the side (the face, the
	clothes' layers, what clips). Builds real rigs with Hunter/R6Rig on @lune/roblox instances and
	writes a gui-snapshot/1 dump with each part's SpecialMesh (balls, heads, discs), so a face drawn
	as parts shows.
		lune run tools/avatar/look_shot.luau -- <set> [out.json]
		node tools/gui_render/shoot.js --dump out.json --png out.png --bg none --no-topbar
	Sets: faces (every expression, eye colour and glow), tops, bottoms, shoes, sets (every class's
	rank sets E..S), one (a single look from LOOK_JSON=...), or a path to a JSON list of
	{ label, look, rank?, class?, civilian? } or { label, parts } (tools/ui/look_flow PAIR_OUT=dir).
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
local Looks = Loader.require(shared.Hunter.Looks)
local R6Rig = Loader.require(shared.Hunter.R6Rig)

local function num(x: number): number
	if x ~= x or x == math.huge or x == -math.huge then
		return 0
	end
	return math.floor(x * 1000 + 0.5) / 1000
end
local function byte(x: number): number
	return math.clamp(math.floor(x * 255 + 0.5), 0, 255)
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
	return { byte(c.R), byte(c.G), byte(c.B) }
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
local setName = args[1] or "faces"
local outName = args[2] or ("/tmp/look_shot_" .. setName .. ".json")

local BASE = { skin = "light", hair = 0, hairDye = "jet", top = "tee", topColor = "charcoal", bottom = "jeans", bottomColor = "navy", shoes = "sneakers", face = "calm", eyes = "brown" }
local function with(extra: any): any
	local l = table.clone(BASE)
	for k, v in extra do
		l[k] = v
	end
	return l
end

local cells = {}
local mode = "full"
if setName == "faces" then
	mode = "face"
	for _, f in Looks.FACE do
		table.insert(cells, { label = "FACE " .. f.name, look = with({ face = f.id }) })
	end
	for _, e in Looks.EYES do
		table.insert(cells, { label = "EYES " .. e.name, look = with({ eyes = e.id, face = "smile" }) })
	end
	for _, g in Looks.EYE_GLOW do
		if g.id ~= "none" then
			table.insert(cells, { label = "GLOW " .. g.name, look = with({ eyeGlow = g.id, face = "focused" }) })
		end
	end
	for _, m in Looks.MARKS do
		if m.id ~= "none" then
			table.insert(cells, { label = "MARK " .. m.name, look = with({ marks = m.id }) })
		end
	end
	for _, b in Looks.BROWS do
		table.insert(cells, { label = "BROWS " .. b.name, look = with({ brows = b.id, face = "stern" }) })
	end
elseif setName == "tops" then
	local colors = { "navy", "crimson", "forest", "shadow", "white", "brown", "slate", "garnet" }
	for i, t in Looks.TOPS do
		table.insert(cells, { label = t.name, look = with({ top = t.id, topColor = colors[(i - 1) % #colors + 1], trim = "gold" }) })
	end
elseif setName == "bottoms" then
	for _, b in Looks.BOTTOMS do
		table.insert(cells, { label = b.name, look = with({ bottom = b.id, bottomColor = "brown" }) })
	end
elseif setName == "shoes" then
	for _, s in Looks.SHOES do
		table.insert(cells, { label = s.name, look = with({ shoes = s.id }) })
	end
elseif setName == "sets" then
	for _, g in Looks.GEAR_SETS do
		table.insert(cells, { label = g.cls .. " " .. g.rank .. " " .. g.name, look = Looks.wearSet(with({}), g), rank = ({ E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 })[g.rank], class = g.cls })
	end
elseif setName == "one" then
	local raw = process.env.LOOK_JSON
	table.insert(cells, { label = "look", look = if raw then serde.decode("json", raw) else Looks.DEFAULT })
else
	for _, c in serde.decode("json", fs.readFile(setName)) do
		table.insert(cells, c)
	end
end

local VIEWS = if mode == "face" then { { "front", 0 }, { "3/4", -35 } } else { { "front", 0 }, { "3/4", -35 }, { "side", -90 }, { "back", 180 } }
local cw, ch = if mode == "face" then 200 else 210, if mode == "face" then 200 else 340
local perRow = math.max(1, math.floor(1600 / (cw * #VIEWS + 12)))
local W = perRow * (cw * #VIEWS + 12) + 12
local rows = math.ceil(#cells / perRow)
local H = rows * (ch + 22) + 12

local partsTotal, built = 0, 0
local guiNodes = {}
local function label(text: string, x: number, y: number, w: number)
	table.insert(guiNodes, { class = "TextLabel", name = "Label", props = {
		Position = udim2(roblox.UDim2.fromOffset(x, y)), Size = udim2(roblox.UDim2.fromOffset(w, 16)), BackgroundTransparency = 1,
		Text = text, TextSize = 11, TextColor3 = { 210, 210, 220 }, TextXAlignment = "Left", TextTruncate = "AtEnd",
		FontFace = { family = "rbxasset://fonts/families/GothamSSm.json", weight = "Medium", style = "Normal" },
	} })
end
for i, c in cells do
	local r, k = (i - 1) // perRow, (i - 1) % perRow
	local x0, y0 = 12 + k * (cw * #VIEWS + 12), 12 + r * (ch + 22)
	label(c.label, x0, y0, cw * #VIEWS)
	local ok, model
	if c.parts then
		-- (a figure saved from a run, tools/ui/look_flow PAIR_OUT: stood up at the origin, facing the camera)
		ok, model = pcall(function()
			local m = I.new("Model")
			local low = math.huge
			for _, p in c.parts do
				local part = I.new("Part")
				part.Shape = roblox.Enum.PartType[p.shape] or roblox.Enum.PartType.Block
				part.Size = roblox.Vector3.new(p.size[1], p.size[2], p.size[3])
				part.CFrame = roblox.CFrame.new(table.unpack(p.cf))
				part.Color = roblox.Color3.new(p.color[1], p.color[2], p.color[3])
				part.Material = roblox.Enum.Material[p.material] or roblox.Enum.Material.Plastic
				part.Transparency = p.transparency
				if p.mesh then
					local sm = I.new("SpecialMesh")
					sm.MeshType = roblox.Enum.MeshType[p.mesh[1]]
					sm.Scale = roblox.Vector3.new(p.mesh[2], p.mesh[3], p.mesh[4])
					sm.Offset = roblox.Vector3.new(p.mesh[5], p.mesh[6], p.mesh[7])
					sm.Parent = part
				end
				part.Parent = m
				low = math.min(low, part.CFrame.Position.Y - part.Size.Y / 2)
			end
			for _, d in m:GetChildren() do
				d.CFrame = roblox.CFrame.new(0, -low, 0) * d.CFrame
			end
			return m
		end)
	else
		ok, model = pcall(R6Rig.build, c.look, { name = "Shot", rank = c.rank, class = c.class, civilian = c.civilian })
	end
	if not ok then
		print("FAILED " .. c.label .. ": " .. tostring(model))
		continue
	end
	built += 1
	for v, view in VIEWS do
		local parts = {}
		local turn = roblox.CFrame.Angles(0, math.rad(view[2]), 0)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				local sm = d:FindFirstChildOfClass("SpecialMesh")
				table.insert(parts, {
					class = d.ClassName,
					shape = if d:IsA("Part") then d.Shape.Name else "Block",
					mesh = if sm then { type = sm.MeshType.Name, scale = v3(sm.Scale), offset = v3(sm.Offset) } else nil,
					size = v3(d.Size),
					cframe = cf(turn * d.CFrame),
					color = col(d.Color),
					material = d.Material.Name,
					transparency = num(d.Transparency),
				})
			end
		end
		if v == 1 then
			partsTotal += #parts
		end
		local target = if mode == "face" then roblox.Vector3.new(0, 4.62, 0) else roblox.Vector3.new(0, 2.9, 0)
		local dist = if mode == "face" then 4.2 else 15
		local camCF = roblox.CFrame.new(target + roblox.Vector3.new(0, if mode == "face" then 0.05 else 0.8, -dist)) * roblox.CFrame.Angles(0, math.pi, 0)
		table.insert(guiNodes, { class = "ViewportFrame", name = "View", props = {
			Position = udim2(roblox.UDim2.fromOffset(x0 + (v - 1) * cw, y0 + 18)), Size = udim2(roblox.UDim2.fromOffset(cw - 4, ch)),
			BackgroundColor3 = { 24, 28, 42 }, BackgroundTransparency = 0, Ambient = { 150, 146, 152 }, LightColor = { 255, 240, 222 }, LightDirection = { 0.45, -0.9, 0.85 },
		}, viewport = { camera = { cframe = cf(camCF), fov = 30 }, parts = parts } })
	end
	model:Destroy()
end
local dump = {
	format = "gui-snapshot/1", state = "look_shot", note = setName, device = "sheet", screen = { W, H }, inset = 0, defaults = {},
	guis = { { class = "ScreenGui", name = "Sheet", props = {}, children = { { class = "Frame", name = "Back", props = { Size = { 1, 0, 1, 0 }, BackgroundColor3 = { 14, 16, 24 } }, children = guiNodes } } } },
}
fs.writeFile(outName, serde.encode("json", dump, false))
print(string.format("wrote %s: %d looks, %.0f parts each (%dx%d)", outName, built, partsTotal / math.max(built, 1), W, H))
