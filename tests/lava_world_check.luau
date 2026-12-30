--[[
	THE LAVA AS IT MOVES (client/LavaWorld, client/LavaGauge, Hunter/LavaLay) on the real Kettlehorn, as the server
	lays it, with a stand-in for Roblox's mesh maker.
		lune run tests/lava_world_check
	Everything the server laid gets its shape; the sheets stand at the very height the server burns at; a plate goes
	down and comes back; cold lies over lava; the crater floods when it is told to; bombs, jets and burns run without
	an error; asleep everything goes dark; and when the island goes nothing is left.
]]
local process = require("@lune/process")
local Loader = require("./loader")
local roblox: any = require("@lune/roblox")
local task = require("@lune/task")
local I, V3 = roblox.Instance, roblox.Vector3
process.env.LIFESIM_PACK = "BitLeveling"

local fails, checks = 0, 0
local function check(ok: any, what: string, got: any?)
	checks += 1
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if not ok and got ~= nil then "  (" .. tostring(got) .. ")" else ""))
	if not ok then
		fails += 1
	end
end

local tris, meshes, alive = 0, 0, 0
local function mesh(): any
	local em: any = { t = 0 }
	alive += 1
	local n = 0
	local lo, hi = V3.new(1e9, 1e9, 1e9), V3.new(-1e9, -1e9, -1e9)
	local function id()
		n += 1
		return n
	end
	function em:AddVertex(p)
		assert(p.X == p.X and p.Y == p.Y and p.Z == p.Z, "a point that is no number")
		lo, hi = lo:Min(p), hi:Max(p)
		em.size = hi - lo
		return id()
	end
	function em:AddTriangle()
		em.t += 1
		return id()
	end
	em.AddNormal, em.AddUV, em.AddColor = id, id, id
	function em:SetFaceNormals() end
	em.SetFaceColors, em.SetFaceUVs = em.SetFaceNormals, em.SetFaceNormals
	function em:Destroy()
		if not em.gone then
			em.gone = true
			alive -= 1
		end
	end
	return em
end
local assets = {}
function assets:CreateEditableMesh()
	return mesh()
end
function assets:CreateDataModelContentAsync(c)
	return roblox.Enum.CreateContentResult and roblox.Enum.CreateContentResult.Success or 0, c
end
function assets:CreateMeshPartAsync(c)
	meshes += 1
	tris = math.max(tris, c.em.t)
	local p = I.new("MeshPart")
	p.Size = c.em.size
	return p
end

local now = 1000
local place = I.new("DataModel")
local world: any = place:GetService("Workspace")
local folder: any = world
local cam = I.new("Camera")
cam.Parent = world
world.CurrentCamera = cam
world.Gravity = 196.2
local CF = require("./cframe")
local lp: any = { Character = nil, FindFirstChildOfClass = function() end, FindFirstChild = function() end }
local step: any = nil
local osx = setmetatable({ clock = function()
	return now
end }, { __index = os })
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2,
	Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, os = osx,
	Content = { fromObject = function(em)
		return { em = em }
	end },
	task = task,
	warn = function(...)
		check(false, "no warning: " .. table.concat({ ... } :: any, " "))
	end,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local storage = { WaitForChild = function()
	return shared
end, FindFirstChild = function()
	return shared
end }
Loader.globals.game = { GetService = function(_, name)
	if name == "AssetService" then
		return assets
	elseif name == "ReplicatedStorage" then
		return storage
	elseif name == "Workspace" then
		return world
	elseif name == "Players" then
		return { LocalPlayer = lp }
	elseif name == "RunService" then
		return { Heartbeat = { Connect = function(_, f)
			-- (LavaWorld's own is the first; what other effects of the game hang on it isn't run here)
			if step then
				return { Disconnect = function() end }
			end
			step = f
			return { Disconnect = function()
				step = nil
			end }
		end } }
	end
	return {}
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))

local HL = server.HunterLive
local Land = Loader.require(HL.IslandLand)
local Island = Loader.require(HL.Kettlehorn)
local Rules = Loader.require(shared.Games.BitLeveling.LavaRules)
local origin = V3.new(-4300, 0, 7740)
local zone = I.new("Folder")
zone.Name = "Zone"
local root = I.new("Model")
root.Name = "Island_kettlehorn"
root.Parent = zone
local B = Land.builder(root, origin)
Island.build(B, nil)
root:SetAttribute("Origin", origin)
root:SetAttribute("LavaT0", now)
zone.Parent = folder

local Skin = Loader.require(client.IslandSkin)
local World = Loader.require(client.LavaWorld)
-- (the ground's own skin isn't dressed here: its reading of the land is)
local Lib = Loader.require(shared.Hunter.LandSkin)
do
	local ground = {}
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and Lib.GROUND[p.Name] then
			table.insert(ground, p)
		end
	end
	local land = Lib.read(ground, origin, root:GetAttribute("SkinCell"), root:GetAttribute("SkinShore"), root:GetAttribute("SkinStep"))
	land.scored = root:GetAttribute("SkinScored")
	Skin.running = function()
		return { root = root, land = land }
	end
end
-- (Lune hands out a new handle each time it is asked for a part; Roblox the same one: kept here)
local kept: { any } = {}
do
	local first = World.wanted(root)
	World.wanted = function()
		for i = #kept, 1, -1 do
			if not kept[i].Parent then
				table.remove(kept, i)
			end
		end
		return kept
	end
	kept = first
end
roblox.implementMethod("ParticleEmitter", "Emit", function() end)
check(World.start() == true, "it starts where an island with lava stands")
local function run(seconds: number, dt: number?)
	local d = dt or 0.05
	for _ = 1, math.ceil(seconds / d) do
		now += d
		if step then
			step(d)
		end
	end
end
local function around(x: number, y: number, z: number)
	cam.CFrame = roblox.CFrame.new(origin.X + x, y, origin.Z + z)
end
around(-300, 40, 330)
for _ = 1, 400 do
	run(0.4, 0.2)
	task.wait()
	if World.running().built and #World.running().queue == 0 then
		break
	end
end
local g = World.running()
check(g.built, "all of it is built")
local function count(set: any): number
	local n = 0
	for _ in set do
		n += 1
	end
	return n
end
local want, sheets = 0, 0
for _, p in root:GetDescendants() do
	if p.Name == "CrustPlate" then
		want += 1
	elseif p.Name == "LavaSheet" then
		sheets += 1
	end
end
check(count(g.plates) == want and want > 60, "every plate of the Skillet has its crust", count(g.plates) .. " of " .. want)
check(count(g.sheets) == sheets and sheets > 10, "it moves every sheet of lava", count(g.sheets))
check(#g.falls >= 3 and #g.crusts >= 6 and #g.veins >= 6 and #g.puffs == 34 and #g.clouds == 5, "the falls, the crust, the veins, the plume and the clouds are there", string.format("%d %d %d %d %d", #g.falls, #g.crusts, #g.veins, #g.puffs, #g.clouds))
check(tris < 20000, "no mesh of it is too big for Roblox", tris)
print(string.format("  %d meshes made, the largest %d triangles, %d parts of its own", meshes, tris, #g.folder:GetDescendants()))
check(alive == 0, "no mesh maker is held on to", alive)

-- the breath: what is seen stands where it burns
do
	local worst = 0
	for _ = 1, 40 do
		run(1.6, 0.4)
		for p, q in g.sheets do
			if q.f.id == "skillet" then
				local top = p.CFrame.Position.Y + 1
				worst = math.max(worst, math.abs(top - Rules.level(q.f, World.time(), 0, 0)))
			end
		end
	end
	check(worst < 0.6, "the sheet of the Skillet stands at the height the server burns at, all through a breath", worst)
end
-- a plate
do
	local p, q = nil, nil
	for a, b in g.plates do
		p, q = a, b
		break
	end
	local y0 = q.o.part.CFrame.Position.Y
	p:SetAttribute("State", "cracks")
	run(1)
	check(q.o.part.CFrame.Position.Y < y0 - 0.1, "a plate that cracks sinks a little")
	p:SetAttribute("State", "gone")
	run(1)
	check(q.o.part.CFrame.Position.Y < y0 - 5, "and goes under", q.o.part.CFrame.Position.Y - y0)
	p:SetAttribute("State", nil)
	run(2)
	check(math.abs(q.o.part.CFrame.Position.Y - y0) < 0.1, "and skins over again")
end
-- cold
do
	local f = I.new("Part")
	f.Name, f.Size = "FrozenLava", V3.new(5, 18, 18)
	f.CFrame = roblox.CFrame.new(origin + V3.new(-300, 14, 280))
	f:SetAttribute("Until", now + 6)
	local m = I.new("Model")
	m.Name = "Frozen"
	f.Parent = m
	m.Parent = root
	table.insert(kept, f)
	run(3)
	check(count(g.frozen) == 1, "where cold lies there is rock with frost on it")
	run(2.8)
	f:Destroy()
	run(3)
	check(count(g.frozen) == 0, "and none when it has gone")
end
-- the crater
do
	-- (a lake round the pillars of its floor: it lies low, and stands over them when he breathes out)
	around(0, 270, -80)
	run(1)
	local K = Rules.BY.kettle
	local function lake(): number
		local y, n = 0, 0
		for p, q in g.sheets do
			if q.f == K then
				y, n = y + p.CFrame.Position.Y - origin.Y - (q.cf.Position.Y - origin.Y), n + 1
			end
		end
		return if n > 0 then K.rest + y / n else -1
	end
	check(math.abs(lake() - K.rest) < 0.4, "the lake lies round the crater's floor", lake())
	root:SetAttribute("Moved_kettle", string.format("%.3f %.3f %.3f %.2f", -1, 1, now, 3))
	run(4)
	check(math.abs(lake() - K.high) < 0.4, "it floods when he breathes out", lake())
	root:SetAttribute("Moved_kettle", string.format("%.3f %.3f %.3f %.2f", 1, -1, now, 2))
	run(3)
	check(lake() < K.rest + 0.4 and lake() >= K.low - 0.1, "and sinks away again", lake())
	-- a stone that has risen between you and the camera is seen through, and no other one is
	local spot, eye = Rules.HEXES[14], Rules.HEXES[5]
	local was = lp.Character
	lp.Character = { FindFirstChild = function()
		return { CFrame = roblox.CFrame.new(origin + V3.new(spot.x, Rules.HEX.floor + 3, spot.z)) }
	end }
	local behind = origin + V3.new(eye.x, Rules.HEX.floor + 7, eye.z)
	check(next(World.before(behind)) == nil, "over the low stones the camera sees you")
	root:SetAttribute("Hex_9", string.format("%.2f %.2f %.3f 1", Rules.HEX.floor, Rules.HEX.up + 4, now - 5))
	root:SetAttribute("Hex_10", string.format("%.2f %.2f %.3f 1", Rules.HEX.floor, Rules.HEX.up + 4, now - 5))
	local seen, n = World.before(behind), 0
	for _ in seen do
		n += 1
	end
	check((seen[9] or seen[10]) and n <= 2, "a stone between you and the camera is seen through, no other one", n)
	root:SetAttribute("Hex_9", nil)
	root:SetAttribute("Hex_10", nil)
	lp.Character = was
end
-- what happens to you, and to everybody
do
	local r: any = { CFrame = roblox.CFrame.new(origin + V3.new(812, 66, -196)), AssemblyLinearVelocity = V3.new(0, 0, 0) }
	lp.Character = { FindFirstChild = function()
		return r
	end }
	around(812, 70, -190)
	run(2)
	local seen = {}
	World.fx({ bomb = { at = { origin.X + 800, 60, origin.Z - 180 }, time = 2, r = 9, n = 1 } })
	World.fx({ burn = { up = 78 } })
	World.fx({ cask = { from = { origin.X + 800, 60, origin.Z - 180 }, to = { origin.X + 790, 58, origin.Z - 170 } } })
	for _ = 1, 10 do
		run(0.1)
		for _, p in g.folder:GetDescendants() do
			seen[p.Name] = true
		end
	end
	check(seen.BombHeat and seen.ColdWater, "a bomb and a cask are seen")
	check(r.AssemblyLinearVelocity.Y > 60, "and lava throws you up out of it", r.AssemblyLinearVelocity)
	local j = Rules.JETS[1][3]
	World.fx({ jet = { to = { origin.X + j[1], j[3] + 3, origin.Z + j[2] } } })
	local v = r.AssemblyLinearVelocity
	-- (thrown like that, where does it come down?)
	local p, y = origin + V3.new(812, 66, -196), 0
	for _ = 1, 900 do
		v -= V3.new(0, 196.2 / 120, 0)
		p += v / 120
		y = math.max(y, p.Y)
		if v.Y < 0 and p.Y < j[3] + 3 then
			break
		end
	end
	check((V3.new(p.X, 0, p.Z) - V3.new(origin.X + j[1], 0, origin.Z + j[2])).Magnitude < 9, "a jet throws you where it says", p - origin)
	check(y > j[3] + 10, "over the edge of the terrace", y)
	run(9)
	check(count(g.jets) >= 1, "the jets near you stand there")
	run(6)
	check(#g.runs == 0, "and all of it has gone again", #g.runs)
end
-- the big moments (client/LavaMoments): the drums, the rock down the way, who helps, the slabs that glow
do
	local Moments = Loader.require(client.LavaMoments)
	local bad: string? = nil
	Loader.globals.warn = function(...)
		bad = bad or tostring((...))
	end
	local function alone(): number
		return #(g.moments or {})
	end
	around(0, 20, -720)
	local at = {}
	for i = 1, 4 do
		at[i] = { origin.X + (if i % 2 == 0 then 34 else -34), origin.Y + 12, origin.Z - 748 }
	end
	World.fx({ drum = { ask = { 3, 1, 4, 2 }, at = at, beat = 0.7, seconds = 11 } })
	run(1.2)
	check(g.drums ~= nil and g.drums.on[1] > 0.3 and g.drums.on[4] < 0.05, "the copper drums light up, one after the other", g.drums and g.drums.on[1])
	run(3)
	check(g.drums.on[1] < 0.1 and g.drums.on[2] < 0.1, "and go dark: you have to remember it")
	World.fx({ drum = { hit = 3, at = at[1], right = true } })
	run(1)
	check(g.drums.on[3] > 0.6, "the right one stays lit")
	World.fx({ drum = { over = true } })
	run(3.4)
	check(g.drums == nil and alone() == 0, "and when he is answered they are gone", alone())
	-- a rock down the way
	around(60, 60, 404)
	World.fx({ roll = { from = 320, to = 40, warn = 1, speed = 74, n = 1 } })
	run(2)
	local high, seen = -1e9, 0
	for _, p in g.folder:GetChildren() do
		if p.Name == "RollRock" and p.CFrame.Position.Y > 0 then
			seen += 1
			high = math.max(high, p.CFrame.Position.Y)
		end
	end
	check(seen == 5 and high > 20 and high < 120, "a rock comes down the way of the eruption", seen .. " " .. high)
	World.fx({ roll = { over = true, at = { origin.X, 20, origin.Z + 480 } } })
	run(6)
	check(alone() == 0 and g.folder:FindFirstChild("RollRock") == nil and g.folder:FindFirstChild("RockPiece") == nil, "it bursts, and nothing of it is left", alone())
	World.fx({ crack = { origin.X, 20, origin.Z + 480 } })
	run(2)
	-- the crater
	around(0, 270, -80)
	root:SetAttribute("HotSlabs", "2,5")
	run(1.5)
	check(g.slabs[2] ~= nil and g.slabs[5] ~= nil and g.slabs[1] == nil and g.slabs[2].k == 1, "the two stones he heats glow")
	do
		local q, H = g.rules.HEXES[2], g.rules.HEX
		check((g.slabs[2].at - origin - V3.new(q.x, H.floor, q.z)).Magnitude < 1.5, "right where a stone stands", g.slabs[2].at - origin)
		-- (one that is told to go up takes its glow with it)
		root:SetAttribute("Hex_2", string.format("%.2f %.2f %.3f %.2f", H.floor, H.up, g.time(), 1))
		run(1.6)
		check(math.abs(g.slabs[2].at.Y - origin.Y - H.up) < 0.5, "and it goes up with it", g.slabs[2].at.Y - origin.Y)
		root:SetAttribute("Hex_2", nil)
		-- the valves, and the ring for all of you
		root:SetAttribute("Valves", string.format("%.1f %.1f %.1f 0.00|%.1f %.1f %.1f 0.50|10", origin.X - 45, origin.Y + H.floor, origin.Z - 192, origin.X + 45, origin.Y + H.floor, origin.Z - 192))
		root:SetAttribute("Together", string.format("%.1f %.1f %.1f 13 %.3f", origin.X, origin.Y + H.floor, origin.Z - 140, g.time() + 5))
		run(1)
		local pipes, near = 0, 0
		for _, p in g.folder:GetDescendants() do
			if p.Name == "KettleValve" then
				pipes += 1
				near += if math.abs(math.abs(p.CFrame.Position.X - origin.X) - 45) < 1 and p.CFrame.Position.Y - origin.Y > H.floor - 1 and p.CFrame.Position.Y - origin.Y < H.floor + 10 then 1 else 0
			end
		end
		check(pipes == 4 and near == 4, "two valves, each a pipe and a wheel, where he says", pipes .. " " .. near)
		check(g.valves[2].ring ~= nil and g.together ~= nil, "with a ring to stand in, and one for all of you")
		root:SetAttribute("Valves", string.format("%.1f %.1f %.1f 0.00|%.1f %.1f %.1f 1.00|10", origin.X - 45, origin.Y + H.floor, origin.Z - 192, origin.X + 45, origin.Y + H.floor, origin.Z - 192))
		run(1.2)
		check(g.valves[2].done == true and not g.valves[1].done, "one is shut")
		root:SetAttribute("Valves", nil)
		root:SetAttribute("Together", nil)
		run(1)
		check(g.valves == nil and g.together == nil and g.folder:FindFirstChild("KettleValve") == nil, "and all of it is put away")
		-- the stones that rise have a ring, and it goes up with them
		root:SetAttribute("HighSlabs", "9,10")
		run(0.6)
		local rings = 0
		for _ in g.high or {} do
			rings += 1
		end
		check(rings == 2, "the stones that will rise have a ring each", rings)
		-- his fist on one of them
		root:SetAttribute("Fist", string.format("%.1f %.1f %.1f", origin.X + 15, origin.Y + H.up, origin.Z - 192))
		run(0.4)
		check(g.fist ~= nil, "and so has the fist that lies on one")
		-- a blow goes through the floor: near first, far later and less, and it lies still again after it
		local q = Rules.HEXES
		local rest = { World.hexTop(10), World.hexTop(1) }
		root:SetAttribute("Wave", string.format("%.1f %.1f %.3f %.1f", q[10].x, q[10].z, g.time(), 4.2))
		local most, when = { 0, 0 }, { 0, 0 }
		for i = 1, 24 do
			run(0.05)
			for n, k in { 10, 1 } do
				local up = World.hexTop(k) - rest[n]
				if up > most[n] then
					most[n], when[n] = up, i
				end
			end
		end
		check(most[1] > 3 and most[1] < 5 and most[2] < most[1] and when[2] > when[1], "a blow runs through the stones as a wave", string.format("%.1f at %d, %.1f at %d", most[1], when[1], most[2], when[2]))
		check(math.abs(World.hexTop(10) - rest[1]) < 0.01, "and they lie still again")
		-- he roars
		local before = #(g.moments or {})
		root:SetAttribute("Roar", 1)
		run(0.3)
		check(#g.moments - before == (if g.low then 5 else 10), "he roars: the lake leaps up round him", #g.moments - before)
		run(5)
		check(#(g.moments or {}) <= before, "and falls back")
		for _, name in { "HighSlabs", "Fist", "Wave", "Roar" } do
			root:SetAttribute(name, nil)
		end
		run(0.4)
		check(g.fist == nil and next(g.high) == nil, "nothing of it stays")
	end
	root:SetAttribute("HotSlabs", nil)
	run(2)
	check(next(g.slabs) == nil and g.folder:FindFirstChild("HotSlab") == nil, "and cool again")
	local him = I.new("Model")
	local body = I.new("Part")
	body.CFrame = roblox.CFrame.new(origin + V3.new(0, 280, -226))
	body.Parent, him.PrimaryPart, him.Parent = him, body, folder
	local h = { origin.X, 256, origin.Z - 80 }
	for _, id in { "steam", "crack", "heal", "light", "beat", "casks" } do
		World.fx({ help = { id = id, model = him, seconds = 4, from = h, hands = { h }, at = if id == "casks" then h else { h }, who = {}, fly = 0.9 } })
		run(1.5)
	end
	check(g.frost ~= nil and #g.frost > 10, "cold sea on the crater: rock with frost on it")
	run(8)
	him:Destroy()
	check(alone() == 0 and g.frost == nil, "everybody who helps is seen, and all of it goes again", alone())
	check(bad == nil, "nothing of it went wrong", bad)
	Loader.globals.warn = warn
	Moments.clear(g)
end
-- the end
root:SetAttribute("Erupted", true)
run(4)
root:SetAttribute("Asleep", true)
run(9)
check(g.cool == 1, "asleep: it has gone dark")
do
	local c = nil
	for p in g.sheets do
		if (p.CFrame.Position - cam.CFrame.Position).Magnitude < 600 then
			c = p.Color
		end
	end
	check(c == nil or c.R < 0.72, "the lava with it", c)
end
zone:Destroy()
run(2)
check(World.running() == nil and folder:FindFirstChild("LavaWorld") == nil and step == nil, "the island gone, nothing of it is left")

-- the gauge
do
	local Gauge = Loader.require(client.LavaGauge)
	local a, b = Gauge.words("in", 5.2)
	check(a == "Get up high" and b == "6 s", "it says what to do", a .. " " .. b)
	check(Gauge.his("hold", 2) == "Onto a blue ring" and Gauge.his("in", 2) == "His ribs are open", "in the crater too")
	check(Gauge.beat(0.1, 0.78) == 1 and Gauge.beat(2.4, 0.78) == 4 and Gauge.beat(3.4, 0.78) == 0 and Gauge.beat(-1, 0.78) == 0, "it counts his bar to four")
end
print(string.format("lava_world_check: %d checks, %d failed", checks, fails))
if fails > 0 then
	process.exit(1)
end
