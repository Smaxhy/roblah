--[[
	THE CITY OUTSIDE A HIGH WINDOW (Hunter/HighCity, client/HighView): the penthouse, the officetel, the apartment
	by the river, a guild's tower and an office.
		lune run tests/high_view_check
	  1. every place with a "high" view has one mark, and nothing of the old painted wall
	  2. on every graphics level: how many parts, all of them bare scenery; Low has the fewest
	  3. nothing of it stands in the rooms or on the terrace, or further out than the next home
	  4. it closes: from the hall, the bed and the rail, whichever way you look, up and straight down too
	  5. the hours: windows come on in groups as it gets dark; stars, moon and sun at their time; far things are
	     the color of the air; rain takes the sun
	  6. what moves stays in its lane and out of your rooms: cars, clouds, helicopter, airship
	  7. client/HighView builds it as you come in, colors it by the clock, and takes it away as you leave
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I, V, CF, C3 = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3
local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	fails += if ok then 0 else 1
end
local workspace = I.new("Folder")
local dm: any = {}
local task_ = { spawn = function(f, ...) f(...) end, delay = function() end, defer = function(f, ...) f(...) end, wait = function() return 0 end }
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V, CFrame = CF, Color3 = C3, Enum = roblox.Enum, Font = roblox.Font, task = task_, warn = print, workspace = workspace,
	NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	game = { GetService = function(_, name)
		return dm[name] or {}
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local data = I.new("Folder")
data.Name = "BitLevelingCity"
data:SetAttribute("Clock", 12)
data:SetAttribute("Weather", "clear")
dm.ReplicatedStorage = { WaitForChild = function()
	return shared
end, FindFirstChild = function(_, name)
	return if name == "BitLevelingCity" then data else nil
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local High = Loader.require(shared.Hunter.HighCity)
local Moods = Loader.require(shared.Hunter.WorldMoods)
local Homes = Loader.require(server.HunterLive.Homes)
local Plans = Loader.require(shared.Hunter.HomePlans)
local GuildPlace = Loader.require(shared.Hunter.GuildPlace)
local PlaceInside = Loader.require(shared.Hunter.PlaceInside)

print("1. where there is one")
local marks = {}
for tier = 0, Homes.TOP do
	local root = I.new("Folder")
	Homes.build(root, tier, V.new(0, 0, 0), 3, {})
	local n, old = 0, 0
	for _, d in root:GetDescendants() do
		n += if d.Name == "HighViewMark" then 1 else 0
		old += if d.Name == "ViewTower" and Plans[tier].views.N == "high" then 1 else 0
	end
	local high = false
	for _, k in Plans[tier].views do
		high = high or k == "high"
	end
	check(n == (if high then 1 else 0) and old == 0, Plans[tier].id .. (if high then ": a city outside" else ": a view of its own"), n .. " " .. old)
	if high then
		table.insert(marks, { id = Plans[tier].id, spec = High.read(High.find(root)), plan = Plans[tier], root = root })
	end
end
check(#marks == 3, "three of the homes stand that high", #marks)

local function reach(p: any): number
	local s = p.Size
	return math.sqrt(s.X ^ 2 + s.Y ^ 2 + s.Z ^ 2) / 2
end
-- does a line from `from` along `way` meet this part (a box: a ball and a wheel are asked as what they are)
local function meets(p: any, from: any, way: any): boolean
	local cf = p.CFrame
	local o, d = cf:PointToObjectSpace(from), cf:VectorToObjectSpace(way)
	local half = p.Size / 2
	local lo, hi = 0, math.huge
	for _, k in { "X", "Y", "Z" } do
		if math.abs(d[k]) < 1e-9 then
			if math.abs(o[k]) > half[k] then
				return false
			end
		else
			local a, b = (-half[k] - o[k]) / d[k], (half[k] - o[k]) / d[k]
			lo, hi = math.max(lo, math.min(a, b)), math.min(hi, math.max(a, b))
			if lo > hi then
				return false
			end
		end
	end
	if p.ClassName == "Part" and p.Shape == roblox.Enum.PartType.Cylinder then
		-- (only through its flat face: enough for the lid of the sky)
		if math.abs(d.X) < 1e-9 then
			return false
		end
		local at = o + d * (-o.X / d.X)
		return at.Y ^ 2 + at.Z ^ 2 <= half.Y ^ 2
	end
	return true
end

local LIMIT = { high = 2900, medium = 2000, low = 1050 }
local penthouse: any = nil
for _, m in marks do
	local before = math.huge
	-- (medium is asked once: it is built the same way)
	for _, q in if m.id == "home_penthouse" then { "high", "medium", "low" } else { "high", "low" } do
		print(string.format("2. %s, %s", m.id, q))
		local root = I.new("Folder")
		local city = High.raise(root, m.spec, { quality = q, clock = 12, weather = "clear" })
		if m.id == "home_penthouse" and q == "high" then
			penthouse = { city = city, m = m }
		end
		check(city.count == #city.list and city.count <= LIMIT[q] and city.count < before, "few enough parts, fewer than one level up", city.count)
		before = city.count
		local solid, out, inside, far = 0, "", "", 0
		local s = m.spec
		for _, e in city.list do
			local p = e.p
			if not p.Anchored or p.CanCollide or p.CanQuery or p.CanTouch or p.CastShadow then
				solid += 1
			end
			local at = s.cf:PointToObjectSpace(p.CFrame.Position)
			local r = math.sqrt(at.X ^ 2 + at.Z ^ 2)
			far = math.max(far, if e.k == "sky" then 0 else r)
			if r > 306 then
				out = p.Name .. " " .. math.floor(r)
			end
			-- (its box against the rooms: from under the floor to over the roof)
			local cf, h = p.CFrame, p.Size / 2
			local w = {}
			for _, k in { "X", "Y", "Z" } do
				w[k] = math.abs(cf.XVector[k]) * h.X + math.abs(cf.YVector[k]) * h.Y + math.abs(cf.ZVector[k]) * h.Z
			end
			local roof = s.roof
			-- (the eave hangs a hand over the terrace)
			local eave = if string.sub(p.Name, 1, 7) == "OwnRoof" then 1.6 else 0.3
			for _, room in m.plan.rooms do
				local mx, mz = m.root:FindFirstChild("HighViewMark", true).CFrame.Position.X, m.root:FindFirstChild("HighViewMark", true).CFrame.Position.Z
				local y0, y1 = (room.y or 0) - 0.5, if room.out then (room.y or 0) + 30 else math.min(roof, (room.y or 0) + (room.h or 12))
				if at.X + mx + w.X > room.x0 + eave and at.X + mx - w.X < room.x1 - eave and at.Z + mz + w.Z > room.z0 + eave and at.Z + mz - w.Z < room.z1 - eave and at.Y + w.Y > y0 and at.Y - w.Y < y1 then
					-- (the sky's lid and walls are flat and far; the sun and the moon hang where they hang)
					inside = p.Name .. " in " .. room.id
				end
			end
		end
		check(solid == 0, "nothing in it is in anybody's way, or throws a shadow", solid)
		check(out == "", "it ends before the next home begins", out)
		check(inside == "", "none of it stands in a room or on the terrace", inside)

		-- 4: closed
		local eyes = { V.new(0, 6, 0), V.new(-s.hx + 8, 6, 0), V.new(s.hx - 8, 6, 0), V.new(0, 7, -s.hz + 0.6), V.new(-s.hx + 0.6, 7, -s.hz + 0.6), V.new(0, 19, 0) }
		local holes, asked = 0, 0
		local walls = {}
		for _, e in city.list do
			if e.clear == 0 and (e.k == "sky" or e.p.Name == "Ground" or e.p.Name == "OwnTower" or e.p.Name == "River") then
				table.insert(walls, e.p)
			end
		end
		for _, eye in eyes do
			for i = 0, 31 do
				for k = -8, 9 do
					local a, up = i / 32 * math.pi * 2 + 0.05, k / 9 * math.pi / 2 * 0.98 + 0.01
					local way = V.new(math.cos(up) * math.sin(a), math.sin(up), math.cos(up) * math.cos(a))
					local hit = false
					for _, p in walls do
						if meets(p, eye, way) then
							hit = true
							break
						end
					end
					asked += 1
					holes += if hit then 0 else 1
				end
			end
		end
		check(holes == 0, "it closes all round, up to the sky and down to the street", string.format("%d of %d looks go through", holes, asked))
		local _ = reach

		-- 6: what moves
		local bad = ""
		local cars = {}
		for _, c in city.cars do
			cars[c.a], cars[c.b] = true, true
		end
		for t = 0, 400, 13 do
			High.step(city, t * 1.7)
			for _, e in city.list do
				local p, n = e.p, e.p.Name
				if cars[p] or n == "Helicopter" or n == "Airship" or n == "HighCloud" or n == "LowCloud" then
					local q, w = s.cf:PointToObjectSpace(p.CFrame.Position), if cars[p] then 0 else p.Size.X / 2
					local home = math.abs(q.X) < s.hx + w + 6 and math.abs(q.Z) < s.hz + w + 6
					if home or math.sqrt(q.X ^ 2 + q.Z ^ 2) > 292 or cars[p] and (q.Y > -s.tall * 0.3 or q.Y < -s.tall) then
						bad = string.format("%s at %d %d %d", n, q.X, q.Y, q.Z)
					end
					-- (nothing flies through a tower)
					if n == "Helicopter" or n == "Airship" then
						for _, o in city.list do
							if (o.p.Name == "Tower" or o.p.Name == "Block" or o.p.Name == "Association" or o.p.Name == "Mast") then
								local l = o.p.CFrame:PointToObjectSpace(p.CFrame.Position)
								local h = o.p.Size / 2
								local r = if n == "Airship" then 6 else 5
								if o.p.Shape ~= roblox.Enum.PartType.Cylinder and math.abs(l.X) < h.X + r and math.abs(l.Y) < h.Y + r and math.abs(l.Z) < h.Z + r then
									bad = n .. " through a " .. o.p.Name
								end
							end
						end
					end
				end
			end
		end
		check(bad == "", "what moves stays outside, and under its sky", bad)
	end
end

print("5. the hours")
do
	local city = penthouse.city
	local function at(clock: number, weather: string?): any
		High.time(city, clock, weather or "clear")
		local n: any = { lit = 0, stars = 0, windows = 0 }
		for _, e in city.list do
			if e.k == "glass" or e.k == "pane" then
				n.windows += 1
				n.lit += if e.neon then 1 else 0
			elseif e.k == "star" then
				n.stars += if e.p.Transparency < 0.5 then 1 else 0
			end
		end
		n.sun, n.moon = city.sun.p.Transparency < 0.5, city.moon.p.Transparency < 0.5
		return n
	end
	local noon, five, seven, nine, three = at(12), at(17.8), at(18.9), at(21), at(3)
	check(noon.lit == 0 and noon.stars == 0 and noon.sun and not noon.moon, "noon: no window burns, the sun is up")
	check(five.lit > 60 and seven.lit > five.lit * 1.4 and nine.lit > seven.lit * 1.1, "they come on one after the other as it gets dark", string.format("%d, %d, %d of %d", five.lit, seven.lit, nine.lit, nine.windows))
	check(three.lit < nine.lit * 0.6 and three.lit > 100, "deep in the night half of them sleep", three.lit)
	check(nine.stars > 30 and nine.moon and not nine.sun, "at night the stars and the moon")
	check(five.sun, "in the evening the sun is still over the hills")
	local wet = at(12, "rain")
	check(not wet.sun, "rain takes the sun")
	-- far things are the color of the air
	for _, clock in { 12, 17.8, 21.5 } do
		at(clock)
		-- (against the foot of the sky as it is shown, right behind them: Neon is held in, both alike)
		local worst, foot = 0, nil :: any
		for _, e in city.list do
			if e.k == "sky" and e.e < 0 and not foot then
				foot = e.p.Color
			end
		end
		for _, e in city.list do
			if e.k == "far" then
				worst = math.max(worst, math.abs(e.p.Color.R - foot.R) + math.abs(e.p.Color.G - foot.G) + math.abs(e.p.Color.B - foot.B))
			end
		end
		check(worst < 0.62, string.format("%.1f: the hills and the far towers sink into the air", clock), worst)
	end
	-- what is Neon at some hour is marked, and none of it burns
	at(12)
	local bare, burns = 0, 0
	for _, clock in { 12, 21.5 } do
		at(clock)
		for _, e in city.list do
			if e.p.Material == roblox.Enum.Material.Neon then
				bare += if e.p:GetAttribute("NeonToned") then 0 else 1
				burns = math.max(burns, e.p.Color.R, e.p.Color.G, e.p.Color.B)
			end
		end
	end
	check(bare == 0, "client/LightGuard leaves every Neon part of it alone", bare)
	check(burns <= 0.71, "no Neon is brighter than the game's own rule for it", burns)
	-- (it has names of its own: client/WorldGlow dresses what is called a Gate, a Cloud or a Lamp)
	local Glow = Loader.require(client.WorldGlow)
	local dressed = nil
	for _, e in city.list do
		if Glow.kindOf(e.p) then
			dressed = e.p.Name
		end
	end
	check(dressed == nil and Glow.kindOf({ Name = "Gate" }) ~= nil, "client/WorldGlow dresses none of it", dressed)
	-- the same day twice is the same city
	local again = High.raise(I.new("Folder"), penthouse.m.spec, { quality = "high", clock = 12 })
	check(again.count == city.count and again.list[900].p.CFrame.Position == city.list[900].p.CFrame.Position, "it is the same city each time you come home")
	for clock = 0, 23.5, 0.5 do
		for _, w in { "clear", "rain", "fog" } do
			local m = High.mood(Moods, clock, w)
			local floor = Moods.floorLight(m, C3.fromRGB(150, 110, 78), nil, false)
			if floor < Moods.FLOOR then
				check(false, "your own floor is never darker than any floor may be", string.format("%.1f %s: %.3f", clock, w, floor))
			end
		end
	end
end

print("7. in and out")
do
	local beat: any = nil
	local lamp = I.new("PointLight")
	lamp.Brightness = 0.5
	local home = I.new("Model")
	home.Parent = workspace
	lamp.Parent = home
	local mark = High.mark(home, CF.new(920, -900, 0), { -50, -52, 50, 30 }, { tall = 132, seed = 1, sides = "NEW", roof = V.new(25, -9, 41) })
	local ch = I.new("Model")
	local root = I.new("Part")
	root.Name = "HumanoidRootPart"
	root.Parent = ch
	root.CFrame = CF.new(0, 3, 0)
	local level, moved = "high", 0
	dm.Players = { LocalPlayer = { Character = ch, GetAttribute = function()
		return level
	end } }
	dm.RunService = { Heartbeat = { Connect = function(_, f)
		beat = f
	end } }
	dm.CollectionService = { GetTagged = function(_, tag)
		return if tag == High.TAG then { mark } else {}
	end }
	roblox.implementMethod("Folder", "BulkMoveTo", function(_, parts, frames)
		moved += #parts
		for i, p in parts do
			p.CFrame = frames[i]
		end
	end)
	dm.Workspace = workspace
	local HV = Loader.require(client.HighView)
	local WL = Loader.require(client.WorldLight)
	HV.start()
	check(beat ~= nil and WL.room == HV.mood, "it has its own beat, and the light asks it")
	local function there(): any
		return workspace:FindFirstChild("HighView")
	end
	HV.step(1)
	check(HV.city() == nil and HV.mood() == nil and not there(), "in the street there is no city outside a window")
	data:SetAttribute("Clock", 21)
	root.CFrame = CF.new(930, -896, 5)
	HV.step(2)
	HV.step(2.1)
	local city = HV.city()
	check(city ~= nil and there() and #there():GetDescendants() > 1500, "in the penthouse it stands there", there() and #there():GetDescendants())
	local lit = 0
	for _, e in city and city.list or {} do
		lit += if e.neon and e.k == "pane" then 1 else 0
	end
	check(lit > 100, "and it is night out there from the first moment", lit)
	check(math.abs(lamp.Brightness - 1.1) < 0.02, "the lamps burn brighter", lamp.Brightness)
	check(HV.mood() ~= nil and HV.mood().clock == 21, "the room has the light of that hour")
	check(moved > 100, "the cars drive", moved)
	data:SetAttribute("Clock", 12)
	for i = 1, 40 do
		HV.step(3 + i * 0.05)
	end
	lit = 0
	for _, e in city.list do
		lit += if e.neon and e.k == "pane" then 1 else 0
	end
	check(lit == 0 and math.abs(lamp.Brightness - 0.5) < 0.01, "noon: the windows are out and the lamps as they were", lit .. " " .. lamp.Brightness)
	level = "low"
	HV.step(6)
	HV.step(6.1)
	check(HV.city() ~= nil and HV.city() ~= city and HV.city().quality == "low", "on Low it is built again, with less")
	data:SetAttribute("Clock", 23)
	HV.step(7)
	root.CFrame = CF.new(0, 3, 0)
	HV.step(8)
	check(HV.city() == nil and not there() and HV.mood() == nil, "out of the door it is gone")
	check(math.abs(lamp.Brightness - 0.5) < 0.01, "and the lamps are as they were", lamp.Brightness)
end

print(if fails == 0 then "\nhigh_view_check: all ok" else "\nhigh_view_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
