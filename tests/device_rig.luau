--[[
	WHAT ONE PLAYER DRAWS, COUNTED OFFLINE (docs/DEVICES.md): real builders on @lune/roblox parts, the
	kits' own triangle counts, and the limits client/Graphics sets for a level.

		local Rig = require("./device_rig")
		local r = Rig.new()
		local pile = r.scatter(root)                 -- every part of a place, once
		local unit = r.unit(model, { boss = true? }) -- a person, monster or boss: its cost at a distance
		local got = r.view(pile, units, cam, level)  -- { tris, parts, meshes, groups, shadowTris, lights, ... }

	WHAT IT CAN'T SEE: the time a graphics card takes, overdraw, what Roblox leaves out behind
	buildings (counted here as drawn, so the numbers are the worst case), and its own batching: "groups"
	is the different mesh-and-material pairs in view, the fewest draws there could be.
]]
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local I = roblox.Instance
local V3, CF = roblox.Vector3, roblox.CFrame

local Rig = {}

-- (Roblox doesn't publish these for its own shapes: a box and a wedge are exact, the round ones a guess)
Rig.SHAPE = { Block = 12, Wedge = 8, Corner = 6, Cylinder = 96, Ball = 320 }

local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	local r = self.s / 2147483647
	return (a or 0) + r * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end

function Rig.new()
	local r: any = {}
	local workspace = I.new("Folder")
	workspace.Name = "Workspace"
	Loader.globals = {
		Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
		ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2,
		Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = require("./cframe"), Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
		Random = RandomStub, workspace = workspace, PhysicalProperties = roblox.PhysicalProperties,
		task = { spawn = function(f, ...)
			f(...)
		end, delay = function() end, defer = function() end, wait = function()
			return 0
		end },
		warn = function() end,
	}
	local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
	local none = { Connect = function()
		return { Disconnect = function() end }
	end }
	Loader.globals.game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		elseif name == "Workspace" then
			return workspace
		elseif name == "RunService" then
			return { Heartbeat = none, RenderStepped = none, IsClient = function()
				return false
			end, IsServer = function()
				return true
			end }
		end
		return {}
	end }
	r.workspace, r.shared = workspace, shared
	r.server = Loader.preload(Loader.node("src/server", "Server", nil))
	r.client = Loader.preload(Loader.node("src/client", "Client", nil))
	r.load = Loader.require
	local WorldKit = Loader.require(shared.Hunter.WorldKit)
	local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
	local Garb = Loader.require(shared.Hunter.Garb)
	local Kits = Loader.require(shared.Hunter.KitPack)
	r.Graphics = Loader.require(r.client.Graphics)

	local tri: { [string]: number } = {}
	for _, kind in { "kit", "world" } do
		for _, e in Kits[kind] do
			tri[kind .. ":" .. e[1]] = e[6]
		end
	end
	for _, Arms in { Loader.require(shared.Hunter.WeaponPack), Loader.require(shared.Hunter.WeaponPack.More), Loader.require(shared.Hunter.WeaponPack.Carnival) } do
		local n = Arms.from or 0
		for row in string.gmatch(Arms.meshes, "[^;]+") do
			n += 1
			tri["arm:w" .. n] = tonumber(string.split(row, ",")[4]) or 0
		end
	end
	r.tri = tri

	local function cframeOf(p)
		local cf = p.CFrame
		local ok, pos = pcall(function()
			return p.Position
		end)
		if ok and pos.Magnitude > 1e-6 and cf.Position.Magnitude < 1e-6 then
			return CF.new(pos) * (cf - cf.Position)
		end
		return cf
	end
	local function shapeOf(p): string
		if p:IsA("WedgePart") then
			return "Wedge"
		elseif p:IsA("CornerWedgePart") then
			return "Corner"
		end
		return if p:IsA("Part") then tostring(p.Shape.Name) else "Block"
	end

	-- every seen part of a place, with what the world kit would lay on it
	function r.scatter(root: any): any
		local out = { parts = {}, lights = {}, emitters = {} }
		local always = {}
		local function persistent(p): boolean
			local m = p.Parent
			while m and m ~= root do
				if always[m] ~= nil then
					return always[m]
				end
				if m:IsA("Model") and m.ModelStreamingMode == roblox.Enum.ModelStreamingMode.Persistent then
					always[m] = true
					return true
				end
				m = m.Parent
			end
			return false
		end
		for _, p in root:GetDescendants() do
			if p:IsA("BasePart") then
				if p.Transparency < 0.97 then
					local e: any = { at = cframeOf(p).Position, r = p.Size.Magnitude / 2, tris = Rig.SHAPE[shapeOf(p)] or 12, key = shapeOf(p) .. p.Material.Name, shadow = p.CastShadow, clear = p.Transparency > 0.02, always = persistent(p), part = p, parent = p.Parent, cover = p:GetAttribute("WorldCover") == true }
					local ps = WorldKit.pieces(p)
					if ps and #ps > 0 then
						local n = 0
						local keys = {}
						for _, piece in ps do
							n += tri["world:" .. piece.mesh] or 0
							table.insert(keys, piece.mesh .. p.Material.Name)
						end
						e.kit, e.kitN, e.keys = n, #ps, keys
						e.covers = WorldKit.coversOf(p)
						e.half = p.Size / 2
						e.cf = cframeOf(p)
					end
					table.insert(out.parts, e)
				end
			elseif p:IsA("Light") then
				local host = p.Parent
				if host and host:IsA("BasePart") and p.Enabled then
					table.insert(out.lights, { at = cframeOf(host).Position, range = p.Range, shadows = p.Shadows })
				end
			elseif p:IsA("ParticleEmitter") then
				local host = p.Parent
				if host and host:IsA("BasePart") and p.Enabled then
					table.insert(out.emitters, { at = cframeOf(host).Position, live = p.Rate * (p.Lifetime.Min + p.Lifetime.Max) / 2 })
				end
			end
		end
		return out
	end

	-- (a person's middle and far versions are joined meshes: counted as Hunter/GarbFar makes them)
	local GarbFar = r.load(shared.Hunter.GarbFar)
	GarbFar.use(Garb.row, Garb.bend)
	local MonsterKit = r.load(shared.Hunter.MonsterKit)
	local MonsterSolids = r.load(shared.Hunter.MonsterSolids)
	local ArmJoin = r.load(shared.Hunter.ArmJoin)
	local PLAIN = { Block = "Block", Wedge = "Wedge", CornerWedge = "Corner", Cylinder = "Cylinder", Ball = "Ball" }
	-- a person, a monster, a boss, a weapon: what it draws near, further off, and as plain parts
	function r.unit(model: any, o: any?): any
		local u: any = { rows = {}, boss = o and o.boss, me = o and o.me, name = o and o.name or model.Name }
		local gait = model:GetAttribute("Gait")
		-- (a mesh with the same id drawn once hides the parts that stand in for it)
		local sockets = {}
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("MeshId") ~= nil then
				sockets[p:GetAttribute("MeshId")] = true
			end
		end
		-- (a monster with a model of its own: its meshes near, on fewer joints further off; where a place
		-- builds no meshes, L.refused, its shapes near by too: Hunter/MonsterSolids. The server's blocks only
		-- where there are no shapes)
		local design = model:GetAttribute("MonsterDesign")
		local fitted = design and MonsterSolids.has(design)
		if design then
			local rank = model:GetAttribute("MonsterRank") or 9
			for _, way in { "near", "far" } do
				for _, g in MonsterKit.weave(design, way) do
					if g.rank <= rank and (g.phase == 0 or g.phase == 10) then
						local far = way == "far"
						table.insert(u.rows, { near = if far then 0 else g.nt, lite = if far then g.nt else 0, far = if far then g.nt else 0, key = g.name, mesh = true })
					end
				end
			end
			for _, way in if fitted then { "near", "weak", "far" } else {} do
				local list, set = MonsterSolids.list(design, way)
				for _, s in list :: any do
					local g = set.groups[s.group + 1]
					if g.rank <= rank and (g.phase == 0 or g.phase == 10) then
						local n = Rig.SHAPE[PLAIN[s.shape]]
						local far = way == "far"
						table.insert(u.rows, { near = 0, lite = if far then n else 0, far = if far then n else 0, way = way, solid = true, n = n, key = PLAIN[s.shape] .. "SmoothPlastic" })
					end
				end
			end
		end
		u.design = design
		for _, p in model:GetDescendants() do
			if not p:IsA("BasePart") then
				continue
			end
			if design then
				if p.Transparency < 0.97 and not fitted then
					local n = Rig.SHAPE[shapeOf(p)] or 12
					table.insert(u.rows, { near = 0, lite = n, far = n, key = shapeOf(p) .. p.Material.Name })
				end
				continue
			end
			local garb = p:GetAttribute("GarbMesh")
			if type(garb) == "string" then
				local name, slot = string.match(garb, "^([%w_]+)%.([%w_]+)")
				local info = name and Garb.info(name)
				for _, m in info or {} do
					if type(m) == "table" and m[1] == slot then
						table.insert(u.rows, { near = m[6], key = garb, garb = true, apart = GarbFar.apart(p) })
						u.dressed = true
						break
					end
				end
			elseif p:GetAttribute("KitWeapon") then
				local lite = p:GetAttribute("MeshLite")
				local full = tri["arm:" .. tostring(p:GetAttribute("MeshRole"))] or 0
				table.insert(u.rows, { arm = true, near = full, lite = if type(lite) == "string" and lite ~= "" then tri["arm:" .. lite] or full else full, key = tostring(p:GetAttribute("MeshRole")) })
			elseif p:GetAttribute("KitBlock") then
				table.insert(u.rows, { block = true, far = Rig.SHAPE[shapeOf(p)] or 12, key = "block" })
			elseif p.Transparency < 0.97 or p:GetAttribute("KitOnly") or p:GetAttribute("MeshId") ~= nil then
				if p:GetAttribute("MeshCover") ~= nil and sockets[p:GetAttribute("MeshCover")] then
					continue
				end
				local plain = if p.Transparency < 0.97 then Rig.SHAPE[shapeOf(p)] or 12 else 0
				local role = nil
				pcall(function()
					role = MeshLibrary.roleOf(p, gait)
				end)
				local near = role and tri["kit:" .. role]
				local lite = role and tri["kit:" .. role .. "_lite"]
				table.insert(u.rows, { near = near or plain, lite = lite or near or plain, far = plain, key = role or shapeOf(p) .. p.Material.Name })
			end
		end
		-- its cost `d` studs from the camera, on a level
		-- (step: which version it wears: 0 full, 1 the middle one, 2 the far one. A monster has two)
		u.beast = gait ~= nil and model:GetAttribute("R6Look") == nil
		local joined: any = {}
		-- (someone else's weapon is put together, near and far: Hunter/ArmJoin)
		for _, way in { "lite", "box" } do
			for _, h in if u.me then {} else ArmJoin.sets(model, way) do
				if #h.parts == h.all then
					u.armed = u.armed or {}
					u.armed[way] = true
					for _, lane in h.lanes do
						table.insert(u.rows, { armJoin = way, n = ArmJoin.tris(lane), key = lane.key })
					end
				end
			end
		end
		function u.cost(d: number, L: any, step: number?): (number, number, { string })
			local tris, n, keys = 0, 0, {}
			local lite = u.beast and (step or (if u.boss then L.liteBoss else d > (if u.design then select(2, MonsterKit.full(L.liteFrom, L.fullUnits)) else L.liteFrom)) and 1 or 0) ~= 0
			if u.design and u.boss then
				lite = false
			end
			local garb = 0
			local dressed = d <= if u.boss then L.bossRadius else L.unitRadius
			-- (on Low a monster's weapon keeps its plain blocks past 30 studs: KitDresser.armRadius)
			local armR = if L.liteFrom <= 0 and u.beast and not u.boss then math.min(L.armRadius, 30) else L.armRadius
			for _, e in u.rows do
				local t = 0
				if e.garb then
					garb += e.near
					t = 0
				elseif e.armJoin then
					t = if not L.refused and (d <= armR) == (e.armJoin == "lite") then e.n else 0
				elseif e.arm and not L.refused and u.armed and u.armed.lite or e.block and not L.refused and u.armed and u.armed.box then
					t = 0
				elseif e.arm then
					t = if u.me then e.near elseif d <= armR then e.lite else 0
				elseif e.block then
					t = if u.me or d <= armR then 0 else e.far
				elseif e.mesh and L.refused then
					t = 0
				elseif e.solid and e.way == "far" and not L.refused then
					t = 0 -- (its woven body is there instead: Hunter/MonsterKit.weave)
				elseif e.way and e.way ~= "far" then
					t = if L.refused and dressed and not lite and e.way == (if L.liteFrom <= 0 then "weak" else "near") then e.n else 0
				elseif (step or 0) > 0 and not u.beast then
					-- (its body and hair are in the joined mesh too)
					garb += math.max(e.near, e.far)
					t = 0
				else
					t = if not dressed then e.far elseif lite then e.lite else e.near
				end
				if t > 0 then
					tris += t
					n += 1
					table.insert(keys, e.key)
				end
			end
			if garb > 0 then
				local at = step or 0
				local V = joined[at]
				if not V then
					V = { 200, 1 } -- (the head stays the engine's own ball)
					if at == 0 then
						-- (near: woven, and what swings or is seen through by itself: Hunter/GarbClient)
						V = { 0, 0 }
						local lanes = GarbFar.near(GarbFar.read(model), if model:GetAttribute("Townsfolk") then GarbFar.NEAR.town else GarbFar.NEAR.hunter)
						for _, lane in lanes do
							V[1] += GarbFar.weave(lane).nt
							V[2] += 1
						end
						for _, e in u.rows do
							if e.garb and e.apart then
								V[1] += e.near
								V[2] += 1
							end
						end
					end
					for _, g in if at == 0 then {} else GarbFar.join(GarbFar.read(model), at) do
						for lane = 1, 2 do
							if g[lane] then
								V[1] += g[lane].nt
								V[2] += 1
							end
						end
					end
					joined[at] = V
				end
				tris += V[1]
				n += V[2]
				table.insert(keys, "joined")
			end
			return tris, n, keys
		end
		return u
	end

	-- what's in view: cam = { from, to, fov?, streaming = studs (nil: all of it) }, units = { { unit, at } }
	function r.view(pile: any, units: { any }, cam: any, L: any): any
		local got = { tris = 0, parts = 0, meshes = 0, shadowTris = 0, lights = 0, clear = 0, loaded = 0, people = 0, peopleTris = 0, unitMeshes = 0, beasts = 0, beastMeshes = 0, live = 0 }
		local keys: { [string]: boolean } = {}
		local eye, look = cam.from, (cam.to - cam.from).Unit
		local tall = math.tan(math.rad(cam.fov or 70) / 2)
		local wide = tall * 16 / 9
		local right = look:Cross(V3.new(0, 1, 0)).Unit
		local up = right:Cross(look)
		local a, b = math.sqrt(1 + wide * wide), math.sqrt(1 + tall * tall)
		local function seen(at, rad): boolean
			local v = at - eye
			local z = v:Dot(look)
			return z > -rad and math.abs(v:Dot(right)) - z * wide <= rad * a and math.abs(v:Dot(up)) - z * tall <= rad * b
		end
		-- the kit's meshes, nearest first, up to the cap (client/KitDresser)
		local near = {}
		local here = {}
		for _, e in pile.parts do
			local d = (e.at - eye).Magnitude
			if e.always or not cam.streaming or d - e.r <= cam.streaming then
				if L.partsFar and not e.always and d > L.partsFar and e.r < 3 then
					continue
				end
				got.loaded += 1
				table.insert(here, e)
				e.drawn = nil
				if e.kit and d <= L.radius then
					e.d = d
					table.insert(near, e)
				end
			end
		end
		table.sort(near, function(x, y)
			return x.d < y.d
		end)
		local laid = 0
		local boxes: { [any]: { any } } = {}
		for _, e in near do
			if laid >= L.cap then
				break
			end
			laid += e.kitN
			e.drawn = true
			if e.covers then
				boxes[e.parent] = boxes[e.parent] or {}
				table.insert(boxes[e.parent], e)
			end
		end
		got.laid = laid
		for _, e in here do
			if not e.drawn and e.cover and boxes[e.parent] then
				local hid = false
				for _, q in boxes[e.parent] do
					local l = q.cf:PointToObjectSpace(e.at)
					if math.abs(l.X) <= q.half.X + 1.5 and math.abs(l.Y) <= q.half.Y + 3 and math.abs(l.Z) <= q.half.Z + 1.5 then
						hid = true
						break
					end
				end
				if hid then
					continue
				end
			end
			local t = if e.drawn then e.kit else e.tris
			local casts = e.shadow and not e.clear and L.shadows ~= "none" and (L.shadows == "all" or e.r * 2 > L.small) and (e.at - eye).Magnitude < (L.shadowFar or 300)
			if casts then
				got.shadowTris += t
			end
			if seen(e.at, e.r) then
				got.tris += t
				got.parts += 1
				if e.clear then
					got.clear += 1
				end
				if e.drawn then
					got.meshes += e.kitN
					for _, k in e.keys do
						keys[k] = true
					end
				else
					keys[e.key] = true
				end
			end
		end
		local byDistance = {}
		for _, u in units do
			table.insert(byDistance, { u = u.unit, at = u.at, d = (u.at - eye).Magnitude, crowd = u.crowd })
		end
		table.sort(byDistance, function(x, y)
			return x.d < y.d
		end)
		local full, mid, beasts = 0, 0, 0
		for i, u in byDistance do
			-- who wears which version: you in full, then so many others, nearest first
			local step = 0
			if u.u.beast then
				if not u.u.boss then
					beasts += 1
					local most, reach = L.fullUnits, L.liteFrom
					if u.u.design then
						most, reach = MonsterKit.full(L.liteFrom, L.fullUnits)
					end
					step = if beasts <= most and u.d < reach then 0 else 1
				else
					step = if L.liteBoss then 1 else 0
				end
			elseif i > 1 then
				if full < L.people[1] and u.d < L.figures then
					full += 1
				elseif mid < L.people[2] and u.d < L.figures * 2.4 then
					mid += 1
					step = 1
				else
					step = 2
				end
			end
			if u.crowd and u.d > (L.crowdNear or 80) and ((i * 37) % 100) / 100 >= L.crowd then
				continue
			end
			local lim = if u.u.boss or i <= L.units then L else r.plain(L)
			local t, n, ks = u.u.cost(u.d, lim, step)
			if L.shadows ~= "none" then
				got.shadowTris += t * 0.6
			end
			if seen(u.at, if u.u.boss then 16 else 4) then
				got.tris += t
				got.peopleTris += t
				got.people += 1
				got.unitMeshes += n
				if u.u.beast then
					got.beasts += 1
					got.beastMeshes += n
				end
				for _, k in ks do
					keys[k] = true
				end
			end
		end
		-- (the nearest lamps burn: client/Lamps)
		local burn = table.clone(pile.lights)
		table.sort(burn, function(x, y)
			return (x.at - eye).Magnitude < (y.at - eye).Magnitude
		end)
		for i, l in burn do
			if i <= L.lamps[1] and (l.at - eye).Magnitude <= L.lamps[2] and (L.lightRange >= 1 or l.range > 10) and seen(l.at, l.range) then
				got.lights += 1
			end
		end
		for _, e in pile.emitters do
			if (not cam.streaming or (e.at - eye).Magnitude <= cam.streaming) and seen(e.at, 6) then
				got.live += e.live * L.particles
			end
		end
		local g = 0
		for _ in keys do
			g += 1
		end
		got.groups = g
		return got
	end
	function r.plain(L: any): any
		local c = table.clone(L)
		c.unitRadius, c.armRadius = 0, 0
		return c
	end
	return r
end

return Rig
