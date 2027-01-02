--[[
	HOW MUCH A PLAYER WAITS FOR BEFORE THE MENU, AND THAT NOTHING THEY NEED IS LEFT OUT. Offline.
		lune run tests/start_size_check [list]        (list: the biggest pieces)
	1. src/Install.server run for real on a tree of the real files: what ends up in ReplicatedStorage and
	   in the client, in bytes of source, under a ceiling
	2. the server keeps every module, once; the way to ask for models is the one that answers
	3. Config.pack another game, or the cut failing: everything is sent, as it was
	4. every module that's sent and isn't a Hunter's opens in the tree as it's sent
	5. every shared module the client, and what's sent with it, asks for by name is there
	6. the server opens shared modules through _G.LifeSimTree only (else it would have a second copy)
	Exit code 1 on any failure.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Loader = require("./loader")

local CEILING = 99_000_000 -- bytes of source in ReplicatedStorage and the client together

local failures = 0
local function check(ok: any, what: string, more: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if more ~= nil and not ok then ": " .. tostring(more) else ""))
	if not ok then
		failures += 1
	end
end
local Instance = roblox.Instance
roblox.implementProperty("RemoteFunction", "OnServerInvoke", function()
	return nil
end, function() end)
roblox.implementMethod("Instance", "WaitForChild", function(x, name)
	return x:FindFirstChild(name) or error("Infinite yield: " .. name)
end)

-- a folder of the source as it is in the place: each piece knows its file and its size
local function tree(dir: string, name: string, parent: any): any
	local entries = fs.readDir(dir)
	local own = table.find(entries, "init.luau") and "init.luau" or (table.find(entries, "init.client.luau") and "init.client.luau")
	local x = Instance.new(if own == "init.luau" then "ModuleScript" elseif own then "LocalScript" else "Folder")
	x.Name = name
	local function file(at: any, path: string)
		at:SetAttribute("file", path)
		at:SetAttribute("bytes", #fs.readFile(path))
	end
	if own then
		file(x, dir .. "/" .. own)
	end
	for _, e in entries do
		local path = dir .. "/" .. e
		if fs.isDir(path) then
			tree(path, e, x)
		elseif e ~= own and string.sub(e, -5) == ".luau" then
			local m = Instance.new("ModuleScript")
			m.Name = string.sub(e, 1, -6)
			file(m, path)
			m.Parent = x
		end
	end
	x.Parent = parent
	return x
end
local function bytes(x: any): number
	local n = x:GetAttribute("bytes") or 0
	for _, d in x:GetDescendants() do
		n += d:GetAttribute("bytes") or 0
	end
	return n
end

local function install(pack: string, broken: boolean?): any
	local dm = Instance.new("DataModel")
	local scripts, rs, store = dm:GetService("ServerScriptService"), dm:GetService("ReplicatedStorage"), dm:GetService("ServerStorage")
	local kit = Instance.new("Folder")
	kit.Name = "LifeSimKit"
	local shared = tree("src/shared", "Shared", kit)
	tree("src/client", "Client", kit)
	local server = Instance.new("ModuleScript")
	server.Name = "Server"
	server.Parent = kit
	for _, n in { "ModelParts", "ServerKeep" } do
		local m = Instance.new("ModuleScript")
		m.Name = n
		m.Parent = server
	end
	if broken then
		shared.Engine.Money:Destroy()
	end
	kit.Parent = scripts
	local before = bytes(shared) + bytes(kit.Client)
	local G, started, warned = {} :: any, false, 0
	local game = { GetService = function(_, s: string)
		if s == "Players" then
			return { GetPlayers = function()
				return {}
			end, PlayerAdded = { Connect = function() end }, PlayerRemoving = { Connect = function() end } }
		end
		return dm:GetService(s)
	end }
	local env: any = { task = { spawn = function(co: any)
		coroutine.resume(co)
	end, delay = function()
		return {}
	end, cancel = function() end }, game = game, Instance = Instance, _G = G, warn = function(why: string)
		warned += 1
		print("        " .. why)
	end }
	local function with(x: any): any
		local e = table.clone(env)
		e.script = x
		return e
	end
	env.require = function(m: any)
		if m.Name == "Config" then
			return { pack = pack }
		elseif m.Name == "Server" then
			return { start = function()
				started = true
			end }
		end
		-- (the cut is off in the game for now, ServerKeep.ON: what it does is still checked here)
		local source = string.gsub(fs.readFile("src/server/" .. m.Name .. ".luau"), "ServerKeep%.ON = false", "ServerKeep.ON = true")
		return (luau.load(source, { debugName = m.Name, environment = with(m) } :: any) :: any)()
	end
	local ok, err = pcall(function()
		(luau.load(fs.readFile("src/Install.server.luau"), { debugName = "Install", environment = with({ Parent = kit }) } :: any) :: any)()
	end)
	check(ok and started, "src/Install.server runs to its end (" .. pack .. ")", err)
	return { rs = rs, store = store, kit = kit, G = G, before = before, warned = warned }
end

print("1. how much is sent")
local r = install("BitLeveling")
local sent = r.rs.LifeSim
local a, b = bytes(sent), bytes(r.kit.Client)
print(string.format("        %.1f MB of %.1f MB: %.1f shared, %.1f the client's", (a + b) / 1e6, r.before / 1e6, a / 1e6, b / 1e6))
check(a + b < CEILING, string.format("under %.1f MB", CEILING / 1e6), a + b)
check(r.warned == 0, "nothing was given up on")
check(sent:GetAttribute("Pieces") == #sent:GetDescendants(), "Pieces is what's there to wait for")
if process.args[1] == "list" then
	local sizes = {}
	for _, top in { sent, r.kit.Client } do
		for _, d in top:GetDescendants() do
			local n = d:GetAttribute("bytes")
			if n then
				local k = string.match(d:GetAttribute("file"), "^src/shared/[^/]+/[^/]+") or string.match(d:GetAttribute("file"), "^src/%w+/[^/]+")
				sizes[k] = (sizes[k] or 0) + n
			end
		end
	end
	local keys = {}
	for k in sizes do
		table.insert(keys, k)
	end
	table.sort(keys, function(x, y)
		return sizes[x] > sizes[y]
	end)
	for i = 1, 40 do
		print(string.format("        %6d KB  %s", sizes[keys[i]] // 1000, keys[i]))
	end
end

print("2. the server's side")
local whole = r.G.LifeSimTree
check(whole ~= nil and whole.Parent == r.store and not whole:IsDescendantOf(r.rs), "the whole tree is where no player sees it")
local have = {}
for _, d in r.store:GetDescendants() do
	local f = d:GetAttribute("file")
	if f then
		have[f] = (have[f] or 0) + 1
	end
end
local missing, twice = {}, {}
local function walk(dir: string)
	for _, e in fs.readDir(dir) do
		local p = dir .. "/" .. e
		if fs.isDir(p) then
			walk(p)
		elseif string.sub(e, -5) == ".luau" then
			if not have[p] then
				table.insert(missing, p)
			elseif have[p] > 1 then
				table.insert(twice, p)
			end
		end
	end
end
walk("src/shared")
check(#missing == 0 and #twice == 0, "every shared module, once", table.concat(missing, ", ") .. " " .. table.concat(twice, ", "))
local ways = 0
for _, d in r.rs:GetDescendants() do
	ways += if d.ClassName == "RemoteFunction" then 1 else 0
end
check(ways == 1 and sent.Hunter:FindFirstChild("ModelParts") and not whole.Hunter:FindFirstChild("ModelParts"), "one way to ask for models, where players are", ways)

print("3. as it was")
for _, case in { { "City", false }, { "BitLeveling", true } } do
	local o = install(case[1], case[2])
	print(string.format("        %.1f MB then", (bytes(o.rs.LifeSim) + bytes(o.kit.Client)) / 1e6))
	check(o.rs.LifeSim:FindFirstChild("City") and o.rs.LifeSim:FindFirstChild("Pack") and o.G.LifeSimTree == nil and o.rs.LifeSim.Hunter:FindFirstChild("ModelParts"), if case[2] then "the cut fails: all of it is sent, and the server reads that" else "another game: all of it is sent")
end

print("4. what's sent opens")
local full = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local theirs = Loader.forPlayers(full)
Loader.globals.game = setmetatable({}, { __index = function()
	return function()
		return { WaitForChild = function()
			return theirs
		end, FindFirstChild = function()
			return theirs
		end }
	end
end })
for k, v in roblox :: any do
	if Loader.globals[k] == nil then
		Loader.globals[k] = v
	end
end
local opened, broke = 0, {}
for _, at in { theirs.Engine, theirs.Games.BitLeveling } do
	for _, m in at:GetChildren() do
		local ok, err = pcall(Loader.require, m)
		opened += 1
		if not ok then
			table.insert(broke, m.Name .. ": " .. tostring(err))
		end
	end
end
check(#broke == 0, opened .. " modules", table.concat(broke, "\n"))

print("5. every name asked for")
-- (notes and packed text aside)
local function code(path: string): string
	local s = fs.readFile(path)
	s = string.gsub(s, "%-%-%[(=*)%[.-%]%1%]", "")
	s = string.gsub(s, "\n%s*%-%-[^\n]*", "\n")
	return (string.gsub(s, "%s%-%- [^\n]*", ""))
end
local here, gone = {}, {}
for _, d in sent:GetDescendants() do
	here[d.Name] = true
end
for _, d in r.kit.Client:GetDescendants() do
	here[d.Name] = true
end
for _, d in whole:GetDescendants() do
	if not here[d.Name] then
		gone[d.Name] = true
	end
end
local OTHER = { Districts = true, Found = true } -- (a folder of the city in Workspace, a label)
local asks, lost = 0, {}
local function look(path: string)
	if string.find(path, "Pack/") then
		return
	end
	local s = code(path)
	-- (a name given to whatever finds a module)
	for fn, args in string.gmatch(s, "([%w_]+)(%b())") do
		if fn == "WaitForChild" or fn == "FindFirstChild" or fn == "shared_" or fn == "shared" or fn == "lib" or fn == "load" then
			for name in string.gmatch(args, '"([%w_]+)"') do
				asks += 1
				if gone[name] and not OTHER[name] then
					table.insert(lost, path .. ": " .. name)
				end
			end
		end
	end
	-- (a way down the tree: Engine or Games.BitLeveling, and the next step)
	for _, top in { { "Engine", sent.Engine }, { "BitLeveling", sent.Games.BitLeveling } } do
		for _, q in { '%("' .. top[1] .. '"[^)]*%):WaitForChild%("([%w_]+)"', '%("' .. top[1] .. '"[^)]*%):FindFirstChild%("([%w_]+)"', '"' .. top[1] .. '", "([%w_]+)"', "%." .. top[1] .. "%.([%w_]+)" } do
			for name in string.gmatch(s, q) do
				asks += 1
				if not top[2]:FindFirstChild(name) then
					table.insert(lost, path .. ": " .. top[1] .. "." .. name)
				end
			end
		end
	end
	for _, name in { "City", "Content", "Base", "Pack" } do
		if string.find(s, 'LifeSim"%):WaitForChild%("' .. name .. '"') or string.find(s, "LifeSim%." .. name .. "%f[%W]") or string.find(s, "Parent%.Parent%." .. name .. "%f[%W]") then
			table.insert(lost, path .. ": " .. name)
		end
	end
end
for _, top in { sent, r.kit.Client } do
	for _, d in top:GetDescendants() do
		local f = d:GetAttribute("file")
		if f and f ~= "src/shared/Engine/init.luau" and f ~= "src/shared/Games/BitLeveling/init.luau" then
			look(f)
		end
	end
end
look("src/client/init.client.luau")
check(#lost == 0, asks .. " names, every one there", "\n        " .. table.concat(lost, "\n        "))

print("6. one tree for the server")
local bare = {}
local function server(dir: string)
	for _, e in fs.readDir(dir) do
		local p = dir .. "/" .. e
		if fs.isDir(p) then
			server(p)
		elseif string.sub(e, -5) == ".luau" then
			for line in string.gmatch(code(p), "[^\n]+") do
				if (string.find(line, 'Child%("LifeSim"') or string.find(line, "ReplicatedStorage%.LifeSim")) and not string.find(line, "_G%.LifeSimTree or", 1) then
					table.insert(bare, p .. ": " .. line)
				end
			end
		end
	end
end
server("src/server")
server("src/shared/Engine")
server("src/shared/Games")
-- (the remotes are the players' side: server/init makes them, three others look for them there)
local own = { ["src/server/init.luau"] = 1, ["src/server/HunterLive/init.luau"] = 1, ["src/server/HunterLive/Npcs.luau"] = 1, ["src/server/HunterLive/GateReady.luau"] = 1 }
local left = {}
for _, l in bare do
	local p = string.match(l, "^[^:]+") :: string
	if (own[p] or 0) > 0 then
		own[p] -= 1
	else
		table.insert(left, l)
	end
end
check(#left == 0, "no second copy of anything", "\n        " .. table.concat(left, "\n        "))

print(if failures == 0 then "\nThe start is as small as it can be, and whole." else string.format("\n%d failure(s)", failures))
process.exit(if failures > 0 then 1 else 0)
