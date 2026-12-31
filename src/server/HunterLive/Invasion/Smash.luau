--[[
	WHAT A MONARCH'S BLOWS DO TO THE STREET (the Monarch Invasion, server). Whatever a blow goes through is broken:
	cars are thrown and burn, lamps and trees go down, the road tears open along a line, walls get holes, and a
	building that is hit often enough falls. In its second form one tower loses its top. It all lies there until it
	is over, then everything is back at once (Ruin.restore), and a repair crew comes for the last of it.

		Sm.park(ev)                               the warning: people leave their cars where they are
		Sm.blow(ev, shape, at, o, share)          a mark has landed: what stood in it
		Sm.trample(ev, at)                        what it walks into goes down too
		Sm.rift(ev, a, b, w)                      the road tears open from a to b
		Sm.wall(ev, from, dir, far) -> bool       something runs into the first wall that way
		Sm.behead(ev)                             a tower near it loses its top
		Sm.mend(ev, now)                          the end: the crew comes, one thing after the other is put back
		Sm.restore()                              everything where it was        Sm.count() -> { cars, props, walls, rifts }

	HOW A THING FALLS is drawn on each screen (client/Invasion/SmashView) from { monarch = { smash = { row, ... } } };
	at `lands` the server takes the real one out of the city and puts what is left of it in its place. So whoever
	comes later sees the broken street too, and nothing is lost: what was taken out is on one list.
	Nothing it lays down can be walked into, and it never takes the ground away: nobody is stuck, nobody falls.
	LIMITS: Config.smash. The oldest cracks go when there are too many; cars, lamps and walls just stop.
]]
local Smash = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local M = Enum.Material

function Smash.install(I: any): any
	local L, Kit, Config, rng = I.L, I.Kit, I.cfg, I.rng
	local Map, Npcs = L.Map, L.Npcs
	local C = Config.smash
	local RuinKit = require(I.shared:WaitForChild("RuinKit")) :: any
	local WorldBoss = require(script.Parent.Parent:WaitForChild("WorldBoss")) :: any
	local inside = WorldBoss.inside
	local Sm: any = { out = {}, rifts = {}, props = nil, walls = {}, n = { car = 0, prop = 0, wall = 0 }, runs = 0 }

	local function flat(v: Vector3): Vector3
		return V(v.X, 0, v.Z)
	end
	local function unit(v: Vector3): Vector3
		local f = flat(v)
		return if f.Magnitude > 1e-3 then f.Unit else V(0, 0, -1)
	end
	local function live(ev: any): boolean
		return I.ev == ev and ev.state == "running" and ev.folder ~= nil and ev.folder.Parent ~= nil
	end
	-- the river lies lower than the streets: nothing of this goes in there (how near its walls may it come?)
	local river = Map.RIVER
	function Sm.dry(p: Vector3, margin: number?): boolean
		local m = margin or 8
		return river == nil or p.Z < river.wall0 - m or p.Z > river.wall1 + m
	end
	-- a piece the world kit draws (Hunter/WorldKit), as the city's own wrecks are made (Events.wreck)
	local function piece(parent: any, class: string, name: string, role: string?, size: Vector3, cf: CFrame, color: Color3, material: any): any
		local p: any = Instance.new(class)
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material
		if role == "cover" then
			p:SetAttribute("WorldCover", true)
		elseif role then
			p:SetAttribute("WorldRole", role)
		end
		p.Parent = parent
		return p
	end
	-- out of the city, and on the list (left: what lies there instead of them)
	local function take(things: { any }, left: any?, at: any?)
		for i, t in things do
			if t.Parent then
				table.insert(Sm.out, { thing = t, parent = t.Parent, left = if i == 1 then left else nil, at = at, with = i > 1 })
				t.Parent = nil
			end
		end
	end
	local function back(row: any)
		if row.left then
			row.left:Destroy()
		end
		if row.parent and row.parent.Parent then
			row.thing.Parent = row.parent
		else -- (the city itself is gone: the server is closing)
			row.thing:Destroy()
		end
	end

	-- ── CARS LEFT STANDING: whoever sat in one ran ──
	local scan: (any) -> { any }
	function Sm.park(ev: any)
		ev.cars = {}
		local roads = {}
		for _, r in Map.spotLists().roads do
			if Kit.flat(r.mid, ev.home) < 210 then
				table.insert(roads, r)
			end
		end
		local folk = {}
		for _, p in I.near(ev) do
			local ch = p.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if root then
				table.insert(folk, root.Position)
			end
		end
		for try = 1, 90 do
			if #ev.cars >= C.left or #roads == 0 then
				break
			end
			local r = roads[try % #roads + 1]
			local dir = unit(r.b - r.a)
			local lane = if rng:NextNumber() < 0.5 then 1 else -1
			local at = r.a:Lerp(r.b, rng:NextNumber(0.04, 0.96)) + V(-dir.Z, 0, dir.X) * lane * rng:NextNumber(5, 9)
			at = V(at.X, ev.floorY, at.Z)
			local far = Kit.flat(at, ev.home)
			local ok, free = pcall(Map.openAt, at, 6)
			local fits = ok and free and Sm.dry(at) and far > 24 and far < 128
			for _, o in ev.cars do
				fits = fits and (o.at - at).Magnitude > 17
			end
			for _, f in folk do
				fits = fits and Kit.flat(f, at) > 14
			end
			if fits then
				local yaw = math.atan2(-dir.X, -dir.Z) + (if lane > 0 then math.pi else 0) + rad(rng:NextNumber(-22, 22))
				local car = Map.car(at, yaw, nil, nil, ev.folder)
				table.insert(ev.cars, { kind = "car", things = { car }, at = at, cf = car.Body.CFrame, color = car.Body.Color })
			end
		end
		-- (and what stands there is written down now, while nothing goes on yet: it looks through the whole city)
		Sm.props = nil
		scan(ev)
	end

	-- ── WHAT STANDS IN THE STREET, once for each invasion ──
	function scan(ev: any): { any }
		if Sm.props then
			return Sm.props
		end
		local list = table.clone(ev.cars or {})
		Sm.props = list
		local root = nil
		for _, b in Map.buildings do
			root = b.model.Parent
			if root then
				break
			end
		end
		while root and root.Parent and root.Parent ~= workspace and root.Parent ~= L.world do
			root = root.Parent
		end
		if not root then
			return list
		end
		local trunks, leaves = {}, {}
		for _, d in root:GetDescendants() do
			local name = d.Name
			if name == "Car" and d:IsA("Model") then
				local body = d:FindFirstChild("Body")
				if body and body:IsA("BasePart") and body.Anchored and Kit.flat(body.Position, ev.home) < C.reach then
					table.insert(list, { kind = "car", things = { d }, at = body.Position, cf = body.CFrame, color = body.Color })
				end
			elseif d:IsA("BasePart") then
				if name == "Pole" and d:GetAttribute("WorldRole") == "lamp_street" and d.Parent and Kit.flat(d.Position, ev.home) < C.reach then
					table.insert(list, { kind = "lamp", things = { d.Parent }, at = d.Position - V(0, d.Size.Y / 2, 0), tall = d.Size.Y })
				elseif name == "Pole" and d.Parent and d.Parent:IsA("Model") and string.find(d:GetAttribute("WorldRole") or "", "traffic_signal", 1, true) and Kit.flat(d.Position, ev.home) < C.reach then
					local all = {}
					for _, p in d.Parent:GetDescendants() do
						if p:IsA("BasePart") and not p:GetAttribute("WorldPiece") then
							table.insert(all, p)
						end
					end
					table.insert(list, { kind = "signal", things = all, at = d.Position - V(0, d.Size.Y / 2, 0), tall = d.Size.Y })
				elseif name == "Hydrant" and Kit.flat(d.Position, ev.home) < C.reach then
					table.insert(list, { kind = "hydrant", things = { d }, at = V(d.Position.X, ev.floorY, d.Position.Z) })
				elseif name == "Trunk" and Kit.flat(d.Position, ev.home) < C.reach then
					table.insert(trunks, d)
				elseif name == "Leaves" and Kit.flat(d.Position, ev.home) < C.reach + 8 then
					table.insert(leaves, d)
				end
			end
		end
		for _, t in trunks do
			local things = { t }
			local tall = math.max(t.Size.X, t.Size.Y)
			for _, l in leaves do
				if l.Parent == t.Parent and Kit.flat(l.Position, t.Position) < 3.5 then
					table.insert(things, l)
				end
			end
			table.insert(list, { kind = "tree", things = things, at = t.Position - V(0, tall / 2, 0), tall = tall * 1.8 })
		end
		return list
	end

	-- ── ONE OF THEM IS HIT ──
	local BLUNT = { car = 0.95, lamp = 0.7, tree = 1.05, signal = 0.75, hydrant = 0.1 } -- (how long each takes to come down)
	local function hit(ev: any, prop: any, from: Vector3, hard: number): any
		prop.gone = true
		local way = unit(prop.at - from + V(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3)))
		local t0 = I.serverNow()
		local lands = t0 + BLUNT[prop.kind] * rng:NextNumber(0.9, 1.15)
		local row: any = { k = prop.kind, things = prop.things, at = Kit.v3t(prop.at), way = { way.X, 0, way.Z }, t0 = t0, lands = lands, tall = prop.tall }
		local put: () -> any
		if prop.kind == "car" then
			Sm.n.car += 1
			-- (it comes down in the open: never in a wall, never on somebody)
			local to = nil
			for i = 1, 6 do
				local dir = A(0, rad(rng:NextNumber(-38, 38) * (i / 3)), 0):VectorToWorldSpace(way)
				local spot = flat(prop.at) + dir * rng:NextNumber(12, 20 + 16 * hard)
				local ok, free = pcall(Map.openAt, V(spot.X, ev.floorY, spot.Z), 5.5)
				if ok and free and Sm.dry(spot) then
					to = V(spot.X, ev.floorY, spot.Z)
					break
				end
			end
			to = to or V(prop.at.X, ev.floorY, prop.at.Z)
			local rest = F(to :: Vector3) * A(0, rng:NextNumber(0, 6.28), 0) * A(0, 0, rad(rng:NextNumber(8, 24)) * (if rng:NextNumber() < 0.5 then 1 else -1))
			row.rest = { rest:GetComponents() }
			row.high = rng:NextNumber(9, 15) + 8 * hard
			put = function()
				local m = Instance.new("Model")
				m.Name = "Wreck"
				local color = (prop.color :: Color3):Lerp(Color3.new(0, 0, 0), 0.45)
				piece(m, "Part", "WreckBody", "car_wreck", V(6.4, 2.2, 13), rest * F(0, 1.7, 0), color, M.Metal)
				piece(m, "WedgePart", "WreckCabin", "cover", V(5.6, 1.4, 6.4), rest * F(0, 3.3, 0.8), Color3.fromRGB(30, 34, 40), M.Glass) -- art: burnt glass
				piece(m, "Part", "Scorch", "scorch_mark", V(0.1, 15, 12), F(to + V(0, 0.08, 0)) * A(0, rng:NextNumber(0, 6.28), rad(90)), Color3.fromRGB(26, 24, 24), M.Slate).Shape = Enum.PartType.Cylinder -- art: soot
				m.Parent = ev.folder
				return m
			end
		elseif prop.kind == "lamp" then
			Sm.n.prop += 1
			put = function()
				local m = Instance.new("Model")
				m.Name = "Down"
				local g = prop.at :: Vector3
				local iron = Color3.fromRGB(40, 42, 46) -- art: the lamps' own iron
				piece(m, "Part", "LampStump", "lamp_stump", V(0.6, 3.2, 0.6), F(g + V(0, 1.6, 0)) * A(0.12, 0, 0.1), iron, M.Metal)
				local mid = g + way * 8.4 + V(0, 0.35, 0)
				piece(m, "Part", "LampPole", "lamp_fallen", V(0.5, 0.5, 13), CFrame.lookAt(mid, mid + way) * A(0.03, 0, 0), iron, M.Metal)
				m.Parent = ev.folder
				return m
			end
		elseif prop.kind == "hydrant" then
			-- (the pipe under it goes on running: client/Invasion/SmashView)
			put = function()
				local m = Instance.new("Model")
				m.Name = "Spout"
				piece(m, "WedgePart", "Rubble", "rubble_chunk", V(2.4, 1.3, 2.2), F(prop.at + V(0.6, 0.4, 0)) * A(0.2, 1, 0), Color3.fromRGB(84, 86, 92), M.Asphalt) -- art: asphalt
				for name, v in { X = prop.at.X, Y = ev.floorY, Z = prop.at.Z } do
					m:SetAttribute(name, v)
				end
				m.Parent = ev.folder
				return m
			end
		else
			Sm.n.prop += 1
			local axis = V(0, 1, 0):Cross(way)
			local foot = F(prop.at)
			local turn = foot * CFrame.fromAxisAngle(axis, rad(84)) * foot:Inverse()
			put = function()
				local m = Instance.new("Model")
				m.Name = "Down"
				for _, t in prop.things do
					local c = t:Clone()
					-- (what the kit laid on it is laid again where it lies)
					c.CFrame = turn * t.CFrame
					c.CanCollide = false
					c.Parent = m
				end
				m.Parent = ev.folder
				return m
			end
		end
		task.delay(math.max(0.05, lands - t0), function()
			if live(ev) then
				local ok, left = pcall(put)
				if not ok then
					warn("[Invasion] the street: " .. tostring(left))
				end
				take(prop.things, if ok then left else nil, prop.at)
			end
		end)
		return row
	end

	-- ── A WALL IS HIT ──
	-- b's face nearest to `from`: where on it, and which way it looks
	local function face(b: any, from: Vector3): (Vector3, Vector3, number)
		local d = from - b.center
		local x, z = math.abs(d.X) - b.w / 2, math.abs(d.Z) - b.d / 2
		if x > z then
			local s = if d.X > 0 then 1 else -1
			return V(b.center.X + s * b.w / 2, 0, math.clamp(from.Z, b.center.Z - b.d / 2 + 4, b.center.Z + b.d / 2 - 4)), V(s, 0, 0), b.d
		end
		local s = if d.Z > 0 then 1 else -1
		return V(math.clamp(from.X, b.center.X - b.w / 2 + 4, b.center.X + b.w / 2 - 4), 0, b.center.Z + s * b.d / 2), V(0, 0, s), b.w
	end
	local function wound(ev: any, b: any, from: Vector3, big: number): any
		if Sm.n.wall >= C.walls or b.repairing or not b.model.Parent then
			return nil
		end
		local at, out, long = face(b, from)
		local w = math.min(long * 0.62, rng:NextNumber(9, 13) * big)
		local h = math.min(b.h * 0.7, w * rng:NextNumber(0.75, 1.05))
		local y = b.center.Y + math.clamp(h * 0.55 + rng:NextNumber(1, 9), h * 0.5 + 0.5, math.max(h * 0.5 + 0.5, b.h - h * 0.55))
		local spot = V(at.X, y, at.Z)
		-- (not twice in one place)
		for _, o in Sm.walls do
			if (o - spot).Magnitude < w * 0.8 then
				return nil
			end
		end
		table.insert(Sm.walls, spot)
		Sm.n.wall += 1
		b.hurt = (b.hurt or 0) + 1
		local mass = b.model:FindFirstChild("Mass")
		local color = if mass then mass.Color else Color3.fromRGB(140, 140, 146) -- art: plain stone
		local brick = mass ~= nil and mass.Material == M.Brick
		if mass ~= nil and mass.Material == M.Glass then
			color = color:Lerp(Color3.fromRGB(96, 104, 118), 0.55) -- art: a glass tower's bare frame
		end
		local row = { k = "wall", at = Kit.v3t(spot), out = { out.X, 0, out.Z }, w = w, h = h, foot = ev.floorY, color = { color.R, color.G, color.B }, long = long, tall = b.h, base = Kit.v3t(b.center), t0 = I.serverNow() }
		task.delay(0.12, function()
			if live(ev) and b.model.Parent and not b.repairing then
				local ok, m = pcall(RuinKit.wound, { at = spot, out = out, w = w, h = h, foot = ev.floorY, color = color, brick = brick, rng = rng })
				if ok and m then
					m:SetAttribute("Of", b.model.Name)
					m.Parent = ev.folder
					b.wounds = b.wounds or {}
					table.insert(b.wounds, m)
					table.insert(Sm.hurt, b)
				else
					warn("[Invasion] a wall: " .. tostring(m))
				end
			end
		end)
		return row
	end
	Sm.hurt = {}
	-- (its house has fallen: what hung on the wall goes with it)
	function Sm.fell(b: any)
		for _, m in b.wounds or {} do
			m:Destroy()
			Sm.n.wall -= 1 -- (Config.smash.walls: the ones that hang there now)
		end
		b.wounds, b.hurt = nil, nil
	end

	-- ── THE ROAD ──
	function Sm.rift(ev: any, a: Vector3, b: Vector3, w: number)
		if not live(ev) or Kit.flat(a, b) < 8 then
			return
		end
		-- (as far as there is road)
		local dir, long = unit(b - a), Kit.flat(a, b)
		for d = 8, long, 4 do
			if not Sm.dry(a + dir * d, 3) then
				b = a + dir * math.max(8, d - 4)
				break
			end
		end
		local ok, m = pcall(RuinKit.rift, { at = V(a.X, ev.floorY, a.Z), to = V(b.X, ev.floorY, b.Z), w = w, rng = rng })
		if not ok or not m then
			warn("[Invasion] the road: " .. tostring(m))
			return
		end
		m.Parent = ev.folder
		table.insert(Sm.rifts, m)
		while #Sm.rifts > C.rifts do
			table.remove(Sm.rifts, 1):Destroy()
		end
		I.tell({ smash = { { k = "rift", at = Kit.v3t(a), to = Kit.v3t(b), w = w, t0 = I.serverNow() } } }, I.near(ev))
	end

	-- how far it is open that way (a giant's shoulders wide), and what stands at the end of it
	function Sm.run(ev: any, from: Vector3, dir: Vector3, far: number): (number, any)
		local d = 0
		while d < far do
			local p = from + dir * (d + 4)
			local hitB = nil
			for _, b in Map.buildings do
				if b.model.Parent and math.abs(p.X - b.center.X) < b.w / 2 + 9 and math.abs(p.Z - b.center.Z) < b.d / 2 + 9 then
					hitB = b
					break
				end
			end
			if hitB then
				return d, hitB
			end
			if not Sm.dry(p, 9) then
				return d, nil
			end
			if Kit.flat(p, ev.home) > Config.monarch.leash then
				return d, nil
			end
			d += 4
		end
		return far, nil
	end
	-- it runs into a house: a great hole, or the whole of it comes down
	function Sm.wall(ev: any, b: any, from: Vector3)
		if not live(ev) then
			return
		end
		if I.Ruin.can(b) and (b.hurt or 0) >= 1 and I.Ruin.room() > 0 then
			I.Ruin.one(ev, b, from)
			return
		end
		local row = wound(ev, b, from, 1.7)
		if row then
			I.tell({ smash = { row } }, I.near(ev))
		end
	end

	-- ── A BLOW HAS LANDED ──
	function Sm.blow(ev: any, shape: string, at: Vector3, o: any, share: number)
		if not live(ev) then
			return
		end
		local rows = {}
		local left = { car = C.each.car, lamp = C.each.prop, tree = C.each.prop, signal = C.each.prop, hydrant = 1 }
		local wide = table.clone(o)
		wide.radius = (o.radius or 0) + 4
		for _, prop in scan(ev) do
			if not prop.gone and left[prop.kind] > 0 and (prop.kind ~= "car" or Sm.n.car < C.cars) and (prop.kind == "car" or Sm.n.prop < C.props) and inside(shape, at, wide, prop.at) then
				left[prop.kind] -= 1
				table.insert(rows, hit(ev, prop, at, math.clamp(share * 1.6, 0.3, 1)))
			end
		end
		-- the walls it reaches: a corner of the mark is in the house
		local walls = C.each.wall
		if share >= C.wallFrom then
			for _, b in Map.buildings do
				if walls <= 0 then
					break
				end
				if b.model.Parent and not b.repairing and Kit.flat(b.center, at) < 190 then
					local p, out = face(b, at)
					if shape == "line" and o.dir then
						-- (where the line itself meets it, not where its start is nearest)
						local dir = unit(o.dir)
						for s = 6, o.length or 60, 6 do
							local q = at + dir * s
							if math.abs(q.X - b.center.X) < b.w / 2 + 2 and math.abs(q.Z - b.center.Z) < b.d / 2 + 2 then
								p, out = face(b, at + dir * (s - 8))
								break
							end
						end
					end
					if inside(shape, at, wide, p + out * 1.5) then
						local row = nil
						if (b.hurt or 0) >= C.stands and I.Ruin.can(b) and I.Ruin.room() > 0 then
							I.Ruin.one(ev, b, at)
							walls -= 2
						else
							row = wound(ev, b, p + out * 3, if share >= 0.6 then 1.35 else 1)
						end
						if row then
							walls -= 1
							table.insert(rows, row)
						end
					end
				end
			end
		end
		if #rows > 0 then
			I.tell({ smash = rows }, I.near(ev))
			-- (whoever is still about runs; asked now and then, not at every blow)
			if os.clock() >= (ev.reactAt or 0) then
				ev.reactAt = os.clock() + 5
				pcall(Npcs.react, at, 110, Map.shelters, Map.waypoints)
			end
		end
	end

	function Sm.trample(ev: any, at: Vector3)
		if not live(ev) then
			return
		end
		local rows = {}
		for _, prop in scan(ev) do
			if not prop.gone and Kit.flat(prop.at, at) < 13 and (prop.kind ~= "car" or Sm.n.car < C.cars) then
				table.insert(rows, hit(ev, prop, at, 0.3))
			end
		end
		if #rows > 0 then
			I.tell({ smash = rows }, I.near(ev))
		end
	end

	-- ── A TOWER LOSES ITS TOP ──
	-- the highest one that everybody can see and that has nobody in it. What is under the cut stays as it was; the rest
	-- of it slides off, away from the fight, and what is left up there is a ruin's own torn floor
	local function part(b: any, from: number, to: number, name: string): any
		local m = b.model:Clone()
		m.Name = name
		local n = 0
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				local cf, size = p.CFrame, p.Size
				local up = math.abs(cf.UpVector.Y) > 0.98
				local half = if up then size.Y / 2 else (math.abs(cf.RightVector.Y) * size.X + math.abs(cf.UpVector.Y) * size.Y + math.abs(cf.LookVector.Y) * size.Z) / 2
				local lo, hi = cf.Position.Y - half, cf.Position.Y + half
				local a, c = math.max(lo, from), math.min(hi, to)
				if p:GetAttribute("WorldPiece") then
					continue
				elseif c - a < 0.4 or (not up and c - a < half * 1.6) then
					p:Destroy()
				else
					n += 1
					if up and (a > lo + 0.05 or c < hi - 0.05) then
						p.Size = V(size.X, c - a, size.Z)
						p.CFrame = cf + V(0, (a + c) / 2 - cf.Position.Y, 0)
					end
				end
			end
		end
		return if n > 0 then m else nil
	end
	function Sm.behead(ev: any): boolean
		if Sm.cut or not live(ev) then
			return false
		end
		local best, most = nil, 0
		for _, b in Map.buildings do
			local far = Kit.flat(b.center, ev.home)
			if b.repairable and b.model.Parent and not b.repairing and b.h >= C.tower and not b.hurt and far < 300 and far > math.max(b.w, b.d) / 2 + 16 and I.Ruin.empty(b) then
				local score = b.h - math.abs(far - 120) * 0.35
				-- (one that is seen from where they fight: no other tower in front of it)
				local eye, cut = ev.home + V(0, 6, 0), b.center + V(0, b.h * 0.6, 0)
				for _, c in if score > most then Map.buildings else {} do
					local along = c ~= b and (c.center - eye):Dot((cut - eye) / (cut - eye).Magnitude ^ 2) or 0
					if along > 0.05 and along < 0.95 then
						local p = eye + (cut - eye) * along
						if math.abs(p.X - c.center.X) < c.w / 2 and math.abs(p.Z - c.center.Z) < c.d / 2 and p.Y < c.center.Y + c.h then
							score -= 45
							break
						end
					end
				end
				if score > most then
					best, most = b, score
				end
			end
		end
		if not best then
			return false
		end
		local b = best
		local cut = b.center.Y + math.max(20, b.h * rng:NextNumber(0.5, 0.62))
		local okA, stump = pcall(part, b, -1e4, cut, "Stump")
		local okB, top = pcall(part, b, cut, 1e4, "Top")
		if not okA or not okB or not stump or not top then
			return false
		end
		b.repairing = ev
		local mass = b.model:FindFirstChild("Mass")
		local color = if mass then mass.Color else Color3.fromRGB(140, 140, 146) -- art: plain stone
		local brick = mass ~= nil and mass.Material == M.Brick
		local crown = RuinKit.building({ at = V(b.center.X, cut - 0.5, b.center.Z), w = b.w - 0.4, d = b.d - 0.4, h = b.h * 0.42, color = color, brick = brick, glass = mass ~= nil and mass.Material == M.Glass, from = ev.home, rng = rng, most = 58 })
		crown.Name = "Crown"
		for _, p in crown:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide = false
			end
		end
		for name, v in { W = b.w, D = b.d, X = b.center.X, Y = cut, Z = b.center.Z } do
			crown:SetAttribute(name, v)
		end
		local hung = {}
		for _, c in Map.hangersOf(b) do
			local ok, at = pcall(function()
				return if c:IsA("Model") then c:GetPivot().Position else (c :: any).Position
			end)
			if ok and at.Y > cut - 3 then
				table.insert(hung, c)
			end
		end
		-- (the way it slides: away from the fight, square off one of its own faces, so it falls clear of its foot)
		local d = b.center - ev.home
		local way = if math.abs(d.X) > math.abs(d.Z) then V(if d.X > 0 then 1 else -1, 0, 0) else V(0, 0, if d.Z > 0 then 1 else -1)
		local t0 = I.serverNow() + 0.15
		local lands = t0 + 2.9
		local model = b.model
		local parent = model.Parent
		Sm.cut = { b = b, farT = b.far and b.far.Transparency }
		local reach = (if way.X ~= 0 then b.w else b.d) / 2 + b.h * 0.2
		local spot = V(b.center.X, ev.floorY, b.center.Z) + way * reach
		stump.Parent, top.Parent, crown.Parent = ev.folder, ev.folder, ev.folder
		I.tell({ smash = { { k = "top", thing = top, at = { b.center.X, cut, b.center.Z }, way = { way.X, 0, way.Z }, w = b.w, d = b.d, h = b.center.Y + b.h - cut, floor = ev.floorY, reach = reach, t0 = t0, lands = lands, color = { color.R, color.G, color.B } } } }, I.near(ev))
		table.insert(Sm.out, { thing = model, parent = parent })
		model.Parent = nil
		take(hung)
		if b.far then
			b.far.Transparency = 1
		end
		pcall(Npcs.react, spot, 120, Map.shelters, Map.waypoints)
		ev.bag:add(top)
		task.delay(lands - I.serverNow(), function()
			top:Destroy()
			if live(ev) then
				local heap = RuinKit.heap({ at = spot, r = math.max(b.w, b.d) * 0.55, n = 25, big = 2, tall = 6, color = color, brick = brick, rng = rng })
				for name, v in { X = spot.X, Y = spot.Y, Z = spot.Z } do
					heap:SetAttribute(name, v)
				end
				heap.Parent = ev.folder
			end
		end)
		return true
	end

	function Sm.count(): any
		return { cars = Sm.n.car, props = Sm.n.prop, walls = Sm.n.wall, rifts = #Sm.rifts, cut = Sm.cut ~= nil }
	end
	-- everything where it was (what lies about is in the event's own folder, and goes with it)
	function Sm.restore(): number
		local n = 0
		for i = #Sm.out, 1, -1 do
			local row = Sm.out[i]
			Sm.out[i] = nil
			back(row)
			n += 1
		end
		if Sm.cut then
			local b = Sm.cut.b
			if b.far then
				b.far.Transparency = Sm.cut.farT or 0
			end
			b.repairing = nil
			Sm.cut = nil
		end
		for _, b in Sm.hurt do
			for _, m in b.wounds or {} do
				m:Destroy()
			end
			b.wounds, b.hurt = nil, nil
		end
		table.clear(Sm.hurt)
		table.clear(Sm.walls)
		for _, m in Sm.rifts do
			m:Destroy()
		end
		table.clear(Sm.rifts)
		Sm.props = nil
		Sm.n = { car = 0, prop = 0, wall = 0 }
		return n
	end
	-- ── PUT BACK, where everybody can see it: a repair crew runs in, and one thing after the other stands again ──
	function Sm.mend(ev: any, now: number)
		if not ev.crew then
			ev.crew = {}
			ev.mendNext = now + 0.5
			for k = 1, C.mend.crew do
				local a = k / C.mend.crew * math.pi * 2 + 0.6
				local ok, r = pcall(Npcs.responder, "staff", Map.standSpot(ev.home, 34, a, 3) + V(0, 3, 0), ev.home)
				if ok and r then
					r.monarchCrew = true
					pcall(function()
						r.model:SetAttribute("Crew", true)
						r.model.Name = "Repair Crew"
						r.hum.WalkSpeed = 18
					end)
					table.insert(ev.crew, r)
					ev.bag:add(function()
						pcall(Npcs.removeResponder, r)
					end)
				end
			end
		end
		if now < ev.mendNext then
			return
		end
		ev.mendNext = now + C.mend.every
		local at: any = nil
		for i, row in Sm.out do
			if row.at then
				table.remove(Sm.out, i)
				back(row)
				while Sm.out[i] and Sm.out[i].with do
					back(table.remove(Sm.out, i))
				end
				at = row.at
				break
			end
		end
		if not at then
			-- (then the walls, then the road)
			local b = table.remove(Sm.hurt)
			if b then
				if b.wounds and b.wounds[1] then
					at = b.wounds[1]:GetPivot().Position
				end
				Sm.fell(b)
			else
				local m = table.remove(Sm.rifts)
				if m then
					at = m:GetPivot().Position
					m:Destroy()
				end
			end
		end
		if at then
			I.tell({ smash = { { k = "whole", at = Kit.v3t(at), t0 = I.serverNow() } } }, I.near(ev))
			Sm.mended = (Sm.mended or 0) + 1
			local r = ev.crew[Sm.mended % math.max(1, #ev.crew) + 1]
			if r and r.hum and Sm.mended % 3 == 1 then
				pcall(function()
					r.hum:MoveTo(at + V(4, 0, 3))
				end)
			end
		end
	end
	return Sm
end

return Smash
