--[[
	THE FIRST SCREEN, AND A GAME THAT STARTS WHOLE (src/first, init.client's wait for every piece).

	  1. the loading screen is up at once, says how much has arrived, and the game takes the same one over:
	     one screen, one bar that never goes back, one line of words
	  2. the game doesn't start while pieces are still arriving, and starts the moment they're in
	  3. pieces that never come don't hold it for good

		lune run tests/first_screen_check [pc|phone]
]]
local process = require("@lune/process")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Loader = require("./loader")
local Rig = require("../tools/ui/rig")
local h = Rig.boot(process.args[1] or "pc", { pack = "BitLeveling", liveCity = true })
h.Harness.asRoblox(true)
local FIRST = fs.readFile("src/first/init.client.luau")
local ENTRY = fs.readFile("src/client/init.client.luau")

local fails, count = 0, 0
local function check(ok: any, msg: string, detail: any?)
	count += 1
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end
local function run(source: string, name: string, script: any)
	local env = table.clone(Loader.globals)
	env.script, env.require = script, Loader.require
	h.vtask.spawn(function()
		local ok, err = pcall(function()
			luau.load(source, { debugName = name, environment = setmetatable(env, { __index = getfenv and getfenv() or nil }) } :: any)()
		end)
		check(ok, name .. ": no error", err)
	end)
end
local function text(name: string): string
	local d = h.find(name)
	return if d then d.Text else "(nothing)"
end

local ended = false
local function driver()
	h.require(h.clientRoot.HunterLive).start = function() end
	local shared, client = h.sharedRoot, h.clientRoot
	-- (the code's folders are stand-ins here: how many pieces have arrived is a number)
	local here = { [shared] = 60, [client] = 20 }
	for node in here do
		rawset(node, "GetDescendants", function()
			return table.create(here[node], true)
		end)
	end
	local function piece()
		here[shared] += 1
	end
	shared:SetAttribute("Pieces", 100)
	client:SetAttribute("Pieces", 20)

	run(FIRST, "first screen", client.UI)
	h.wait(0.8)
	check(h.has("BitLevelingLoading"), "the loading screen itself is up at once")
	local LS = h.ui("LoadingScreen")
	local one = LS.current
	check(string.find(text("Percent"), "^%d+%%$") ~= nil and text("Percent") ~= "100%", "it says how much has arrived", text("Percent"))
	check(text("Step") == LS.WORDS, "and one plain line", text("Step"))

	run(ENTRY, "the game", client)
	h.wait(2)
	check(not one.taken, "nothing starts while pieces are missing")
	for _ = 1, 39 do
		piece()
	end
	h.wait(1)
	check(not one.taken, "not with one missing either")
	piece()
	local function bar(): number
		return tonumber(string.match(text("Percent"), "%d+")) or -1
	end
	local was, back, screens, words = bar(), nil, 1, {}
	for _ = 1, 200 do
		h.wait(0.1)
		if not h.has("BitLevelingLoading") then
			break
		end
		if bar() < was then
			back = was .. " to " .. bar()
		end
		was = bar()
		words[text("Step")] = true
		local n = 0
		for _, d in h.realPlayerGui:GetChildren() do
			n += if d.Name == "BitLevelingLoading" then 1 else 0
		end
		screens = math.max(screens, n)
	end
	local lines = 0
	for _ in words do
		lines += 1
	end
	check(one.taken and screens == 1, "all of them in: the game takes that same screen over, there is never a second", screens)
	check(back == nil and was >= 90, "its bar only goes forward, from the first moment to the end", back or was)
	check(lines == 1, "and it says the same one line all the time", lines)

	-- pieces that never come
	for _, d in h.realPlayerGui:GetChildren() do
		if d.Name == "BitLevelingLoading" then
			d:Destroy()
		end
	end
	shared:SetAttribute("Pieces", 9999)
	run(ENTRY, "the game, never whole", client)
	h.wait(20)
	check(h.has("BitLevelingLoading") or h.has("BitLevelingTitle"), "pieces that never come don't hold the game for good")
end
local okRun, errRun = pcall(Rig.run, h, function()
	local ok, err = xpcall(driver, function(e)
		return tostring(e) .. "\n" .. debug.traceback()
	end)
	check(ok, "the test ran to its end", err)
	ended = true
end)
if not okRun or not ended then
	check(false, "the rig ran to its end", errRun)
end

print(string.format("first_screen_check %s: %d checks, %d FAILED", process.args[1] or "pc", count, fails))
process.exit(if fails == 0 then 0 else 1)
