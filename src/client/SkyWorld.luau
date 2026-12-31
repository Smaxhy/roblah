--[[
	THE SHATTERED SKY, AS IT LOOKS (BitLeveling, client). The server stands up plain faces where somebody walks
	(server/HunterLive/SkyGround); this lays the real shapes (Hunter/SkyLook, from the pack's own models) over them on
	this device, and hangs the other fifty islands round them: all sixty are there from the first second, so you see where
	every rank leads from the first quay.

	Near and far: every island is its own model at any distance. Only a region somebody is close to has its grass, its
	trees, its lamps and the stones of its roads. Nothing of it can be touched.

		SkyWorld.start(soon?)      it lives from now until this player has been gone for a while (the server says when:
		                           { fx = "shattered", come = true })
		SkyWorld.dress(eye, haste) builds it all; SkyWorld.undress()
		SkyWorld.fx(d)             the server's messages of this land
		SkyWorld.state             { on, isles, meshes, why }
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local HunterShared = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Land = require(HunterShared:WaitForChild("SkyLand")) :: any
local Maker = require((script.Parent :: any):WaitForChild("SteppeWorld")) :: any -- (how a shape becomes a mesh, a little each picture)

local World: any = { state = { on = false, isles = 0, meshes = 0 } }
World.LEAVE = 20 -- seconds away from it before it is taken down
World.NEAR = 950 -- studs from a region's nearest rim: it gets its trees and its roads
World.FAR = 1350 -- (and loses them)
World.GRASS = 190 -- studs: tufts stand this near

local V, A, M = Vector3.new, CFrame.Angles, Enum.Material
local rgb = Color3.fromRGB
local hash = Land.hash
World.low = Maker.low
World.opened = {} :: { [string]: boolean } -- (the chests this player had today)

-- a mesh of a shape, or nil where none can be made (tools and checks put their own in)
World.make = function(s: any, mat: Enum.Material): any
	return Maker.make(s, mat)
end
local function rest()
	Maker.rest()
end
local function mesh(s: any, mat: Enum.Material, shadow: boolean?): any
	local p = World.make(s, mat)
	if p then
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.CastShadow = shadow == true
		p.Color = Color3.new(1, 1, 1)
		p.Material = mat
		World.state.meshes += 1
	end
	return p
end

-- a sign of ours: it shines, and nothing of it can be touched. (Full: its own size)
function World.sign(s: any): any
	local p = mesh(s, M.Neon)
	if p then
		p:SetAttribute("Full", p.Size)
	end
	return p
end

function World.solid(s: any): any
	local p = mesh(s, M.SmoothPlastic, true)
	if p then
		p:SetAttribute("Full", p.Size)
	end
	return p
end

local g: any = nil
local HIDES = { SkyGround = true, SkyStone = true }
local function hide(p: any)
	if g and g.covers and HIDES[p.Name] and p:IsA("BasePart") then
		p.LocalTransparencyModifier = 1
		p.CastShadow = false
	end
end

-- a piece of the kit, made once: { { n, up, at, body, light } } with parts in place of shapes
local function kit(name: string, region: string?): any
	local G = g
	local key = name .. (region or "")
	if G.lib[key] == nil then
		local Look = require(HunterShared:WaitForChild("SkyLook")) :: any
		local list = {}
		for _, q in Look.piece(name, region, Maker.rest) do
			local body = mesh(q.body, M.SmoothPlastic, not G.poor)
			if g ~= G then
				return nil
			end
			table.insert(list, { n = q.n, up = q.up, at = q.at, body = body, light = q.light and mesh(q.light, M.Neon) or nil })
		end
		G.lib[key] = list
	end
	return G.lib[key]
end
World.kit = kit
-- it stands at a place: every joint as it rests. -> its parts by joint: { [joint] = { body, light, rest } }
local function lay(list: any, cf: CFrame, s: number, into: Instance): any
	local out = {}
	for _, q in list or {} do
		local rest_ = cf * CFrame.new(q.at * s)
		local row = { rest = rest_, at = q.at * s, up = q.up }
		for _, k in { "body", "light" } do
			local from = q[k]
			if from then
				local p = from:Clone()
				p.Size = from.Size * s
				local mid = CFrame.new((from:GetAttribute("Mid") or Vector3.zero) * s)
				p.CFrame = rest_ * mid
				p.Parent = into;
				(row :: any)[k], (row :: any)[k .. "Mid"] = p, mid
			end
		end
		out[q.n] = row
	end
	return out
end
World.lay = lay

-- ── a region near by: what grows and stands there, and its roads ──────────────
local TURF = { Grass = M.Grass, Basalt = M.Basalt, Sand = M.Sand, LeafyGrass = M.LeafyGrass, Snow = M.Snow, Limestone = M.Limestone }
local function region(G: any, id: string)
	local Look = require(HunterShared:WaitForChild("SkyLook")) :: any
	local folder = Instance.new("Folder")
	folder.Name = id
	local R = { folder = folder, tufts = {}, swing = {}, stones = {} }
	G.near[id] = R
	folder.Parent = G.folder
	local list = {}
	for _, I in Land.ISLANDS do
		if I.region == id then
			table.insert(list, I)
		end
	end
	local eye = G.eye
	table.sort(list, function(a, b)
		return (V(a.x, a.y, a.z) - eye).Magnitude < (V(b.x, b.y, b.z) - eye).Magnitude
	end)
	local function gone(): boolean
		return g ~= G or G.near[id] ~= R
	end
	local mat = TURF[Look.PAINT[id].mat]
	for _, I in list do
		local at = Land.world(I.x, I.y, I.z)
		local t = mesh(Look.turf(I, Maker.rest), mat)
		if gone() then
			return
		end
		if t then
			t.Name = "Turf"
			t.CFrame = CFrame.new(at + V(0, 0.12, 0) + t:GetAttribute("Mid"))
			t.Parent = folder
		end
		-- (what hangs over the edge)
		if not G.poor or I.w >= 480 then
			local e = mesh(Look.rim(I, Maker.rest), M.SmoothPlastic)
			if gone() then
				return
			end
			if e then
				e.Name = "Rim"
				e.CFrame = CFrame.new(at + e:GetAttribute("Mid"))
				e.Parent = folder
			end
		end
		for _, q in Land.things(I.id) do
			local set = lay(kit(q.k), CFrame.new(at + V(q.x, q.y, q.z)) * A(0, q.turn, 0), q.s, folder)
			if gone() then
				return
			end
			if q.k == "chartchest" then
				R.chests = R.chests or {}
				R.chests[I.id] = { set = set, open = 0, want = 0 }
			end
			if set.Lantern or set.Bell then
				table.insert(R.swing, { set = set, joint = if set.Lantern then "Lantern" else "Bell", t = hash(q.x, q.z, 3) * 6 })
			end
			rest()
		end
	end
	for _, road in Land.ROADS do
		if road.region == id or Land.BY[road.from].region == id then
			local turn = A(0, Land.turn(road.dir), 0)
			for _, s in road.stones do
				local set = lay(kit(s.kind), CFrame.new(Land.ORIGIN + s.p - V(0, Land.STONE[s.kind].high, 0)) * turn, 1, folder)
				if gone() then
					return
				end
				R.stones[s] = set
			end
			rest()
		end
	end
	R.done = true
	for _, I in list do
		local w = G.woods[I.id]
		if w then
			w.Transparency = 1 -- (what stood there from far away is the real thing now)
		end
	end
end
World.region = region

local function off(x: number, y: number, z: number, id: string): number
	local best = 1e9
	for _, I in Land.ISLANDS do
		if I.region == id then
			best = math.min(best, math.sqrt((x - I.x) ^ 2 + (z - I.z) ^ 2 + (y - I.y) ^ 2) - I.r)
		end
	end
	return best
end
World.off = off

-- ── all of it ─────────────────────────────────────────────────────────────────
function World.dress(eye: Vector3, haste: boolean?)
	if g then
		return
	end
	local Look = require(HunterShared:WaitForChild("SkyLook")) :: any
	local folder = Instance.new("Folder")
	folder.Name = "SkyWorld"
	folder.Parent = Workspace
	g = { folder = folder, cons = {}, lib = {}, near = {}, clouds = {}, woods = {}, grass = {}, covers = false, poor = World.low(), eye = eye - Land.ORIGIN }
	local G = g
	World.state.on, World.state.isles, World.state.meshes, World.state.why = true, 0, 0, nil
	Maker.haste(haste)
	local list = table.clone(Land.ISLANDS)
	table.sort(list, function(a, b)
		return (V(a.x, a.y, a.z) - G.eye).Magnitude < (V(b.x, b.y, b.z) - G.eye).Magnitude
	end)
	for n, I in list do
		local from = kit(I.top, I.region)
		if g ~= G then
			return
		end
		local set = lay(from, CFrame.new(Land.world(I.x, I.y - I.high, I.z)), 1, folder)
		for _, q in set do
			if q.body then
				q.body.Name = I.id
				q.body.CastShadow = false
				World.state.isles += 1
				G.covers = true
			end
		end
		if n == 1 then
			World.watch(Workspace:FindFirstChild("ShatteredSky"))
			local x, y, z = G.eye.X, G.eye.Y, G.eye.Z
			for _, id in Land.ORDER do
				if off(x, y, z, id) < World.NEAR then
					region(G, id)
				end
			end
			if g ~= G then
				return
			end
		end
	end
	-- what stands on them, from far away
	for _, I in list do
		local w = mesh(Look.woods(I), M.SmoothPlastic)
		if g ~= G then
			return
		end
		if w then
			w.Name = "Woods"
			w.CFrame = CFrame.new(Land.world(I.x, I.y, I.z) + w:GetAttribute("Mid"))
			w.Transparency = if G.near[I.region] and G.near[I.region].done then 1 else 0
			w.Parent = folder
			G.woods[I.id] = w
		end
		rest()
	end
	World.deep(G, Look)
	Maker.haste(false)
	World.state.done = true
end

-- the clouds far under it, and the bed of the sea that isn't there any more
function World.deep(G: any, Look: any)
	local kinds = {}
	for n = 1, 3 do
		kinds[n] = mesh(Look.cloud(n), M.SmoothPlastic)
		if g ~= G then
			return
		end
	end
	if #kinds == 0 then
		return
	end
	for a = -4, 4 do
		for b = -4, 4 do
			local x, z = a * 1050 + (hash(a, b, 1) - 0.5) * 800, b * 1050 + (hash(a, b, 2) - 0.5) * 800
			local s = 2.4 + hash(a, b, 3) * 3.2
			local from = kinds[1 + math.floor(hash(a, b, 4) * #kinds)]
			if from then
				local p = from:Clone()
				p.Name = "Cloud"
				p.Size = from.Size * s
				p.CFrame = CFrame.new(Land.world(x, -560 - hash(a, b, 5) * 260, z)) * A(0, hash(a, b, 6) * 6.28, 0) * CFrame.new(from:GetAttribute("Mid") * s)
				p.Parent = G.folder
				table.insert(G.clouds, { part = p, cf = p.CFrame, s = 3 + hash(a, b, 7) * 4 })
			end
		end
	end
end

function World.watch(root: any)
	local G = g
	if not G or G.root == root or not root then
		return
	end
	G.root = root
	for _, p in root:GetDescendants() do
		hide(p)
	end
	pcall(function()
		table.insert(G.cons, root.DescendantAdded:Connect(hide))
	end)
end

function World.undress()
	local G = g
	if not G then
		return
	end
	g = nil
	for _, c in G.cons do
		c:Disconnect()
	end
	local root = Workspace:FindFirstChild("ShatteredSky")
	if root and G.covers then
		for _, p in root:GetDescendants() do
			if p:IsA("BasePart") and HIDES[p.Name] then
				p.LocalTransparencyModifier = 0
			end
		end
	end
	for _, set in G.grass do
		for _, p in set.free do
			p:Destroy()
		end
		for _, p in set.from do
			p:Destroy()
		end
	end
	for _, list in G.lib do
		for _, q in list do
			for _, k in { "body", "light" } do
				if q[k] then
					q[k]:Destroy()
				end
			end
		end
	end
	G.folder:Destroy()
	World.state.on, World.state.done = false, nil
end
function World.parts(): any
	return g
end

-- the grass round you: patches from a pool, each always in its own place on the ground
local CELL = 11
local function grass(G: any, me: Vector3)
	local x, y, z = Land.of(me)
	local I = Land.at(x, z)
	if not I or math.abs(y - I.y) > 60 then
		return
	end
	local set = G.grass[I.region]
	if not set then
		local Look = require(HunterShared:WaitForChild("SkyLook")) :: any
		set = { from = {}, free = {}, on = {} }
		G.grass[I.region] = set
		for n = 1, 3 do
			local p = mesh(Look.tufts(I.region, n), M.SmoothPlastic)
			if p then
				p.Name = "Grass"
				p:SetAttribute("Kind", n)
				table.insert(set.from, p)
			end
		end
	end
	if #set.from == 0 then
		return
	end
	local reach = math.floor((if G.poor then 60 else 105) / CELL)
	local ci, ck = math.floor(x / CELL + 0.5), math.floor(z / CELL + 0.5)
	if G.cell == I.id .. ci .. "/" .. ck then
		return
	end
	G.cell = I.id .. ci .. "/" .. ck
	for key, p in set.on do
		local i, k = p:GetAttribute("I"), p:GetAttribute("K")
		if math.abs(i - ci) > reach or math.abs(k - ck) > reach or p:GetAttribute("Isle") ~= I.id then
			set.on[key] = nil
			p.Parent = nil
			table.insert(set.free, p)
		end
	end
	local L = Land.lanes(I)
	local dock = if Land.REGIONS[I.region].hub == I.id then Land.wharf(I.id) else nil
	for i = ci - reach, ci + reach do
		for k = ck - reach, ck + reach do
			local key = i * 4096 + k
			if not set.on[key] and hash(i, k, 9) > 0.18 then
				local px, pz = (i + (hash(i, k, 1) - 0.5) * 0.8) * CELL - I.x, (k + (hash(i, k, 2) - 0.5) * 0.8) * CELL - I.z
				local bare = I.id == "I01" and (px - Land.QUAY.yard.x) ^ 2 + (pz - Land.QUAY.yard.z) ^ 2 < 46 ^ 2
				if dock then
					-- (nothing grows through the boards of a wharf)
					local ox, oz = px - dock.x, pz - dock.z
					bare = bare or (ox * dock.out.X + oz * dock.out.Z > -29 and math.abs(ox * dock.out.Z - oz * dock.out.X) < 24)
				end
				-- (at the top it is only filings, blown together along the edge and round what stands in the middle:
				-- strewn all over a dark floor they hid the marks)
				if not bare and I.region == "sun" then
					local edge = 1 - math.clamp((Land.within(I, px, pz) - 8) / 46, 0, 1)
					local feet = 0
					if I.id == "I60" then
						local r = math.sqrt(px * px + pz * pz)
						feet = 1 - math.clamp(math.min(math.max(0, r - 30), math.abs(r - 158)) / 16, 0, 1)
					end
					local blown = hash(math.floor(i / 3), math.floor(k / 3), 17)
					bare = hash(i, k, 18) > (0.07 + 0.8 * math.max(edge, feet)) * (0.35 + blown)
				end
				if not bare and Land.within(I, px, pz) > 6 and Land.offLane(I, px, pz, L) > 9 + hash(i, k, 3) * 7 then
					local kind = set.from[1 + math.floor(hash(i, k, 4) * #set.from)]
					local p = nil
					for n, q in set.free do
						if q:GetAttribute("Kind") == kind:GetAttribute("Kind") then
							p = table.remove(set.free, n)
							break
						end
					end
					if not p then
						p = kind:Clone()
					end
					p:SetAttribute("I", i)
					p:SetAttribute("K", k)
					p:SetAttribute("Isle", I.id)
					p.CFrame = CFrame.new(Land.world(px + I.x, I.y + 0.1, pz + I.z)) * A(0, hash(i, k, 5) * 6.28, 0) * CFrame.new(kind:GetAttribute("Mid"))
					p.Parent = G.folder
					set.on[key] = p
				end
			end
		end
	end
end
World.grass = grass

-- each picture
function World.step(eye: Vector3, now: number, dt: number, _me: Vector3?)
	local G = g
	if not G then
		return
	end
	G.eye = eye - Land.ORIGIN
	-- (one cloud in three a picture: they drift so slowly nobody sees it)
	local n = #G.clouds
	if n > 0 then
		for _ = 1, 3 do
			G.at = (G.at or 0) % n + 1
			local c = G.clouds[G.at]
			c.part.CFrame = c.cf + V(math.sin(now * 0.02 + c.s) * 60, math.sin(now * 0.05 + c.s) * 6, 0)
		end
	end
	if now > (G.lookAt or 0) then
		G.lookAt = now + 0.7
		for _, id in Land.ORDER do
			local d = off(G.eye.X, G.eye.Y, G.eye.Z, id)
			local R = G.near[id]
			if d < World.NEAR and not R and World.state.done and not G.busy then
				G.busy = true
				task.spawn(function()
					local ok, err = pcall(region, G, id)
					G.busy = false
					if not ok then
						warn("[Sky] " .. tostring(err))
					end
				end)
			elseif d > World.FAR and R and R.done then
				G.near[id] = nil
				R.folder:Destroy()
				for name, w in G.woods do
					if Land.BY[name].region == id then
						w.Transparency = 0
					end
				end
			end
		end
	end
	if _me and World.state.done and now > (G.grassAt or 0) then
		G.grassAt = now + 0.2
		grass(G, _me)
	end
	for _, R in G.near do
		-- (a chest's lid: open once you had what was in it)
		for id, c in R.chests or {} do
			c.want = if World.opened[id] then 1 else 0
			if c.open ~= c.want and c.set.Lid then
				c.open += math.clamp(c.want - c.open, -dt * 2.5, dt * 1.8)
				local j = c.set.Lid
				local k = c.open * c.open * (3 - 2 * c.open)
				for _, q in { "body", "light" } do
					if j[q] then
						j[q].CFrame = j.rest * A(-1.25 * k, 0, 0) * j[q .. "Mid"]
					end
				end
			end
		end
		for _, q in R.swing do
			q.t += dt
			local j = q.set[q.joint]
			local cf = j.rest * A(0, 0, math.sin(q.t * 1.3) * 0.09)
			for _, k in { "body", "light" } do
				if j[k] then
					j[k].CFrame = cf * j[k .. "Mid"]
				end
			end
		end
	end
end

-- ── it runs by itself while somebody is there ─────────────────────────────────
local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
World.client = client
local function rootOf(): any
	local p = game:GetService("Players").LocalPlayer
	local ch = p and p.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end
World.rootOf = rootOf
local place: string? = nil
local seen: { [string]: boolean } = {}
-- which region's light is over you: each player's own
local KEY = "LightStage_" .. Land.ID
local function light(region_: string?)
	local f = ReplicatedStorage:FindFirstChild("BitLevelingCity")
	local Mood = require(HunterShared:WaitForChild("SkyMood")) :: any
	if f then
		local to = if region_ and Mood.STAGES[region_] then region_ else "low"
		if f:GetAttribute(KEY) ~= to then
			f:SetAttribute(KEY, to)
		end
	end
end
local function step(now: number, dt: number)
	local cam = Workspace.CurrentCamera
	local root = rootOf()
	if not cam then
		return
	end
	local me = root and root.Position
	World.step(cam.CFrame.Position, now, dt, me)
	local Leap, Guide, Whale = client("SkyLeap"), client("SkyGuide"), client("SkyWhaleView")
	if Whale then
		Whale.step(now, dt, cam.CFrame.Position)
	end
	if Leap then
		Leap.start()
		Leap.step(now, dt)
	end
	if Guide then
		Guide.step(now, cam.CFrame.Position, cam.CFrame.LookVector, me)
	end
	local Deeds = client("SkyDeeds")
	if Deeds then
		Deeds.step(now, dt, me)
	end
	if me then
		local I = Land.near(Land.of(me))
		if I and I.region ~= place then
			place = I.region
			light(place)
			if not seen[I.region] then
				seen[I.region] = true
				local R = Land.REGIONS[I.region]
				pcall(function()
					client("CityHud").banner(R.name, R.line)
				end)
			end
		end
	end
end
function World.start(soon: boolean?)
	if World.state.live then
		return
	end
	World.state.live = true
	pcall(function()
		(require(HunterShared:WaitForChild("SkyMood")) :: any).tell(require(HunterShared:WaitForChild("WorldMoods")))
	end)
	place = nil
	local gone = 0
	task.spawn(function()
		local Q, I = Land.QUAY, Land.BY.I01
		local root = rootOf()
		local at = if root and Land.over(root.Position) then root.Position else Land.world(I.x + Q.entry[1], I.y + 6, I.z + Q.entry[2])
		local ok, err = pcall(World.dress, at, soon)
		if not ok then
			warn("[Sky] " .. tostring(err))
		end
	end)
	local con
	con = game:GetService("RunService").RenderStepped:Connect(function(dt)
		local root = rootOf()
		local here = root ~= nil and Land.over(root.Position)
		gone = if here then 0 else gone + dt
		if gone > World.LEAVE then
			con:Disconnect()
			World.state.live = false
			World.undress()
			for _, name in { "SkyLeap", "SkyGuide", "SkyWhaleView" } do
				local W = client(name)
				if W then
					pcall(W.stop)
				end
			end
			light(nil)
			return
		end
		local ok, err = pcall(step, os.clock(), dt)
		if not ok and os.clock() - (World.state.told or -99) > 20 then
			World.state.told = os.clock()
			warn("[Sky] " .. tostring(err))
		end
	end)
end
-- the server's word about this land
local function v3(t: any): Vector3?
	return if type(t) == "table" and tonumber(t[1]) and tonumber(t[2]) and tonumber(t[3]) then V(t[1], t[2], t[3]) else nil
end
local function sound(name: string, at: any, o: any?)
	pcall(function()
		client("WorldSfx").play(name, at, o or {})
	end)
end
function World.fx(d: any)
	if type(d) ~= "table" then
		return
	end
	local Guide = client("SkyGuide")
	local Deeds = client("SkyDeeds")
	if Deeds and d.deed then
		Deeds.tell(d)
		return
	elseif Deeds and type(d.guard) == "table" then
		Deeds.guard(d.guard)
		return
	end
	if d.come then
		World.start(true)
	elseif d.gone then
		if Deeds then
			Deeds.stop()
			pcall(function()
				client("SkyLast").stop()
			end)
		end
		if Guide then
			Guide.goal(nil)
			Guide.item(nil)
		end
	elseif d.goal ~= nil then
		local at = type(d.goal) == "table" and v3(d.goal.at)
		if Guide then
			Guide.goal(at or nil, at and tostring(d.goal.name) or nil, at and d.goal.isle or nil)
		end
	elseif d.item ~= nil then
		if Guide then
			local q = type(d.item) == "table" and d.item or {}
			Guide.item(if type(q.what) == "string" then q.what else nil, v3(q.at))
		end
	elseif type(d.say) == "string" then
		-- (in a fight: its one line, long enough to read it. Else a plain word)
		local Notices = client("Notices")
		if Notices then
			local fight = Notices.fighting()
			Notices.send({
				key = "sky:" .. tostring(d.head), level = if fight then "fight" else "say", tone = if d.hot then "danger" else "info",
				title = if fight then d.head else nil, text = d.say, hold = math.clamp(#d.say * 0.055, 2, 3.6),
				color = if d.hot then rgb(255, 206, 104) else rgb(150, 206, 255), -- art: gold for now, blue for how
			})
		end
	elseif d.caught then
		sound("wind.big", nil, { volume = 0.9 })
	end
	if type(d.chests) == "table" then
		-- (which of them were yours today)
		World.opened = {}
		if Deeds then
			Deeds.light = d.light == true
		end
		for _, id in d.chests do
			World.opened[tostring(id)] = true
		end
	end
	local at = v3(d.at)
	if d.got and at then
		sound("equip.gear", at, { volume = 1 })
		pcall(function()
			client("CombatFx").flash(at, rgb(96, 178, 255), 6) -- art: the blue of our signs
		end)
	elseif d.stamp and at then
		sound("bell.ring", at, { volume = 1.1, pitch = 1 })
		pcall(function()
			client("CombatFx").groundRing(at, rgb(96, 178, 255), 24) -- art: the same
		end)
	elseif d.horn and at then
		sound("aquatic.whale", at, { volume = 1.6, pitch = 0.8 })
	end
	if type(d.film) == "string" then
		local Film = client("SkyFilm")
		if Film then
			task.spawn(function()
				pcall(Film.show, d.film, d.body)
			end)
		end
	end
end

return World
