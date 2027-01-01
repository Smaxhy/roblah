--[[
	A FILM'S FRAMES, WITHOUT ROBLOX (client/Films): runs it from its start in steps of a thirtieth of a second
	on tools/films/previewkit and writes down the frames asked for; tools/films/draw.js draws them.
		lune run tools/films/shoot -- NAME DIR 0.5,1.4,2.2        single seconds
		lune run tools/films/shoot -- NAME DIR 0-18.5/12          every twelfth of a second
		lune run tools/films/shoot -- shapes DIR                  all shapes, side by side
		lune run tools/films/shoot -- reel:sand DIR 0.2,0.6       a move of the Arch Monarch's (tools/films/Reel.luau)
		lune run tools/films/shoot -- bodies DIR measure_end,golem_lord [--stone]      great bodies, side by side
	--from=18: begins there instead of at 0 (quick looks at a late part).  --low: as a weak phone gets it. --cam=x,y,z,tx,ty,tz: another place to look from
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("../../tests/loader")
local CF = require("../../tests/cframe")
local V = roblox.Vector3
Loader.globals = {
	Vector3 = V, CFrame = CF, Color3 = roblox.Color3, Vector2 = roblox.Vector2, Enum = roblox.Enum, Instance = roblox.Instance, math = math, warn = print, typeof = roblox.typeof or typeof,
	task = { wait = function() end, delay = function() end, spawn = function(f, ...) f(...) end }, debug = debug, os = os,
}
local timed = false
local from = 0
local args, low, eye, stone, points, who, page = {}, false, nil, false, false, 1, { 1280, 720 }
for _, a in process.args do
	if a == "--low" then
		low = true
	elseif a == "--stone" then
		stone = true
	elseif a == "--" then
		continue
	elseif string.sub(a, 1, 6) == "--cam=" then
		eye = string.split(string.sub(a, 7), ",")
	elseif string.sub(a, 1, 6) == "--who=" then
		who = tonumber(string.sub(a, 7)) :: number -- (which stand-in Hunter)
	elseif string.sub(a, 1, 7) == "--page=" then
		local w, h = string.match(a, "=(%d+)x(%d+)") -- (the screen its words are laid out for: --page=844x390)
		page = { tonumber(w) :: number, tonumber(h) :: number }
	elseif a == "--time" then
		timed = true -- (what each of its modules costs, in thousandths of a second)
	elseif string.sub(a, 1, 7) == "--from=" then
		from = tonumber(string.sub(a, 8)) :: number -- (jumps there first: a film is worked out from its second alone; only what was thrown before is missing)
	elseif a == "--points" then
		points = true -- (where the heads, hands and blades of a film's actors are: to put the next thing in the right place)
	else
		table.insert(args, a)
	end
end
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals.game = { GetService = function(_, service)
	return { WaitForChild = function(_, what)
		return if service == "ReplicatedStorage" and what == "LifeSim" then shared else nil
	end, FindFirstChild = function()
		return nil
	end }
end }
local client = Loader.node("src/client", "Client", nil)
local films = Loader.preload(client:FindFirstChild("Films"))
local Shapes = Loader.require(films.Shapes)
local F = Loader.require(films.FilmMath)
local PK = require("./previewkit")
local hunter = Loader.node("src/shared/Hunter", "Hunter", nil)
PK.Bodies = Loader.require(films.Bodies)
PK.Bodies.MonsterKit = Loader.require(hunter:FindFirstChild("MonsterKit"))
PK.Bodies.MonsterSolids = Loader.require(hunter:FindFirstChild("MonsterSolids"))
Loader.require(films.Actor).Anim = Loader.require(client:FindFirstChild("Beneath"):FindFirstChild("Anim"))
PK.Ramp = function(list, k)
	return F.ramp(list, k)
end
local kit = PK.new({ Shapes = Shapes, V = V.new, CF = CF, tier = if low then "low" else "high", many = if low then 0.45 else 1 })
kit.who = who
kit.pageSize = page
kit.Lettering = Loader.require(films.Lettering)
local name, dir = args[1], args[2]
pcall(fs.writeDir, dir)
local DAY = { sun = V.new(0.4, 0.75, 0.5), sunColor = roblox.Color3.new(1, 0.96, 0.88), sunPower = 2.6, ambient = roblox.Color3.new(0.6, 0.68, 0.8), ambientPower = 0.75, top = roblox.Color3.new(0.2, 0.42, 0.8), horizon = roblox.Color3.new(0.74, 0.84, 0.93) }
-- (the shapes a film brings along: named after it, "Volcano:shapes")
local of, what = string.match(name, "^(%a+):(%a+)$")
if of and of ~= "reel" then
	Loader.require(films:FindFirstChild(of):FindFirstChild("Mount") or films:FindFirstChild(of):FindFirstChild("Forms")).shapes(Shapes)
	name = what
end
if name == "shapes" then
	local n, tris = 0, 0
	kit:env(DAY)
	kit:env({ shadow = 40, focus = V.new(0, 0, 0) })
	local want = if args[3] then string.split(args[3], ",") else Shapes.names
	local across = math.ceil(math.sqrt(#want * 1.8))
	for i, s in want do
		local m = Shapes.get(s)
		tris += #m.t / 3
		print(string.format("%-12s %5d corners %5d triangles  %s", s, #m.v, #m.t / 3, tostring(m.size)))
		local p = kit:pool({ mesh = s, n = 1, mat = if string.find(s, "Edge") or string.find(s, "Vein") or string.find(s, "Lava") or string.find(s, "Core") then "Neon" else "SmoothPlastic", color = roblox.Color3.new(0.75, 0.75, 0.78) })
		local k = 3.2 / math.max(m.size.X, m.size.Y, m.size.Z)
		p:set(1, CF.new(((i - 1) % across - (across - 1) / 2) * 4, -math.floor((i - 1) / across) * 4, 0) * CF.Angles(0.25, 0.5, 0) * CF.new(-m.mid * k), k)
	end
	print(#want, "shapes", tris, "triangles")
	local down = math.ceil(#want / across)
	kit:cam(CF.new(0, -(down - 1) * 2, across * 2.1), 60)
	kit:head(dir)
	kit:shot(dir .. "/shapes")
	return
end
if name == "bodies" then
	kit:env(DAY)
	kit:env({ shadow = 90, focus = V.new(0, 10, 0) })
	local ids = string.split(args[3], ",")
	local across = math.min(8, #ids)
	local C = roblox.Color3.fromRGB
	for i, id in ids do
		-- (the_system@raise_hand@1@calm: in a pose of client/Beneath/Anim, so far into it, in that form)
		local w = string.split(id, "@")
		local root = CF.new(((i - 1) % across - (across - 1) / 2) * 15, -math.floor((i - 1) / across) * 21, 0) * CF.Angles(0, math.pi + 0.45, 0)
		local o = { tall = 16, stone = if stone then { C(20, 22, 28), C(150, 154, 170) } else nil }
		if w[2] then
			local a = Loader.require(films.Actor).new(kit, w[1], o)
			a:line({ { 0, a.pose("idle") }, { 1, a.pose(w[2]) } })
			a.r:form(w[4] or "calm")
			a:at(tonumber(w[3]) or 1, root)
		else
			local r = kit:rig(id, o)
			if r then
				r:pose({}, root)
			end
		end
	end
	local down = math.ceil(#ids / across)
	kit:cam(CF.new(0, 9 - (down - 1) * 10.5, math.max(across * 11.5, down * 20)), 60)
	kit:head(dir)
	kit:shot(dir .. "/bodies")
	return
end
local film: any
if string.sub(name, 1, 5) == "reel:" then
	kit:env(DAY)
	local Core = Loader.require(client:FindFirstChild("ArchFx"):FindFirstChild("Core"))
	film = (require("./Reel") :: any)(Core, F, V, CF, roblox.Color3.fromRGB).new(kit, string.sub(name, 6), low)
else
	local Film = Loader.require(films:FindFirstChild(name))
	film = Film.new(kit, { seed = 1, at = CF.new(0, 0, 0) })
end
local spent: { [string]: number } = {}
if timed then
	for n, m in film.X do
		if type(m) == "table" and type(rawget(m, "at")) == "function" then
			local was = m.at
			m.at = function(...)
				local c = os.clock()
				was(...)
				spent[n] = (spent[n] or 0) + os.clock() - c
			end
		end
	end
end
local want = {}
local a, b, fps = string.match(args[3], "^([%d%.]+)%-([%d%.]+)/(%d+)$")
if a then
	local t = tonumber(a) :: number
	while t <= (tonumber(b) :: number) + 1e-6 do
		table.insert(want, t)
		t += 1 / (tonumber(fps) :: number)
	end
else
	for _, t in string.split(args[3], ",") do
		table.insert(want, tonumber(t))
	end
end
table.sort(want)
local t, step = 0, 1 / 30
film.at(0)
if from > 0 then
	t = from
	film.at(t)
end
local first = true
local clock = os.clock()
local worst, worstAt = 0, 0
for _, w in want do
	while t < w - 1e-6 do
		local d = math.min(step, w - t)
		t += d
		local c0 = os.clock()
		film.at(t)
		local c = os.clock() - c0
		if c > worst then
			worst, worstAt = c, t
		end
		kit:step(d)
	end
	kit.now = t
	if points then
		local X = film.X
		local function say(n: string, p: any)
			print(string.format("  %5.2f %-22s %7.1f %7.1f %7.1f", w, n, p.X, p.Y, p.Z))
		end
		say("hunter", X.P)
		local C = X.clash -- (a fight in the middle of it, with actors of its own)
		local own = w - (film.before or 0) -- (a film whose own clock begins later)
		if C and (own < C.from or own >= C.to) then
			C = nil
		end
		if C and C.hunter or X.hunter then
			say("hunter's tip", (if C then C.hunter else X.hunter).tip)
		end
		for n, a in (if C then C.actors elseif X.cast then X.cast.actors else nil) or {} do
			if a.root then
				for _, j in { "ArmR", "ForeR", "ArmL", "ForeL", "HandL", "Chest", "Head" } do
					say(n .. " " .. j, a.r:at(j, a.i).Position)
				end
				say(n .. " head", a:point("Eyes"))
				say(n .. " hand", (a.r:at("HandR", a.i) * CF.new()).Position)
				for _, q in { "Tip", "TipL", "Palm", "Pinch", "Heart" } do
					if a.r.design.points and a.r.design.points[q] then
						say(n .. " " .. q, a:point(q))
					end
				end
			end
		end
	end
	if eye then
		local E = {}
		for i, x in eye do
			E[i] = tonumber(x)
		end
		kit:cam(CF.lookAt(V.new(E[1], E[2], E[3]), V.new(E[4], E[5], E[6])), E[7] or 70)
	end
	if first then
		kit:head(dir)
		first = false
	end
	if timed then
		table.clear(spent)
		local c = os.clock()
		film.at(w)
		local line = string.format("  %5.2f all %.1f", w, (os.clock() - c) * 1000)
		for n, x in spent do
			line ..= string.format("  %s %.1f", n, x * 1000)
		end
		print(line)
	end
	local pieces, parts, beams = kit:shot(string.format("%s/t%05.2f", dir, w))
	print(string.format("%5.2f  %5d pieces  %4d particles  %3d beams", w, pieces, parts, beams))
end
print(string.format("%.1f s; the slowest step %.1f ms at %.2f", os.clock() - clock, worst * 1000, worstAt))
