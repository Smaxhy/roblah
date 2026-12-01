--[[
	A CONTACT SHEET OF BITLEVELING'S BANNER ART (src/client/HunterScenes.luau).

	Draws the scenes with the real module on @lune/roblox instances, in a grid inside a ScreenGui,
	and writes the grid as a gui-snapshot/1 dump that tools/gui_render draws:

		lune run tools/scene_art/hunter_sheet.luau -- [options]
		node tools/gui_render/shoot.js --dump tools/scene_art/shots/hunter_sheet.json \
			--png tools/scene_art/shots/hunter_sheet.png --bg none --no-topbar

		--size 690x128      the banner's size (690x128 is a desktop card's, 360x128 a phone's)
		--cols 2            banners in a row
		--scenes a,b        only these scene ids (prefixes work); default: every scene
		--seeds 1,2,3       one banner per seed
		--opts rank=4,state=break,place=station,kind=red     what an incident card would pass
		--each rank|state|place     one banner per rank (E to S), state or place type
		--name sheet        the dump is tools/scene_art/shots/hunter_<name>.json
		--plain             no labels, no gaps (for docs)
		--count             print each scene's instance counts and stop
]]

local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")

local args = {}
do
	local list = process.args
	local i = 1
	while i <= #list do
		local a = list[i]
		if string.sub(a, 1, 2) == "--" then
			local key = string.sub(a, 3)
			local value = list[i + 1]
			if value == nil or string.sub(value, 1, 2) == "--" then
				args[key] = true
			else
				args[key] = value
				i += 1
			end
		end
		i += 1
	end
end

Loader.globals = {
	game = {
		GetService = function(_, name)
			assert(name == "RunService", name)
			return { Heartbeat = { Connect = function()
				return { Disconnect = function() end }
			end } }
		end,
	},
	Instance = roblox.Instance,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	Vector2 = roblox.Vector2,
	Color3 = roblox.Color3,
	ColorSequence = roblox.ColorSequence,
	ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	Enum = roblox.Enum,
	Font = roblox.Font,
}
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Theme = Loader.require(client.UI.Theme)
Theme.apply({ style = "hunter" })
local HunterScenes = Loader.require(client.HunterScenes)

local function split(s: any): { string }
	local out = {}
	if type(s) == "string" then
		for part in string.gmatch(s, "[^,%s]+") do
			table.insert(out, part)
		end
	end
	return out
end

local bw, bh = 690, 128
if type(args.size) == "string" then
	local w, h = string.match(args.size, "^(%d+)x(%d+)$")
	bw, bh = tonumber(w) or bw, tonumber(h) or bh
end
local cols = tonumber(args.cols) or (if bw > 500 then 2 else 4)
local seeds = {}
for _, s in split(args.seeds) do
	table.insert(seeds, tonumber(s) or 1)
end
if #seeds == 0 then
	seeds = { 1 }
end
local baseOpts = {}
for _, kv in split(args.opts) do
	local k, v = string.match(kv, "^(%w+)=(.+)$")
	if k then
		baseOpts[k] = tonumber(v) or v
	end
end
local wanted = split(args.scenes)
local ids = {}
for _, id in HunterScenes.scenes do
	local ok = #wanted == 0
	for _, w in wanted do
		if id == w or string.sub(id, 1, #w) == w then
			ok = true
		end
	end
	if ok then
		table.insert(ids, id)
	end
end

-- what to draw: { id, seed, opts, label }
local cells = {}
local EACH = {
	rank = { { "rank", 1 }, { "rank", 2 }, { "rank", 3 }, { "rank", 4 }, { "rank", 5 }, { "rank", 6 } },
	state = { { "state", "open" }, { "state", "raid" }, { "state", "break" } },
	kind = { { "kind", "gate" }, { "kind", "red" }, { "kind", "double" } },
	place = {},
}
for _, p in HunterScenes.placeTypes or {} do
	table.insert(EACH.place, { "place", p })
end
for _, id in ids do
	for _, seed in seeds do
		local variants = if type(args.each) == "string" and EACH[args.each] then EACH[args.each] else { false }
		for _, v in variants do
			local opts = table.clone(baseOpts)
			local label = id .. "  ·  seed " .. tostring(seed)
			if v then
				opts[v[1]] = v[2]
				label ..= "  ·  " .. v[1] .. " " .. tostring(v[2])
			end
			for k, val in baseOpts do
				label ..= "  ·  " .. k .. " " .. tostring(val)
			end
			table.insert(cells, { id = id, seed = seed, opts = opts, label = label })
		end
	end
end

local function countOf(frame): (number, number)
	local all, guis = 1, 1
	for _, d in frame:GetDescendants() do
		all += 1
		if d:IsA("GuiObject") then
			guis += 1
		end
	end
	return all, guis
end

if args.count then
	print(string.format("%-22s %9s %9s", "scene", "instances", "GuiObjects"))
	for _, id in ids do
		local most, mostGui = 0, 0
		for seed = 1, 12 do
			local holder = roblox.Instance.new("Frame")
			local f = HunterScenes.draw(holder, id, seed, baseOpts)
			local all, guis = countOf(f)
			most, mostGui = math.max(most, all), math.max(mostGui, guis)
		end
		print(string.format("%-22s %9d %9d", id, most, mostGui))
	end
	return
end

local plain = args.plain == true
local gap, label = if plain then 0 else 14, if plain then 0 else 20
local rows = math.ceil(#cells / cols)
local W, H = gap + cols * (bw + gap), gap + rows * (bh + label + gap)

local gui = roblox.Instance.new("ScreenGui")
gui.Name = "HunterSceneSheet"
gui.ZIndexBehavior = roblox.Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = true
local back = roblox.Instance.new("Frame")
back.Size = roblox.UDim2.fromScale(1, 1)
back.BackgroundColor3 = roblox.Color3.fromRGB(8, 11, 22)
back.BorderSizePixel = 0
back.Parent = gui
local total = 0
for i, cell in cells do
	local c, r = (i - 1) % cols, (i - 1) // cols
	local x, y = gap + c * (bw + gap), gap + r * (bh + label + gap)
	local holder = roblox.Instance.new("Frame")
	holder.Name = cell.id
	holder.Position = roblox.UDim2.fromOffset(x, y + label)
	holder.Size = roblox.UDim2.fromOffset(bw, bh)
	holder.BackgroundColor3 = roblox.Color3.fromRGB(16, 22, 40)
	holder.BorderSizePixel = 0
	holder.ClipsDescendants = true
	holder.Parent = back
	local ok, drawn = pcall(HunterScenes.draw, holder, cell.id, cell.seed, cell.opts)
	local note = ""
	if ok then
		local all, guis = countOf(drawn)
		total += all
		note = string.format("   (%d instances, %d GuiObjects)", all, guis)
	else
		note = "   FAILED: " .. tostring(drawn)
		print(cell.id .. ": " .. tostring(drawn))
	end
	if not plain then
		local t = roblox.Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position = roblox.UDim2.fromOffset(x, y)
		t.Size = roblox.UDim2.fromOffset(bw, label - 4)
		t.Text = cell.label .. note
		t.TextXAlignment = roblox.Enum.TextXAlignment.Left
		t.TextColor3 = roblox.Color3.fromRGB(152, 162, 188)
		t.TextSize = 12
		t.FontFace = roblox.Font.new("rbxasset://fonts/families/GothamSSm.json", roblox.Enum.FontWeight.Medium)
		t.Parent = back
	end
end

-- ── the dump (gui-snapshot/1, as tools/ui/rig.luau writes it) ──
local function num(x: number): number
	if x ~= x or x == math.huge or x == -math.huge then
		return 0
	end
	return math.floor(x * 10000 + 0.5) / 10000
end
local function byte(x: number): number
	return math.clamp(math.floor(x * 255 + 0.5), 0, 255)
end
local ENCODE = {
	number = num,
	string = function(v)
		return v
	end,
	boolean = function(v)
		return v
	end,
	UDim2 = function(v)
		return { num(v.X.Scale), num(v.X.Offset), num(v.Y.Scale), num(v.Y.Offset) }
	end,
	UDim = function(v)
		return { num(v.Scale), num(v.Offset) }
	end,
	Vector2 = function(v)
		return { num(v.X), num(v.Y) }
	end,
	Color3 = function(c)
		return { byte(c.R), byte(c.G), byte(c.B) }
	end,
	EnumItem = function(e)
		return e.Name
	end,
	Font = function(f)
		return { family = f.Family, weight = f.Weight.Name, style = f.Style.Name }
	end,
	ColorSequence = function(s)
		local out = {}
		for _, k in s.Keypoints do
			table.insert(out, { num(k.Time), byte(k.Value.R), byte(k.Value.G), byte(k.Value.B) })
		end
		return out
	end,
	NumberSequence = function(s)
		local out = {}
		for _, k in s.Keypoints do
			table.insert(out, { num(k.Time), num(k.Value), num(k.Envelope) })
		end
		return out
	end,
}
local GUI = { "Visible", "Size", "Position", "AnchorPoint", "Rotation", "ZIndex", "BackgroundColor3", "BackgroundTransparency", "BorderSizePixel", "ClipsDescendants", "SizeConstraint" }
local TEXT = { "Text", "FontFace", "TextSize", "TextScaled", "TextWrapped", "TextColor3", "TextTransparency", "TextXAlignment", "TextYAlignment", "LineHeight" }
local MODS = {
	UICorner = { "CornerRadius" },
	UIStroke = { "Color", "Thickness", "Transparency", "ApplyStrokeMode" },
	UIGradient = { "Color", "Transparency", "Rotation", "Offset" },
}
local SCREEN = { "Enabled", "DisplayOrder", "IgnoreGuiInset", "ZIndexBehavior" }
local function propsFor(real)
	if MODS[real.ClassName] then
		return MODS[real.ClassName]
	elseif real:IsA("LayerCollector") then
		return SCREEN
	end
	local list = table.clone(GUI)
	if real:IsA("TextLabel") then
		for _, k in TEXT do
			table.insert(list, k)
		end
	end
	return list
end
local function readAll(real)
	local out = {}
	for _, key in propsFor(real) do
		local ok, v = pcall(function()
			return real[key]
		end)
		if ok and v ~= nil then
			local e = ENCODE[typeof(v)]
			if e then
				out[key] = e(v)
			end
		end
	end
	return out
end
local defaults = {}
local count = 0
local function node(real)
	count += 1
	if defaults[real.ClassName] == nil then
		defaults[real.ClassName] = readAll(roblox.Instance.new(real.ClassName))
	end
	local out = { class = real.ClassName, name = real.Name, props = readAll(real) }
	if not MODS[real.ClassName] then
		local kids = {}
		for _, c in real:GetChildren() do
			table.insert(kids, node(c))
		end
		if #kids > 0 then
			out.children = kids
		end
	end
	return out
end
local dump = {
	format = "gui-snapshot/1",
	state = "hunter-scenes",
	note = "BitLeveling's banner art (HunterScenes.luau), built as Roblox Frames",
	device = "sheet",
	screen = { W, H },
	inset = 0,
	defaults = defaults,
	guis = { node(gui) },
}
fs.writeDir("tools/scene_art/shots")
local path = "tools/scene_art/shots/hunter_" .. (if type(args.name) == "string" then args.name else "sheet") .. ".json"
fs.writeFile(path, serde.encode("json", dump, false))
print(string.format("wrote %s (%d banners, %d instances in them, %dx%d)", path, #cells, total, W, H))
