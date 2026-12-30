--[[
	OFFLINE SCREENSHOTS OF EVERY BITLEVELING SCREEN.

	Boots the real server and client (tools/ui/rig.luau: the kit's harness on @lune/roblox, on a
	virtual clock), plays a life the way a player gets there, and at each named state dumps the
	PlayerGui (gui-snapshot/1). tools/gui_render/shoot.js draws the dumps.

		lune run tools/ui/screens                         every state, PC and phone
		lune run tools/ui/screens -- --device phone       one device (pc | phone | wide | tablet)
		lune run tools/ui/screens -- --states hud,death   only these (prefixes work, "hud$" is that one alone; the states
		                                                  before them still run, unsaved)
		lune run tools/ui/screens -- --states enter-gate --only       nothing before them: for the
		                                                  ones that stand on their own
		lune run tools/ui/screens -- --pack Emberhold     another pack (the kit's other game)
		lune run tools/ui/screens -- --png                also draw PNGs (node + Playwright)
		lune run tools/ui/screens -- --only --states title   nothing before them runs (for screens that
		                                                 stand on nothing: title, menu-*)
		lune run tools/ui/screens -- --list               the states, in order
		lune run tools/ui/screens -- --out some/dir       where (default tools/ui/shots/<pack>/<device>)

	Fonts: the renderer asks Google Fonts for Montserrat (Roblox's Gotham), Oswald and
	Merriweather. Offline, point fontconfig at local copies: UI_FONTCONFIG=/path/fonts.conf.

	A state that fails is skipped with the reason and the rest carry on.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Rig = require("./rig")

-- ── command line ────────────────────────────────────────────────────────────
local args = {}
do
	local i = 1
	local list = process.args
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
local PACK = if type(args.pack) == "string" then args.pack else "BitLeveling"

-- ── the states ──────────────────────────────────────────────────────────────
local States = require("./states")
States.pack = PACK
local STATES = States.list

if args.list then
	for _, s in STATES do
		print(string.format("%-16s %s", s.name, s.note or ""))
	end
	return
end

local function forPack(s): boolean
	return States.forPack(s, PACK)
end

local wanted = nil
if type(args.states) == "string" then
	wanted = {}
	for part in string.gmatch(args.states, "[^,%s]+") do
		table.insert(wanted, part)
	end
end
local function isWanted(name: string): boolean
	if not wanted then
		return true
	end
	for _, w in wanted do
		if name == w or string.sub(name, 1, #w) == w or name .. "$" == w then -- ("market$" is that one alone)
			return true
		end
	end
	return false
end

-- several devices: one process each (a Lune process boots the client once)
local deviceArg = if type(args.device) == "string" then args.device else "all"
if deviceArg == "all" or string.find(deviceArg, ",", 1, true) then
	local list = if deviceArg == "all" then { "pc", "phone" } else {}
	if deviceArg ~= "all" then
		for d in string.gmatch(deviceArg, "[^,%s]+") do
			table.insert(list, d)
		end
	end
	local failed = 0
	for _, d in list do
		local childArgs = { "run", "tools/ui/screens", "--", "--device", d, "--pack", PACK }
		for _, key in { "states", "out" } do
			if type(args[key]) == "string" then
				table.insert(childArgs, "--" .. key)
				table.insert(childArgs, args[key])
			end
		end
		for _, key in { "png", "only" } do
			if args[key] then
				table.insert(childArgs, "--" .. key)
			end
		end
		local r = process.exec("lune", childArgs, { stdio = "inherit" })
		if not r.ok then
			failed += 1
		end
	end
	process.exit(if failed > 0 then 1 else 0)
end

local OUT = (if type(args.out) == "string" then args.out else "tools/ui/shots/" .. PACK) .. "/" .. deviceArg
fs.writeDir(OUT)

local lastWanted = 0
for i, s in STATES do
	if forPack(s) and isWanted(s.name) then
		lastWanted = i
	end
end
if lastWanted == 0 then
	print("no state matches (lune run tools/ui/screens -- --list)")
	process.exit(1)
end

print(string.format("UI screens: %s on %s", PACK, deviceArg))
local h = Rig.boot(deviceArg, { pack = PACK, verbose = args.verbose == true })
local pending = {}
local saved, skipped = {}, 0
local errorsSeen = 0
local function newErrors()
	local out = {}
	for i = errorsSeen + 1, #h.errors do
		table.insert(out, h.errors[i])
	end
	errorsSeen = #h.errors
	return out
end
Rig.run(h, function()
	for i = 1, lastWanted do
		local s = STATES[i]
		if not forPack(s) or (args.only and not isWanted(s.name)) then
			continue
		end
		-- (--only: the wanted ones alone, for screens that stand on nothing before them)
		if args.only and i > 1 and not isWanted(s.name) then
			continue
		end
		if i > 1 then
			pcall(h.dismissDaily)
		end
		local ok, err = pcall(s.run, h)
		if ok then
			pcall(h.dismissDaily)
			h.wait(s.settle or 0.6)
			if isWanted(s.name) then
				local json, count = Rig.dump(h, s.name, s.note)
				table.insert(pending, { path = OUT .. "/" .. s.name .. ".json", data = json })
				table.insert(saved, s.name)
				print(string.format("  ok    %-16s %5d objects", s.name, count))
			end
		else
			skipped += 1
			print(string.format("  skip  %-16s %s", s.name, tostring(err)))
		end
		-- (a state that put something of its own on screen takes it away again)
		if s.after then
			pcall(s.after, h)
		end
		for _, e in newErrors() do
			local warning = string.sub(e, 1, 9) == "warning: "
			if not warning or args.verbose then
				print("        (" .. (if warning then "game warning" else "ui error") .. ") " .. (string.gsub(string.sub(e, 1, 700), "\n", "\n        ")))
			end
		end
	end
end, function()
	for _, w in pending do
		fs.writeFile(w.path, w.data)
	end
	pending = {}
end, 7200)
for _, w in pending do
	fs.writeFile(w.path, w.data)
end
for _, w in Rig.remoteWarnings do
	print("  note  " .. w)
end
print(string.format("%s: %d saved, %d skipped -> %s/", deviceArg, #saved, skipped, OUT))

if args.png and #saved > 0 then
	local env = table.clone(process.env)
	local cmd = {}
	for _, name in saved do
		local r = process.exec("node", { "tools/gui_render/shoot.js", "--dump", OUT .. "/" .. name .. ".json", "--png", OUT .. "/" .. name .. ".png", "--bg", "dark", "--scale", "1" }, {
			env = if process.env.UI_FONTCONFIG then (function()
				env.FONTCONFIG_FILE = process.env.UI_FONTCONFIG
				return env
			end)() else nil,
		})
		if not r.ok then
			print("  png   " .. name .. " failed: " .. string.sub(r.stderr, 1, 300))
		else
			table.insert(cmd, name)
		end
	end
	print(string.format("  drew %d PNGs", #cmd))
end
local _ = serde
