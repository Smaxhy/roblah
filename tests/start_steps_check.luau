--[[
	THE START, STEP BY STEP, ON A BAD DAY (the owner: "game doesnt load properly in the cutscene and
	overall messy", "intro bugs sometimes with menus that dont load", "bodypart not spawnung").
		lune run tests/start_steps_check                      every case, each in a process of its own
		lune run tests/start_steps_check -- --case slow_phone one of them (--log yes: told second by second)
	The entry script itself (client/init.client) with the real server, the real loading screen, film,
	title and creator, from the first frame until the first card of a life. What other start tests
	leave out: here it is a SLOW computer (a frame is a twelfth of a second, and work takes time:
	tests/harness, Harness.net.work), a phone, one where no mesh may be made, one where the models' data
	comes late or never, a player who already has a life, and SKIP pressed at any moment. Ten times a
	second the screen is looked at as it is painted (what lies over what), and it fails when
	  - the screen is dark: nothing to read, no picture and no film for more than a second
	  - somebody in the film or on the title lacks one of the six limbs, or isn't dressed yet
	  - the film begins over a set that isn't there
	  - SKIP hasn't ended it within a second
	  - something of the film or of the loading screen is still there on the title
	  - a button of the menu isn't there, or the creator, the birth or the first card don't come
	  - anything lands in the console
]]
local process = require("@lune/process")
local args: any = {}
for i, a in process.args do
	if string.sub(a, 1, 2) == "--" then
		args[string.sub(a, 3)] = process.args[i + 1]
	end
end

local CASES: { any } = {
	{ "new_pc", device = "pc1366", what = "somebody new, on a laptop" },
	{ "new_phone", device = "phone", what = "somebody new, on a phone" },
	{ "lived_pc", device = "pc1366", life = true, what = "somebody with a life, on a laptop" },
	{ "slow_pc", device = "pc1366", frame = 1 / 12, work = 0.0006, what = "somebody new, on a slow computer" },
	{ "slow_phone", device = "phone", frame = 1 / 12, work = 0.0012, life = true, what = "somebody with a life, on a slow phone" },
	{ "no_meshes", device = "phone", env = { MESHES = "refused" }, what = "no mesh may be made here" },
	{ "few_meshes", device = "phone", env = { MESH_ROOM = "40" }, what = "a phone with room for forty meshes" },
	{ "late_models", device = "pc1366", env = { MODELS = "asked" }, what = "the models' data comes when it is asked for" },
	{ "lost_models", device = "pc1366", env = { MODELS = "lost" }, what = "the models' data never comes" },
	{ "skip_new", device = "pc1366", skips = { 0, 0.3, 1, 1.8, 2.6, 3.5, 4.1, 4.9, 5.7, 6.2, 6.6 }, what = "SKIP at every moment of it" },
	{ "skip_lived", device = "phone", life = true, skips = { 0, 0.4, 1.5, 4, 6.5 }, what = "SKIP with a life to go back to, on a phone" },
}

if not args.case then
	local bad = {}
	for _, c in CASES do
		print("\n── " .. c[1] .. ": " .. c.what)
		-- (a device makes meshes, unless the case says otherwise)
		local env = { RIG_REAL = "1", MESHES = "made" }
		for k, v in c.env or {} do
			env[k] = v
		end
		if not process.exec("lune", { "run", "tests/start_steps_check", "--", "--case", c[1] }, { stdio = "inherit", env = env }).ok then
			table.insert(bad, c[1])
		end
	end
	if #bad > 0 then
		print("\nstart_steps_check FAILED: " .. table.concat(bad, ", "))
		process.exit(1)
	end
	print("\nstart_steps_check: the way in is whole on every one of them")
	return
end

local case: any = nil
for _, c in CASES do
	case = if c[1] == args.case then c else case
end
assert(case, "no such case: " .. tostring(args.case))
process.env.RIG_REAL, process.env.MESHES = "1", "made"
for k, v in case.env or {} do
	process.env[k] = v
end

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Loader = require("./loader")
local Rig = require("../tools/ui/rig")
local ENTRY = fs.readFile("src/client/init.client.luau")
local h = Rig.boot(case.device, { pack = "BitLeveling", liveCity = true })
h.Harness.net.frame, h.Harness.net.work = case.frame or 0, case.work or 0
-- (a game's own light, as a place file has it, and what the offline engine lacks: the opening film borrows the one and asks for the other)
do
	local C3 = h.roblox.Color3.new
	local light = h.dm:GetService("Lighting")
	for k, v in {
		ClockTime = 14, GeographicLatitude = 41, Brightness = 2, ExposureCompensation = 0, EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1, FogStart = 0, FogEnd = 9000, GlobalShadows = true,
		Ambient = C3(0.5, 0.5, 0.5), OutdoorAmbient = C3(0.5, 0.5, 0.5), FogColor = C3(1, 1, 1), ColorShift_Top = C3(), ColorShift_Bottom = C3(),
	} do
		light[k] = v
	end
	h.roblox.implementMethod("ContentProvider", "PreloadAsync", function() end)
end
local V3 = h.roblox.Vector3
local W, H = h.device.width, h.device.height

local fails, checks, finished = 0, 0, false
local function check(ok: any, what: string, detail: any?)
	checks += 1
	fails += if ok then 0 else 1
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else "\n          " .. tostring(detail)))
	return ok
end

-- ── what the screen shows, as it is painted ──────────────────────────────────
-- every thing on it has its place in the painting order: its screen, then its ZIndex and its turn at
-- each step down. What lies under a full cover isn't seen
local function before(a: { number }, b: { number }): boolean
	for i = 1, math.max(#a, #b) do
		local x, y = a[i] or -math.huge, b[i] or -math.huge
		if x ~= y then
			return x < y
		end
	end
	return false
end
type Look = { words: { string }, shapes: number, pictures: number, cover: string?, film: boolean }
local function look(): Look
	local seen: { any } = {}
	local cover: any, coverAt: { number }? = nil, nil
	local function down(o: any, at: { number }, alpha: number)
		for i, c in o:GetChildren() do
			if c:IsA("GuiObject") then
				if not c.Visible then
					continue
				end
				local mine = table.clone(at)
				table.insert(mine, c.ZIndex)
				table.insert(mine, i)
				local solid = c.BackgroundTransparency < 0.12 and not c:FindFirstChildOfClass("UIGradient")
				if solid and c.Size.X.Scale >= 1 and c.Size.Y.Scale >= 1 and c.Parent and (c.Parent:IsA("ScreenGui") or c.Parent.Size.X.Scale >= 1 and c.Parent.Size.Y.Scale >= 1) then
					local size = h.wrap(c).AbsoluteSize
					if size.X >= W * 0.98 and size.Y >= H * 0.9 and (coverAt == nil or before(coverAt, mine)) then
						cover, coverAt = c, mine
					end
				end
				table.insert(seen, { o = c, at = mine })
				down(c, mine, alpha)
			elseif c:IsA("Folder") then
				down(c, at, alpha)
			end
		end
	end
	for i, g in h.realPlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled then
			down(g, { g.DisplayOrder, i }, 1)
		end
	end
	local out: Look = { words = {}, shapes = 0, pictures = 0, cover = if cover then cover:GetFullName():gsub("^.*PlayerGui%.", "") else nil, film = false }
	for _, s in seen do
		if coverAt == nil or before(coverAt, s.at) then
			local o = s.o
			if (o:IsA("TextLabel") or o:IsA("TextButton")) and #o.Text > 1 and o.TextTransparency < 0.85 then
				table.insert(out.words, o.Text)
			elseif o:IsA("ViewportFrame") and o.ImageTransparency < 0.9 and o:FindFirstChildWhichIsA("BasePart", true) then
				out.pictures += 1
			elseif o:IsA("Frame") and o.BackgroundTransparency < 0.85 then
				out.shapes += 1
			end
		end
	end
	-- (the film is what is behind its screen, while its people and places are in the world: after them the
	-- same screen shows its closing words, or nothing)
	local g = h.realPlayerGui:FindFirstChild("OpeningSevenGui")
	local fade = g and g:FindFirstChild("Dark")
	out.film = fade ~= nil and (fade.BackgroundTransparency > 0.3 or not fade.Visible) and coverAt == nil and h.service("Workspace"):FindFirstChild("Film") ~= nil
	return out
end
-- (something to look at: words, a picture, a drawing of many shapes, or the film)
local function dark(l: Look): boolean
	return #l.words == 0 and l.pictures == 0 and l.shapes < 20 and not l.film
end

local LIMBS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
-- (everybody who stands in the world now: whoever is hidden waits in the wings, off the screen)
local function people(root: any): { any }
	local out = {}
	for _, m in root:GetDescendants() do
		-- (a monster has limbs of its own kind)
		if m:IsA("Model") and (m:GetAttribute("Actor") or m.Name == "FilmHunter") and m:GetAttribute("Gait") == nil and m:FindFirstChild("Torso") and m:FindFirstChild("Head") then
			table.insert(out, m)
		end
	end
	return out
end
local function lacks(m: any): string?
	for _, l in LIMBS do
		if not m:FindFirstChild(l) then
			return m.Name .. " has no " .. l
		end
	end
	return nil
end

-- (which pieces of somebody aren't there yet: said when the test fails)
local function undressed(m: any): string
	local out = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and not d:GetAttribute("GarbLaid") and d:GetAttribute("KitRole") == nil then
			if d:GetAttribute("GarbMesh") ~= nil then
				if not d:GetAttribute("GarbDressed") then
					table.insert(out, "garb " .. d.Name)
				end
			elseif not d:GetAttribute("Dressed") and not d:GetAttribute("KitWeapon") and d.Transparency < 0.95 then
				table.insert(out, d.Name)
			end
		end
	end
	return table.concat(out, " ", 1, math.min(#out, 12))
end

local App: any, Boot: any, Ready: any, Sky: any
local held: any = nil
local function menuUp(): boolean
	return h.find("BitLevelingTitle") ~= nil and (h.has("Play") or h.has("Tile_CONTINUE") or h.has("Tile_NEWLIFE"))
end
local function up(name: string): any
	return h.realPlayerGui:FindFirstChild(name)
end
local ws: any = nil
local function filmFolder(): any
	return ws:FindFirstChild("Film")
end

local function list(t: { [string]: any }): string
	local out = {}
	for k in t do
		table.insert(out, k)
	end
	table.sort(out)
	return table.concat(out, "; ", 1, math.min(#out, 6))
end

-- one start, watched: skipAt = seconds into the film. -> what was seen
local function run(name: string, pref: string, skipAt: number?): any
	pcall(App.reset)
	Boot.hello, Boot.asked = nil, false
	for _, d in h.realPlayerGui:GetChildren() do
		if string.find(d.Name, "^BitLeveling") or d.Name == "OpeningSevenGui" then
			d:Destroy()
		end
	end
	h.gui.Parent:SetAttribute("IntroPref", pref)
	local r: any = { name = name, dark = 0, worst = 0, limbs = {}, halves = {}, said = {}, t0 = h.now() }
	local env = table.clone(Loader.globals)
	env.script = h.clientRoot
	env.require = Loader.require
	local warned0 = #h.errors
	h.vtask.spawn(function()
		local ok, err = pcall(function()
			luau.load(ENTRY, { debugName = "init.client", environment = setmetatable(env, { __index = getfenv and getfenv() or nil }) } :: any)()
		end)
		if not ok then
			r.broke = err
		end
	end)
	local last, darkFrom = h.now(), nil :: number?
	local known: { [any]: boolean } = {}
	local function see()
		local now = h.now()
		local l = look()
		if dark(l) then
			darkFrom = darkFrom or last
			if now - (darkFrom :: number) > r.worst then
				r.worst, r.where = now - (darkFrom :: number), string.format("%.1f s in, under %s", now - r.t0, tostring(l.cover))
			end
		else
			darkFrom = nil
		end
		for _, w in l.words do
			r.said[w] = true
		end
		if l.film then
			r.filmAt = r.filmAt or now
			r.filmEnd = now
			local f = filmFolder()
			if not f or #f:GetDescendants() < 60 then
				r.bare = r.bare or string.format("%.1f s in: %d parts", now - r.t0, if f then #f:GetDescendants() else 0)
			end
			for _, m in if f then people(f) else {} do
				local miss = lacks(m)
				if miss then
					r.limbs[miss] = true
				end
				if not known[m] then
					known[m] = true
					local ok, d, t = pcall(Ready.count, m)
					-- (in Roblox's own parts it is whole too, only simpler)
					if ok and d < t and not Ready.standing(m) then
						r.halves[string.format("%s %d of %d (%s)", m.Name, d, t, undressed(m))] = true
					end
				end
			end
		end
		last = now
		if args.log and now - (r.told or 0) >= 1 then
			r.told = now
			local who = {}
			for _, root in { ws, h.realPlayerGui } do
				for _, m in people(root) do
					local ok, d, t = pcall(Ready.count, m)
					table.insert(who, string.format("%s %s/%s", m.Name, if ok then tostring(d) else "?", if ok then tostring(t) else "?"))
				end
			end
			print(string.format("    %5.1f  %s%s | %s | %s", now - r.t0, if l.film then "FILM " else "", if dark(l) then "DARK" else string.format("%d shapes, %d pictures", l.shapes, l.pictures), table.concat(l.words, " / ", 1, math.min(#l.words, 6)), table.concat(who, ", ")))
		end
	end
	local by = h.now() + 150
	while h.now() < by do
		see()
		local g = up("OpeningSevenGui")
		if g and not r.openAt then
			r.openAt = h.now()
		end
		if skipAt and r.openAt and not r.pressed and h.now() - (if r.filmAt and skipAt > 0 then r.filmAt else r.openAt) >= skipAt and (skipAt == 0 or r.filmAt) then
			local b = g and g:FindFirstChild("Skip")
			if b then
				r.pressed = h.now()
				h.fire(h.wrap(b), "Activated")
			end
		end
		if r.pressed and not r.gone and not filmFolder() then
			r.gone = h.now() - r.pressed
		end
		if args["until"] and r.filmAt and h.now() - r.filmAt > (tonumber(args["until"]) :: number) then
			print("    stopped: " .. list(r.halves) .. " | " .. list(r.limbs))
			-- (you, wherever you wait: how much of you is there, and which of your weapon's shapes are made)
			local Lib = h.require(h.sharedRoot.Hunter.MeshLibrary)
			for m in h.require(h.sharedRoot.Hunter.GarbClient).figs do
				if m.Name == "You" and m.Parent then
					local d, t = Ready.count(m)
					local held = {}
					for _, p in m:GetDescendants() do
						if p:IsA("BasePart") and p:GetAttribute("KitWeapon") then
							local role = Lib.roleOf(p)
							table.insert(held, tostring(role) .. (if Lib.arms and Lib.arms:FindFirstChild(role) then " made" else " still to come"))
						end
					end
					print(string.format("    you: %d of %d; weapon: %s", d, t, table.concat(held, ", ")))
				end
			end
			r.stopped = true
			break
		end
		if menuUp() and not up("BitLevelingLoading") and not up("OpeningSevenGui") and not up("BitLevelingRescue") then
			r.menu = h.now() - r.t0
			break
		end
		h.wait(0.1)
	end
	h.wait(1)
	-- (what the game says on purpose where no mesh may be made, or not all of them, isn't an error)
	r.after = {}
	for i = warned0 + 1, #h.errors do
		local e = tostring(h.errors[i])
		if not string.find(e, "kit: ", 1, true) and not string.find(e, "isn't allowed here", 1, true) then
			table.insert(r.after, e)
		end
	end
	return r
end
local function leftOver(): { string }
	local out = {}
	for _, n in { "OpeningSevenGui", "BitLevelingLoading", "BitLevelingRescue", "BitLevelingCurtain", "TitleWipe" } do
		if up(n) then
			table.insert(out, n)
		end
	end
	local f = filmFolder()
	if f then
		table.insert(out, f.Name)
	end
	local wings = up("ActorsWings")
	if wings and #people(wings) > 0 then
		table.insert(out, #people(wings) .. " people of the film in the wings")
	end
	local music = h.service("SoundService"):FindFirstChild("OpeningMusic")
	if music and music.Volume > 0.05 then
		table.insert(out, "the film's music")
	end
	return out
end
local function judge(r: any, n: string)
	check(r.broke == nil, n .. "the entry script ran", r.broke)
	check(r.menu ~= nil, n .. string.format("the menu is there after %.1f s (the film: %s)", r.menu or -1, if r.filmAt then string.format("from %.1f to %.1f s", r.filmAt - r.t0, r.filmEnd - r.t0) else "none"))
	check(r.worst <= 1, n .. string.format("never dark for more than a second (%.1f s at most)", r.worst), r.where)
	check(next(r.limbs) == nil, n .. "everybody in the film has six limbs", list(r.limbs))
	check(next(r.halves) == nil, n .. "and is dressed when they are first seen", list(r.halves))
	check(r.bare == nil, n .. "the film has its set from its first picture", r.bare)
	local left = leftOver()
	check(#left == 0, n .. "nothing of the loading screen or the film is left on the title", table.concat(left, ", "))
	check(#r.after == 0, n .. "nothing lands in the console", table.concat(r.after, "\n          ", 1, math.min(#r.after, 4)))
end

local function driver()
	h.require(h.serverRoot).start()
	App, Boot = h.require(h.clientRoot.App), h.require(h.clientRoot.Boot)
	Ready, Sky = h.require(h.clientRoot.FigureReady), h.require(h.clientRoot.BackdropSkyline)
	ws = h.service("Workspace")
	h.App = App
	h.wait(1)
	-- (the city behind the title is a picture of its own, tested by itself: here it stands at once)
	Sky.isReady = function()
		return true
	end
	Sky.isLite = function()
		return h.device.touch == true
	end
	Sky.stage = function()
		return {}
	end
	Sky.point = function(x: number, y: number, z: number)
		return V3.new(x, y, z)
	end
	Sky.hold = function(fn: any)
		held = fn
	end
	h.vtask.spawn(function()
		while true do
			h.vtask.wait()
			if held then
				local ok, err = pcall(held, 1 / 60)
				if not ok then
					table.insert(h.errors, "the title's camera: " .. tostring(err))
					held = nil
				end
			end
		end
	end)
	-- (the city's own code isn't what is tested here, and it starts once in a process)
	h.require(h.clientRoot.HunterLive).start = function() end
	if case.life then
		h.call("hello")
		h.call("openingDone", { openingFinished = true })
		local made = h.call("newLife", { difficulty = "normal" })
		check(made and made.ok ~= false and h.serverLife() ~= nil, "a life was lived here before", made and made.error)
	end

	if case.skips then
		for _, at in case.skips do
			local r = run("skip", if case.life then "short" else "full", at)
			local n = string.format("SKIP %.1f s into it: ", at)
			check(r.pressed ~= nil and r.gone ~= nil and r.gone <= 1, n .. string.format("over in %.2f s", r.gone or -1), if r.pressed then "still there" else "there was no SKIP")
			check(r.menu ~= nil and r.pressed ~= nil and r.t0 + r.menu - r.pressed < 4, n .. string.format("the menu %.1f s later", (r.menu or 0) + r.t0 - (r.pressed or 0)))
			check(r.worst <= 1, n .. string.format("never dark for more than a second (%.1f s at most)", r.worst), r.where)
			local left = leftOver()
			check(#left == 0, n .. "nothing of it is left on the title", table.concat(left, ", "))
			check(#r.after == 0 and not r.broke, n .. "nothing lands in the console", r.broke or table.concat(r.after, "\n          ", 1, math.min(#r.after, 4)))
		end
		finished = true
		return
	end

	local r = run(case[1], if case.life then "short" else "full")
	if r.stopped then
		finished = true
		return
	end
	judge(r, "")
	-- the title: its own figure, whole, and every button that should be there
	h.ctx = App.ctx
	h.state = h.ctx and h.ctx.state
	h.actions = h.ctx and h.ctx.actions
	h.wait(4)
	local stood = people(ws)
	local miss = nil
	for _, m in stood do
		miss = miss or lacks(m)
	end
	check(#stood > 0 and miss == nil, string.format("on the title stands somebody whole (%d)", #stood), miss or "nobody")
	for _, b in if case.life then { "Tile_CONTINUE", "Tile_CITY", "Tile_NEWLIFE", "Tile_LIVES", "Tile_FRIENDS", "More_SETTINGS" } else { "Play", "Tile_LIVES", "Tile_FRIENDS", "More_CHARACTER", "More_SETTINGS" } do
		check(h.has(b), "the title has " .. b)
	end
	if case.life then
		h.press("Tile_CONTINUE")
		h.wait(1.5)
		local l = look()
		check(not h.has("BitLevelingTitle") and not dark(l), "CONTINUE: your life is on the screen")
		finished = true
		return
	end
	-- the creator, the birth, the first card
	h.press("Play")
	h.wait(0.6)
	check(h.press("Go"), "YOUR NEW LIFE has its button")
	local t0, worst, from = h.now(), 0, nil :: number?
	local function until_(fn: () -> any, max: number): number?
		local began = h.now()
		while h.now() - began < max do
			if dark(look()) then
				from = from or h.now()
				worst = math.max(worst, h.now() - (from :: number))
			else
				from = nil
			end
			if fn() then
				return h.now() - began
			end
			h.wait(0.1)
		end
		return nil
	end
	local made = until_(function()
		return h.has("QuickStart")
	end, 6)
	check(made ~= nil and made < 2.5, string.format("the creator %.1f s after the press", made or -1))
	h.wait(1.5)
	local figures, whole = 0, nil :: string?
	for _, m in h.realPlayerGui:GetDescendants() do
		if m:IsA("Model") and m.Name == "PlainBody" and not m:FindFirstChild("Torso") then
			-- (the same figure in Roblox's own parts, client/FigureReady: something of it on every limb)
			figures += 1
			local on: { [string]: boolean } = {}
			for _, d in m:GetChildren() do
				if d:IsA("BasePart") and d.Transparency < 0.9 then
					on[d:GetAttribute("Limb") or d.Name] = true
				end
			end
			for _, l in LIMBS do
				whole = whole or if on[l] then nil else "the plain one has nothing on its " .. l
			end
		elseif m:IsA("Model") and m:FindFirstChild("Head") and m:FindFirstChild("Torso") and m.Torso.CFrame.Y > -100 then
			figures += 1
			whole = whole or lacks(m)
		end
	end
	check(figures > 0 and whole == nil, string.format("your figure stands in it with six limbs (%d)", figures), whole or "nobody stands there")
	for _, w in { { "family", "FamilySpin", 9 }, { "talent", "TalentSpin", 11 } } do
		h.press("Tab_" .. w[1])
		h.wait(0.5)
		if h.has(w[2]) then
			h.press(w[2])
			h.wait(w[3])
		end
	end
	local born = nil
	for _ = 1, 3 do
		h.press("BeBorn")
		born = until_(function()
			return h.state and h.state.life ~= nil and h.state.life.alive and not h.has("QuickStart")
		end, 20)
		if born then
			break
		end
	end
	check(born ~= nil, string.format("BE BORN: the life begins (%.1f s)", born or -1))
	local card = until_(function()
		local n = 0
		for _, o in h.realPlayerGui:GetDescendants() do
			n += if o:IsA("GuiButton") and string.find(o.Name, "^Choice") and h.visible(o) then 1 else 0
		end
		return n >= 2
	end, 30)
	check(card ~= nil, string.format("the first card, with its choices, %.1f s later", card or -1))
	check(worst <= 1, string.format("and never a dark screen on the way (%.1f s at most, %.0f s in all)", worst, h.now() - t0))
	finished = true
end

local okRun, errRun = pcall(Rig.run, h, function()
	local ok, err = xpcall(driver, function(e)
		return tostring(e) .. "\n" .. debug.traceback()
	end)
	if not ok then
		check(false, "the test ran to its end", err)
		finished = true
	end
end, nil, 7200)
if not okRun or not finished then
	check(false, "the rig ran to its end", errRun)
end
print(string.format("start_steps_check (%s): %s", case[1], if fails == 0 then "all " .. checks .. " checks passed" else fails .. " of " .. checks .. " FAILED"))
process.exit(if fails == 0 then 0 else 1)
