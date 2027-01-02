--[[
	CITY LIFE (BitLeveling, server): the live city's clock and weather, its lights, its traffic.

	  the clock     a slow day: Config.hunterLive.cityLife.dayMinutes real minutes a day (24: an
	                hour a minute). At dusk the street lamps, the signs and the towers' crowns come
	                on; at dawn they go off. The clients draw the sky (client/CityHud): the server
	                only says what time it is, and whether it rains.
	  the weather   now and then (every 6 to 12 minutes) clear, rain or fog
	  the traffic   cars driving the streets (Map.roads) as tweened models in their lanes: they
	                stop at red lights and for people on the crossing (players and civilians), turn at the crossings, and
	                never two in one lane of a block; more cars run the expressway's lanes. A
	                budget (Config.hunterLive.traffic.cars, .highway), off with traffic = false.
	  the signals   each signalled crossing turns, north-south then east-west, the lenses with it

	For the clients (client/CityHud) it publishes ReplicatedStorage.BitLevelingCity:
		attributes  Clock (hours), Night, Weather ("clear" | "rain" | "fog"), DayMinutes
		Districts   a Configuration per district: Name, Tagline, Center, Size, Color, Order
		Landmarks   a Configuration: <id> = Vector3 (Map.marks: the landmarks, for cameras)

		CityLife.start(world, Map, liveCfg, opts?)   -- once, after Map.build (opts.loop = false: no loop)
		CityLife.step(dt)                           -- its loop calls it (the tests call it themselves)
		CityLife.clock, CityLife.weather, CityLife.isNight(), CityLife.cars, CityLife.highway
		CityLife.setClock(hours), CityLife.setWeather(kind)     -- admin tools, tests
		CityLife.walkers = fn() -> { Vector3 }   -- who else the cars wait for (the civilians)
]]

local CityLife = {}

CityLife.clock = 9.5
CityLife.weather = "clear"
CityLife.cars = {} :: { any }
CityLife.highway = {} :: { any }
CityLife.t = 0

local DUSK, DAWN = 18.3, 6.2
local WEATHERS = { { "clear", 0.64 }, { "rain", 0.22 }, { "fog", 0.14 } }
local STREET_SPEED, HIGHWAY_SPEED = 34, 58

local S: any = nil -- the running city

local function service(name: string): any
	local ok, s = pcall(function()
		return game:GetService(name)
	end)
	return if ok then s else nil
end

function CityLife.isNight(clock: number?): boolean
	local c = clock or CityLife.clock
	return c >= DUSK or c < DAWN
end

-- ── what the clients read ─────────────────────────────────────────────────────
-- one place, as every player's computer reads it (the map, the light, the music, the sky's edge)
local function place(districts: Instance, d: any)
	local c = districts:FindFirstChild(d.id)
	local new = c == nil
	if not c then
		c = Instance.new("Configuration")
		c.Name = d.id
	end
	c:SetAttribute("Name", d.name)
	c:SetAttribute("Tagline", d.tagline or "")
	c:SetAttribute("Center", d.center)
	c:SetAttribute("Size", d.size)
	c:SetAttribute("Color", d.color)
	c:SetAttribute("Order", d.order or 0)
	if new then
		c.Parent = districts
	end
end
-- places that joined the map after the city was published (the islands: HunterLive/IslandArcs). Without
-- this no player's computer knows they exist, and the wind at the edge of the sky drags every flyer off them
function CityLife.addPlaces(list: { any })
	local ds = S and S.folder and S.folder:FindFirstChild("Districts")
	for _, d in if ds then list else {} do
		place(ds, d)
	end
end

local function publish()
	if not S then
		return
	end
	local rs = S.opts.replicated or service("ReplicatedStorage")
	if typeof(rs) ~= "Instance" then
		return
	end
	local ok, err = pcall(function()
		local f = rs:FindFirstChild("BitLevelingCity")
		if not f then
			f = Instance.new("Folder")
			f.Name = "BitLevelingCity"
			local districts = Instance.new("Folder")
			districts.Name = "Districts"
            local regions=table.clone(S.map.districts)
            for _,city in S.map.routes or {} do table.insert(regions,city) end
            for _,d in regions do
				place(districts, d)
			end
			districts.Parent = f
			local marks = Instance.new("Configuration")
			marks.Name = "Landmarks"
			for name, at in S.map.marks do
				marks:SetAttribute(name, at)
			end
			marks.Parent = f
			f:SetAttribute("Extent", S.map.EXTENT)
			f.Parent = rs
		end
		S.folder = f
	end)
	if not ok then
		warn("[CityLife] couldn't publish the city for the clients: " .. tostring(err))
	end
end

local function tell()
	local f = S and S.folder
	if f then
		pcall(function()
			f:SetAttribute("Clock", math.floor(CityLife.clock * 100 + 0.5) / 100)
			f:SetAttribute("Night", CityLife.isNight())
			f:SetAttribute("Weather", CityLife.weather)
			f:SetAttribute("DayMinutes", S.dayMinutes)
		end)
	end
end

-- ── night and day ─────────────────────────────────────────────────────────────
local function lights(on: boolean)
	for _, l in S.map.lights do
		pcall(function()
			l.Enabled = on
		end)
	end
end

function CityLife.setClock(hours: number)
	CityLife.clock = hours % 24
	if S then
		local night = CityLife.isNight()
		if night ~= S.night then
			S.night = night
			lights(night)
		end
		tell()
	end
end

function CityLife.setWeather(kind: string)
	CityLife.weather = kind
	if S then
		tell()
	end
end

local function rollWeather()
	local r = S.rand()
	for _, w in WEATHERS do
		r -= w[2]
		if r <= 0 then
			return w[1]
		end
	end
	return "clear"
end

-- ── traffic ───────────────────────────────────────────────────────────────────
local function laneOf(dir: Vector3): Vector3
	return Vector3.new(-dir.Z, 0, dir.X) * S.map.LANE
end
local function stopAt(node: any, dir: Vector3): Vector3
	return node.pos + laneOf(dir) - dir * (S.map.ROAD / 2 + 3)
end
local function leaveAt(node: any, dir: Vector3): Vector3
	return node.pos + laneOf(dir) + dir * (S.map.ROAD / 2 + 3)
end
local function frame(pos: Vector3, dir: Vector3): CFrame
	return CFrame.new(pos) * CFrame.Angles(0, math.atan2(-dir.X, -dir.Z), 0)
end
CityLife.frame = frame

-- a crossing's light for traffic along `axis` ("ns" or "ew"); every crossing on its own offset,
-- with two seconds of red both ways between
function CityLife.green(node: any, axis: string, t: number?): boolean
	if not node.signal then
		return true
	end
	local phase = S and S.phase or 14
	local off = ((node.k * 5 + node.l * 3) % 7) / 7 * phase * 2
	local u = ((t or CityLife.t) + off) % (phase * 2)
	if axis == "ns" then
		return u < phase - 2
	end
	return u >= phase and u < phase * 2 - 2
end

-- A CAR NOBODY SEES. A car that glides is moved every frame with all its welded parts, and told to every player each
-- time. Further off than SEEN from everybody (from all of them, while you are in a Gate) it isn't moved: it keeps its
-- road, its lights and its clock as ever, and where it would be is worked out when somebody comes near.
CityLife.SEEN = 720 -- (further than a client holds the city, see StreamingTargetRadius in HunterLive)
local function seen(at: Vector3): boolean
	for _, p in S.eyes do
		local x, z = p.X - at.X, p.Z - at.Z
		if x * x + z * z < CityLife.SEEN * CityLife.SEEN and math.abs(p.Y - at.Y) < CityLife.SEEN then
			return true
		end
	end
	return false
end
local function whereIs(car: any): CFrame
	local long = car.untilT - car.sinceT
	return car.fromCF:Lerp(car.target, if long > 0 then math.clamp((CityLife.t - car.sinceT) / long, 0, 1) else 1)
end
local glide: (any, CFrame, number) -> ()
-- (somebody came, or everybody went, in the middle of its way; the end of its way: it is there)
local function look(car: any)
	if not car.target then
		return
	end
	if CityLife.t >= car.untilT then
		if car.hid then
			car.root.CFrame = car.target
		end
	elseif S.tween and car.hid ~= not (seen(car.root.CFrame.Position) or seen(whereIs(car).Position) or seen(car.target.Position)) then -- (where it was left standing, where it is, where it goes)
		local at, left = whereIs(car), car.untilT - CityLife.t
		if car.tween then
			car.tween:Cancel()
			car.tween = nil
		end
		if car.hid then
			car.root.CFrame = at
		end
		local target, from, since, till = car.target, car.fromCF, car.sinceT, car.untilT
		glide(car, target, left)
		car.fromCF, car.sinceT, car.untilT = from, since, till
	end
end
-- move a car's root (tweened where there is TweenService, else set)
function glide(car: any, to: CFrame, seconds: number)
	car.fromCF, car.sinceT = car.root.CFrame, CityLife.t
	car.untilT = CityLife.t + seconds
	car.target = to
	car.tween = nil
	car.hid = S.tween ~= nil and not seen(car.fromCF.Position) and not seen(to.Position)
	if car.hid then
		return
	end
	local ok = false
	if S.tween then
		ok = pcall(function()
			local t = S.tween:Create(car.root, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { CFrame = to })
			t:Play()
			car.tween = t
		end)
	end
	if not ok then
		car.root.CFrame = to
	end
end

-- a car: the city's car model, its parts welded to an anchored root that is tweened
local function makeCar(parent: Instance, style: string?): any
	local m = S.map.car(Vector3.new(0, 0, 0), 0, nil, style, parent)
	m.Name = "TrafficCar"
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CFrame = CFrame.new(0, 0, 0)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = p
			w.Parent = p
		end
	end
	root.Parent = m
	m.PrimaryPart = root
	pcall(function()
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end)
	return { model = m, root = root }
end

local function axisOf(dir: Vector3): string
	return if math.abs(dir.X) > 0.5 then "ew" else "ns"
end

-- people on the crossing (players, and the civilians walking the city: they cross corner to
-- corner, at the crossing's edge): the car waits, and one already crossing waits at its far side
CityLife.CROSSING = 10 -- studs past the road's half-width that count as on the crossing (the whole road
-- across, short of the corners where the walkers turn: those are 31 studs from its middle)
local function peopleOn(node: any): boolean
	local r = S.map.ROAD / 2 + CityLife.CROSSING
	for _, p in S.people do
		if (Vector3.new(p.X, 0, p.Z) - Vector3.new(node.pos.X, 0, node.pos.Z)).Magnitude < r then
			return true
		end
	end
	return false
end
CityLife.peopleOn = function(node: any): boolean
	return S ~= nil and peopleOn(node)
end

-- A ROAD THAT'S SHUT: no car turns into it while a wreck lies on it (server/HunterLive/CityOrder)
local shut: { [any]: { [string]: boolean } } = {}
function CityLife.closeRoad(id: any, pos: Vector3, radius: number): number
	local lanes, n = {}, 0
	for key, a in (S and S.map and S.map.roads.nodes) or {} do
		for to in a.links do
			local b = S.map.roads.nodes[to]
			if b then
				local x, z = b.pos.X - a.pos.X, b.pos.Z - a.pos.Z
				local px, pz = pos.X - a.pos.X, pos.Z - a.pos.Z
				local k = math.clamp((px * x + pz * z) / math.max(1, x * x + z * z), 0, 1)
				if (px - x * k) ^ 2 + (pz - z * k) ^ 2 < radius * radius then
					lanes[key .. ">" .. to] = true
					n += 1
				end
			end
		end
	end
	shut[id] = lanes
	return n
end
function CityLife.openRoad(id: any)
	shut[id] = nil
end
local function closed(lane: string): boolean
	for _, lanes in shut do
		if lanes[lane] then
			return true
		end
	end
	return false
end
CityLife.closed = closed

local function spawnCar(parent: Instance, keys: { string }): any?
	local nodes = S.map.roads.nodes
	for _ = 1, 30 do
		local a = nodes[keys[math.floor(S.rand() * #keys) + 1]]
		local opts = {}
		for to, dir in a.links do
			if not S.occupied[a.key .. ">" .. to] and not closed(a.key .. ">" .. to) then
				table.insert(opts, { to, dir })
			end
		end
		if #opts > 0 then
			local pick = opts[math.floor(S.rand() * #opts) + 1]
			local car = makeCar(parent, nil)
			car.from, car.at, car.dir = a.key, pick[1], pick[2]
			car.lane = a.key .. ">" .. pick[1]
			S.occupied[car.lane] = car
			car.root.CFrame = frame(leaveAt(a, car.dir), car.dir)
			local b = nodes[car.at]
			local to = stopAt(b, car.dir)
			glide(car, frame(to, car.dir), (to - car.root.CFrame.Position).Magnitude / STREET_SPEED)
			car.state = "drive"
			return car
		end
	end
	return nil
end

local function stepCar(car: any)
	if CityLife.t < car.untilT then
		return
	end
	local nodes = S.map.roads.nodes
	if car.state == "drive" then
		car.state = "wait"
	end
	if car.state == "wait" then
		local b = nodes[car.at]
		if not b or not CityLife.green(b, axisOf(car.dir)) or peopleOn(b) then
			return
		end
		-- straight on most often, a turn now and then; back the way it came only at a dead end
		-- (nor where the only other way is shut)
		local opts, total, ways = {}, 0, 0
		for to in b.links do
			ways += if closed(b.key .. ">" .. to) then 0 else 1
		end
		for to, dir in b.links do
			local back = dir:Dot(car.dir) < -0.5
			if not S.occupied[b.key .. ">" .. to] and not closed(b.key .. ">" .. to) and (not back or b.degree == 1 or ways <= 1) then
				local w = if dir:Dot(car.dir) > 0.5 then 3 else 1
				table.insert(opts, { to, dir, w })
				total += w
			end
		end
		if #opts == 0 then
			return
		end
		local r = S.rand() * total
		local pick = opts[#opts]
		for _, o in opts do
			r -= o[3]
			if r <= 0 then
				pick = o
				break
			end
		end
		S.occupied[car.lane] = nil
		car.lane = b.key .. ">" .. pick[1]
		S.occupied[car.lane] = car
		car.from, car.at, car.dir = b.key, pick[1], pick[2]
		local out = leaveAt(b, car.dir)
		glide(car, frame(out, car.dir), math.max(0.6, (out - car.root.CFrame.Position).Magnitude / (STREET_SPEED * 0.6)))
		car.state = "cross"
		car.crossed = (car.crossed or 0) + 1
		return
	end
	if car.state == "cross" then
		local b = nodes[car.at]
		local to = stopAt(b, car.dir)
		glide(car, frame(to, car.dir), (to - car.root.CFrame.Position).Magnitude / STREET_SPEED)
		car.state = "drive"
	end
end

-- the expressway: cars run its lanes end to end, then start again from the far end
local function stepHighway(car: any)
	if CityLife.t < car.untilT then
		return
	end
	local pts = car.path.points
	car.seg += 1
	if car.seg >= #pts then
		car.seg = 1
		local d = (pts[2] - pts[1]).Unit
		car.root.CFrame = frame(pts[1], d)
	end
	local a, b = pts[car.seg], pts[car.seg + 1]
	local d = (b - a).Unit
	-- (a turn onto the next deck: face the new way at once, then go)
	car.root.CFrame = frame(car.root.CFrame.Position, d)
	glide(car, frame(b, d), (b - car.root.CFrame.Position).Magnitude / HIGHWAY_SPEED)
	car.legs = (car.legs or 0) + 1
end

-- ── the loop ──────────────────────────────────────────────────────────────────
function CityLife.step(dt: number)
	if not S then
		return
	end
	CityLife.t += dt
	-- the clock, the lights
	CityLife.clock = (CityLife.clock + dt * 24 / (S.dayMinutes * 60)) % 24
	local night = CityLife.isNight()
	if night ~= S.night then
		S.night = night
		lights(night)
	end
	if S.weatherOn and CityLife.t >= S.nextWeather then
		S.nextWeather = CityLife.t + 360 + S.rand() * 360
		CityLife.weather = rollWeather()
	end
	if CityLife.t - S.toldAt >= 2 then
		S.toldAt = CityLife.t
		tell()
	end
	-- where the people are (cars wait for them on the crossings): the players, and the walkers
	-- the server moves (CityLife.walkers, set by server/HunterLive: its civilians)
	table.clear(S.people)
	table.clear(S.eyes)
	pcall(function()
		for _, player in service("Players"):GetPlayers() do
			local ch = player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				table.insert(S.people, root.CFrame.Position)
				table.insert(S.eyes, root.CFrame.Position)
			end
		end
	end)
	if CityLife.walkers then
		pcall(function()
			for _, at in CityLife.walkers() do
				table.insert(S.people, at)
			end
		end)
	end
	-- the signals turn (eight writes each, told to everybody: only those somebody is near enough to see. The rest have
	-- turned by the time anybody is)
	for _, entry in S.signalNodes do
		if S.tween == nil or seen(entry.node.pos) then
			for _, s in entry.signals do
				S.map.setSignal(s, CityLife.green(entry.node, s.axis))
			end
		end
	end
	for _, car in CityLife.cars do
		pcall(look, car)
		local ok, err = pcall(stepCar, car)
		if not ok and not S.warned then
			S.warned = true
			warn("[CityLife] a car: " .. tostring(err))
		end
	end
	for _, car in CityLife.highway do
		pcall(look, car)
		pcall(stepHighway, car)
	end
end

function CityLife.start(world: Instance, Map: any, liveCfg: any?, opts: any?): any
	if S then
		return S
	end
	local cfg = liveCfg or {}
	local lifeCfg = if type(cfg.cityLife) == "table" then cfg.cityLife else {}
	local trafficCfg = if type(cfg.traffic) == "table" then cfg.traffic else {}
	local seed = 20261202
	S = {
		map = Map,
		world = world,
		opts = opts or {},
		dayMinutes = math.max(1, tonumber(lifeCfg.dayMinutes) or 24),
		weatherOn = lifeCfg.weather ~= false and cfg.cityLife ~= false,
		phase = tonumber(trafficCfg.signalSeconds) or 14,
		occupied = {},
		people = {},
		eyes = {}, -- (where the players are)
		signalNodes = {},
		toldAt = -10,
		night = nil,
		rand = function(): number
			seed = (seed * 48271) % 2147483647
			return seed / 2147483647
		end,
	}
	S.nextWeather = 240 + S.rand() * 240
	S.tween = service("TweenService")
	if type(S.tween) ~= "table" and typeof(S.tween) ~= "Instance" then
		S.tween = nil
	end
	CityLife.clock = tonumber(lifeCfg.startClock) or 9.5
	CityLife.t = 0
	table.clear(CityLife.cars)
	table.clear(CityLife.highway)
	publish()
	S.night = CityLife.isNight()
	lights(S.night)
	tell()
	-- the signals by crossing
	local byNode = {}
	for _, s in Map.signals do
		local entry = byNode[s.node]
		if not entry then
			entry = { node = Map.roads.nodes[s.node], signals = {} }
			byNode[s.node] = entry
			if entry.node then
				table.insert(S.signalNodes, entry)
			end
		end
		table.insert(entry.signals, s)
	end
	-- the traffic
	if cfg.traffic ~= false then
		local folder = Instance.new("Folder")
		folder.Name = "Traffic"
		folder.Parent = world
		S.traffic = folder
		local keys = {}
		for k in Map.roads.nodes do
			table.insert(keys, k)
		end
		table.sort(keys)
		local n = math.clamp(tonumber(trafficCfg.cars) or 28, 0, 60)
		for _ = 1, n do
			local car = spawnCar(folder, keys)
			if car then
				table.insert(CityLife.cars, car)
			end
		end
		local h = math.clamp(tonumber(trafficCfg.highway) or 10, 0, 24)
		for k = 1, h do
			local path = Map.highways[(k - 1) % math.max(1, #Map.highways) + 1]
			if path then
				local car = makeCar(folder, nil)
				car.path = path
				-- (spread along the lane)
				car.seg = 0
				local a, b = path.points[1], path.points[2]
				local start = a:Lerp(b, (k * 0.37) % 1 * 0.9)
				car.root.CFrame = frame(start, (b - a).Unit)
				car.untilT = 0
				car.seg = 0
				table.insert(CityLife.highway, car)
			end
		end
		-- the world kit dresses the cars too (they are the city's cars)
		pcall(function()
			local WorldKit = require((_G.LifeSimTree or service("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("WorldKit"))
			WorldKit.watch(folder)
		end)
	end
	if S.opts.loop ~= false then
		task.spawn(function()
			while S do
				local dt = task.wait(0.2)
				-- (a stand-in task.wait that doesn't wait, in a test: no loop)
				if type(dt) ~= "number" or dt <= 0 then
					break
				end
				CityLife.step(dt)
			end
		end)
	end
	return S
end

-- (tests: forget the running city)
function CityLife.stop()
	if S and S.traffic then
		pcall(function()
			S.traffic:Destroy()
		end)
	end
	S = nil
end

return CityLife
