--[[
	THE HEALTH REPORT (Hunter/Health, client/HealthChecks, the server's installs and its "health"
	request): what Studio prints after Play, one block, each system OK or FAILED with its error.

	  - Health keeps a FAILED once it's failed (the first error), counts OKs and FAILEDs, merges
	    the server's list, and prints only in Studio (a live game stays quiet)
	  - the real server boots with every system started through it, and each one is OK
	  - the server answers "health" only in Studio, with its list
	  - the client's checks: faces drawn on a built Hunter, every icon drawn, the alerts, and the
	    block printed with the server's half in it

		lune run tests/health_check
]]

local process = require("@lune/process")
local Rig = require("../tools/ui/rig")
local Loader = require("./loader")

local fails = 0
local function check(ok: any, label: string, detail: any?)
	if ok then
		print("  ok    " .. label)
	else
		fails += 1
		print("  FAIL  " .. label .. (if detail ~= nil then ": " .. tostring(detail) else ""))
	end
end

-- 1. the module on its own
do
	local printed = {}
	local studio = true
	local saved = { game = Loader.globals.game, print = Loader.globals.print }
	Loader.globals.game = { GetService = function(_, name)
		assert(name == "RunService", "Health asks only RunService")
		return { IsStudio = function()
			return studio
		end }
	end }
	Loader.globals.print = function(...)
		table.insert(printed, table.concat({ ... }, " "))
	end
	local node = Loader.node("src/shared/Hunter/Health.luau", "Health", nil)
	local Health = Loader.require(node)
	Health.side = "client"
	local okRun = Health.run("first", function()
		return 1
	end)
	local badRun, err = Health.run("second", function()
		error("Frame.Foo is not a valid member", 0)
	end)
	Health.ok("second") -- (an OK after a failure doesn't hide it)
	Health.fail("third", "one")
	Health.fail("third", "two")
	check(okRun == true and badRun == false and tostring(err) == "Frame.Foo is not a valid member", "run is a pcall that keeps OK or FAILED")
	check(Health.get("second").ok == false and Health.get("third").note == "one", "a FAILED stays failed, with its first error")
	local block = Health.block({ { name = "dungeon entry", ok = true, side = "server" }, { name = "market", ok = false, note = "x", side = "server" } })
	check(string.find(block, "[BitLeveling] health: 2 OK, 3 FAILED", 1, true) ~= nil, "the block counts both sides", string.sub(block, 1, 60))
	check(string.find(block, "client  first", 1, true) ~= nil and string.find(block, "server  dungeon entry", 1, true) ~= nil and string.find(block, "FAILED  Frame.Foo", 1, true) ~= nil, "each line names its side, its system, OK or FAILED and the error")
	Health.print({})
	check(#printed == 1 and string.find(printed[1], "health:", 1, true) ~= nil, "in Studio it prints the block once")
	Health.print({})
	Health.fail("fourth", "late")
	check(#printed == 2 and string.find(printed[2], "fourth FAILED", 1, true) ~= nil, "a failure after the block adds one line")
	-- the plugin dragged into the place is found (by name, or by its parts), and nothing else is
	local function inst(name: string, class: string, kids: { any }?, parent: any?): any
		local o: any = { Name = name, kids = kids or {}, parent = parent }
		for _, k in o.kids do
			k.parent = o
		end
		function o:GetChildren()
			return o.kids
		end
		function o:FindFirstChild(n: string)
			for _, k in o.kids do
				if k.Name == n then
					return k
				end
			end
			return nil
		end
		function o:IsA(c: string)
			return c == class
		end
		function o:GetFullName()
			return if o.parent then o.parent:GetFullName() .. "." .. o.Name else o.Name
		end
		return o
	end
	local function dm(services: { [string]: any }): any
		return { GetService = function(_, n: string)
			return services[n] or inst(n, "Service")
		end }
	end
	local ws = inst("Workspace", "Service", { inst("BitLevelingStudio", "Folder", { inst("Main", "Script"), inst("Lib", "Folder") }) })
	check(Health.misplacedPlugin(dm({ Workspace = ws })) == "Workspace.BitLevelingStudio", "the plugin dragged into Workspace is found", Health.misplacedPlugin(dm({ Workspace = ws })))
	local renamed = inst("ServerStorage", "Service", { inst("Stuff", "Folder", { inst("MyTools", "Folder", { inst("Main", "Script"), inst("Lib", "Folder"), inst("LifeSimKit", "Folder") }) }) })
	check(Health.misplacedPlugin(dm({ ServerStorage = renamed })) == "ServerStorage.Stuff.MyTools", "a renamed copy one folder down is found by its parts")
	local clean = inst("ServerScriptService", "Service", { inst("LifeSimKit", "Folder", { inst("Install", "Script"), inst("Shared", "Folder") }) })
	check(Health.misplacedPlugin(dm({ ServerScriptService = clean })) == nil, "the installed game alone isn't taken for the plugin")
	Health.reset()
	studio = false
	Health.fail("x", "y")
	Health.print({})
	check(#printed == 2, "a live game prints nothing")
	Loader.globals.game = saved.game
	Loader.globals.print = saved.print
end

-- 2. the real server and client
local h = Rig.boot("pc", { seed = 3 })
Rig.run(h, function()
	h.startApp()
	local S = h.S
	check(S ~= nil and S.Health ~= nil, "the server keeps its systems' health (S.Health)")
	if not (S and S.Health) then
		return
	end
	local Health = S.Health
	local want = { "city", "crews", "world events", "store", "codes", "progress", "guide", "duels", "battles", "surnames", "admin", "live city", "dungeon entry", "duels hall", "hunter level", "market", "forge", "party", "journey" }
	local missing, bad = {}, {}
	for _, name in want do
		local e = Health.get(name)
		if not e then
			table.insert(missing, name)
		elseif e.ok ~= true then
			table.insert(bad, name .. ": " .. tostring(e.note))
		end
	end
	check(#missing == 0, "every server system starts through the report", table.concat(missing, ", "))
	check(#bad == 0, "and each one started", table.concat(bad, "; "))
	local live = h.call("health")
	check(type(live) == "table" and live.ok == false and live.entries == nil, "outside Studio the server keeps its list to itself")
	local studio0 = Health.studio
	Health.studio = function()
		return true
	end
	local res = h.call("health")
	check(type(res) == "table" and res.ok == true and type(res.entries) == "table" and #res.entries >= #want, "in Studio the server answers with its list", res and res.entries and #res.entries)

	-- the client's checks, with a recorder for a Health
	local rec = { list = {}, printed = nil }
	local recorder = {
		ok = function(name, note)
			rec.list[name] = rec.list[name] or { ok = true, note = note }
		end,
		fail = function(name, err)
			rec.list[name] = { ok = false, note = tostring(err) }
		end,
		get = function(name)
			return rec.list[name]
		end,
		print = function(others)
			rec.printed = others
		end,
	}
	recorder.ok("app")
	recorder.ok("city walk")
	recorder.ok("skills")
	local Checks = h.require(h.clientRoot.HealthChecks)
	Checks.WAIT = 0
	local okChecks, errChecks = pcall(Checks.run, recorder, { shared = h.sharedRoot, client = h.clientRoot })
	check(okChecks, "the client's checks run", errChecks)
	local faces, icons, alerts = rec.list.faces, rec.list.icons, rec.list.alerts
	check(faces ~= nil and faces.ok == true, "faces: a Hunter built here has its face drawn", faces and faces.note)
	check(icons ~= nil and icons.ok == true, "icons: every icon draws", icons and icons.note)
	check(alerts ~= nil and alerts.ok == true, "alerts: the alerts load", alerts and alerts.note)
	check(rec.list.animations ~= nil and rec.list["kit/mesh"] ~= nil, "animations and the Mesh API are checked (here they can't load: no ContentProvider)")
	-- (v-models) each group of 3D models has its line: here no models are in the place and the
	-- Mesh API can't build them, so each says blocks and why, and what to press: the plugin's button for
	-- what a kit in the place gives, Roblox's setting for what each device makes for itself
	local MADE_HERE = { characters = true, monsters = true, bosses = true }
	local GROUPS = { "characters", "weapons", "monsters", "bosses", "city" }
	local lines, notBlocks = {}, {}
	for _, g in GROUPS do
		local e = rec.list["models: " .. g]
		if e then
			table.insert(lines, g)
			if e.ok ~= false or not string.find(tostring(e.note), "blocks", 1, true) or not string.find(tostring(e.note), if MADE_HERE[g] then "Allow Mesh / Image APIs" else "PUT THE 3D MODELS IN", 1, true) or (MADE_HERE[g] and string.find(tostring(e.note), "PUT THE 3D", 1, true)) then
				table.insert(notBlocks, g .. ": " .. tostring(e.ok) .. " " .. tostring(e.note))
			end
		end
	end
	check(#lines == #GROUPS, "every group of 3D models has its own line (characters, weapons, monsters, bosses, city)", table.concat(lines, ", "))
	check(#notBlocks == 0, "with no models in the place each says blocks, why, and what to press", table.concat(notBlocks, "; "))
	-- the server's side: blocks there are the clients' to dress
	local srec = { list = {} }
	local srecorder = {
		ok = function(name, note)
			srec.list[name] = { ok = true, note = note }
		end,
		fail = function(name, err)
			srec.list[name] = { ok = false, note = tostring(err) }
		end,
	}
	local ModelHealth = h.require(h.sharedRoot.Hunter.ModelHealth)
	ModelHealth.run(srecorder, h.sharedRoot.Hunter, "server")
	local sbad = {}
	for _, g in GROUPS do
		local e = srec.list["models: " .. g]
		if not (e and e.ok == true and string.find(tostring(e.note), "clients dress", 1, true)) then
			table.insert(sbad, g .. ": " .. tostring(e and e.note))
		end
	end
	check(#sbad == 0, "on the server, no models in the place is fine: the clients dress them", table.concat(sbad, "; "))
	-- with a kit in the place: the mace is a model (turning at its wrist). People, monsters and bosses
	-- aren't the kit's: part 3 makes those
	local MeshLibrary = h.require(h.sharedRoot.Hunter.MeshLibrary)
	local Instance = h.Loader.globals.Instance
	local kit = Instance.new("Model")
	kit.Name = MeshLibrary.KIT_NAME
	for _, role in MeshLibrary.ROLES do
		local m = Instance.new("MeshPart")
		m.Name = role
		m.Parent = kit
	end
	MeshLibrary.setKit(kit)
	local krec = { list = {} }
	local krecorder = {
		ok = function(name, note)
			krec.list[name] = { ok = true, note = note }
		end,
		fail = function(name, err)
			krec.list[name] = { ok = false, note = tostring(err) }
		end,
	}
	ModelHealth.run(krecorder, h.sharedRoot.Hunter, "client")
	MeshLibrary.setKit(nil)
	local kbad = {}
	for _, g in { "weapons" } do
		local e = krec.list["models: " .. g]
		if not (e and e.ok == true and string.find(tostring(e.note), "models: ", 1, true)) then
			table.insert(kbad, g .. ": " .. tostring(e and e.note))
		end
	end
	check(#kbad == 0, "with a kit in the place the weapons are models", table.concat(kbad, "; "))
	local wl = krec.list["models: weapons"]
	check(wl ~= nil and string.find(tostring(wl.note), "turns at the wrist", 1, true) ~= nil, "and the mace has its wrist", wl and wl.note)
	local server = 0
	for _, e in (type(rec.printed) == "table" and rec.printed) or {} do
		if e.side == "server" and e.name == "dungeon entry" then
			server += 1
		end
	end
	check(server == 1, "the block is printed with the server's half in it")
	Health.studio = studio0
end, nil, 600)

-- 3. people, monsters and bosses as a device that can make meshes shows them, and as one that can't: the
-- block's lines come from the makers the game draws them with (GarbClient, MonsterKit), each asked for one
do
	local roblox = require("@lune/roblox")
	local I = roblox.Instance
	-- (these instances have no signals: nothing changes on a sample while it's looked at)
	pcall(roblox.implementMethod, "Instance", "GetAttributeChangedSignal", function()
		return { Connect = function() return { Disconnect = function() end } end }
	end)
	local function lines(allowed: boolean, sends: boolean): { [string]: any }
		local function nothing()
			return { Connect = function() return { Disconnect = function() end } end }
		end
		local n = 0
		local em = setmetatable({}, { __index = function(_, k)
			return function()
				n += 1
				return n
			end
		end })
		local services: any = {
			RunService = { IsClient = function() return true end, IsStudio = function() return true end, RenderStepped = nothing(), Heartbeat = nothing() },
			CollectionService = { GetTagged = function() return {} end, GetInstanceAddedSignal = nothing, GetInstanceRemovedSignal = nothing, AddTag = function() end },
			Players = { GetPlayers = function() return {} end },
			ReplicatedStorage = { FindFirstChild = function() return nil end, WaitForChild = function() return nil end },
			AssetService = {
				CreateEditableMesh = function()
					if not allowed then
						error("EditableMesh is not enabled for this experience", 0)
					end
					return em
				end,
				CreateDataModelContentAsync = function() error("not here", 0) end, -- (the mesh itself, then)
				CreateMeshPartAsync = function() return I.new("MeshPart") end,
			},
		}
		local g: any = { Instance = I, task = require("@lune/task"), warn = function() end, game = { GetService = function(_, name) return services[name] or {} end },
			Content = { fromObject = function(o) return o end } }
		for _, name in { "Vector3", "Vector2", "CFrame", "Color3", "Enum", "UDim", "UDim2", "Font", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence", "NumberSequenceKeypoint", "NumberRange" } do
			g[name] = (roblox :: any)[name]
		end
		Loader.globals = g
		Loader.asked = if sends then nil else "lost" -- (tests/loader: the server keeps the data, and nothing comes)
		Loader.clear()
		local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
		g.workspace = I.new("Folder")
		local ModelHealth = Loader.require(shared.Hunter.ModelHealth)
		ModelHealth.WAIT = if allowed and sends then 60 else 3 -- (a busy machine is slow to build; what never comes needn't be waited for)
		local list = {}
		ModelHealth.run({
			ok = function(name, note) list[name] = { ok = true, note = note } end,
			fail = function(name, err) list[name] = { ok = false, note = tostring(err) } end,
		}, shared.Hunter, "client")
		return list
	end
	local function each(list: any, good: boolean, word: string): string
		local bad = {}
		for _, g in { "characters", "monsters", "bosses" } do
			local e = list["models: " .. g]
			if not (e and e.ok == good and string.find(tostring(e.note), word, 1, true)) then
				table.insert(bad, g .. ": " .. tostring(e and e.note))
			end
		end
		return table.concat(bad, "; ")
	end
	local yes = lines(true, true)
	local why = each(yes, true, "made here by the Mesh API")
	-- (the boss is stood up from the goblin made just before it, as a fight scene does: its kind's mark that
	-- it's dressed must not keep it from its own model)
	check(why == "", "where meshes can be made, people, monsters and bosses are models", why)
	print("        " .. tostring(yes["models: characters"] and yes["models: characters"].note) .. " | " .. tostring(yes["models: bosses"] and yes["models: bosses"].note))
	why = each(lines(false, true), false, "Allow Mesh / Image APIs")
	check(why == "", "where they can't, each says blocks and names the setting", why)
	if Loader.askFor then
		local lost = lines(true, false)
		why = each(lost, false, "data")
		local named = {}
		for _, g in { "characters", "monsters", "bosses" } do
			local e = lost["models: " .. g]
			if e and string.find(tostring(e.note), "Allow Mesh", 1, true) then
				table.insert(named, g)
			end
		end
		check(why == "" and #named == 0, "when the server doesn't send a model's data, each says that, and names no setting", why .. " " .. table.concat(named, ", "))
	end
end

for _, e in h.errors do
	print("  (error) " .. tostring(e))
end
print("health_check: finished, " .. fails .. " failed")
if fails > 0 then
	process.exit(1)
end
