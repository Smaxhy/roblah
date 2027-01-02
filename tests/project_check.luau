--[[
	EVERY GAME'S BUILD CARRIES THE WHOLE KIT. games/<Id>.project.json (and its .kit twin) list the
	shared code piece by piece; a module added to src/shared and left off a list is simply missing
	in the built place (and anything waiting on it waits forever). Each list must name every
	module and folder in src/shared, except the other games and the legacy packs.
		lune run tests/project_check
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")

local SKIP = { City = true, Content = true, Games = true }
local want = {}
for _, entry in fs.readDir("src/shared") do
	local name = string.gsub(entry, "%.luau$", "")
	if not SKIP[name] and not string.find(entry, "^%.") then
		table.insert(want, name)
	end
end
table.sort(want)

local failures = 0
-- (tools/package.sh has tools/newgame.luau write the game's own file anew: its two templates name them too)
do
	local text, missing = fs.readFile("tools/newgame.luau"), {}
	for _, name in want do
		if name ~= "Games" then
			local _, n = string.gsub(text, '"%$path": "%.%./src/shared/' .. name .. '[%."]', "")
			if n < 2 then
				table.insert(missing, name)
			end
		end
	end
	if #missing > 0 then
		failures += 1
		print("  FAIL  tools/newgame.luau's templates leave out: " .. table.concat(missing, ", "))
	else
		print("  ok    tools/newgame.luau's two templates carry them all")
	end
end
for _, file in fs.readDir("games") do
	if string.find(file, "%.project%.json$") then
		local tree = serde.decode("json", fs.readFile("games/" .. file)).tree
		local shared = (tree.ServerScriptService and tree.ServerScriptService.LifeSimKit and tree.ServerScriptService.LifeSimKit.Shared) or tree.Shared
		if shared then
			local missing = {}
			for _, name in want do
				if shared[name] == nil then
					table.insert(missing, name)
				end
			end
			if #missing > 0 then
				failures += 1
				print(string.format("  FAIL  games/%s leaves out: %s", file, table.concat(missing, ", ")))
			else
				print(string.format("  ok    games/%s carries all %d shared modules", file, #want))
			end
		end
	end
end
-- what the first screen waits for (src/first) is in every place it is in (Jan 2: LoadingScreen was only on the tests' own
-- list, and the owner's first screen waited for it forever)
do
	local first = fs.readFile("src/first/init.client.luau")
	local lists = { ["default.project.json"] = fs.readFile("default.project.json"), ["tools/newgame.luau"] = fs.readFile("tools/newgame.luau") }
	for _, file in fs.readDir("games") do
		local text = fs.readFile("games/" .. file)
		if string.find(text, '"FirstScreen"', 1, true) then
			lists["games/" .. file] = text
		end
	end
	for file, text in lists do
		local part = string.match(text, '"FirstScreen":%s*(%b{})') or ""
		local missing = {}
		for name in string.gmatch(first, 'script:WaitForChild%("(%w+)"') do
			if not string.find(part, '"' .. name .. '"', 1, true) then
				table.insert(missing, name)
			end
		end
		if #missing > 0 then
			failures += 1
			print(string.format("  FAIL  %s: the first screen waits for %s", file, table.concat(missing, ", ")))
		else
			print(string.format("  ok    %s: the first screen has all it waits for", file))
		end
	end
end
-- the live server holds at most 16 (Players.MaxPlayers can't be set from a script: the place
-- file carries it, and the place's Game Settings > Places > Max Players must say the same)
do
	local tree = serde.decode("json", fs.readFile("games/BitLeveling.project.json")).tree
	local props = tree.Players and tree.Players["$properties"] or {}
	if props.MaxPlayers == 16 and props.CharacterAutoLoads == false then
		print("  ok    games/BitLeveling.project.json: a server holds at most 16 players")
	else
		failures += 1
		print(string.format("  FAIL  games/BitLeveling.project.json: Players.MaxPlayers should be 16 (it is %s)", tostring(props.MaxPlayers)))
	end
end
-- (the place file is XML with every script in a CDATA block: "]]" and ">" together end the block, and Studio
-- can't open the file at all. In a packed text write "]\093>")
do
	local bad, n = {}, 0
	local function walk(dir: string)
		for _, entry in fs.readDir(dir) do
			local path = dir .. "/" .. entry
			if fs.isDir(path) then
				walk(path)
			elseif string.find(entry, "%.luau?$") or string.find(entry, "%.json$") or string.find(entry, "%.txt$") then
				n += 1
				if string.find(fs.readFile(path), "]]>", 1, true) then
					table.insert(bad, path)
				end
			end
		end
	end
	walk("src")
	if #bad == 0 then
		print(string.format("  ok    %d source files: nothing in them ends the place file's script block early", n))
	else
		failures += 1
		print("  FAIL  \"]]\" and \">\" together, Studio couldn't open the place: " .. table.concat(bad, ", "))
	end
end
if failures > 0 then
	process.exit(1)
end
print("Every game's build carries the whole shared kit.")
