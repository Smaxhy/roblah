--[[
	THE COMBAT HUD ALONE, at any screen size, without booting the game.

	Builds client/UI/CombatHud.luau on @lune/roblox instances from the fake scenes in
	client/CombatDemo.luau (and, with --world, the floor telegraphs of client/CombatWorld.luau
	in a small room of parts behind it), and writes a gui-snapshot/1 dump for tools/gui_render:

		lune run tools/ui/combat_sheet.luau -- [--scene raid] [--device phone] [--input touch]
		node tools/gui_render/shoot.js --dump tools/ui/shots/combat/<name>.json --png <name>.png --bg dark

		--scene   city | civilian | raid | boss | red | duel | won | lost | fled   (default raid)
		--device  pc | phone | phonewide | tablet | wide                           (default pc)
		--input   keys | pad | touch            (default: touch on a phone or tablet, else keys)
		--world   draw the room and its telegraphs behind the HUD
		--string  L | LL | LLH ...  the string of blows you are in (client/UI/StringsHud), and with
		          --lesson the newcomer's three buttons; --list opens the weapon's list
		--name    the dump's name (default <scene>_<device>)
	The real rig (tools/ui/screens.luau) shows the same HUD through the whole client; this is
	for looking at one layout quickly.
]]

local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local Rig = require("./rig")
local I = roblox.Instance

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

local DEVICES = {
	pc = { name = "pc", width = 1440, height = 900, inset = 58 },
	wide = { name = "wide", width = 1920, height = 1080, inset = 58 },
	phone = { name = "phone", width = 390, height = 844, inset = 58, touch = true },
	phonewide = { name = "phonewide", width = 844, height = 390, inset = 58, touch = true },
	tablet = { name = "tablet", width = 1024, height = 768, inset = 58, touch = true },
}
local dev = DEVICES[if type(args.device) == "string" then args.device else "pc"] or DEVICES.pc
local sceneName = if type(args.scene) == "string" then args.scene else "raid"
local input = if type(args.input) == "string" then args.input elseif dev.touch then "touch" else "keys"

-- @lune/roblox has real classes and properties but no events: a thin proxy answers events with
-- a signal that remembers its listeners, and passes everything else to the real instance
local REAL = setmetatable({}, { __mode = "k" })
local function unwrap(v)
	return REAL[v] or v
end
local EVENTS = { Activated = true, MouseEnter = true, MouseLeave = true, MouseButton1Click = true, MouseButton1Down = true, MouseButton1Up = true, Changed = true, ChildAdded = true, ChildRemoved = true, InputBegan = true, InputEnded = true, SelectionGained = true, SelectionLost = true }
local function newSignal()
	return { Connect = function()
		return { Disconnect = function() end, Connected = true }
	end }
end
local function wrap(real)
	local proxy = {}
	REAL[proxy] = real
	local signals = {}
	return setmetatable(proxy, {
		__index = function(_, k)
			if EVENTS[k] then
				signals[k] = signals[k] or newSignal()
				return signals[k]
			end
			if k == "GetPropertyChangedSignal" then
				return function()
					return newSignal()
				end
			end
			local v = real[k]
			if type(v) == "function" then
				return function(_, ...)
					local a = table.pack(...)
					for i = 1, a.n do
						a[i] = unwrap(a[i])
					end
					return v(real, table.unpack(a, 1, a.n))
				end
			end
			return v
		end,
		__newindex = function(_, k, v)
			real[k] = unwrap(v)
		end,
	})
end
local ProxyInstance = { new = function(className, parent)
	local r = I.new(className)
	if parent then
		r.Parent = unwrap(parent)
	end
	return wrap(r)
end }

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local signal = newSignal()
Loader.globals = {
	Instance = ProxyInstance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, NumberRange = roblox.NumberRange,
	TweenInfo = { new = function(...)
		return { ... }
	end },
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, wait = function()
		return 0
	end, defer = function(f, ...)
		f(...)
	end },
	warn = print,
	game = { Players = { LocalPlayer = {} }, GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		elseif name == "RunService" then
			return { RenderStepped = signal, Heartbeat = signal }
		elseif name == "TweenService" then
			return { Create = function()
				return { Play = function() end }
			end }
		end
		return {}
	end },
}
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Theme = Loader.require(client.UI.Theme)
Theme.apply({ style = "hunter" })
local CombatHud = Loader.require(client.UI.CombatHud)
local CombatDemo = Loader.require(client.CombatDemo)
local Abilities = Loader.require(shared.Hunter.Abilities)

local playerGui = I.new("Folder")
local gui = ProxyInstance.new("ScreenGui")
gui.Name = "HunterCombat"
gui.ZIndexBehavior = roblox.Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local scene = CombatDemo.scene(sceneName, Abilities)
local screen = roblox.Vector2.new(dev.width, dev.height - dev.inset)
local hud = CombatHud.new(gui, {
	screen = screen,
	input = input,
	moveOf = function(id)
		return Abilities.byId[id]
	end,
	elementColor = function(element)
		local c = Abilities.colorOf(element, "core")
		return roblox.Color3.fromRGB(c[1], c[2], c[3])
	end,
})
CombatDemo.show(hud, scene, CombatHud.COLORS.danger)

if args.string or args.lesson or args.list then
	local StringsHud = Loader.require(client.UI.StringsHud)
	local Strings = Loader.require(shared.Hunter.ComboStrings)
	StringsHud.use(Strings)
	StringsHud.start({ gui = gui, size = screen, hud = function()
		return hud
	end, input = function()
		return input
	end, known = function()
		return args.lesson == nil
	end })
	StringsHud.step(true)
	if type(args.string) == "string" then
		local ss = Strings.new()
		for i = 1, #args.string do
			Strings.next(ss, "katana", string.sub(args.string, i, i), i * 0.6, 1, nil, {})
		end
		StringsHud.flow(2)
		StringsHud.blow(args.string, "katana", Strings.options(ss, "katana", #args.string * 0.6 + 0.3), 9, 0)
	end
	if args.list then
		StringsHud.toggle("katana")
	end
	StringsHud.step(true)
end

local h: any = { realPlayerGui = playerGui, device = dev, now = function()
	return 0
end, vpCamera = {}, avatarOf = {} }

if args.world then
	local okW, CombatWorld = pcall(Loader.require, client.CombatWorld)
	if okW and type(CombatWorld) == "table" and CombatWorld.demoRoom then
		h.world = CombatWorld.demoRoom(ProxyInstance, unwrap, sceneName, dev)
	else
		print("no world: " .. tostring(CombatWorld))
	end
end

local name = if type(args.name) == "string" then args.name else sceneName .. "_" .. dev.name .. (if input ~= (if dev.touch then "touch" else "keys") then "_" .. input else "")
local json, count = Rig.dump(h, name, "The combat HUD: " .. sceneName .. " on " .. dev.name .. " (" .. input .. ")")
fs.writeDir("tools/ui/shots/combat")
local path = "tools/ui/shots/combat/" .. name .. ".json"
fs.writeFile(path, json)
print(string.format("wrote %s (%d objects)", path, count))
