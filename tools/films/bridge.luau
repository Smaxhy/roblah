--[[
	THE OPENING'S BRIDGE, ALONE (client/Films/Bridge: Place, Beyond), to look at without its Director: the place with its own
	light, from a few fixed lenses.
		lune run tools/films/bridge -- DIR hero,eye,back [--t=0.2] [--low] [--bare]      LENS below; --bare: no meshes at all
		lune run tools/films/bridge -- DIR count      how many shapes, triangles, pieces
		lune run tools/films/bridge -- DIR seen       which pieces the film's own lens ever sees, and how near it comes to them
		lune run tools/films/bridge -- DIR lens       where the film's lens is, and which stones come within four studs of it
		lune run tools/films/bridge -- DIR time       how long the whole film needs for a frame, and each of its parts: the
		                                              best of three runs (thousandths of a second; a busy computer is slower)
	then tools/films/draw.js DIR, as for any film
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
local args, low, when = {}, false, nil
for _, a in process.args do
	if a == "--low" then
		low = true
	elseif a == "--bare" then
		process.env.PLAIN = "1" -- (as tools/films/previewkit has it)
	elseif string.sub(a, 1, 4) == "--t=" then
		when = tonumber(string.sub(a, 5))
	elseif a ~= "--" then
		table.insert(args, a)
	end
end
local films = Loader.preload(Loader.node("src/client/Films", "Films", nil))
local Shapes = Loader.require(films.Shapes)
local Piles = Loader.require(films.Piles)
local Bridge = films:FindFirstChild("Bridge")
local Place, Plan = Loader.require(Bridge:FindFirstChild("Place")), Loader.require(Bridge:FindFirstChild("Plan"))
local PK = require("./previewkit")
local F = Loader.require(films.FilmMath)
PK.Ramp = F.ramp
local kit = PK.new({ Shapes = Shapes, V = V.new, CF = CF, tier = if low then "low" else "high", many = if low then 0.45 else 1 })
local X: any = { low = low, n = if low then 0.42 else 1, pal = Plan.C }
local flush
X.pile, flush = Piles.new(kit, X)
local P = Place.new(kit, X)
local Beyond = Loader.require(Bridge:FindFirstChild("Beyond"))
local Y = Beyond.new(kit, X)
-- (his way in there, as the Director has it: the lens is behind him)
local way = F.at({ { 5.5, V.new(0, 0, 0) }, { 5.58, V.new(0.4, 0.5, -8) }, { 5.8, V.new(0.8, 0.4, -23) }, { 6.05, V.new(0.4, -0.2, -36.5) }, { 6.3, V.new(0.2, -0.4, -48) } })
-- eye, what it looks at, field, when
local LENS: { [string]: any } = {
	hero = { V.new(17, 4.2, 27), V.new(-3, 5, -20), 70, 0.05 },
	pass = { V.new(3.4, 3.8, 20), V.new(6, 4, -10), 72, 0.12 },
	door = { V.new(2.2, 4.1, 11.5), V.new(9, 2.8, 15), 70, 0.12 },
	nose = { V.new(6.4, 4.4, 4), V.new(9.4, 2.4, 15), 66, 0.12 },
	eye = { V.new(3, 4.6, 9), V.new(-4, 14, -60), 74, 0.25 },
	left = { V.new(4, 5, 4), V.new(-60, 22, -50), 74, 0.25 },
	sun = { V.new(6, 6, 8), V.new(-74, 20, -66), 60, 0.25 },
	right = { V.new(-6, 5, 6), V.new(60, 16, -50), 74, 0.25 },
	back = { V.new(-5, 4, -14), V.new(3, 9, 40), 70, 0.25 },
	high = { V.new(46, 62, 52), V.new(-8, 0, -50), 70, 0.25 },
	over = { V.new(-90, 70, 60), V.new(0, 20, -70), 72, 0.25 },
	side = { V.new(150, 6, 10), V.new(0, 20, -70), 72, 0.25 },
	hand = { V.new(-6, 7, 6), V.new(12, 0, -34), 66, 0.25 },
	low = { V.new(-3, 1.6, 7), V.new(6, 9, -60), 78, 0.25 },
	claws = { V.new(-7, 5, 9), V.new(8, 0, -12), 74, 1.6 },
	wide = { V.new(-22, 26, 22), V.new(14, 0, -18), 70, 2.35 },
	pit = { V.new(-20, 20, -18), V.new(8, 0, -44), 70, 5.1 },
	gone = { V.new(8, 9, -4), V.new(33, 2, -22), 72, 2.3 },
	rail = { V.new(6, 6, 6), V.new(33, 2, -20), 70, 1.7 },
	shot1 = { V.new(3.3, 1.3, 13), V.new(0, 20, -50), 76, 1.0 },
	shot2 = { V.new(-1.9, 0.9, 18.4), V.new(2, 10.5, -30), 78, 1.6 },
	shot3 = { V.new(-13, 1, -2), V.new(2, 3, -12), 80, 2.86 },
	after = { V.new(-6, 2.6, -14), V.new(2, 6, -50), 74, 4.8 },
	in1 = { nil, nil, 92, 5.58 }, in2 = { nil, nil, 92, 5.67 }, in3 = { nil, nil, 91, 5.76 }, in4 = { nil, nil, 90, 5.85 }, in5 = { nil, nil, 88, 5.92 }, in6 = { nil, nil, 84, 6.03 }, in7 = { nil, nil, 78, 6.13 }, in8 = { nil, nil, 76, 6.2 },
	jump = { V.new(14, 40, 12), V.new(-10, 18, -70), 74, 3.5 },
}
local dir = args[1]
pcall(fs.writeDir, dir)
local t = 0
local function to(want: number)
	while t < want - 1e-6 do
		local d = math.min(1 / 60, want - t)
		t += d
		P.at(t, t)
		Y.at(t, t, 0)
		flush()
		kit:step(d)
	end
	P.at(t, t)
	Y.at(t, t, 0)
	flush()
	kit.now = t
end
if args[2] == "time" then
	local Film = Loader.require(Bridge)
	local best: { [string]: { [string]: number } } = {} -- (second -> part -> time)
	local seconds = {}
	for _ = 1, 3 do
		local film = Film.new(PK.new({ Shapes = Shapes, V = V.new, CF = CF, tier = if low then "low" else "high", many = 0.2 }))
		local spent: { [string]: number } = {}
		for n, m in film.X do
			if type(m) == "table" and type(rawget(m, "at")) == "function" and n ~= "kit" then
				local was = m.at
				m.at = function(...)
					local c = os.clock()
					was(...)
					spent[n] = (spent[n] or 0) + os.clock() - c
				end
			end
		end
		local k2 = film.X.kit
		local c = 0
		for _, n in { "cam", "env" } do
			local was = k2[n]
			k2[n] = function(...)
				was(...)
				spent["to " .. n] = os.clock() - c
			end
		end
		for i = 0, 7 * 30 - 1 do
			table.clear(spent)
			c = os.clock()
			film.at(i / 30)
			spent.all = os.clock() - c
			local key = string.format("%.2f", i / 30)
			if not best[key] then
				best[key] = {}
				table.insert(seconds, key)
			end
			for n, x in spent do
				best[key][n] = math.min(best[key][n] or 1e9, x)
			end
		end
	end
	local parts = { "all", "place", "beyond", "beast", "tear", "cut", "hunter", "to cam", "to env" }
	print("second  " .. table.concat(parts, "  "))
	local most: { [string]: { any } } = {}
	for i, key in seconds do
		local line = key
		for _, n in parts do
			local x = (best[key][n] or 0) * 1000
			line ..= string.format("  %6.1f", x)
			if not most[n] or x > most[n][1] then
				most[n] = { x, key }
			end
		end
		if i % 6 == 1 then
			print(line)
		end
	end
	for _, n in parts do
		print(string.format("  most %-8s %5.1f ms at %s", n, most[n][1], most[n][2]))
	end
	return
end
if args[2] == "seen" then
	-- what of it the film's own lens ever has in its picture (a wide phone's: 2.3 to 1), and how near it comes
	local k2 = PK.new({ Shapes = Shapes, V = V.new, CF = CF, tier = if low then "low" else "high", many = 0 })
	local film = Loader.require(Bridge).new(k2)
	local near: any = {}
	for i = 0, math.floor(Plan.T.title * 30) do
		film.at(i / 30)
		local lens = math.tan(math.rad(k2.fov / 2))
		local inv = k2.camera:Inverse()
		for _, p in k2.pools do
			near[p] = near[p] or {}
			local mid = if p.def.mesh then Shapes.box(p.def.mesh).mid else V.new(0, 0, 0)
			for j = 1, p.top do
				if p.on[j] and p.t[j] < 0.98 then
					local cf = inv * p.cf[j]
					local half, c = p.s[j] * p.size / 2, mid * p.s[j]
					-- (out of it: all eight corners on the far side of one of its planes)
					local out = { 0, 0, 0, 0, 0 }
					local d = 1e9
					for e = 0, 7 do
						local q = cf * (c + V.new(if e % 2 == 0 then half.X else -half.X, if e % 4 < 2 then half.Y else -half.Y, if e < 4 then half.Z else -half.Z))
						local w = -q.Z * lens
						out[1] += if q.Z > -0.1 then 1 else 0
						out[2] += if q.X > w * 2.3 then 1 else 0
						out[3] += if q.X < -w * 2.3 then 1 else 0
						out[4] += if q.Y > w then 1 else 0
						out[5] += if q.Y < -w then 1 else 0
						d = math.min(d, q.Magnitude)
					end
					local seen = out[1] < 8 and out[2] < 8 and out[3] < 8 and out[4] < 8 and out[5] < 8
					if seen and not near[p][j] and p.def.mesh and p.size.Magnitude > 15 then
						-- (a large box may reach round the corner of the picture: some of its own corners have to be in it)
						seen, d = false, 1e9
						local v = Shapes.get(p.def.mesh).v
						for e = 1, #v, math.max(1, math.floor(#v / 400)) do
							local q = cf * (c + v[e] * p.s[j])
							local w = -q.Z * lens * 1.1
							if q.Z < 0 and math.abs(q.X) < w * 2.3 and math.abs(q.Y) < w then
								seen, d = true, math.min(d, q.Magnitude)
							end
						end
					end
					if seen then
						near[p][j] = math.min(near[p][j] or 1e9, d)
					end
				end
			end
		end
	end
	local bare = process.env.PLAIN == "1"
	for _, p in k2.pools do
		if if bare then p.def.mesh and p.def.only else p.def.instead then
			continue
		end
		local line, n = "", 0
		for j = 1, p.top do
			local d = near[p][j]
			n += if d then 1 else 0
			line ..= if d then string.format(" %.0f", d) else " -"
		end
		local name = p.def.mesh or p.def.shape
		if bare then
			name = (p.def.instead or name) .. " as " .. (p.def.like or p.def.shape or "ball")
		end
		print(string.format("  %-20s %3d of %3d seen; nearest:%s", name, n, p.top, string.sub(line, 1, 420)))
	end
	return
end
if args[2] == "lens" then
	-- where the film's own lens is, and what flies or lies within four studs of it
	local k2 = PK.new({ Shapes = Shapes, V = V.new, CF = CF, tier = if low then "low" else "high", many = 0 })
	local film = Loader.require(Bridge).new(k2)
	for i = 0, math.floor(Plan.T.title * 30) do
		film.at(i / 30)
		local e = k2.camera.Position
		local line = ""
		local inv = k2.camera:Inverse()
		for _, p in k2.pools do
			if p.none then
				continue
			end
			for j = 1, p.top do
				if p.on[j] and p.t[j] < 0.98 and (p.def.mesh == "brChunk" or p.def.mesh == "rock1" or p.def.mesh == "rock2" or p.def.shape == "cyl") then
					local r = p.s[j].Magnitude * 0.45 * (if p.def.shape then 1 else p.size.X)
					local q = inv * p.cf[j].Position
					local d = q.Magnitude - r
					if d < 4 and q.Z < r then
						line ..= string.format("  %s %d: %.1f (%.1f across)", p.def.mesh or p.def.shape, j, d, r * 2)
					end
				end
			end
		end
		if line ~= "" or i % 6 == 0 then
			print(string.format("%.2f  %.1f %.1f %.1f%s", i / 30, e.X, e.Y, e.Z, line))
		end
	end
	return
end
if args[2] == "count" then
	to(when or 0.2)
	local shapes, tris, pieces = {}, 0, 0
	local per = {}
	local bare = process.env.PLAIN == "1"
	for _, p in kit.pools do
		local n = 0
		-- (what is not there: see client/Films/Kit, standIn)
		local none = if bare then p.def.mesh and p.def.only else p.def.instead
		for i = 1, if none then 0 else p.top do
			if p.on[i] then
				n += 1
			end
		end
		pieces += n
		local name = p.def.mesh or p.def.shape
		if bare and not none then
			name = (p.def.instead or name) .. " as " .. (p.def.like or p.def.shape or "ball")
		end
		local e = if p.def.mesh and not bare then #Shapes.get(p.def.mesh).t / 3 elseif p.def.shape == "block" then 12 elseif p.def.shape == "Wedge" then 8 else 300
		if p.def.mesh and not bare then
			shapes[name] = e
		end
		tris += n * e
		if n > 0 then
			table.insert(per, { name, n, e, n * e })
		end
	end
	table.sort(per, function(x, y)
		return x[4] > y[4]
	end)
	for _, q in per do
		print(string.format("  %-24s %4d x %5d = %6d", q[1], q[2], q[3], q[4]))
	end
	for _, l in if bare then {} else kit.lives do
		shapes[l.name] = #l.shape.t / 3
		tris += #l.shape.t / 3
		print(string.format("  %-12s live %5d triangles %5d corners", l.name, #l.shape.t / 3, #l.shape.v))
	end
	local n, most = 0, 0
	for _, e in shapes do
		n += 1
		most = math.max(most, e)
	end
	for name in shapes do
		local z = Shapes.get(name).size
		if math.max(z.X, z.Y, z.Z) > 2048 then
			print("  TOO LONG for Roblox (2048):", name, z)
		end
	end
	print(string.format("%d shapes (the largest %d), %d triangles, %d pieces, %d emitters, %d beams", n, most, tris, pieces, #kit.emitters, #kit.beams))
	return
end
local names = string.split(args[2], ",")
table.sort(names, function(x, y)
	return (when or LENS[x][4]) < (when or LENS[y][4])
end)
kit:env(Place.light(0))
local first = true
for _, n in names do
	local l = LENS[n] or error("no lens " .. n)
	to(when or l[4])
	if t > Plan.T.inside then
		local p = Plan.BEYOND + way(t)
		kit:env(Beyond.light(t))
		kit:env({ focus = p })
		kit:cam(CF.lookAt(p + V.new(-3, 1.8, 9), p + V.new(0.5, 0.5, -12)), l[3])
		-- (a figure where he is)
		local b = CF.new(p) * CF.Angles(-1.2, 0, 0)
		kit:body({ torso = b, head = b * CF.new(0, 1.5, 0), left = b * CF.new(-1.5, 0.4, 0), right = b * CF.new(1.5, 0, 0), leftLeg = b * CF.new(-0.5, -2, 0), rightLeg = b * CF.new(0.5, -2, 0) })
	else
		kit:env(Place.light(t))
		kit:cam(CF.lookAt(l[1], l[2]), l[3])
	end
	if first then
		kit:head(dir)
		first = false
	end
	print(n, kit:shot(dir .. "/" .. n .. (if when then string.format("%.2f", when) else "")))
end
