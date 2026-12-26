local fs = require("@lune/fs")
local process = require("@lune/process")
local Rig = require("./rig")
local States = require("./states")
States.pack = "BitLeveling"
local OUT, DEV = process.args[1], process.args[2]
fs.writeDir(OUT)
local h = Rig.boot(DEV, { pack = "BitLeveling" })
local log = {}
local t0 = os.clock()
local function print(...)
	local x = {}
	for _, v in { ... } do
		table.insert(x, tostring(v))
	end
	table.insert(log, string.format("%6.1f  %s", os.clock() - t0, table.concat(x, " ")))
	fs.writeFile(OUT .. "/log.txt", table.concat(log, "\n"))
end
local function shot(n)
	local json, c = Rig.dump(h, n, n)
	fs.writeFile(OUT .. "/" .. n .. ".json", json)
	print(n, c)
end
local function key(code)
	local uis = h.service("UserInputService")
	uis.InputBegan:Fire({ UserInputType = h.roblox.Enum.UserInputType.Keyboard, UserInputState = h.roblox.Enum.UserInputState.Begin, KeyCode = h.roblox.Enum.KeyCode[code], Position = h.roblox.Vector3.new(0, 0, 0) }, false)
end
local function tour(who)
	for _, x in { { "Tile_FRIENDS" }, { "More_CHARACTER" }, { "More_SETTINGS" }, { "More_LEGACY", "Legacy_BOOK" }, { "More_LEGACY", "Legacy_ENDINGS" }, { "More_SPINS", "TalentSpin" }, { "More_SPINS", "NameSpin" }, { "Tile_LIVES" } } do
		h.actions.showTitleMenu(true)
		h.wait(1.2)
		print("title up")
		for _, b in x do
			if not h.press(b) then
				print("no " .. b)
			end
			h.wait(1.4)
			print("pressed " .. b)
		end
		shot(who .. "_" .. x[#x])
		key("Backspace")
		h.wait(0.8)
		print("  after Backspace: menu " .. tostring(h.has("Tiles")) .. ", page " .. tostring(h.has("Page")))
		pcall(h.closeSheets)
		h.wait(0.5)
	end
end
Rig.run(h, function()
	-- (the pictures are of the windows: the live place would only take time here)
	pcall(function()
		h.clientRoot.TitleStage.Name = "TitleStageOff"
	end)
	h.startApp()
	h.wait(2)
	tour("new")
	if process.args[3] then
		for _, s in States.list do
			if States.forPack(s, "BitLeveling") and s.name ~= "title" and not string.find(s.name, "^menu") then
				pcall(h.dismissDaily)
				pcall(s.run, h)
				if s.after then
					pcall(s.after, h)
				end
				if s.name == "hud" then
					break
				end
			end
		end
		tour("life")
	end
end, nil, 7200)
