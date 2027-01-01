--[[
	THE HAND AND THE TEAR OF THE OPENING, ALONE (client/Films/Bridge: Beast, Tear), without Roblox: on a bare road, with the
	sunset's light. Frames for tools/films/draw.js.
		lune run tools/films/bridge_beast -- DIR shapes [bhPro,bhClaw]         their shapes, side by side
		lune run tools/films/bridge_beast -- DIR 1.1,1.36,3.98 [--cam=front | side | top | x,y,z,tx,ty,tz or ...,fov] [--low]
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local Loader = require("../../tests/loader")
local CF = require("../../tests/cframe")
local V, C3 = roblox.Vector3, roblox.Color3
Loader.globals = {
	Vector3 = V, CFrame = CF, Color3 = C3, Vector2 = roblox.Vector2, Enum = roblox.Enum, Instance = roblox.Instance, math = math, warn = print, typeof = roblox.typeof or typeof,
	task = { wait = function() end, delay = function() end, spawn = function(f, ...) f(...) end }, debug = debug, os = os,
}
local args, low, eye, only = {}, false, "front", nil
for _, a in process.args do
	if a == "--low" then
		low = true
	elseif string.sub(a, 1, 6) == "--cam=" then
		eye = string.sub(a, 7)
	elseif string.sub(a, 1, 7) == "--only=" then
		only = string.sub(a, 8)
	elseif a ~= "--" then
		table.insert(args, a)
	end
end
local films = Loader.preload(Loader.node("src/client/Films", "Films", nil))
local Shapes, F = Loader.require(films.Shapes), Loader.require(films.FilmMath)
local Bridge = films:FindFirstChild("Bridge")
local Plan = Loader.require(Bridge:FindFirstChild("Plan"))
local PK = require("./previewkit")
PK.Ramp = function(list, k)
	return F.ramp(list, k)
end
local kit = PK.new({ Shapes = Shapes, V = V.new, CF = CF, tier = if low then "low" else "high", many = if low then 0.45 else 1 })
local dir = args[1]
pcall(fs.writeDir, dir)
local rgb = C3.fromRGB
local SUNSET = { sun = Plan.SUN.toward, sunColor = Plan.SUN.color, sunPower = 2.9, ambient = rgb(150, 140, 168), ambientPower = 1, top = rgb(74, 88, 140), horizon = rgb(248, 184, 132), below = rgb(150, 120, 120), haze = Plan.C.haze, hazeDensity = 0.0007, clouds = 0.5, shadow = 90, focus = V.new(6, 12, -34), exposure = 0.1, contrast = 0.08, saturation = 0.04, bloom = 0.16 }
kit:env(SUNSET)

if args[2] == "shapes" then
	Loader.require(Bridge:FindFirstChild("BeastForms")).shapes(Shapes)
	local want = {}
	for _, n in if args[3] then string.split(args[3], ",") else Shapes.names do
		if args[3] or string.sub(n, 1, 2) == "bh" or string.sub(n, 1, 4) == "tear" then
			table.insert(want, n)
		end
	end
	kit:env({ sun = V.new(0.5, 0.6, 0.62), ambientPower = 0.9, shadow = 40, focus = V.new(0, 0, 0) })
	local across, all = math.ceil(math.sqrt(#want * 1.8)), 0
	for i, n in want do
		local m = Shapes.get(n)
		all += #m.t / 3
		print(string.format("%-12s %5d corners %5d triangles  %.1f %.1f %.1f", n, #m.v, #m.t / 3, m.size.X, m.size.Y, m.size.Z))
		local lit = string.find(n, "Lit") or n == "bhCut" or n == "bhEye"
		local p = kit:pool({ mesh = n, n = 1, mat = if lit then "Neon" else "Slate", color = if lit then Plan.C.ember else rgb(150, 144, 178) })
		local k = 3.4 / math.max(m.size.X, m.size.Y, m.size.Z)
		p:set(1, CF.new(((i - 1) % across - (across - 1) / 2) * 4, -math.floor((i - 1) / across) * 4, 0) * CF.Angles(0.3, if args[4] then tonumber(args[4]) :: number else -0.5, 0) * CF.new(-m.mid * k), k)
	end
	print(#want, "shapes", all, "triangles")
	local down = math.ceil(#want / across)
	kit:cam(CF.new(0, -(down - 1) * 2, across * 2.1), 60)
	kit:head(dir)
	kit:shot(dir .. "/shapes")
	return
end

local X: any = { kit = kit, low = low, n = if low then 0.42 else 1, pal = Plan.C, eye = V.new(0, 5, 24) }
local Piles = Loader.require(films.Piles)
X.pile, X.flush = Piles.new(kit, X)
local parts = {}
for _, name in { "Beast", "Tear" } do
	local file = Bridge:FindFirstChild(name)
	if file and (not only or only == name) then
		parts[name] = Loader.require(file).new(kit, X)
	end
end
-- a road, its railings, a Hunter
local slab = kit:pool({ shape = "block", n = 60, mat = "Concrete", color = Plan.C.road })
local bar = kit:pool({ shape = "block", n = 200, mat = "Metal", color = Plan.C.steel })
local lamp = kit:light()
local function road()
	for i = 1, 24 do
		slab:set(i, CF.new(0, -1, 110 - i * 20), V.new(66, 2, 19.7))
	end
	local n = 0
	for _, s in { -1, 1 } do
		for i = 1, 24 do
			local z = 110 - i * 20
			n += 1
			bar:set(n, CF.new(s * 33, 4.4, z), V.new(0.6, 0.6, 20))
			n += 1
			bar:set(n, CF.new(s * 33, 2.4, z), V.new(0.4, 0.4, 20))
			for k = 0, 1 do
				n += 1
				bar:set(n, CF.new(s * 33, 2.2, z + k * 10), V.new(0.7, 4.6, 0.7))
			end
		end
	end
end
local function hunter(t: number)
	local T = Plan.T
	local p = F.at({ { T.launch, Plan.START }, { T.dodge, V.new(0, 1.9, -14) }, { T.charge, V.new(1, 2.6, -24) }, { T.jump, V.new(3, 3, -32) }, { T.hit, V.new(5, 21, -35) }, { T.fast, V.new(5, 26, -38) }, { T.land, V.new(3, 3, -40) }, { T.off, V.new(2, 3, -50) }, { T.dive, V.new(2, 24, -66) } })(t)
	local lie = F.bump(T.launch, T.dodge - 0.06, T.dodge + 0.05, T.charge, t)
	local cf = CF.new(p) * CF.Angles(-0.1 - 1.1 * lie, 0, 0)
	local arm = F.span(T.draw, T.launch, t)
	kit:body({ torso = cf, head = cf * CF.new(0, 1.5, 0), left = cf * CF.new(-1.5, 0, 0) * CF.Angles(-0.3, 0, 0), right = cf * CF.new(1.5, 0.3, -0.5) * CF.Angles(0.4 + 0.8 * arm, 0, 0), leftLeg = cf * CF.new(-0.5, -2, 0) * CF.Angles(0.3, 0, 0), rightLeg = cf * CF.new(0.5, -2, 0) * CF.Angles(-0.3, 0, 0), weapon = cf * CF.new(1.5, -0.4, -1.4) * CF.Angles(-1.2, 0, 0) })
end
local CAMS: any = {
	front = { V.new(-4, 3.2, 21), V.new(3, 17, -30), 72 }, -- (behind the Hunter, low)
	side = { V.new(66, 17, -18), V.new(0, 26, -46), 62 },
	left = { V.new(-62, 14, -10), V.new(6, 20, -42), 62 },
	top = { V.new(4, 92, 4), V.new(4, 0, -36), 62 },
	far = { V.new(-20, 12, 80), V.new(2, 46, -66), 62 },
}
local want = {}
for _, s in string.split(args[2], ",") do
	local a, b, fps = string.match(s, "^([%d%.]+)%-([%d%.]+)/(%d+)$")
	if a then
		for i = 0, math.floor(((tonumber(b) :: number) - (tonumber(a) :: number)) * (tonumber(fps) :: number) + 0.01) do
			table.insert(want, (tonumber(a) :: number) + i / (tonumber(fps) :: number))
		end
	else
		table.insert(want, tonumber(s))
	end
end
table.sort(want)
local cam = CAMS[eye]
if not cam then
	local E = {}
	for i, x in string.split(eye, ",") do
		E[i] = tonumber(x)
	end
	cam = { V.new(E[1], E[2], E[3]), V.new(E[4], E[5], E[6]), E[7] or 66 }
end
X.eye = cam[1]
kit:cam(CF.lookAt(cam[1], cam[2]), cam[3])
local function at(t: number)
	road()
	hunter(t)
	for _, name in { "Tear", "Beast" } do
		if parts[name] then
			parts[name].at(t, t)
		end
	end
	if parts.Tear then
		local c, k = parts.Tear.glow(t)
		if k > 0.02 then
			lamp:set(Plan.GATE.at + V.new(0, -8, 12), c, k * 2.2, 90)
		else
			lamp:off()
		end
	end
	X.flush()
end
local t, first, slow, when = 0, true, 0, 0
at(0)
for _, w in want do
	while t < w - 1e-6 do
		local d = math.min(1 / 30, w - t)
		t += d
		local c = os.clock()
		at(t)
		if os.clock() - c > slow then
			slow, when = os.clock() - c, t
		end
		kit:step(d)
	end
	if first then
		kit:head(dir)
		first = false
	end
	local n, p, b = kit:shot(string.format("%s/t%05.2f", dir, w))
	print(string.format("%5.2f  %5d pieces  %4d particles  %3d beams", w, n, p, b))
end
for _, q in X.piles do
	if q.lost > 0 then
		print("LOST", q.def.mesh or q.def.shape, q.lost, q.worst)
	end
end
print(string.format("the slowest step %.1f ms at %.2f", slow * 1000, when))
