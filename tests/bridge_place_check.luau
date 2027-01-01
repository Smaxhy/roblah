--[[
	THE OPENING'S PLACE (client/Films/Bridge: Place, Beyond), by itself: what it costs on a strong and on a weak device, that
	it can be jumped into anywhere, that nothing of it is left outside its time, and that it stands without meshes too.
		lune run tests/bridge_place_check
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local CF = require("./cframe")
local V = roblox.Vector3
Loader.globals = {
	Vector3 = V, CFrame = CF, Color3 = roblox.Color3, Vector2 = roblox.Vector2, Enum = roblox.Enum, Instance = roblox.Instance, math = math, warn = print, typeof = roblox.typeof or typeof,
	task = { wait = function() end, delay = function() end, spawn = function(f, ...) f(...) end }, debug = debug, os = os,
}
local films = Loader.preload(Loader.node("src/client/Films", "Films", nil))
local Bridge = films:FindFirstChild("Bridge")
local Shapes, Piles, F = Loader.require(films.Shapes), Loader.require(films.Piles), Loader.require(films.FilmMath)
local Plan, Place, Beyond = Loader.require(Bridge:FindFirstChild("Plan")), Loader.require(Bridge:FindFirstChild("Place")), Loader.require(Bridge:FindFirstChild("Beyond"))
local PK = require("../tools/films/previewkit")
PK.Ramp = F.ramp

local good, bad = 0, 0
local function check(ok: boolean, what: string, more: string?)
	if ok then
		good += 1
	else
		bad += 1
		print("  FAIL  " .. what .. (if more then "  (" .. more .. ")" else ""))
	end
end
local function stage(low: boolean, bare: boolean): any
	process.env.PLAIN = if bare then "1" else "0"
	local kit = PK.new({ Shapes = Shapes, V = V.new, CF = CF, tier = if low then "low" else "high", many = 0 })
	local X: any = { low = low, n = if low then 0.42 else 1, pal = Plan.C }
	local flush
	X.pile, flush = Piles.new(kit, X)
	local P, Y = Place.new(kit, X), Beyond.new(kit, X)
	return { kit = kit, P = P, X = X, at = function(t: number)
		P.at(t, t)
		Y.at(t, t, 0)
		flush()
	end }
end
-- what is not there: see client/Films/Kit, standIn
local function none(p: any, bare: boolean): boolean
	return if bare then p.def.mesh ~= nil and p.def.only == true else p.def.instead ~= nil
end
local function each(s: any, bare: boolean, fn: (any, number, number) -> ())
	for n, p in s.kit.pools do
		for i = 1, if none(p, bare) then 0 else p.top do
			if p.on[i] and p.t[i] < 0.99 then
				fn(p, i, n)
			end
		end
	end
end
local TIMES = { 0, 0.2, 0.6, 1.1, 1.45, 1.7, 2.1, 2.7, 3.3, 3.9, 4.3, 4.8, 5.4, 5.56, 5.7, 5.85, 6, 6.15 }

-- what it costs: triangles and pieces at once, its largest shape, its longest piece
for _, q in { { "high", false, false, 58000, 290 }, { "low", true, false, 23000, 140 }, { "high without meshes", false, true, 10000, 700 }, { "low without meshes", true, true, 10000, 530 } } do
	local name, low, bare = q[1], q[2], q[3]
	local s = stage(low, bare)
	local tris, pieces, long, shape = 0, 0, 0, 0
	local wrong = nil
	for _, t in TIMES do
		s.at(t)
		local a, n = 0, 0
		each(s, bare, function(p, i)
			n += 1
			local mesh = if bare then nil else p.def.mesh -- (a round part counts for 300)
			local e = if mesh then #Shapes.get(mesh).t / 3 elseif p.def.shape == "block" or bare then 12 else 300
			a += e
			shape = math.max(shape, if mesh then e else 0)
			local z = p.size * p.s[i]
			long = math.max(long, z.X, z.Y, z.Z)
			local at = p.cf[i].Position
			if at.X ~= at.X or at.Magnitude > 4000 then
				wrong = string.format("%s at %.2f", p.def.mesh or p.def.shape, t)
			end
		end)
		for _, l in if bare then {} else s.kit.lives do
			a += if l.now then #l.shape.t / 3 else 0
		end
		tris, pieces = math.max(tris, a), math.max(pieces, n)
	end
	print(string.format("  %s: %d triangles, %d pieces at most", name, tris, pieces))
	check(tris <= q[4], name .. ": triangles", tostring(tris))
	check(pieces <= q[5], name .. ": pieces", tostring(pieces))
	check(shape <= 9000, name .. ": its largest shape", tostring(shape))
	check(long <= 2048, name .. ": no piece longer than Roblox allows", tostring(long))
	check(wrong == nil, name .. ": everything is somewhere", wrong)
	-- nothing of the bridge behind the tear, nothing of the tunnel before it, nothing at all after both
	local left = 0
	s.at(3)
	each(s, bare, function(p, i)
		left += if p.cf[i].Position.Y > 500 then 1 else 0
	end)
	check(left == 0, name .. ": the tunnel is not there yet on the bridge", tostring(left))
	s.at(5.8)
	each(s, bare, function(p, i)
		left += if p.cf[i].Position.Y < 400 then 1 else 0
	end)
	check(left == 0, name .. ": the bridge is gone in the tunnel", tostring(left))
	s.at(6.6)
	each(s, bare, function()
		left += 1
	end)
	check(left == 0, name .. ": nothing is left when it is over", tostring(left))
end

-- jumped into anywhere it is the same as played through, whatever was seen before
do
	local played = stage(false, false)
	local t = 0
	for _, want in TIMES do
		while t < want - 1e-6 do
			t = math.min(t + 1 / 30, want)
			played.at(t)
		end
		played.at(want)
		local jumped = stage(false, false)
		jumped.at(if want > 3 then 0.5 else 5)
		jumped.at(want)
		local most, where = 0, ""
		local a, b = {}, {}
		each(played, false, function(p, i, n)
			a[n * 1000 + i] = { p.cf[i].Position, p.def.mesh or p.def.shape }
		end)
		each(jumped, false, function(p, i, n)
			b[n * 1000 + i] = { p.cf[i].Position, p.def.mesh or p.def.shape }
		end)
		for k, x in a do
			local d = if b[k] then (x[1] - b[k][1]).Magnitude else 1e3
			if d > most then
				most, where = d, x[2]
			end
		end
		for k, x in b do
			if not a[k] then
				most, where = 1e3, x[2]
			end
		end
		check(most < 0.05, string.format("%.2f s: jumped to = played to", want), string.format("%s %.2f studs", where, most))
	end
end

-- where no mesh can be made, something stands for every shape: itself as a plain one, or a few pieces in its place
do
	local s = stage(false, true)
	local has, lacks = {}, {}
	for _, p in s.kit.pools do
		if p.def.instead then
			has[p.def.instead] = true
		end
	end
	-- (left out on purpose: what another's pieces stand for too, and what is only light or air)
	local SPARED = { brCableEnd = "brCable", brRoadFar = "brRoad", brRailTorn = "brRail", brSedanT = "brSedan", brWagonT = "brWagon", brTown1 = "brShore", brTown2 = "brShore", brTown3 = "brShore", brLit = "brShore", beVeil = "the sky" }
	for _, p in s.kit.pools do
		local m = p.def.mesh
		if m and p.def.only and not has[m] and not SPARED[m] then
			table.insert(lacks, m)
		end
	end
	check(#lacks == 0, "without meshes something stands for every shape", table.concat(lacks, ", "))
	-- (and none of them is a ball larger than a stone)
	local ball = nil
	for _, t in TIMES do
		s.at(t)
		each(s, true, function(p, i)
			local z = p.size * p.s[i]
			if (p.def.shape == "ball" or p.def.mesh and not p.def.like) and math.max(z.X, z.Y, z.Z) > 6 then
				ball = (p.def.mesh or p.def.shape) .. " " .. tostring(z)
			end
		end)
	end
	check(ball == nil, "without meshes there is no great ball", ball)
end

-- no stone in the lens's face: the film's own lens, and what flies near it
do
	process.env.PLAIN = "0"
	local kit = PK.new({ Shapes = Shapes, V = V.new, CF = CF, tier = "high", many = 0 })
	local film = Loader.require(Bridge).new(kit)
	local worst, which = 0, ""
	for i = 0, math.floor(Plan.T.title * 30) do
		film.at(i / 30)
		local inv = kit.camera:Inverse()
		for _, p in kit.pools do
			if p.def.mesh == "brChunk" or p.def.mesh == "rock1" or p.def.mesh == "rock2" then
				for j = 1, p.top do
					if p.on[j] then
						local q = inv * p.cf[j].Position
						-- (how much of the picture's height it covers)
						local k = if q.Z < -0.1 then p.s[j].X / (-q.Z * 2 * math.tan(math.rad(kit.fov / 2))) else 0
						local inside = math.abs(q.X) < -q.Z * 2.4 and math.abs(q.Y) < -q.Z * 1.2
						if inside and k > worst then
							worst, which = k, string.format("%s %d at %.2f s", p.def.mesh, j, i / 30)
						end
					end
				end
			end
		end
	end
	check(worst < 0.62, "no stone fills the picture", string.format("%s: %.0f%% of its height", which, worst * 100))
	print(string.format("  the largest stone in the picture covers %.0f%% of its height (%s)", worst * 100, which))
end

print(string.format("bridge_place_check: %d good, %d FAILED", good, bad))
if bad > 0 then
	process.exit(1)
end
