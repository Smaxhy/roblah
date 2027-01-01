--[[
	THE PLACE UNDER THE WORLD, AS IT LOOKS (docs/DUNGEON_BENEATH.md; client). The server stands up plain blocks, 37 slabs and
	a word on its model: SysPlace. This lays our own stone over them (client/Beneath/Stone) on this device: the Hall Nobody
	Built, the Well, the Turned Gallery with its doors, and the plate over nothing, with ruins and broken chains far off.

		Place.start()                 once: it watches for the Gate you are in (a model tagged Beneath), builds round you,
		                              and takes all of it away when you have left
		Place.stop()
		Place.dress(model)            the stone over one Gate; Place.undress()
		Place.step(dt, now, eye, me)  a frame of it (start's own; checks and pictures)
		Place.make(mesh, material) -> part      one mesh (checks and pictures put their own in)
		Place.state                   { on, zone, meshes, parts, why, slabs, step }

	WHAT A SLAB DOES IS READ FROM THE SLAB (attributes S, Y, T, N, D, A: server/HunterLive/Beneath/Tiles) and worked out from
	the server's clock: whoever comes late sees it where it is. Only slabs that are on their way somewhere are moved.
	SysPlace: "dark" the void; "white" a broken white space with false symbols and tears in it, and parts of the place are
	gone; "over" it all comes apart into small lights, but for the floor under you.

	Nothing of it can be touched. Where no mesh can be made the server's blocks stay to be seen.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local Tags = game:GetService("CollectionService")
local Shared = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Beneath")
local Ways = require(Shared:WaitForChild("Ways")) :: any
local Lay = require(Shared:WaitForChild("Lay")) :: any
local Config = require(Shared:WaitForChild("Config")) :: any
local Stone = require(script.Parent:WaitForChild("Stone")) :: any

local Place: any = { state = { on = false, meshes = 0, parts = 0 } }
Place.NEAR, Place.SEEN = 210, { low = 80, medium = 120, high = 130 } -- studs from a stretch: it is built, it is shown. Two behind you it goes
Place.WHITEFLOOR = Color3.fromRGB(104, 100, 122) -- the black stone in the white: darker yet, there is light enough
Place.LEAVE = 12 -- seconds without a Hunter (dead, coming back) before it is taken down; somewhere else: at once
local V, V2, CF, A = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos, max, min, abs, floor, sqrt = math.pi, math.sin, math.cos, math.max, math.min, math.abs, math.floor, math.sqrt
local clamp = math.clamp
local L = Stone.LOOK
local h, hs = Stone.h, Stone.hs

local st: any = nil -- the Gate this is laid over

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any).Parent:WaitForChild(name, 5))
	end)
	return if ok then m else nil
end
local function level(): string
	local ok, l = pcall(function()
		return (client("Graphics") :: any).applied
	end)
	return if ok and Config.DRAW[l] then l else "high"
end
-- (a whole ring of slabs may go at once: two of one sound are enough to say so, and never louder than a blow of THE SYSTEM's)
local heard: { [string]: { number } } = {}
Place.TWO = 0.15
Place.clock = os.clock
local function sound(name: string, at: any, o: any?)
	local t = Place.clock()
	local last = heard[name] or { -9, -9 }
	if t - last[1] < Place.TWO then
		return
	end
	heard[name] = { last[2], t }
	if Place.heard then
		Place.heard(name, o and o.volume) -- (checks)
	end
	pcall(function()
		o = if o then table.clone(o) else {}
		o.cast = true -- (client/FilmBank: no chime down here)
		client("WorldSfx").play(name, at, o)
	end)
end

-- unseen (1) on this device, or to be seen (0)
function Place.veil(p: any, k: number)
	p.LocalTransparencyModifier = k
end

-- ═════ MESHES ═════ each shape is made once, and copied
function Place.make(m: any, mat: Enum.Material): any
	return (client("SteppeWorld") :: any).make({ pos = m.v, col = m.c, tri = m.t, nrm = m.n }, mat)
end
local function rest()
	if Place.still then
		return
	end
	pcall(function()
		(client("SteppeWorld") :: any).rest()
	end)
end
local function plain(p: any)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
end
-- a shape by its name here: { part, light? }, made the first time. nil: it can't be made
local function kit(key: string, fn: () -> any, mat: Enum.Material?): any
	local G = st
	if not G then
		return nil
	end
	if G.kit[key] ~= nil then
		return G.kit[key] or nil
	end
	local m = fn()
	rest()
	local one: any = {}
	if #m.t > 0 then
		local p = Place.make(m, mat or L.material)
		if not p or st ~= G then
			if st == G then
				G.kit[key] = false
			end
			return nil
		end
		plain(p)
		p.CastShadow = false
		p.Color = L.black
		one.part = p
		Place.state.meshes += 1
	end
	if m.light and #m.light.t > 0 then
		local q = Place.make(m.light, L.light)
		if st ~= G then
			return nil
		end
		if q then
			plain(q)
			q.CastShadow = false
			q.Color = L.crack
			one.light = q
			Place.state.meshes += 1
		end
	end
	G.kit[key] = one
	rest()
	return one
end
-- WHAT STANDS TOO FAR OFF IS NOT THERE. A stretch's stone lies in cells along the way (and down it), and only those near your
-- eye are in the world; its walls (and the doors: what you walk toward) always are. studs, on each level, for stretch 1 to 3
Place.REACH = { low = { 170, 170, 180 }, medium = { 420, 250, 260 }, high = { 420, 320, 340 } }
local CELL = 60
local function cellOf(G: any, into: any, p: Vector3): any
	local cells, wall_ = G.cells[into], 0
	if not cells then
		local own = G.walls[into]
		if not own then
			return into
		end
		cells, wall_ = own, 500000
	end
	local y, z = floor((p.Y - G.o.Y) / CELL), floor((p.Z - G.o.Z) / CELL)
	local key = y * 1000 + z + wall_
	local c = cells.by[key]
	if not c then
		local f = Instance.new("Folder")
		f.Name = "Cell"
		c = { folder = f, lo = V2(z, y) * CELL, on = false, wall = wall_ > 0 }
		cells.by[key] = c
	end
	return c.folder
end
local function always(G: any, into: any): any
	local cells = G.cells[into]
	return if cells then cells.always else into
end
local function cellsStep(G: any, n: number, z: any, eye: Vector3)
	local cells = G.cells[z.folder]
	if not cells then
		return
	end
	local y, l = eye.Y - G.o.Y, eye.Z - G.o.Z
	local reach = Place.REACH[G.level][n]
	for _, c in cells.by do
		local dz, dy = max(0, c.lo.X - l, l - c.lo.X - CELL), max(0, c.lo.Y - y, y - c.lo.Y - CELL)
		local d = sqrt(dz * dz + dy * dy)
		-- (what is there goes a little later than it came: nothing flickers at the line)
		local on = d < reach + (if c.on then 24 else 0) or c.wall and n == G.zone
		if on ~= c.on then
			c.on = on
			c.folder.Parent = if on then z.folder else nil
		end
	end
end
-- a copy of it at a place. s: its size against the shape's own (a number or x, y, z)
local function lay(G: any, one: any, cf: CFrame, s: any?, color: Color3?, into: any): (any, any)
	if not one or st ~= G then
		return nil, nil
	end
	local k: Vector3 = if s == nil then V(1, 1, 1) elseif type(s) == "number" then V(s, s, s) else s
	local out = {}
	for i, from in { one.part or false, one.light or false } do
		if from then
			local p = from:Clone()
			local mid = from:GetAttribute("Mid") or Vector3.zero
			if s ~= nil then
				p.Size = from.Size * k
			end
			p.CFrame = cf * CF(mid * k)
			if i == 1 and color then
				p.Color = color
			end
			p.Parent = cellOf(G, into, cf.Position)
			out[i] = p
			Place.state.parts += 1
		end
	end
	return out[1], out[2]
end

-- ═════ THE SERVER'S BLOCKS ═════ unseen where our stone lies
-- (wall: still a wall or a floor to the camera, which looks past whatever isn't seen: client/PlayerCamera, hiddenWall)
local function hide(p: any, wall: boolean?)
	pcall(function()
		Place.veil(p, 1)
		p.CastShadow = false
		p:SetAttribute("KitHidden", if wall then true else nil)
	end)
end
local function covered(G: any, n: number)
	G.covers[n] = true
	local p = G.blocks[n]
	if p then
		hide(p, true)
	end
end
local function came(G: any, p: any)
	if not p:IsA("BasePart") then
		return
	end
	local n = p:GetAttribute("N")
	if n then
		G.blocks[n] = p
		if G.covers[n] then
			hide(p, true)
		end
	elseif p.Name == "Block" and G.slabsDrawn then
		hide(p)
	end
end

-- ═════ WHAT EVERY STRETCH IS MADE OF ═════
-- a wall of courses over a face: at = the middle of its foot, looking along its +z
local function wall(G: any, at: CFrame, w: number, high: number, into_: any, o_: any?)
	local into = always(G, into_)
	local o = o_ or {}
	local s = o.s or 1
	local nx, ny = max(1, floor(w / (44 * s) + 0.5)), max(1, floor(high / (64 * s) + 0.5))
	local cw, ch = w / nx, high / ny
	for j = 0, ny - 1 do
		for i = 0, nx - 1 do
			local key = (i * 7 + j * 3 + (o.seed or 0)) % 3 + 1
			local one = kit("wall" .. key, function()
				return Stone.wall(key, { w = 44, high = 64, crack = key == 1, lean = G.level ~= "high" })
			end)
			local cf = at * CF((i + 0.5) * cw - w / 2, j * ch, 0)
			if (i + j) % 2 == 1 then
				cf = cf * CF(0, ch, 0) * A(0, 0, pi)
			end
			-- (far down and far up it goes into the dark)
			local y = (cf.Position.Y - G.o.Y)
			local dark = if o.fade then clamp((o.fade - y) / 300, 0, 0.94) else 0
			lay(G, one, cf, V(cw / 44, ch / 64, s), L.black:Lerp(Color3.fromRGB(14, 12, 24), dark), into)
		end
	end
end
-- a floor: one piece when it is small, else the same few pieces over and over
local function ground(G: any, seed: number, cf: CFrame, w: number, l: number, o: any, into: any)
	local most = 56
	local nx, nz = math.ceil(w / most), math.ceil(l / most)
	local cw, cl = w / nx, l / nz
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local v = if nx * nz > 2 then (i * 2 + j + seed) % 3 + 1 else seed
			local one = kit(string.format("land%d_%.1f_%.1f_%d", v, cw, cl, o.deep or 0), function()
				return Stone.land(v, { w = cw, l = cl, deep = o.deep, lines = o.lines and o.lines * (if G.level == "low" then 0.4 else 1), each = (o.each or 15) * (if G.level == "low" then 1.6 else 1), thick = o.thick, light = o.light })
			end)
			lay(G, one, cf * CF((i + 0.5) * cw - w / 2, 0, (j + 0.5) * cl - l / 2) * A(0, if (i + j) % 2 == 1 then pi else 0, 0), nil, nil, into)
		end
	end
end
local function pillarOf(G: any, v: number, r: number, high: number, o: any?): any
	return kit(string.format("pillar%d_%.1f_%.0f_%s", v, r, high, o and (o.broken and "b" or o.hang and "h" or o.below and "u") or ""), function()
		return Stone.pillar(v, { high = high, r = r, below = o and o.below, broken = o and o.broken, hang = o and o.hang, bare = o and o.bare, lean = G.level == "low" })
	end)
end
local function rubbleOf(k: number): any
	local v = k % 5 + 1
	return if v == 5
		then kit("shard", function()
			return Stone.shard(3)
		end)
		else kit("rubble" .. v, function()
			return Stone.rubble(v)
		end)
end
-- what hangs in the air and doesn't move. where(k) -> a place, how big; or nil
local function debris(G: any, n: number, into: any, where: (number) -> (Vector3?, number?), list: any?)
	for k = 1, n do
		local at, big = where(k)
		if at then
			local part = lay(G, rubbleOf(k), G.cf * CF(at) * A(h(k, 1) * 6.28, h(k, 2) * 6.28, h(k, 3) * 6.28), V(1, 0.7 + 0.6 * h(k, 4), 1) * (big or 1), nil, into)
			if list then
				table.insert(list, { part = part, when = h(k, 82) * 0.7 })
			end
			if k % 8 == 0 then
				rest()
			end
		end
	end
end
-- a lamp that may burn here (the nearest few do)
local function lamp(G: any, zone: number, at: Vector3, o: any?)
	local l = o or {}
	l.at, l.zone = at, zone
	table.insert(G.lamps, l)
end
-- a soft shaft of pale light from above
local function shaft(G: any, top: Vector3, foot: Vector3, wide: number, into: any, faint: number?): any
	local part = nil
	pcall(function()
		local p = Instance.new("Part")
		part = p
		p.Name, p.Transparency, p.Size = "Shaft", 1, V(1, 1, 1)
		plain(p)
		p.CFrame = G.cf * CF(foot)
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.CFrame, b.CFrame = CF(top - foot), CF()
		a.Parent, b.Parent = p, p
		-- (one over the other, each narrower and stronger: on black even a hundredth of light is an edge, so the widest carry
		-- next to nothing and its edges are soft without a picture)
		local n = if G.level == "high" then 9 elseif G.level == "medium" then 7 else 5
		local all = 0
		for k = 1, n do
			all += k ^ 2.6
		end
		for k = 1, n do
			local m = Instance.new("Beam")
			m.Attachment0, m.Attachment1 = a, b
			m.FaceCamera, m.Segments = true, 1
			local w = wide * 1.25 * (1 - (k - 1) / n) ^ 1.15
			m.Width0, m.Width1 = w * 0.55, w
			m.Color = ColorSequence.new(Color3.fromRGB(206, 208, 236))
			m.LightEmission, m.LightInfluence = 0.9, 0
			local c = 1 - 0.085 * (faint or 1) * k ^ 2.6 / all
			m.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, c), NumberSequenceKeypoint.new(0.7, c), NumberSequenceKeypoint.new(1, 1) })
			m.ZOffset = k * 0.05
			m.Parent = p
		end
		p.Parent = into
	end)
	return part
end

-- WHO STANDS ON THE PLINTHS. Some are foes that step down once you have gone past (the server's; how many: Stand1, Stand3 on the
-- Gate), the others are only stone, and nobody can tell which: a stone one is the very same body, in the very same pose, each
-- joint set once and never moved again
local WHO = "sys_vigil"
local function vigil(G: any, at: CFrame): any
	local m = nil
	local ok = pcall(function()
		local hunter = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
		local Kit = require(hunter:WaitForChild("MonsterKit")) :: any
		local Anim = require(script.Parent:WaitForChild("Anim")) :: any
		if not Kit.has(WHO) then
			return
		end
		local def = (require(hunter:WaitForChild("Monsters")) :: any).DEFS[WHO] or {}
		if not G.tall then
			G.tall = def.size or 1.6
			G.pose = Anim.at(WHO, "statue", 1, { size = G.tall / Anim.SIZE[WHO] })
		end
		local one = Instance.new("Model")
		one.Name = "Statue"
		Kit.body(one, WHO, G.tall, at)
		one:SetAttribute("Gait", def.gait or "biped") -- (client/KitDresser gives it its meshes, near and far, as it does for the living)
		one:SetAttribute("Kind", WHO)
		one:SetAttribute("Size", G.tall)
		local motors, welds = {}, {}
		for _, d in one:GetDescendants() do
			if d:IsA("Motor6D") then
				motors[string.gsub(d.Name, "Joint$", "")] = d
			elseif d:IsA("Weld") then
				table.insert(welds, d)
			elseif d:IsA("BasePart") then
				plain(d)
			end
		end
		for _, name in Anim.body(WHO).order do
			local d = motors[name]
			if d then
				d.C0 *= G.pose[name] or CF()
				d.Part1.CFrame = d.Part0.CFrame * d.C0 * d.C1:Inverse()
			end
		end
		for _, w in welds do
			w.Part1.CFrame = w.Part0.CFrame * w.C0 * w.C1:Inverse()
		end
		m = one
	end)
	if not ok and m then
		m:Destroy()
		m = nil
	end
	return m
end
Place.vigil = vigil
function Place.statue(G: any, q: any): any
	local at = G.cf * q.top
	local m = vigil(G, at)
	if m then
		return m
	end
	local v = q.i % 6 + 1
	local one = kit("statue" .. v, function()
		return Stone.statue(v, { high = 7.5 })
	end)
	return (lay(G, one, at, q.tall / 7.5, Color3.fromRGB(206, 203, 228), nil))
end
-- Once the server has said how many are its own, the stone ones on those plinths go: behind your back or far off, or the
-- moment that one wakes. look: which way the eye looks
local function seen(at: Vector3, eye: Vector3, look: Vector3?): boolean
	local to = at - eye
	return to.Magnitude < 90 and (look == nil or to.Magnitude < 1 or to.Unit:Dot(look) > 0.25)
end
-- how far beside it the living one stands (nil: that one isn't here yet)
function Place.twin(at: Vector3): number?
	local world = Workspace:FindFirstChild("BitLevelingLive")
	local folder = world and world:FindFirstChild("LiveNPCs")
	local best: number? = nil
	for _, m in if folder then folder:GetChildren() else {} do
		if m:GetAttribute("Kind") == WHO then
			local p = (m :: any):GetPivot().Position
			local d = V(p.X - at.X, 0, p.Z - at.Z).Magnitude
			if d < 8 and abs(p.Y - at.Y) < 12 and (best == nil or d < best) then
				best = d
			end
		end
	end
	return best
end
local function statuesStep(G: any, eye: Vector3, look: Vector3?)
	for _, s in G.statues do
		local n = tonumber(G.model:GetAttribute("Stand" .. s.zone))
		if s.thing and n and s.wakes and s.wakes <= n then
			local off = Place.twin(s.at)
			-- (one a step beside the other is worse than a change somebody may see)
			if off and off > 0.3 or not seen(s.at, eye, look) then
				s.thing:Destroy()
				s.thing = nil
			end
		end
	end
end

-- the server's blocks of one stretch, each in its stone
local function blocks(G: any, zone: number, into: any)
	local P = G.plan
	local mid = ({ -Ways.HALL.long / 2, (Ways.WELL.from + Ways.WELL.to) / 2, Ways.GALLERY.from - Ways.GALLERY.long / 2 })[zone]
	for n, b in P.blocks do
		if b.zone == zone then
			local s: Vector3 = b.size
			local cf: CFrame = G.cf * b.cf
			local at = b.cf.Position
			local look = b.look
			local top = cf * CF(0, s.Y / 2, 0)
			if b.name == "Wall" then
				-- (it looks toward the middle of its stretch)
				local side = look == "long" or look == "well" or look == "gallery"
				local y = -s.Y / 2
				local f
				if side then
					f = cf * CF(-math.sign(at.X) * s.X / 2, y, 0) * A(0, -math.sign(at.X) * pi / 2, 0)
				else
					f = cf * CF(0, y, math.sign(mid - at.Z) * s.Z / 2) * A(0, if mid > at.Z then 0 else pi, 0)
				end
				if look == "long" then
					-- a niche behind every statue, and the rest of the wall over them
					local one = {}
					for v = 1, 2 do
						one[v] = kit("niche" .. v, function()
							return Stone.wall(v + 3, { w = 44, high = 64, niche = 17, nicheHigh = 36, crack = v == 2, lean = G.level ~= "high" })
						end)
					end
					local foot = f * CF(0, 8, 0)
					local sg = math.sign(at.X)
					for k = 0, 5 do
						lay(G, one[k % 2 + 1], foot * CF(sg * (-68 - k * 44 + Ways.HALL.long / 2), 0, 0), nil, nil, always(G, into))
					end
					wall(G, foot * CF(sg * (Ways.HALL.long / 2 - 23), 0, 0), 46, 64, into)
					wall(G, foot * CF(sg * (-Ways.HALL.long / 2 + 25), 0, 0), 50, 64, into)
					wall(G, foot * CF(0, 64, 0), s.Z, s.Y - 72, into, { seed = 1, s = if G.level == "low" then 1.7 else 1 })
				elseif look == "well" then
					wall(G, f, s.Z, s.Y, into, { s = if G.level == "low" then 3.2 else 2.3, fade = -230 })
				elseif look == "gallery" then
					wall(G, f, s.Z, s.Y, into, { s = 1.7, fade = -250 })
				else
					wall(G, f, s.X, s.Y, into, { s = if zone == 1 or s.X < 50 or s.Y < 70 then 1 else 1.7, seed = n, fade = if zone > 1 then -240 else nil })
				end
				covered(G, n)
			elseif look == "pillar" then
				if lay(G, pillarOf(G, (b.n or 0) % 3 + 1, s.X / 2, s.Y, { below = zone == 1 and G.level == "low" }), cf * CF(0, -s.Y / 2, 0) * A(0, (b.n or 0) * 1.3, 0), nil, L.pillar, into) then
					covered(G, n)
				end
			elseif look == "plinth" then
				local one = kit(string.format("plinth%d_%.0f", (b.n or 0) % 3, s.X), function()
					return Stone.plinth((b.n or 0) % 3 + 1, { w = s.X, high = s.Y, lean = G.level == "low" })
				end)
				if lay(G, one, cf * CF(0, -s.Y / 2, 0), nil, L.pillar, into) then
					covered(G, n)
				end
			elseif look == "stone" then
				local v = (b.n or 0) % 3 + 1
				local one = kit("stone" .. v, function()
					return Stone.stone(v, { r = 13, lean = G.level == "low" })
				end)
				local k = s.X / 26
				if lay(G, one, top * A(0, (b.n or 0) * 1.1, 0), V(k, 0.9 + 0.3 * h(n, 5), k), nil, into) then
					covered(G, n)
				end
			elseif look == "sidepillar" then
				-- (a pillar that stands on the side wall)
				local one = pillarOf(G, (b.n or 0) % 2 + 1, s.Y / 2, s.X, { hang = true })
				if lay(G, one, cf * CF(s.X / 2, 0, 0) * A(0, 0, pi / 2), nil, L.pillar, into) then
					covered(G, n)
				end
			elseif look == "hungstep" then
				local one = kit("hungstep" .. (b.n or 0) % 2, function()
					return Stone.land((b.n or 0) % 2 + 5, { w = s.X, l = s.Z, deep = 9, thick = 3, each = 13, light = 0 })
				end)
				if lay(G, one, top, nil, nil, into) then
					covered(G, n)
				end
			elseif look == "doors" then
				if G.doors(always(G, into)) then
					covered(G, n)
				end
			elseif look == "none" then
				covered(G, n)
			elseif b.floor then
				ground(G, n % 3 + 1, top, s.X, s.Z, { deep = if look == "ledge" then 26 elseif b.name == "DoorsFloor" then 22 else 0, lines = if b.name == "HallFloor" or b.name == "DoorsFloor" then 0.7 else 0.35, thick = min(6, s.Y), light = if zone == 1 then 0.06 else 0.1 }, into)
				covered(G, n)
			else
				-- (a jamb, a lintel: one cut stone)
				local one = kit(string.format("cut_%.0f_%.0f_%.0f", s.X, s.Y, s.Z), function()
					local m = Stone.new()
					Stone.block(m, CF(), s + V(0.5, 0, 0.5), 0.5)
					return m
				end)
				if lay(G, one, cf, nil, L.pillar, into) then
					covered(G, n)
				end
			end
			rest()
			if st ~= G then
				return
			end
		end
	end
	for _, q in P.plinths do
		if q.zone == zone and not (q.wakes and q.wakes <= (tonumber(G.model:GetAttribute("Stand" .. zone)) or 0)) then
			local thing = Place.statue(G, q)
			if st ~= G then
				if thing then
					thing:Destroy()
				end
				return
			end
			if thing then
				local at = (G.cf * q.top).Position
				thing.Parent = cellOf(G, into, at)
				table.insert(G.statues, { thing = thing, at = at, zone = zone, wakes = q.wakes })
			end
			rest()
		end
	end
	for k, q in P.steps do
		if q.zone == zone then
			local one = kit("mark", function()
				return Stone.mark(3, { r = 4 })
			end)
			local nextAt = P.steps[k + 1] and P.steps[k + 1].at or P.doors.cf.Position
			local way = V(nextAt.X - q.at.X, 0, nextAt.Z - q.at.Z)
			local cf = if way.Magnitude > 1 then CFrame.lookAt(q.at, q.at + way) else CF(q.at)
			local _, light = lay(G, one, G.cf * cf * CF(0, 0.03, 0), nil, nil, into)
			if light then
				light.Color = L.dim
				G.marks[k] = light
			end
		end
	end
end

-- ═════ THE THREE STRETCHES ═════
local build: { [number]: (any, any) -> () } = {}
build[1] = function(G: any, into: any)
	blocks(G, 1, into)
	local H = Ways.HALL
	-- arches from pillar to pillar, over the aisle and along it
	local over = kit("arch72", function()
		return Stone.arch(1, { lean = G.level == "low", span = 72, thick = 7, deep = 8 })
	end)
	local broke = kit("arch72b", function()
		return Stone.arch(5, { lean = G.level == "low", span = 72, thick = 7, deep = 8, broken = 0.3 })
	end)
	local along = kit("arch32", function()
		return Stone.arch(2, { lean = G.level == "low", span = 32, thick = 5, deep = 6, n = 9 })
	end)
	for k = 0, 6 do
		lay(G, if k == 2 or k == 5 then broke else over, G.cf * CF(0, 112, -46 - k * 44), nil, L.pillar, into)
		for s = -1, 1, 2 do
			if k < 6 then
				lay(G, along, G.cf * CF(s * 42, 96, -68 - k * 44) * A(0, pi / 2, 0), nil, L.pillar, into)
			end
		end
	end
	-- the ceiling, where there may be one
	if G.level ~= "low" then
		wall(G, G.cf * CF(0, H.high, -H.long) * A(pi / 2, 0, 0), H.wide, H.long, into, { s = 2, seed = 2 })
	end
	-- what broke off and hangs there: small stones over the aisle, a whole drum of a pillar, never in anybody's way
	debris(G, G.draw.debris, into, function(k)
		local x = hs(k, 11) * 66
		local z = -24 - h(k, 12) * (H.long - 50)
		local y = 13 + h(k, 13) ^ 1.5 * 120
		if abs(abs(x) - 42) < 9 then
			x *= 0.6
		end
		return V(x, y, z), if k % 13 == 0 then 3.4 + 2 * h(k, 14) else 0.35 + 1.5 * h(k, 14) ^ 2
	end)
	local drum = pillarOf(G, 4, 4.6, 26, { hang = true, broken = true })
	for k, q in { { 16, 44, -118, 0.9 }, { -20, 62, -206, -0.6 }, { 9, 38, -296, 2.1 } } do
		lay(G, drum, G.cf * CF(q[1], q[2], q[3]) * A(q[4], k, 0.7), nil, L.pillar, into)
	end
	for k, q in { { 14, -90 }, { -18, -178 }, { 6, -262 } } do
		shaft(G, V(q[1] + 26, 186, q[2] + 10), V(q[1], 0, q[2]), 30, into)
		lamp(G, 1, V(q[1], 20, q[2]), { bright = 3.4, range = 60 })
		local _ = k
	end
	for k = 0, 5 do
		for s = -1, 1, 2 do
			lamp(G, 1, V(s * 60, 17, -68 - k * 44), { bright = 1.3, range = 34, low = true, color = Color3.fromRGB(168, 146, 236) })
		end
	end
end
build[2] = function(G: any, into: any)
	blocks(G, 2, into)
	local W = Ways.WELL
	local mid = (W.from + W.to) / 2
	-- great rings round the shaft, broken, one over the other, and chains that come from nowhere
	for k, q in { { 96, 1, 2.4 }, { -72, 2, 3.4 }, { -214, 3, 2.7 }, { -330, 1, 3.8 } } do
		local one = kit("wellring" .. q[2], function()
			return Stone.ring(q[2], { R = 146, wide = 20, thick = 12, arc = 1.9 + q[2] * 0.25, from = 0, n = 30, teeth = q[2] == 2 })
		end)
		for r = 0, if G.level == "low" then 0 else 1 do
			lay(G, one, G.cf * CF(0, q[1], mid) * A(-pi / 2, 0, q[3] + r * 3.1), nil, if k > 2 then L.deep else Color3.fromRGB(186, 183, 206), into)
		end
	end
	local link = kit("link", function()
		return Stone.link(1, { lean = G.level == "low" })
	end)
	local torn = kit("linkb", function()
		return Stone.link(2, { broken = true, lean = G.level == "low" })
	end)
	for c, q in { { -118, -424, 7, 150 }, { 126, -660, 9, 190 }, { -124, -664, 5, 120 } } do
		for k = 0, q[3] do
			lay(G, if k == q[3] then torn else link, G.cf * CF(q[1], q[4] - k * 31, q[2]) * A(0, k * pi / 2 + c, 0.04 * hs(k, c)), nil, L.pillar, into)
		end
	end
	debris(G, G.draw.debris, into, function(k)
		local a = h(k, 21) * 2 * pi
		local r = 30 + sqrt(h(k, 22)) * 112
		local x, z = cos(a) * r, mid + sin(a) * r
		local y = 90 - h(k, 23) * 420
		-- (never on the way from stone to stone, nor over one)
		for _, s in Ways.STONES do
			if (s[1] - x) ^ 2 + (s[3] - z) ^ 2 < 30 * 30 and y > s[2] - 12 and y < s[2] + 46 then
				return nil, nil
			end
		end
		return V(x, y, z), if k % 9 == 0 then 5 + 5 * h(k, 24) else 0.6 + 2.6 * h(k, 24) ^ 2
	end)
	shaft(G, V(30, 205, mid - 30), V(-10, -240, mid), 90, into)
	for _, q in Ways.STONES do
		lamp(G, 2, V(q[1], q[2] + 9, q[3]), { bright = 2, range = 40 })
	end
	lamp(G, 2, V(0, 14, W.from - 24), { bright = 1.2, range = 44 })
	lamp(G, 2, V(0, W.down + 14, W.to + 22), { bright = 1.6, range = 50 })
end
build[3] = function(G: any, into: any)
	blocks(G, 3, into)
	local Y = Ways.GALLERY
	local b, z0 = Ways.WELL.down, Y.from
	local function at(x: number, y: number, s: number): CFrame
		return G.cf * CF(x, b + y, z0 - s)
	end
	local flip = A(0, 0, pi)
	-- the other hall, far above: its floor, its pillars coming down to us, its stairs, its watchers on their heads
	ground(G, 2, at(0, Y.high, Y.long / 2) * flip, Y.wide, Y.long, { deep = 0, each = 18, lines = 0.3, light = 0.04 }, into)
	local stair = kit("stair", function()
		-- (a weak device: as great, of fewer and greater steps)
		local n = if G.level == "low" then 10 else 16
		return Stone.stair(1, { wide = 20, n = n, rise = 41.6 / n, run = 57.6 / n })
	end)
	for _, q in { { -30, 300, 60, 0, 1.5 }, { 34, 300, 190, 1, 1.9 }, { -44, 300, 300, 0, 1.7 }, { 20, 300, 430, 1, 1.5 } } do
		lay(G, stair, at(q[1], q[2], q[3]) * flip * A(0, q[4] * pi, 0), q[5], L.pillar, always(G, into)) -- (seen from all over: they say where you are)
	end
	local hung = pillarOf(G, 2, 6, 120, nil)
	local short = pillarOf(G, 5, 6, 150, { broken = true })
	for k = 0, 4 do
		for s = -1, 1, 2 do
			lay(G, if (k + s) % 3 == 0 then short else hung, at(s * 70, Y.high, 50 + k * 72) * flip, nil, L.pillar, into)
		end
	end
	-- the colonnade that stands on the side wall goes on over your head, with arches between
	local out = pillarOf(G, 1, 6, 56, { hang = true })
	local arch = kit("arch32", function()
		return Stone.arch(2, { lean = G.level == "low", span = 32, thick = 5, deep = 6, n = 9 })
	end)
	for row = 1, 2 do
		for k = 0, 5 do
			local y, s = 100 + row * 38, 60 + k * 44
			lay(G, out, at(Y.wide / 2, y, s) * A(0, 0, pi / 2), nil, L.pillar, into)
			if k < 5 then
				lay(G, arch, at(Y.wide / 2 - 56, y, s + 22) * A(0, 0, pi / 2) * A(0, pi / 2, 0), nil, L.pillar, into)
			end
		end
	end
	-- a stair on the left wall that nobody can have walked
	for k = 0, 1 do
		lay(G, stair, at(-Y.wide / 2 + 8, 60 + k * 90, 180 + k * 120) * A(0, 0, -pi / 2) * A(0, k * pi, 0), 1.6, L.pillar, always(G, into))
	end
	-- in front of the doors: an arch as high as they are, and light from nowhere on them
	local great = kit("archdoors", function()
		return Stone.arch(3, { lean = G.level == "low", span = 74, thick = 9, deep = 10, n = 13 })
	end)
	local post = kit("doorpost", function()
		local m = Stone.new()
		Stone.block(m, CF(), V(6, 96, 9), 0.7)
		return m
	end)
	for s = -1, 1, 2 do
		lay(G, post, at(s * 33, Ways.DOORS.floor + 47, Ways.DOORS.at + 1), nil, L.pillar, always(G, into))
	end
	lay(G, great, at(0, Ways.DOORS.floor + 74, Ways.DOORS.at - 7), nil, L.pillar, always(G, into))
	shaft(G, V(0, b + 290, z0 - 500), V(0, b + 40, z0 - 560), 70, into)
	debris(G, G.draw.debris, into, function(k)
		local x, s, y = hs(k, 31) * 88, 20 + h(k, 32) * 560, -60 + h(k, 33) * 330
		for _, q in G.plan.steps do
			if q.zone == 3 and (q.at.X - x) ^ 2 + (q.at.Z - (z0 - s)) ^ 2 < 26 * 26 and y + b > q.at.Y - 10 and y + b < q.at.Y + 70 then
				return nil, nil
			end
		end
		if s > 390 and y < 90 then
			return nil, nil
		end
		return V(x, b + y, z0 - s), if k % 11 == 0 then 3.5 + 3 * h(k, 34) else 0.4 + 2 * h(k, 34) ^ 2
	end)
	for _, q in G.plan.steps do
		if q.zone == 3 then
			lamp(G, 3, q.at + V(0, 11, 0), { bright = 2, range = 46 })
		end
	end
	for s = -1, 1, 2 do
		lamp(G, 3, V(s * 26, b + 54, z0 - 578), { bright = 2.6, range = 50 })
		lamp(G, 3, V(s * 20, b + 104, z0 - 566), { bright = 3.4, range = 60 })
	end
	-- in each column that lifts you: dust that goes up it
	for _, q in G.plan.pulls do
		if q.zone == 3 then
			pcall(function()
				local p = Instance.new("Part")
				p.Name, p.Transparency = "Lift", 1
				plain(p)
				p.Size = V(q.size.X * 0.7, 2, q.size.Z * 0.7)
				local up = q.G > 0
				p.CFrame = G.cf * q.cf * CF(0, (if up then -1 else 1) * (q.size.Y / 2 - 6), 0)
				local e = Instance.new("ParticleEmitter")
				e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				e.Rate = (if up then 26 else 12) * G.draw.bits
				e.Lifetime = NumberRange.new(q.size.Y / 30, q.size.Y / 24)
				e.Speed = NumberRange.new(20, 27)
				e.EmissionDirection = if up then Enum.NormalId.Top else Enum.NormalId.Bottom
				e.SpreadAngle = V2(2, 2)
				e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 0.42), NumberSequenceKeypoint.new(1, 0.1) })
				e.Squash = NumberSequence.new(1.6)
				e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.3), NumberSequenceKeypoint.new(0.8, 0.45), NumberSequenceKeypoint.new(1, 1) })
				e.Color = ColorSequence.new(Color3.fromRGB(206, 222, 244))
				e.LightEmission, e.LightInfluence = 0.6, 0
				e.Parent = p
				p.Parent = into
			end)
		end
	end
end

-- ═════ THE PLATE ═════
local SLAB_TURN = pi / 3
local FAR = Color3.fromRGB(150, 138, 206)
build[4] = function(G: any, into: any)
	local c = G.cf * CF(G.plan.plate)
	G.centre = c
	-- the slabs: whole ones now; what they break into when it is asked for
	local ok = true
	for v = 1, Stone.SLABS do
		ok = kit("slab" .. v, function()
			return Stone.slab(v)
		end) ~= nil and ok
	end
	if st ~= G then
		return
	end
	if ok then
		for i, t in Lay.TILES do
			local v = (i * 5 + floor(i / 6)) % Stone.SLABS + 1
			local turn = A(0, (i * 7 % 6) * SLAB_TURN, 0)
			local one = G.kit["slab" .. v]
			local home = c * CF(t.x, 0, t.z)
			local part, light = lay(G, one, home * turn, nil, nil, into)
			local s = G.slabs[i]
			s.part, s.light, s.v, s.turn, s.home, s.cf = part, light, v, turn, home, home
			s.mid = one.part:GetAttribute("Mid") or Vector3.zero
			s.lmid = one.light and one.light:GetAttribute("Mid") or Vector3.zero
		end
		G.slabsDrawn = true
		for _, m in G.model:GetDescendants() do
			if m.Name == "Block" and m:IsA("BasePart") then
				hide(m)
			end
		end
		for _, s in G.slabs do
			s.seen = -1
		end
	end
	rest()
	-- far off: what was left of other places, and chains that held them
	local far = G.draw.far
	local nRuins = if G.level == "low" then 5 elseif G.level == "medium" then 8 else 13
	for k = 1, nRuins do
		local v = k % 4
		local one = kit("ruin" .. v, function()
			return Stone.ruin(v, { big = 100 })
		end)
		local a = (k + 0.5 * h(k, 41)) / nRuins * 2 * pi
		local r = 190 + (far - 190) * h(k, 42) + (if k % 3 == 0 then 60 else 0)
		local big = 0.7 + 1.5 * (r / 500)
		local y = hs(k, 43) * 130 + (if k % 2 == 0 then -40 else 50)
		local part, light = lay(G, one, c * CF(cos(a) * r, y, sin(a) * r) * A(hs(k, 44) * 0.5, h(k, 45) * 6.28, hs(k, 46) * 0.6 + (if k % 5 == 4 then pi else 0)), big, if r > 420 then L.deep else L.pillar, into)
		table.insert(G.things, { part = part, light = light, k = k, ruin = true })
		rest()
	end
	local link = kit("link", function()
		return Stone.link(1, { lean = G.level == "low" })
	end)
	local torn = kit("linkb", function()
		return Stone.link(2, { broken = true, lean = G.level == "low" })
	end)
	local chains = { { 0.5, 210, 60, 11, 2.6, 0.5 }, { 2.5, 240, 100, 10, 3, -0.4 }, { 4.1, 200, -30, 12, 2.4, 0.3 }, { 5.3, 260, 30, 9, 3.4, -0.6 } }
	for n, q in chains do
		-- (a weak device: those you look at while you fight, toward -Z)
		if G.level ~= "low" or n > 2 then
			-- (each hangs from high up and far out, and ends torn, not far from the plate)
			local p = V(cos(q[1]) * q[2], q[3], sin(q[1]) * q[2])
			local dir = V(cos(q[1] + q[6]), 0.5, sin(q[1] + q[6])).Unit
			for k = 0, q[4] - 1 do
				local cf = CFrame.lookAt(p, p + dir) * A(pi / 2, 0, 0) * A(0, k * pi / 2 + n, 0)
				local part, light = lay(G, if k == 0 then torn else link, c * cf, q[5], if k > 5 then L.deep else L.pillar, into)
				table.insert(G.things, { part = part, light = light, k = 100 + n * 20 + k })
				p += dir * (31 * q[5])
				dir = (dir + V(0, 0.07, 0) + V(hs(n, 47), 0, hs(n, 48)) * 0.05).Unit
			end
			rest()
		end
	end
	-- and farther yet: only shapes, all round, and a few faint shafts of light that fall past them into nothing
	local away = kit("far", function()
		return Stone.far(4)
	end, Enum.Material.SmoothPlastic)
	G.far = lay(G, away, c, nil, FAR, into)
	G.shafts = {}
	for k, q in { { 0.9, 300, 74, 0.9 }, { 2.9, 380, 110, 1 }, { 4.75, 330, 86, 0.8 }, { 5.7, 460, 130, 0.9 } } do
		if G.level ~= "low" or k > 2 then
			local p = G.plan.plate + V(cos(q[1]) * q[2], 0, sin(q[1]) * q[2])
			table.insert(G.shafts, shaft(G, p + V(60, 430, 20), p + V(-20, -330, 0), q[3], into, q[4]))
		end
	end
	-- great figures nobody built: rings that stand in the dark
	for k, q in { { 1.4, 330, 70, 70 }, { 3.4, 380, -20, 95 }, { 5.9, 430, 120, 120 } } do
		if G.level ~= "low" or k == 3 then
			local one = kit("farring" .. k, function()
				return Stone.ring(k + 3, { R = 40, wide = 7, thick = 5, arc = 3.2 + k * 0.7, from = k, teeth = k == 2, n = 22 })
			end)
			local part, light = lay(G, one, c * CF(cos(q[1]) * q[2], q[3], sin(q[1]) * q[2]) * A(0.3 * k, -q[1] + pi / 2, k), q[4] / 40, L.deep, into)
			table.insert(G.things, { part = part, light = light, k = 200 + k })
		end
	end
	G.hung = {}
	debris(G, floor(G.draw.debris * 0.8), into, function(k)
		local a = h(k, 51) * 2 * pi
		local r = Lay.REACH + 22 + h(k, 52) ^ 1.4 * 230
		return G.plan.plate + V(cos(a) * r, hs(k, 53) * (30 + r * 0.25), sin(a) * r), if k % 7 == 0 then 6 + 8 * h(k, 54) else 0.8 + 3.4 * h(k, 54) ^ 2
	end, G.hung)
	for k = 0, 5 do
		local a = k / 6 * 2 * pi
		lamp(G, 4, G.plan.plate + V(cos(a) * 84, 17, sin(a) * 84), { bright = 1.1, range = 60 })
	end
	lamp(G, 4, G.plan.plate + V(0, 20, 0), { bright = 1.2, range = 60 })
end

-- ── how a slab goes ── u: seconds since it broke. Where one of its pieces is (from where it was), 0 at u = 0
local function fallen(s: any, i: number, n: number, at: Vector3, u: number): CFrame
	local t = max(0, u - h(i, n, 61) * 0.16)
	local out = V(at.X, 0, at.Z)
	out = if out.Magnitude > 0.5 then out.Unit else V(0, 0, 0)
	local p = out * (t * (3 + 5 * h(i, n, 62))) + V(0, -0.5 * 74 * t * t, 0)
	local w = t * t / (0.35 + t)
	return CF(p) * A(hs(i, n, 63) * w * 1.7, hs(i, n, 64) * w, hs(i, n, 65) * w * 1.7)
end
local moving, frames = {}, {}
local function at(part: any, cf: CFrame)
	if part then
		table.insert(moving, part)
		table.insert(frames, cf)
	end
end
local function flush()
	if #moving > 0 then
		local ok = pcall(function()
			Workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end)
		if not ok then
			for i, p in moving do
				p.CFrame = frames[i]
			end
		end
		table.clear(moving)
		table.clear(frames)
	end
end
local veiled: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function show(part: any, yes: boolean)
	if part and (veiled[part] ~= true) ~= yes then
		veiled[part] = not yes
		Place.veil(part, if yes then 0 else 1)
	end
end
local function whole(s: any, yes: boolean)
	show(s.part, yes)
	show(s.light, yes)
end
local function putWhole(s: any, cf: CFrame)
	s.cf = cf
	at(s.part, cf * s.turn * CF(s.mid))
	at(s.light, cf * s.turn * CF(s.lmid))
end
-- what a slab of this kind breaks into. Making it takes a moment (a mesh is waited for), and the plate goes on meanwhile:
-- one makes it, and until it is there a slab goes whole. (Two at once each had their own pieces, and one lot of them
-- stayed in the air for ever)
local function makePieces(G: any, v: any)
	G.making = G.making or {}
	if G.making[v] then
		return
	end
	G.making[v] = true
	task.spawn(function()
		local from: any = {}
		for n, q in Stone.slabPieces(v) do
			local p = Place.make(q.mesh, L.material)
			if not p then
				from = false
				break
			end
			plain(p)
			p.CastShadow = false
			p.Color = L.black
			from[n] = { part = p, at = q.at, mid = p:GetAttribute("Mid") or Vector3.zero }
		end
		G.pieceKit[v] = from
	end)
end
-- its pieces, from those that lie about (or new ones). nil: too many are out already, or they aren't made yet
local function piecesOf(G: any, s: any): any
	if s.pieces then
		return s.pieces
	end
	local most = if G.level == "low" then 5 elseif G.level == "medium" then 12 else 37
	if G.broken >= most then
		return nil
	end
	local pool = G.pool[s.v]
	local set = table.remove(pool)
	if not set then
		if G.pieceKit[s.v] == nil then
			makePieces(G, s.v)
		end
		local from = G.pieceKit[s.v]
		if not from then
			return nil
		end
		set = {}
		for n, q in from do
			local p = q.part:Clone()
			p.Parent = G.zones[4].folder
			set[n] = { part = p, at = q.at, mid = q.mid }
		end
	end
	G.broken += 1
	s.pieces = set
	for _, q in set do
		q.part.Color = G.slabColor
		show(q.part, true)
	end
	return set
end
local function putAway(G: any, s: any)
	if s.pieces then
		for _, q in s.pieces do
			show(q.part, false)
		end
		table.insert(G.pool[s.v], s.pieces)
		s.pieces = nil
		G.broken -= 1
	end
end
local function dust(G: any, at_: Vector3, n: number, kind: string?)
	local e = G.dust
	if not e then
		return
	end
	n = floor(n * G.draw.bits + 0.5)
	if n > 0 then
		pcall(function()
			local one = e[if kind == "light" then 2 else 1]
			one.Parent.CFrame = CF(at_)
			one:Emit(n)
		end)
	end
end
local function slabAt(s: any): CFrame
	local m = s.model
	local y, a = m:GetAttribute("Y") or 0, m:GetAttribute("A") or Vector3.zero
	local t = math.rad(a.Y)
	return s.home * CF(0, y, 0) * CFrame.fromAxisAngle(V(cos(t), 0, sin(t)), math.rad(a.X))
end
local function ease(k: number): number
	k = clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function glowOf(G: any, s: any, k: number) -- (0: as it always is; 1: about to go)
	if s.light and abs((s.glow or 0) - k) > 0.02 then
		s.glow = k
		s.light.Color = G.crack:Lerp(Color3.fromRGB(255, 255, 255), k)
	end
end
-- the cracks that run through all of it before it goes: seen from every side of the plate
local function cracked(G: any, s: any, k: number)
	s.webK = k
	if k > 0 and not s.web and not s.weaving then
		-- (its mesh is waited for the first time, and the plate goes on meanwhile: one of them makes it, and only if it is
		-- still wanted by then)
		s.weaving = true
		task.spawn(function()
			local one = kit("web" .. s.v, function()
				return Stone.slabCracks(s.v)
			end)
			s.weaving = nil
			if not one or st ~= G or (s.webK or 0) <= 0 then
				return
			end
			local _, w = lay(G, one, s.cf * s.turn, nil, nil, G.zones[4].folder)
			s.web = w
			s.wmid = one.light and one.light:GetAttribute("Mid") or Vector3.zero
		end)
	end
	if s.web then
		if k <= 0 then
			s.web:Destroy()
			s.web = nil
		else
			s.web.Color = L.crack:Lerp(Color3.fromRGB(255, 255, 255), k * k)
			s.web.Transparency = clamp(0.75 - k * 0.9, 0, 1)
		end
	end
end
-- a slab's frame. -> is it done moving
local function slabStep(G: any, s: any, now: number): boolean
	local m = s.model
	local state = m:GetAttribute("S") or "on"
	local from, secs = m:GetAttribute("T") or 0, m:GetAttribute("D") or 0
	local n = m:GetAttribute("N") or 0
	local t = now - from
	local new = s.seen ~= n
	if new then
		s.was, s.wasCf = s.now or "on", s.cf
		s.now, s.seen = state, n
		-- (lying in the plate it is the floor, to the camera too; one that hangs behind you only goes thin: thinStep)
		for _, p in m:GetChildren() do
			if p.Name == "Block" and p:IsA("BasePart") then
				p:SetAttribute("KitHidden", if state == "on" or state == "warn" then true else nil)
			end
		end
	end
	local cf = slabAt(s)
	if state == "warn" then
		putAway(G, s)
		whole(s, true)
		if new then
			sound("earth.crack", (cf * CF(0, 1, 0)).Position, { volume = 0.4 })
			s.nextDust = 0
		end
		local k = clamp(t / max(secs, 0.05), 0, 1)
		glowOf(G, s, 0.3 + 0.7 * k)
		cracked(G, s, 0.15 + 0.85 * k)
		-- (it trembles, more and more; never enough to throw anybody)
		local f = 0.03 + 0.1 * k * k
		local q = floor(t * 24)
		local shaken = cf * CF(hs(q, s.i, 1) * f, -0.04 - f * h(q, s.i, 2), hs(q, s.i, 3) * f)
		putWhole(s, shaken)
		if s.web then
			at(s.web, shaken * s.turn * CF(s.wmid))
		end
		if t > (s.nextDust or 0) then
			s.nextDust = t + 0.22
			dust(G, (cf * CF(hs(q, 4) * 15, -8, hs(q, 5) * 15)).Position, 3)
		end
		return false
	end
	cracked(G, s, 0)
	if state == "off" then
		if new and t < 1 then
			sound("golem.crumble", cf.Position, { volume = 0.34 })
			dust(G, (cf * CF(0, -3, 0)).Position, 16)
		end
		local set = if t < 2.4 then piecesOf(G, s) else s.pieces
		if t >= 2.4 then
			putAway(G, s)
			whole(s, false)
			return true
		end
		if set then
			whole(s, false)
			for k, q in set do
				at(q.part, s.wasCf * s.turn * CF(q.at) * fallen(s, s.i, k, q.at, t) * CF(q.mid))
			end
		else
			putWhole(s, s.wasCf * CF(0, -37 * t * t, 0) * A(hs(s.i, 1) * t * 0.5, 0, hs(s.i, 2) * t * 0.5))
		end
		return false
	elseif state == "mend" then
		-- its pieces come back up the way they went down
		local d = max(secs, 0.1)
		local k = clamp(t / d, 0, 1)
		if k < 1 then
			local set = piecesOf(G, s)
			local u = (1 - ease(k)) * 1.5
			if new then
				sound("golem.crack", cf.Position, { volume = 0.38, pitch = 0.8 })
			end
			if set then
				whole(s, false)
				for i, q in set do
					at(q.part, s.home * s.turn * CF(q.at) * fallen(s, s.i, i, q.at, u) * CF(q.mid))
				end
			else
				whole(s, true)
				putWhole(s, s.home * CF(0, -37 * u * u, 0))
			end
			return false
		end
	elseif state == "hang" or (state == "on" and s.was == "hang") then
		-- it breaks, goes there, and is one again
		local d = max(secs, 0.1)
		local k = clamp(t / d, 0, 1)
		if k < 1 then
			if new then
				sound("golem.crack", cf.Position, { volume = 0.42 })
				dust(G, (s.wasCf * CF(0, -4, 0)).Position, 10)
			end
			local set = piecesOf(G, s)
			local e = ease(k)
			local way = s.wasCf:Lerp(cf, e)
			local open = sin(pi * k)
			if set then
				whole(s, false)
				for i, q in set do
					at(q.part, way * s.turn * CF(q.at * (1 + 0.5 * open)) * CF(0, hs(s.i, i, 6) * 5 * open, 0) * A(hs(s.i, i, 7) * open, hs(s.i, i, 8) * open * 0.7, hs(s.i, i, 9) * open) * CF(q.mid))
				end
			else
				whole(s, true)
				putWhole(s, way)
			end
			return false
		end
	end
	-- it lies still
	if s.pieces then
		dust(G, (cf * CF(0, 0.5, 0)).Position, 6)
	end
	putAway(G, s)
	whole(s, true)
	putWhole(s, cf)
	local left = if t < 0.9 and n > 0 then 1 - t / 0.9 else 0
	glowOf(G, s, left)
	return left <= 0
end

-- ── the doors ── (the film opens them; here they stand, and their wheels turn very slowly while you come near)
local function doors(G: any): (any) -> boolean
	return function(into: any): boolean
		local foot = G.cf * G.plan.doors.cf * CF(0, 0, -5)
		local any_ = false
		for s = -1, 1, 2 do
			local one = kit("leaf" .. s, function()
				return Stone.leaf(s)
			end)
			any_ = lay(G, one, foot, nil, L.pillar, into) ~= nil or any_
			rest()
		end
		for k, w in Stone.doorWorks() do
			local one = kit("works_" .. w.shape .. w.seed, function()
				return Stone[w.shape](w.seed, w.o)
			end)
			local part, light = lay(G, one, foot * w.at, nil, L.pillar, into)
			if part and w.spin then
				table.insert(G.wheels, { part = part, light = light, cf = foot * w.at, mid = one.part:GetAttribute("Mid") or Vector3.zero, lmid = one.light and one.light:GetAttribute("Mid") or Vector3.zero, spin = w.spin, k = k })
			end
			rest()
		end
		return any_
	end
end

local VOID, VOID_WHITE, VOID_OVER = Color3.fromRGB(58, 42, 86), Color3.fromRGB(58, 40, 104), Color3.fromRGB(56, 48, 90)
local function colored(part: any, c: Color3)
	if part then
		part.Color = c
	end
end
-- ═════ THE WHITE ═════ what stands round the plate in its last state, made the first time it is asked for
local function whiteThings(G: any)
	if G.white then
		return
	end
	local W: any = { on = 0, signs = {}, rifts = {} }
	G.white = W
	local into = G.zones[4].folder
	local c = G.centre
	-- a shell of broken white panes, far out, with the gaps showing what is behind
	local shell = kit("shell", function()
		return Stone.shell(7)
	end, Enum.Material.SmoothPlastic)
	W.shell, W.shellLight = lay(G, shell, c * CF(0, -40, 0), nil, Color3.fromRGB(240, 238, 250), into)
	colored(W.shellLight, Color3.fromRGB(110, 76, 190))
	rest()
	local nSigns = if G.level == "low" then 5 elseif G.level == "medium" then 10 else 18
	for k = 1, nSigns do
		local v = k % 6
		local one = kit("sign" .. v, function()
			return Stone.sign(v * 7 + 3, { big = 10, w = 0.17 })
		end, Enum.Material.SmoothPlastic)
		local a = k * 2.399
		local r = 190 + 230 * h(k, 71)
		local p = V(cos(a) * r, 20 + hs(k, 72) * 110, sin(a) * r)
		local cf = CFrame.lookAt(p, V(0, p.Y * 0.4, 0))
		local s = 0.7 + 2.2 * h(k, 73)
		local part = lay(G, one, c * cf, s, if k % 3 == 0 then L.violet else Color3.fromRGB(26, 22, 36), into)
		if part then
			table.insert(W.signs, { part = part, cf = c * cf, at = 0, k = k, s = s, mid = one.part:GetAttribute("Mid") or Vector3.zero })
		end
	end
	local nRifts = if G.level == "low" then 3 elseif G.level == "medium" then 5 else 8
	for k = 1, nRifts do
		local v = k % 3
		local one = kit("rift" .. v, function()
			return Stone.rift(v + 1)
		end, Enum.Material.SmoothPlastic)
		local a = k / nRifts * 2 * pi + 0.5
		local r = 175 + 120 * h(k, 74)
		local p = V(cos(a) * r, 18 + 50 * h(k, 75), sin(a) * r)
		local s = 8 + 9 * h(k, 76)
		local cf = CFrame.lookAt(p, V(0, 10, 0)) * A(0, 0, hs(k, 77) * 0.6)
		local part, light = lay(G, one, c * cf, V(s * 1.3, s, s), Color3.fromRGB(8, 6, 14), into)
		if light then
			light.Color = Color3.fromRGB(126, 92, 214)
		end
		table.insert(W.rifts, { part = part, light = light, k = k })
	end
	for _, q in W.signs do
		q.part.Transparency = 1
	end
	for _, q in W.rifts do
		for _, p in { q.part or false, q.light or false } do
			if p then
				p.Transparency = 1
			end
		end
	end
	for _, p in { W.shell or false, W.shellLight or false } do
		if p then
			p.Transparency = 1
		end
	end
end
local function gone(part: any, k: number)
	if part and abs(part.Transparency - k) > 0.015 then
		part.Transparency = k
	end
end
-- YOU ALWAYS SEE YOUR HUNTER: a slab between your eye and them (it hangs before the camera, or the camera is under the
-- plate) goes thin on your own screen. Ten times a second, and only what changes
Place.THIN = 0.78
function Place.between(s: any, eye: Vector3, me: Vector3): boolean
	local a, b = s.cf:PointToObjectSpace(eye), s.cf:PointToObjectSpace(me)
	local top, low = 0.2, -Lay.THICK * 1.6
	if (a.Y > top and b.Y > top) or (a.Y < low and b.Y < low) then
		return false
	end
	local d = b - a
	local t0, t1 = 0, 1
	if abs(d.Y) > 0.01 then
		local u, w = (top - a.Y) / d.Y, (low - a.Y) / d.Y
		t0, t1 = max(t0, min(u, w)), min(t1, max(u, w))
	end
	for k = 0, 6 do
		local p = a + d * (t0 + (t1 - t0) * k / 6)
		if t1 >= t0 and p.X * p.X + p.Z * p.Z < (Lay.SIDE * 0.96) ^ 2 then
			return true
		end
	end
	return false
end
local function thinStep(G: any, eye: Vector3, me: Vector3?)
	for _, s in G.slabs do
		local want = if me and s.part and not s.pieces and Place.between(s, eye, me + V(0, 1.5, 0)) then Place.THIN else 0
		local k = s.thin or 0
		if k ~= want then
			k = if want > k then min(want, k + 0.26) else max(want, k - 0.2)
			s.thin = k
			for _, p in { s.part or false, s.light or false } do
				if p and veiled[p] ~= true then
					Place.veil(p, k)
				end
			end
		end
	end
end
-- the state it is in, and how far along. Ten times a second while something changes, and then no more
local function stateStep(G: any, now: number, dt: number)
	local z = G.zones[4]
	if not z or not z.done then
		return
	end
	local want = G.model:GetAttribute("SysPlace") or "dark"
	if want ~= G.place then
		G.place, G.placeT, G.settled = want, 0, false
		if want == "white" then
			task.spawn(function()
				local ok, err = pcall(whiteThings, G)
				if not ok then
					warn("[Beneath] the white: " .. tostring(err))
				end
			end)
		end
	end
	G.placeT += dt
	local t = G.placeT
	local W = G.white
	if not G.settled then
		local white = if want == "white" then 1 else 0
		local over = if want == "over" then 1 else 0
		local function to(x: number, goal: number, secs: number): number
			return if x < goal then min(goal, x + dt / secs) else max(goal, x - dt / secs)
		end
		G.w, G.v = to(G.w, white, 2.2), to(G.v, over, 7)
		local w, v = G.w, G.v
		-- (the floor stays black in all that white: you see where you can stand)
		G.slabColor = L.black:Lerp(Place.WHITEFLOOR, w):Lerp(Color3.fromRGB(186, 183, 210), v)
		for _, p in G.void or {} do
			p.Color = VOID:Lerp(VOID_WHITE, w):Lerp(VOID_OVER, v)
		end
		G.crack = L.crack:Lerp(Color3.fromRGB(150, 110, 235), w)
		for _, s in G.slabs do
			colored(s.part, G.slabColor)
			s.glow = nil
			if s.light then
				s.light.Color = G.crack
			end
			if s.pieces then
				for _, q in s.pieces do
					q.part.Color = G.slabColor
				end
			end
		end
		for _, q in G.things do
			if q.part then
				q.color = q.color or q.part.Color
				-- (the black stone stays black, and stands out against all that white)
				q.part.Color = q.color:Lerp(Place.WHITEFLOOR, w)
				-- (every other one is simply no longer there)
				local lost = if q.k % 2 == 0 then w else 0
				local when = h(q.k, 81) * 0.7
				local dies = clamp((v - when) / 0.3, 0, 1)
				if dies > 0 and dies < 1 and now > (q.next or 0) then
					q.next = now + 0.25
					dust(G, q.part.CFrame.Position, 12, "light")
				end
				local k = max(lost, dies)
				gone(q.part, k)
				gone(q.light, k)
			end
		end
		if G.far then
			gone(G.far, clamp(max(w, v * 1.6), 0, 1))
		end
		for _, q in G.hung or {} do
			gone(q.part, clamp((v - q.when) / 0.3, 0, 1))
		end
		for _, q in G.rise or {} do
			-- (slowly more, and while it is over it goes on)
			q.e.Rate = q.most * v
			q.e.Enabled = v > 0.02
		end
		for _, p in G.shafts or {} do
			for _, b in p:GetChildren() do
				if b:IsA("Beam") then
					b.Enabled = w < 0.4 and v < 0.6
				end
			end
		end
		if W then
			gone(W.shell, 1 - w)
			gone(W.shellLight, 1 - w)
			for _, q in W.signs do
				gone(q.part, 1 - w)
			end
			for _, q in W.rifts do
				gone(q.part, 1 - w)
				gone(q.light, 1 - w)
			end
		end
		G.settled = G.w == white and G.v == over and (want ~= "white" or W ~= nil) and t > 0.3
	end
	if W and G.w > 0.5 then
		-- false symbols: now and then one of them is somewhere else, or another way round
		for _, q in W.signs do
			if now > q.at then
				q.at = now + 0.12 + 2.6 * h(q.k, floor(now * 3))
				local n = floor(now * 7) + q.k
				local cf = q.cf * CF(hs(n, 1) * 9, hs(n, 2) * 9, hs(n, 3) * 6) * A(0, if h(n, 4) < 0.3 then pi else 0, floor(h(n, 5) * 6) * pi / 3)
				q.part.CFrame = cf * CF(q.mid * q.s)
			end
		end
	end
	if G.v > 0 and now > (G.nextLight or 0) then
		G.nextLight = now + 0.12
		local i = floor(h(floor(now * 9), 9) * #Lay.TILES) + 1
		local s = G.slabs[i]
		if s and s.part then
			dust(G, (s.cf * CF(hs(floor(now * 9), 3) * 14, 0.5, hs(floor(now * 9), 4) * 14)).Position, 7, "light")
		end
	end
end

-- ═════ ROUND YOU ═════
local function zoneOf(G: any, p: Vector3): (number, string)
	local z = p.Z - G.o.Z
	if z > -Ways.HALL.long - 22 then
		return 1, "hall"
	elseif z > Ways.WELL.to then
		return 2, "well"
	elseif z > Ways.GALLERY.from - Ways.GALLERY.long - 400 then
		return 3, if z < Ways.GALLERY.from - 400 then "doors" else "gallery"
	end
	return 4, G.model:GetAttribute("SysPlace") or "dark"
end
-- how far a place is from a stretch, along the walk
local SPAN = { { 20, -Ways.HALL.long - 22 }, { Ways.WELL.from + 6, Ways.WELL.to - 6 }, { Ways.GALLERY.from + 24, Ways.GALLERY.from - Ways.GALLERY.long }, { Ways.PLATE.Z + 700, Ways.PLATE.Z - 900 } }
local function offSpan(G: any, n: number, p: Vector3): number
	local z = p.Z - G.o.Z
	return max(0, z - SPAN[n][1], SPAN[n][2] - z)
end

local function raise(G: any, n: number)
	local z = G.zones[n]
	if z then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "Stretch" .. n
	z = { folder = f, done = false, shown = true }
	if n < 4 then
		local a = Instance.new("Folder")
		a.Name = "Always"
		a.Parent = f
		G.cells[f] = { by = {}, always = a }
		G.walls[a] = G.cells[f]
	end
	G.zones[n] = z
	f.Parent = G.folder
	local function work()
		local ok, err = pcall(build[n], G, f)
		if not ok then
			warn("[Beneath] stretch " .. n .. ": " .. tostring(err))
			Place.state.why = tostring(err)
		end
		z.done = true
	end
	if Place.still then
		work()
	else
		task.spawn(work)
	end
end
local function drop(G: any, z: any) -- (the cells that aren't in the world just now, too)
	local cells = G.cells[z.folder]
	G.cells[z.folder] = nil
	if cells then
		G.walls[cells.always] = nil
	end
	for _, c in if cells then cells.by else {} do
		c.folder:Destroy()
	end
	z.folder:Destroy()
end
local function fell(G: any, n: number)
	local z = G.zones[n]
	if not z or not z.done then
		return
	end
	G.zones[n] = nil
	drop(G, z)
	if n == 3 then
		table.clear(G.wheels)
	end
	for i = #G.statues, 1, -1 do
		if G.statues[i].zone == n then
			table.remove(G.statues, i)
		end
	end
	for i = #G.lamps, 1, -1 do
		if G.lamps[i].zone == n then
			table.remove(G.lamps, i)
		end
	end
	for k, q in G.plan.steps do
		if q.zone == n then
			G.marks[k] = nil
		end
	end
end

local function lampsStep(G: any, p: Vector3)
	local function score(l: any): number
		return (l.p - p).Magnitude * (if l.low then 1.6 else 1)
	end
	for _, l in G.lamps do
		l.p = l.p or (G.cf * CF(l.at)).Position
		l.d = score(l)
	end
	table.sort(G.lamps, function(a, b)
		return a.d < b.d
	end)
	-- (a lamp that burns already goes on burning while its place is among the nearest)
	local want = {}
	for i = 1, min(#G.lights, #G.lamps) do
		want[G.lamps[i]] = true
	end
	for _, q in G.lights do
		if q.l and want[q.l] then
			want[q.l] = nil
		elseif q.l then
			q.l = nil
		end
	end
	for _, q in G.lights do
		if not q.l then
			local l = next(want)
			if l then
				want[l] = nil
				q.l = l
				q.part.CFrame = CF(l.p)
				q.light.Range, q.light.Brightness, q.light.Enabled = l.range or 40, l.bright or 1, true
				q.light.Color = l.color or Color3.fromRGB(206, 212, 240)
			else
				q.light.Enabled = false
			end
		end
	end
end

-- the next step of the way burns pale, those behind you are out
local function wayStep(G: any, p: Vector3)
	local steps = G.plan.steps
	local was = G.step
	for k = min(#steps, G.step + 4), G.step, -1 do
		local q = G.cf * CF(steps[k].at)
		local d = p - q.Position
		if d.X * d.X + d.Z * d.Z < 14 * 14 and d.Y > -3 and d.Y < 14 then
			G.step = min(#steps, k + 1)
			break
		end
	end
	-- (whoever comes late begins where they stand)
	local zone = zoneOf(G, p)
	while G.step < #steps and steps[G.step].zone < zone do
		G.step += 1
	end
	if G.step ~= was or not G.lit then
		G.lit = true
		for k, m in G.marks do
			m.Color = if k == G.step then Color3.fromRGB(222, 240, 255) elseif k == G.step + 1 then L.crack elseif k < G.step then Color3.fromRGB(40, 48, 64) else L.dim
		end
		if G.guide then
			G.guide.CFrame = G.cf * CF(steps[G.step].at + V(0, 1, 0))
		end
	end
	if G.guide then
		local on = zone < 4
		for _, e in G.guide:GetChildren() do
			if e:IsA("ParticleEmitter") or e:IsA("PointLight") then
				e.Enabled = on
			end
		end
	end
	Place.state.step = G.step
end

-- a soft pale light that goes along with every Hunter, over and behind them: an edge of light on them, and a paler round
-- of floor under them, so they can be told from the black stone from every side
local function rim(G: any, eye: Vector3)
	local list = {}
	pcall(function()
		for _, who in Players:GetPlayers() do
			local r = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
			if r and (r.Position - eye).Magnitude < 120 then
				table.insert(list, { at = r.Position, far = if who == Players.LocalPlayer then -1 else (r.Position - eye).Magnitude })
			end
		end
		-- (your own first, then the nearest: there are four of these lights)
		table.sort(list, function(a, b)
			return a.far < b.far
		end)
	end)
	-- (in the white space there is light enough: a strong one would bleach their clothes)
	local bright = 4 - 2.4 * (G.w or 0)
	for i, q in G.rims do
		local p = list[i] and list[i].at
		if abs(q.light.Brightness - bright) > 0.05 then
			q.light.Brightness = bright
		end
		if p then
			local away = V(p.X - eye.X, 0, p.Z - eye.Z)
			away = if away.Magnitude > 0.5 then away.Unit else V(0, 0, -1)
			local to = p + away * 3.4 + V(0, 7, 0)
			if (q.part.CFrame.Position - to).Magnitude > 0.25 then
				q.part.CFrame = CF(to)
			end
		end
		if q.light.Enabled ~= (p ~= nil) then
			q.light.Enabled = p ~= nil
		end
	end
end

function Place.step(dt: number, now: number, eye: Vector3, me: Vector3?, look: Vector3?)
	local G = st
	if not G then
		return
	end
	local p = me or eye
	rim(G, eye)
	G.slow -= dt
	if G.slow <= 0 then
		G.slow = 0.25
		local zone, name = zoneOf(G, p)
		Place.state.zone = name
		if zone ~= G.zone then
			G.zone = zone
		end
		pcall(function()
			(client("WorldLight") :: any).stretch(name)
		end)
		for n = 1, 4 do
			local d = offSpan(G, n, p)
			if d < Place.NEAR or n == zone then
				raise(G, n)
				-- (the plate is made while you stand before the doors: nobody waits for it behind a black screen)
			elseif n == 4 and zone == 3 and offSpan(G, 3, p) == 0 and p.Z - G.o.Z < Ways.GALLERY.from - 330 then
				raise(G, 4)
			elseif n < zone - 1 or (zone == 4 and n < 4) then
				fell(G, n)
			end
			local z = G.zones[n]
			if z then
				cellsStep(G, n, z, eye)
				-- (from the Well you see into the Gallery only at the bottom of it)
				local yes = n == zone or d < Place.SEEN[G.level] and not (n == 3 and zone == 2 and p.Y - G.o.Y > Ways.WELL.down + 80) and not (n == 2 and zone == 3 and p.Y - G.o.Y > Ways.WELL.down + 50)
				if z.shown ~= yes then
					z.shown = yes
					z.folder.Parent = if yes then G.folder else nil
				end
			end
		end
		lampsStep(G, p)
		wayStep(G, p)
		statuesStep(G, eye, look)
		-- (the dark goes along with your eye: it is never nearer, and never ends)
		if G.void and G.void[1] and (G.voidAt == nil or (G.voidAt - eye).Magnitude > 24) then
			G.voidAt = eye
			for _, p in G.void do
				local off = p:GetAttribute("Off")
				p.CFrame = if off then CFrame.lookAt(eye + off, eye, if abs(off.Y) > 1 then V(0, 0, 1) else V(0, 1, 0)) else CF(eye)
			end
		end
		-- the dust that falls up, round your eye
		if G.air then
			G.air.CFrame = CF(eye + V(0, -6, 0))
		end
	end
	-- what is on its way
	if G.slabsDrawn and G.zones[4] and G.zones[4].shown then
		for i in G.busy do
			if slabStep(G, G.slabs[i], now) then
				G.busy[i] = nil
			end
		end
	end
	G.tenth += dt
	if G.tenth >= 0.1 then
		stateStep(G, now, G.tenth)
		if G.slabsDrawn and G.zones[4] and G.zones[4].shown then
			thinStep(G, eye, me)
		end
		G.tenth = 0
		-- (the doors' wheels: slowly, and only while anybody can see them)
	end
	if #G.wheels > 0 and (G.cf * G.plan.doors.cf).Position.Z + 260 > p.Z then
		local a = now * 0.05
		for _, q in G.wheels do
			local cf = q.cf * A(0, 0, (a * q.spin) % (2 * pi))
			at(q.part, cf * CF(q.mid))
			at(q.light, cf * CF(q.lmid))
		end
	end
	flush()
end

-- ═════ ON AND OFF ═════
function Place.dress(model: any): boolean
	if st then
		if st.model == model then
			return true
		end
		Place.undress()
	end
	local o = model:GetAttribute("Origin")
	if typeof(o) ~= "Vector3" then
		return false
	end
	local folder = Instance.new("Folder")
	folder.Name = "BeneathStone"
	local lv = Place.level or level()
	local G: any = {
		model = model, o = o, cf = CF(o), plan = Ways.plan(model:GetAttribute("Seed")), folder = folder, level = lv, draw = Config.DRAW[lv],
		kit = {}, cells = {}, walls = {}, covers = {}, blocks = {}, zones = {}, lamps = {}, lights = {}, rims = {}, marks = {}, statues = {}, wheels = {}, things = {}, slabs = {}, busy = {}, pool = {}, pieceKit = {}, broken = 0,
		step = 1, zone = 0, slow = 0, tenth = 0, w = 0, v = 0, place = "dark", placeT = 9, settled = true, slabColor = L.black, crack = L.crack, cons = {},
	}
	st = G
	Place.state.on, Place.state.meshes, Place.state.parts, Place.state.why = true, 0, 0, nil
	G.doors = doors(G)
	for v = 1, Stone.SLABS do
		G.pool[v] = {}
	end
	for i, t in Lay.TILES do
		G.slabs[i] = { i = i, home = CF(o + G.plan.plate + V(t.x, 0, t.z)), cf = CF(o + G.plan.plate + V(t.x, 0, t.z)), seen = -1, model = { GetAttribute = function() return nil end } }
	end
	local function slab(m: any)
		local i = m:GetAttribute("I")
		local s = i and G.slabs[i]
		if s and m:IsDescendantOf(model) then
			s.model = m
			s.seen = -1
			G.busy[i] = true
			pcall(function()
				table.insert(G.cons, m:GetAttributeChangedSignal("N"):Connect(function()
					G.busy[i] = true
				end))
				table.insert(G.cons, m:GetAttributeChangedSignal("S"):Connect(function()
					G.busy[i] = true
				end))
			end)
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			came(G, d)
		elseif d:IsA("Model") and d:GetAttribute("I") then
			slab(d)
		end
	end
	pcall(function()
		table.insert(G.cons, model.DescendantAdded:Connect(function(d)
			if d:IsA("BasePart") then
				came(G, d)
			elseif d:IsA("Model") then
				task.defer(function()
					if st == G and d.Parent then
						slab(d)
					end
				end)
			end
		end))
	end)
	-- the lamps, the lights behind the Hunters
	local function lit(name: string, list: any, props: any)
		pcall(function()
			local p = Instance.new("Part")
			p.Name, p.Transparency, p.Size = name, 1, V(0.2, 0.2, 0.2)
			plain(p)
			local l = Instance.new("PointLight")
			for k, v in props do
				(l :: any)[k] = v
			end
			l.Parent = p
			p.Parent = folder
			table.insert(list, { part = p, light = l })
		end)
	end
	for _ = 1, G.draw.lights do
		lit("Lamp", G.lights, { Shadows = false, Enabled = false })
	end
	for _ = 1, 4 do
		lit("Rim", G.rims, { Shadows = false, Enabled = false, Range = 20, Brightness = 4, Color = Color3.fromRGB(226, 224, 255) })
	end
	-- dust: what falls up everywhere, what a slab throws, the small lights at the end
	local dusty, why = pcall(function()
		local function emitter(into: any, props: any): any
			local e = Instance.new("ParticleEmitter")
			for k, v in props do
				(e :: any)[k] = v
			end
			e.Parent = into
			return e
		end
		local function seq(...: number): NumberSequence
			local list, n = { ... }, select("#", ...)
			local keys = {}
			for i = 1, n do
				keys[i] = NumberSequenceKeypoint.new((i - 1) / (n - 1), list[i])
			end
			return NumberSequence.new(keys)
		end
		local air = Instance.new("Part")
		air.Name, air.Transparency, air.Size = "DustThatFallsUp", 1, V(90, 30, 90)
		plain(air)
		emitter(air, { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 34 * G.draw.bits, Lifetime = NumberRange.new(6, 10), Speed = NumberRange.new(0.2, 0.9), SpreadAngle = V2(180, 180), Acceleration = V(0, 0.7, 0), Size = seq(0.05, 0.16, 0.05), Transparency = seq(1, 0.4, 0.55, 1), Color = ColorSequence.new(Color3.fromRGB(196, 200, 222)), LightEmission = 0.3, LightInfluence = 0.3 })
		air.Parent = folder
		G.air = air
		-- the end: all of it goes up in small pale bits, from the plate itself and from the ruins far round it (stateStep)
		G.rise = {}
		for _, q in {
			{ "Dissolving", V(Lay.REACH * 2 + 30, 5, Lay.REACH * 2 + 30), 0, 300, { 5, 15 }, { 0.4, 1.3, 0.25 } },
			{ "DissolvingFar", V(1000, 260, 1000), 40, 110, { 6, 20 }, { 2, 6, 1 } },
		} do
			local p = Instance.new("Part")
			p.Name, p.Transparency, p.Size = q[1] :: string, 1, q[2] :: Vector3
			plain(p)
			p.CFrame = G.cf * CF(G.plan.plate + V(0, q[3] :: number, 0))
			local speed, size = q[5] :: any, q[6] :: any
			local e = emitter(p, { Texture = "rbxasset://textures/particles/sparkles_main.dds", Enabled = false, Rate = 0, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(speed[1], speed[2]), EmissionDirection = Enum.NormalId.Top, SpreadAngle = V2(16, 16), Drag = 0.15, Size = seq(size[1], size[2], size[3]), Transparency = seq(1, 0.1, 0.3, 1), Color = ColorSequence.new(Color3.fromRGB(238, 238, 255), Color3.fromRGB(160, 136, 228)), LightEmission = 0.7, LightInfluence = 0 })
			p.Parent = folder
			table.insert(G.rise, { e = e, most = (q[4] :: number) * G.draw.bits })
		end
		local function burst(name: string, props: any): any
			local p = Instance.new("Part")
			p.Name, p.Transparency, p.Size = name, 1, V(22, 4, 22)
			plain(p)
			p.Parent = folder
			return emitter(p, props)
		end
		G.dust = {
			burst("Dust", { Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 0, Lifetime = NumberRange.new(0.9, 1.9), Speed = NumberRange.new(2, 9), SpreadAngle = V2(180, 180), Acceleration = V(0, -9, 0), Drag = 1.5, Size = seq(1.2, 4.2, 6), Transparency = seq(0.35, 0.72, 1), Color = ColorSequence.new(Color3.fromRGB(92, 88, 112)), LightEmission = 0, LightInfluence = 0.6, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40) }),
			burst("Motes", { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 0, Lifetime = NumberRange.new(2.4, 4.6), Speed = NumberRange.new(1, 6), SpreadAngle = V2(180, 180), Acceleration = V(0, 3.4, 0), Drag = 0.6, Size = seq(0.2, 0.7, 0.1), Transparency = seq(0.1, 0.2, 1), Color = ColorSequence.new(Color3.fromRGB(236, 238, 255), Color3.fromRGB(150, 120, 226)), LightEmission = 0.8, LightInfluence = 0 }),
		}
		local guide = Instance.new("Part")
		guide.Name, guide.Transparency, guide.Size = "NextStep", 1, V(5, 0.4, 5)
		plain(guide)
		emitter(guide, { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 16, Lifetime = NumberRange.new(1.8, 3), Speed = NumberRange.new(4, 7), EmissionDirection = Enum.NormalId.Top, SpreadAngle = V2(3, 3), Size = seq(0.1, 0.34, 0.08), Transparency = seq(1, 0.15, 0.4, 1), Color = ColorSequence.new(Color3.fromRGB(220, 236, 255)), LightEmission = 0.7, LightInfluence = 0 })
		local gl = Instance.new("PointLight")
		gl.Color, gl.Range, gl.Brightness, gl.Shadows = Color3.fromRGB(190, 218, 246), 22, 1.5, false
		gl.Parent = guide
		guide.Parent = folder
		G.guide = guide
	end)
	if not dusty then
		warn("[Beneath] its dust: " .. tostring(why))
	end
	folder.Parent = Workspace
	local function void()
		local one = kit("void", function()
			return Stone.void(2)
		end, Enum.Material.SmoothPlastic)
		if st ~= G then
			return
		end
		if one then
			G.void = { (lay(G, one, CF(o), nil, VOID, folder)) }
			return
		end
		-- (no mesh of our own: six dark walls far off do as well)
		G.void = {}
		for k = 1, 6 do
			local p = Instance.new("Part")
			p.Name, p.Size, p.Material, p.Color = "Void", V(1900, 1900, 2), Enum.Material.SmoothPlastic, VOID
			plain(p)
			p.CastShadow = false
			p:SetAttribute("Off", V(if k == 1 then 949 elseif k == 2 then -949 else 0, if k == 3 then 949 elseif k == 4 then -949 else 0, if k == 5 then 949 elseif k == 6 then -949 else 0))
			p.CFrame = CF(o)
			p.Parent = folder
			table.insert(G.void, p)
		end
	end
	if Place.still then
		void()
	else
		task.spawn(void)
	end
	pcall(function()
		(client("DungeonMood") :: any).force(model)
	end)
	return true
end

function Place.undress()
	local G = st
	if not G then
		return
	end
	st = nil
	Place.state.on, Place.state.zone = false, nil
	-- (the light first: whatever else may go wrong here, you are never left without a sky)
	pcall(function()
		(client("DungeonMood") :: any).force(nil)
	end)
	for _, c in G.cons do
		pcall(function()
			c:Disconnect()
		end)
	end
	for _, p in G.blocks do
		pcall(function()
			Place.veil(p, 0)
			p:SetAttribute("KitHidden", nil)
		end)
	end
	for _, z in G.zones do
		pcall(function()
			drop(G, z)
		end)
	end
	pcall(function()
		G.folder:Destroy()
	end)
	local function lose(p: any)
		if p then
			pcall(function()
				p:Destroy()
			end)
		end
	end
	for _, one in G.kit do
		if one then
			lose(one.part)
			lose(one.light)
		end
	end
	for _, set in G.pieceKit do
		if set then
			for _, q in set do
				lose(q.part)
			end
		end
	end
end
function Place.parts(): any
	return st
end

-- the Gate somebody stands in: a model tagged Beneath, round its own origin
function Place.find(p: Vector3): any
	local ok, list = pcall(function()
		return Tags:GetTagged("Beneath")
	end)
	for _, m in if ok then list else {} do
		local o = m:GetAttribute("Origin")
		if typeof(o) == "Vector3" and m:IsDescendantOf(Workspace) and abs(p.X - o.X) < 1000 and p.Z < o.Z + 200 and p.Z > o.Z + Ways.PLATE.Z - 1100 and abs(p.Y - o.Y) < 1500 then
			return m
		end
	end
	return nil
end

-- whose Gate it is, asked twice a second. me: where your Hunter is, nil while there is none
local away = 0
function Place.ask(dt: number, me: Vector3?)
	local m = me and Place.find(me)
	if m then
		away = 0
		if not st or st.model ~= m then
			local ok, err = pcall(Place.dress, m)
			if not ok then
				warn("[Beneath] the place: " .. tostring(err))
			end
		end
	elseif st then
		away += dt
		if me or away > Place.LEAVE or not st.model.Parent then
			local folder = st.folder
			local ok, err = pcall(Place.undress)
			if not ok then
				warn("[Beneath] taking the place down: " .. tostring(err))
				pcall(function()
					folder:Destroy()
				end)
			end
		end
	end
end

-- a statue steps down: no stone one may be left standing where it stood, and its dust falls
function Place.on(d: any)
	local G = st
	if not G or d.cue ~= "wake" then
		return
	end
	local ok, at = pcall(function()
		return d.body:GetPivot().Position
	end)
	if not ok then
		return
	end
	for _, s in G.statues do
		if s.thing and s.wakes and V(s.at.X - at.X, 0, s.at.Z - at.Z).Magnitude < 7 then
			s.thing:Destroy()
			s.thing = nil
		end
	end
	dust(G, at, 16)
	sound("golem.crack", at, { volume = 0.42 })
end

local con: any = nil
function Place.start()
	if con then
		return
	end
	local look, told = 0, 0
	away = 0
	con = RunService.Heartbeat:Connect(function(dt)
		local ch = Players.LocalPlayer and Players.LocalPlayer.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local me = root and root.Position
		look -= dt
		if look <= 0 then
			look = 0.5
			Place.ask(0.5, me)
		end
		if st then
			local cam = Workspace.CurrentCamera
			local ok, err = pcall(Place.step, dt, Workspace:GetServerTimeNow(), if cam then cam.CFrame.Position else me or Vector3.zero, me, if cam then cam.CFrame.LookVector else nil)
			if not ok and os.clock() > told then
				told = os.clock() + 20
				warn("[Beneath] the place: " .. tostring(err))
			end
		end
	end)
end
function Place.stop()
	if con then
		con:Disconnect()
		con = nil
	end
	Place.undress()
end

return Place
