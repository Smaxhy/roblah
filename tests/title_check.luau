--[[
	THE TITLE SCREEN AND MAIN MENU (client/UI/TitleMenu), CHECKED ON REAL ROBLOX INSTANCE TYPES.
		lune run tests/title_check              (add -- shot to also write tools/ui/shots/title.json
		                                         and menu.json for tools/gui_render/shoot.js)
	  1. the title builds: the 3D scene (a Gate, three Hunters in class gear, drifting mana), the
	     logo (the owner's title opens straight on the menu: no PLAY to press)
	  2. the menu: CONTINUE (with a life), NEW LIFE, CREATE, SLOTS, HUB (walk the city), and
	     SETTINGS, ENDINGS, LEGACY, INTRO, with your Hunter on a podium
	  3. NEW LIFE: a card per world (difficulty); the one you pick and the mode (solo, with
	     friends) are what CREATE MY CHARACTER starts
	  4. every other button calls what it says (character, slots, the city, settings...)
	  5. coming back to the menu (direct) skips the title
	  0. (first) the loading screen (client/UI/LoadingScreen): drawn art (no images), the bar that
	     follows its steps, the kit's step, START NOW, short tips, and it goes once it's done
]]

local roblox = require("@lune/roblox")
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Loader = require("./loader")
local I = roblox.Instance

local failures = 0
local function check(ok, msg)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end
roblox.implementMethod("Model", "GetPivot", function(self)
	local pp = self.PrimaryPart
	return if pp then pp.CFrame else roblox.CFrame.new()
end)
roblox.implementMethod("Model", "PivotTo", function(self, cf)
	local pivot = self:GetPivot()
	local delta = cf * pivot:Inverse()
	for _, d in self:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = delta * d.CFrame
		end
	end
end)
roblox.implementMethod("WorldModel", "BulkMoveTo", function(_, parts, cfs)
	for i, p in parts do
		p.CFrame = cfs[i]
	end
end)
roblox.implementMethod("ParticleEmitter", "Emit", function() end)

-- buttons' events: recorded, so the test can press them (keyed by a tag on the instance:
-- lune hands back a new userdata for the same instance on every lookup)
local handlers = {}
local function unwrap(x)
	return x
end
for _, cls in { "TextButton", "ImageButton" } do
	for _, ev in { "Activated", "MouseEnter", "MouseLeave", "MouseButton1Click" } do
		roblox.implementProperty(cls, ev, function(self)
			return { Connect = function(_, fn)
				local tag = self:GetAttribute("_h")
				if not tag then
					tag = tostring(math.random(1, 1e9))
					self:SetAttribute("_h", tag)
				end
				handlers[tag] = handlers[tag] or {}
				table.insert(handlers[tag], { event = ev, fn = fn })
				return { Disconnect = function() end }
			end }
		end)
	end
end
local function wrap(x)
	return x
end
local function press(btn)
	local n = 0
	for _, h in handlers[btn:GetAttribute("_h") or ""] or {} do
		if h.event == "Activated" then
			h.fn()
			n += 1
		end
	end
	return n
end
local function findButton(root, text)
	for _, d in root:GetDescendants() do
		if d:IsA("TextButton") and string.find(d.Text, text, 1, true) then
			return d
		end
		if d:IsA("TextButton") then
			for _, l in d:GetDescendants() do
				if l:IsA("TextLabel") and string.find(l.Text, text, 1, true) then
					return d
				end
			end
		end
	end
	return nil
end

local renderFns = {}
local signal = function(list)
	return { Connect = function(_, fn)
		table.insert(list, fn)
		return { Disconnect = function() end }
	end }
end
local RandomStub = { new = function(seed)
	local s = seed or 1
	local function nxt()
		s = (s * 1103515245 + 12345) % 2147483648
		return s / 2147483648
	end
	return {
		NextInteger = function(_, a, b)
			return a + math.floor(nxt() * (b - a + 1))
		end,
		NextNumber = function(_, a, b)
			return (a or 0) + nxt() * ((b or 1) - (a or 0))
		end,
	}
end }
local services = {
	RunService = { RenderStepped = signal(renderFns), Heartbeat = signal({}) },
	TweenService = { Create = function(_, obj, _info, goal)
		return { Play = function()
			for k, v in goal do
				pcall(function()
					unwrap(obj)[k] = unwrap(v)
				end)
			end
		end, Cancel = function() end, Completed = signal({}) }
	end },
	UserInputService = { InputBegan = signal({}) },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = roblox.CFrame,
	Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(t)
		return { Time = t }
	end },
	Random = RandomStub,
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function(_, f, ...)
		f(...)
	end, wait = function() end },
	game = { GetService = function(_, name)
		return services[name] or { WaitForChild = function()
			return shared
		end }
	end },
}
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local watch = require("./r6_watch")(R6Rig)
local Looks = Loader.require(shared.Hunter.Looks)
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local GateVfx = Loader.require(client.GateVfx)
local TitleMenu = Loader.require(client.UI.TitleMenu)
local LoadingScreen = Loader.require(client.UI.LoadingScreen)

-- the gui-snapshot writer (the same as tools/avatar/r6_sheet.luau's)
local defaults = {}
-- ── the dump (gui-snapshot/1, as tests/gui_snapshot.luau writes it) ──
local function num(x: number): number
	if x ~= x or x == math.huge or x == -math.huge then
		return 0
	end
	return math.floor(x * 1000 + 0.5) / 1000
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
	Vector3 = function(v)
		return { num(v.X), num(v.Y), num(v.Z) }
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
	CFrame = function(cf)
		local out = {}
		for _, v in { cf:GetComponents() } do
			table.insert(out, math.floor(v * 100000 + 0.5) / 100000)
		end
		return out
	end,
}
local GUI = { "Visible", "Size", "Position", "AnchorPoint", "AutomaticSize", "Rotation", "ZIndex", "LayoutOrder", "BackgroundColor3", "BackgroundTransparency", "BorderSizePixel", "ClipsDescendants", "SizeConstraint",
	"CanvasSize", "CanvasPosition", "AutomaticCanvasSize", "ScrollingDirection", "ScrollBarThickness" }
local TEXT = { "Text", "FontFace", "TextSize", "TextScaled", "TextWrapped", "TextColor3", "TextTransparency", "TextXAlignment", "TextYAlignment", "TextTruncate", "TextStrokeColor3", "TextStrokeTransparency" }
local VIEWPORT = { "Ambient", "LightColor", "LightDirection", "ImageColor3", "ImageTransparency" }
local MODS = {
	UICorner = { "CornerRadius" },
	UIStroke = { "Color", "Thickness", "Transparency", "ApplyStrokeMode" },
	UIGradient = { "Color", "Transparency", "Rotation", "Offset", "Enabled" },
	UIPadding = { "PaddingTop", "PaddingRight", "PaddingBottom", "PaddingLeft" },
	UIListLayout = { "Padding", "FillDirection", "HorizontalAlignment", "VerticalAlignment", "SortOrder" },
	UIGridLayout = { "CellSize", "CellPadding", "FillDirection", "HorizontalAlignment", "VerticalAlignment", "SortOrder" },
}
local SCREEN = { "Enabled", "DisplayOrder", "IgnoreGuiInset", "ZIndexBehavior" }
local function propsFor(real)
	if MODS[real.ClassName] then
		return MODS[real.ClassName]
	elseif real:IsA("LayerCollector") then
		return SCREEN
	end
	local list = table.clone(GUI)
	if real:IsA("TextLabel") or real:IsA("TextButton") or real:IsA("TextBox") then
		for _, k in TEXT do
			table.insert(list, k)
		end
	elseif real:IsA("ViewportFrame") then
		for _, k in VIEWPORT do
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
local function viewportOf(vp)
	local parts = {}
	for _, d in vp:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, {
				class = d.ClassName,
				shape = if d:IsA("Part") then d.Shape.Name else "Block",
				size = ENCODE.Vector3(d.Size),
				cframe = ENCODE.CFrame(d.CFrame),
				color = ENCODE.Color3(d.Color),
				material = d.Material.Name,
				transparency = num(d.Transparency),
			})
		end
	end
	local cam = vp:FindFirstChildOfClass("Camera")
	return { camera = cam and { cframe = ENCODE.CFrame(cam.CFrame), fov = num(cam.FieldOfView) }, parts = parts }
end


local function node(real)
	if defaults[real.ClassName] == nil then
		defaults[real.ClassName] = readAll(I.new(real.ClassName))
	end
	local out = { class = real.ClassName, name = real.Name, props = readAll(real) }
	if real:IsA("ViewportFrame") then
		out.viewport = viewportOf(real)
	elseif not MODS[real.ClassName] then
		local kids = {}
		for _, child in real:GetChildren() do
			if child:IsA("GuiObject") or MODS[child.ClassName] then
				table.insert(kids, node(child))
			end
		end
		if #kids > 0 then
			out.children = kids
		end
	end
	return out
end

-- ── 0. the loading screen ──
do
	local holder = I.new("ScreenGui")
	local okL, ls = pcall(LoadingScreen.show, holder, { narrow = false })
	check(okL, "the loading screen builds" .. (if okL then "" else ": " .. tostring(ls)))
	local gui = holder:FindFirstChild("BitLevelingLoading")
	local function count(name)
		local n = 0
		for _, d in (gui and gui:GetDescendants()) or {} do
			if d.Name == name then
				n += 1
			end
		end
		return n
	end
	local images = 0
	for _, d in (gui and gui:GetDescendants()) or {} do
		if d:IsA("ImageLabel") or d:IsA("ImageButton") or d:IsA("ViewportFrame") then
			images += 1
		end
	end
	local logo = gui and gui:FindFirstChild("Logo", true)
	check(gui ~= nil and logo ~= nil and logo.Text == "BITLEVELING" and count("Swirl") >= 40 and count("Building") >= 20 and gui:FindFirstChild("Hunter", true) ~= nil and images == 0,
		string.format("it's drawn from frames: a skyline (%d), one Gate turning (%d strokes), a Hunter, BITLEVELING (no images: %d)", count("Building"), count("Swirl"), images))
	local hunter = gui and gui:FindFirstChild("Hunter", true)
	local head = hunter and hunter:FindFirstChild("Head")
	check(head ~= nil and head:FindFirstChildOfClass("UICorner") ~= nil and hunter:FindFirstChild("Hand") == nil and hunter:FindFirstChild("HandL") == nil, "the Hunter is blocky with a round head and no hands")
	local long = 0
	for _, tip in LoadingScreen.TIPS do
		if #tip > 66 then
			long += 1
		end
	end
	local tipWords = gui and gui:FindFirstChild("Words", true)
	check(#LoadingScreen.TIPS >= 8 and long == 0 and tipWords ~= nil and table.find(LoadingScreen.TIPS, tipWords.Text) ~= nil, string.format("a short tip shows (%d tips, %d too long)", #LoadingScreen.TIPS, long))
	-- the bar follows the steps
	local calls = 0
	LoadingScreen.run(ls, {
		{ text = "Opening the Gate", done = function()
			return true
		end },
		{ text = "Dressing the Hunters", weight = 3, done = function()
			calls += 1
			return calls > 3, 0.5
		end },
	}, { min = 0 })
	for _ = 1, 90 do
		for _, fn in renderFns do
			fn(1 / 30)
		end
	end
	local fill = gui and gui:FindFirstChild("Fill", true)
	local pct = gui and gui:FindFirstChild("Percent", true)
	local stepLabel = gui and gui:FindFirstChild("Step", true)
	check(ls.target == 1 and fill and fill.Size.X.Scale > 0.95 and pct and pct.Text == "100%" and stepLabel and stepLabel.Text == "Dressing the Hunters", "the bar fills as each step is done, and says what's loading")
	-- the kit's step: its clothes and gear (tier 2), how far, and done at once when it can't build
	local listeners = {}
	local fake = { st = "building", built = 10 }
	local KFD = {
		state = function()
			return fake.st
		end,
		progress = function()
			return fake.built, 0, 100
		end,
		onChange = function(fn)
			table.insert(listeners, fn)
		end,
	}
	local entries = {}
	for i = 1, 40 do
		table.insert(entries, { "m" .. i, 0, 0, 0, 0, 0, if i <= 20 then (i % 2) + 1 else 3 })
	end
	local step = LoadingScreen.kitStep(KFD, { entries = function()
		return entries
	end })
	local d1, f1 = step.done(os.clock())
	fake.st = "idle"
	local d2 = step.done(os.clock())
	local d3 = step.done(os.clock() - 2)
	fake.st = "failed"
	local d4 = step.done(os.clock())
	fake.st = "building"
	for _, fn in listeners do
		fn("kit", "tier2")
	end
	local d5 = step.done(os.clock())
	check(not d1 and math.abs((f1 or 0) - 0.5) < 1e-6 and not d2 and d3 and d4 and d5, "the kit's step waits for its clothes and gear (10 of 20: half), and not for a kit that's off or can't build")
	-- START NOW: once loading takes a while; it ends the wait
	local pressed = false
	ls.offerStart(function()
		pressed = true
	end)
	local startNow = gui and gui:FindFirstChild("StartNow", true)
	check(startNow ~= nil and startNow.Visible and press(startNow) == 1 and pressed and ls.started, "START NOW shows when loading is slow, and goes on without waiting")
	local t0 = os.clock()
	LoadingScreen.run(ls, { { text = "never", max = 5, done = function()
		return false
	end } }, { min = 0 })
	check(os.clock() - t0 < 1, "after START NOW, no step holds the game")
	-- it goes: to black, then gone
	ls.finish(function()
		return true
	end, 1)
	check(holder:FindFirstChild("BitLevelingLoading") == nil and LoadingScreen.current == nil, "once the next screen is up, it fades out and is gone")
	-- the curtain between the opening and the title
	local holder2 = I.new("ScreenGui")
	LoadingScreen.curtain(holder2, function()
		return true
	end, 1)
	check(holder2:FindFirstChild("BitLevelingCurtain") == nil, "the curtain after the opening lifts once the title is up")
	-- (a phone)
	local holder3 = I.new("ScreenGui")
	local okP, lp = pcall(LoadingScreen.show, holder3, { narrow = true })
	check(okP and holder3:FindFirstChild("BitLevelingLoading") ~= nil, "it builds on a phone too")
	if okP then
		lp.destroy()
	end
end

-- ── 1. the title ──
local calls = {}
local function rec(name)
	return function(...)
		table.insert(calls, { name = name, args = { ... } })
	end
end
local function env(hasLife, direct)
	return {
		R6Rig = R6Rig, Looks = Looks, GateVfx = GateVfx, hasLife = hasLife, direct = direct,
		lifeLine = "Han Seo-jin, 27 · C-rank Hunter",
		difficulties = { { id = "normal", name = "Normal World", desc = "The manhwa's pace: Gates are a danger you live alongside." }, { id = "crisis", name = "High-Danger World", desc = "Gates in every street, breaks every season. Lives are shorter." } },
		difficulty = "normal",
		modes = { { id = "life", name = "BitLeveling" } },
		look = Looks.applyPreset(Looks.DEFAULT, "commander"),
		on = {
			continue = rec("continue"), newLife = rec("newLife"), together = rec("together"), character = rec("character"),
			lifeCreator = rec("lifeCreator"), talentSpin = rec("talentSpin"), surnameSpin = rec("surnameSpin"), walk = rec("walk"),
			news = rec("news"), endings = rec("endings"), market = rec("market"), guide = rec("guide"), settings = rec("settings"),
			legacy = rec("legacy"), replay = rec("replay"),
			slots = function(slot)
				table.insert(calls, { name = "slots", args = { slot } })
				return { ok = true, rows = { "Han Seo-jin, 27", "Empty slot" }, active = 1 }
			end,
		},
	}
end
local screen = I.new("ScreenGui")
screen.Name = "Title"
-- (in the game the title is shown in the life screen's column, a Frame: the owner's title reads
-- its parent's Visible each frame, so it is given one here too)
local column = I.new("Frame")
column.Name = "Column"
column.Size = roblox.UDim2.fromScale(1, 1)
column.BackgroundTransparency = 1
column.Parent = screen
local ok, title = pcall(TitleMenu.show, wrap(column), env(true, false))
check(ok, "the title builds" .. (if ok then "" else ": " .. tostring(title)))
if not ok then
	process.exit(1)
end
for _, fn in renderFns do
	fn(1 / 30)
end
local root = screen:FindFirstChild("BitLevelingTitle", true)
local sceneVp = root and root:FindFirstChild("Scene")
local world = sceneVp and sceneVp:FindFirstChildOfClass("WorldModel")
local hunters, neon = 0, 0
for _, m in (world and world:GetChildren()) or {} do
	if m:IsA("Model") and m:GetAttribute("R6Look") then
		hunters += 1
	end
end
for _, d in (world and world:GetDescendants()) or {} do
	if d:IsA("BasePart") and d.Material == roblox.Enum.Material.Neon then
		neon += 1
	end
end
check(hunters == 3, string.format("three Hunters stand in front of the Gate (%d)", hunters))
check(neon > 40, "the Gate swirls and mana drifts (neon in the scene)")
local logo = root and root:FindFirstChild("Logo")
local word = ""
for _, l in (logo and logo:GetChildren()) or {} do
	if l:IsA("TextLabel") then
		word ..= l.Text
	end
end
check(word == "BITLEVELING", "the logo spells BITLEVELING")
local play = root and root:FindFirstChild("Play")
check(play ~= nil and play.Visible == false and root:FindFirstChild("Menu") ~= nil, "the title opens straight on the menu (no PLAY to press)")

local function shotOf(name)
	if not table.find(process.args, "shot") then
		return
	end
	-- (the sheet renderer draws a camera looking along an axis reliably: point them straight)
	for _, vp in screen:GetDescendants() do
		if vp:IsA("ViewportFrame") then
			local cam = vp:FindFirstChildOfClass("Camera")
			if cam and vp.Name == "Scene" then
				cam.CFrame = roblox.CFrame.new(0, 6.5, -24) * roblox.CFrame.Angles(0, math.pi, 0)
			elseif cam then
				cam.CFrame = roblox.CFrame.new(0, 3.3, -18) * roblox.CFrame.Angles(0, math.pi, 0)
			end
		end
	end
	if not fs.isDir("tools/ui/shots") then
		fs.writeDir("tools/ui/shots")
	end
	local W, H = 1600, 900
	screen.IgnoreGuiInset = true
	local doc = { format = "gui-snapshot/1", state = name, note = "BitLeveling " .. name, device = "pc", screen = { W, H }, inset = 0, defaults = defaults, guis = { node(screen) } }
	fs.writeFile("tools/ui/shots/" .. name .. ".json", serde.encode("json", doc, false))
	print("   wrote tools/ui/shots/" .. name .. ".json")
end
shotOf("title")

-- ── 2. the menu ──
for _, fn in renderFns do
	fn(1 / 30)
end
local menu = root:FindFirstChild("Menu")
check(menu ~= nil, "the main menu is open")
local want = { "CONTINUE", "NEW LIFE", "CREATE", "SLOTS", "HUB", "SETTINGS", "ENDINGS", "LEGACY", "INTRO" }
local missing = {}
for _, w in want do
	if not findButton(menu, w) then
		table.insert(missing, w)
	end
end
check(#missing == 0, "the menu has every entry" .. (if #missing > 0 then " (missing " .. table.concat(missing, ", ") .. ")" else ""))
local podium = menu:FindFirstChild("Podium")
local you = podium and podium:FindFirstChildOfClass("WorldModel")
you = you and you:FindFirstChild("You")
check(you ~= nil, "your Hunter stands on the podium")

-- ── 3. NEW LIFE: worlds and modes ──
press(findButton(menu, "NEW LIFE"))
local page = menu:FindFirstChild("Page")
check(page ~= nil and findButton(page, "Normal World") ~= nil and findButton(page, "High-Danger World") ~= nil, "NEW LIFE shows a card per world")
press(findButton(page, "High-Danger World"))
page = menu:FindFirstChild("Page")
local go = page and findButton(page, "CREATE MY CHARACTER")
check(go ~= nil, "the page has CREATE MY CHARACTER")
if go then
	press(go)
end
local last = calls[#calls]
check(last and last.name == "newLife" and last.args[1] == "crisis", "CREATE MY CHARACTER starts a life in the world you picked (High-Danger)")
local friends = page and findButton(page, "WITH FRIENDS")
if friends then
	press(friends)
end
page = menu:FindFirstChild("Page")
go = page and findButton(page, "CREATE MY CHARACTER")
if go then
	press(go)
end
last = calls[#calls]
check(last and last.name == "together" and last.args[1] == "crisis", "with friends, CREATE MY CHARACTER opens the lobby in that world")
shotOf("menu")

-- ── 4. everything else ──
local function did(name)
	for _, c in calls do
		if c.name == name then
			return true
		end
	end
	return false
end
local function pressIf(root, text)
	local b = root and findButton(root, text)
	if b then
		press(b)
	end
	return b ~= nil
end
-- (by the tiles' names: "CREATE" is also in the new life page's CREATE MY CHARACTER)
for _, w in { "Tile_CONTINUE", "Tile_HUB", "Tile_CREATE", "More_SETTINGS", "More_ENDINGS", "More_LEGACY", "More_INTRO" } do
	local b = menu:FindFirstChild(w, true)
	if b then
		press(b)
	end
end
pressIf(menu, "SLOTS")
local slotPage = menu:FindFirstChild("Page")
check(slotPage ~= nil and findButton(slotPage, "Slot 1") ~= nil and findButton(slotPage, "Slot 2") ~= nil, "SLOTS lists your character slots")
pressIf(slotPage, "Slot 2")
local lastSlot = calls[#calls]
check(lastSlot and lastSlot.name == "slots" and lastSlot.args[1] == 2, "picking a slot asks for that slot")
local notCalled = {}
for _, n in { "continue", "walk", "character", "settings", "endings", "legacy", "replay", "slots" } do
	if not did(n) then
		table.insert(notCalled, n)
	end
end
check(#notCalled == 0, "every button does what it says" .. (if #notCalled > 0 then " (not: " .. table.concat(notCalled, ", ") .. ")" else ""))

-- ── 5. back to the menu: no title ──
title.destroy()
local screen2 = I.new("ScreenGui")
local column2 = I.new("Frame")
column2.Name = "Column"
column2.Size = roblox.UDim2.fromScale(1, 1)
column2.BackgroundTransparency = 1
column2.Parent = screen2
local ok2, t2 = pcall(TitleMenu.show, wrap(column2), env(false, true))
local root2 = screen2:FindFirstChild("BitLevelingTitle", true)
check(ok2 and root2 and root2:FindFirstChild("Menu") ~= nil and (root2:FindFirstChild("Menu") :: any):FindFirstChild("Page") ~= nil, "coming back goes straight to the menu (a new life's page open when there's no life)")
check(findButton(root2:FindFirstChild("Menu"), "CONTINUE") == nil, "no CONTINUE without a life")
local _ = t2

watch.look()
watch.done(check, "the title's Hunters and yours", 4)

if failures > 0 then
	process.exit(1)
end
print("\nThe title opens on the menu, and the menu does what it says.")
