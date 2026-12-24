--[[
	PICTURES OF THE MOD MENU ONLY (tools/ui/screens draws every screen and takes much longer).

		lune run tools/ui/mod_sheet -- OUT [pc1366|phone] [start,build,search,...]
	Writes OUT/<device>-<name>.json; tools/gui_render/shoot.js draws them.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local Rig = require("./rig")
local States = require("./states")
States.pack = "BitLeveling"
local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local out, device = args[1], args[2] or "pc1366"
local want = string.split(args[3] or "start,build,gates,search", ",")
local h = Rig.boot(device, { pack = "BitLeveling" })
local files = {}
Rig.run(h, function()
	for _, s in States.list do
		if not States.forPack(s, "BitLeveling") then
			continue
		end
		pcall(h.dismissDaily)
		pcall(s.run, h)
		h.wait(s.settle or 0.6)
		if s.after then
			pcall(s.after, h)
		end
		if s.name == "hud" then
			break
		end
	end
	h.wait(3)
	pcall(h.dismissDaily)
	h.admin({ op = "stat", stat = "age", value = 24 })
	h.admin({ op = "rank", rank = 4 })
	h.admin({ op = "level", level = 250 })
	h.clearPending()
	h.closeSheets()
	for _, name in want do
		for _, s in States.list do
			if s.name == "mod-" .. name then
				if name == "start" then
					h.actions.openAdmin()
					h.wait(1)
					for _, id in { "weapon", "heal" } do
						table.insert(h.ui("AdminMenu").mem.pins, id)
					end
					h.find("Search").Text = "money 5000"
					h.fire(h.find("Search"), "FocusLost", true)
					h.wait(0.6)
				end
				s.run(h)
				h.wait(0.5)
				local json, n = Rig.dump(h, name, s.note)
				table.insert(files, { out .. "/" .. device .. "-" .. name .. ".json", json })
				print(name, n)
			end
		end
	end
end, nil, 900)
for _, f in files do
	fs.writeFile(f[1], f[2])
end
for i = math.max(1, #h.errors - 3), #h.errors do
	print(h.errors[i])
end
